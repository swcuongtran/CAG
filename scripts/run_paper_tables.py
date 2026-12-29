"""Paper tables that no other script produces (real MEDdataset, no LLM; needs bge-m3 for query embeddings, ~1 min).

Retrieval of the full test cohort for B4, CAG-DBN, its earlier version and B8, with and without the dominance gate;
confusion matrix; missing-lab statistics; missingness-indicator variant; agreement with GBDT, risk-coverage curves and
linear pool; one de-identified case study; latency per stage. The report holds aggregates and one case without its ID.
"""

from __future__ import annotations

import argparse
import json
import sys
import time
from pathlib import Path
from typing import Dict, List

import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.metrics import confusion_matrix, f1_score

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.baselines.runners import BaselineSuiteRunner
from cadbn.config import load_config
from cadbn.core.disagreement import compute_js_divergence
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.schema import ReasoningPath
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.metrics import (
    classification_metrics,
    expected_calibration_error,
    ground_truth_evidence_metrics,
    multiclass_brier_score,
    negative_log_likelihood,
)
from cadbn.evaluation.selective import aurc, best_pool_weight, pick_case_study, selective_error
from cadbn.evaluation.simple_baselines import paired_cluster_bootstrap, row_brier
from cadbn.evaluation.supplemental import _encode_tabular_features
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import build_domain_retriever

STAGES = ["Shock_Active", "Fluid_Overload_State", "Stable_Recovery"]
# Order in which B8 turns outcome classes into roots; the liver goes first as the more common cause in Train
CLASS_TO_ROOTS = {
    "Stable_Recovery": [],
    "Shock_Active": ["Plasma_Leakage_Shock"],
    "Fluid_Overload_State": ["Fluid_Overload"],
    "Severe_Organ_Hemorrhage": ["Severe_Liver_Injury", "Hemorrhagic_Risk"],
}


class _TimedRetriever:
    """Passes calls on to the real retriever, and logs the verdict each unit gets without the dominance gate."""

    def __init__(self, inner) -> None:
        self.inner, self.seconds, self.ungated, self.log_ungated = inner, 0.0, [], False
        self._verify = inner._verify_document
        inner._verify_document = self._verify_document

    def _verify_document(self, **kwargs):
        if self.log_ungated:
            # Without the gate a contradicting signal always wins; root probabilities never exceed 1
            self.ungated.append(self._verify(**kwargs, dominance_prob=2.0)[0])
        return self._verify(**kwargs)

    def retrieve_for_paths(self, *args, **kwargs):
        start = time.perf_counter()
        out = self.inner.retrieve_for_paths(*args, **kwargs)
        self.seconds += time.perf_counter() - start
        return out


def scores(y: List[str], probs: np.ndarray, classes: List[str], bins: int) -> Dict:
    pred = [classes[i] for i in probs.argmax(axis=1)]
    dicts = [dict(zip(classes, map(float, row))) for row in probs]
    return {
        **classification_metrics(y, pred),
        "brier_score": multiclass_brier_score(y, dicts, classes),
        "ece": expected_calibration_error(y, dicts, classes, n_bins=bins),
        "nll": negative_log_likelihood(y, dicts, classes),
        "per_class_f1": dict(zip(classes, np.round(f1_score(y, pred, labels=classes, average=None), 4).tolist())),
    }


def interval(draws: np.ndarray) -> List[float]:
    return [round(float(v), 4) for v in np.percentile(draws, [2.5, 97.5])]


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--med-dir", type=str, default="MEDdataset")
    parser.add_argument("--bootstrap", type=int, default=2000)
    parser.add_argument("--out", type=str, default="outputs/med_dengue_paper_tables.json")
    args = parser.parse_args()

    base_cfg = load_config()
    cfg = base_cfg.for_domain("med_dengue")
    gamma, kl_max, bins = cfg.dbn.gamma_max, cfg.dbn.kl_max, cfg.evaluation.ece_bins
    plugin = MedDenguePlugin(med_dir=args.med_dir)
    train, val, test = (
        d.sort_values(["entity_id", "t"]).reset_index(drop=True) for d in plugin.load_real_splits()
    )
    disc = LeakageFreeDiscretizer().fit(train, plugin.continuous_feature_specs)
    fit = dict(entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0)
    dbn = plugin.build_base_dbn().fit_parameters(train, **fit)
    old_dbn = MedDenguePlugin(med_dir=args.med_dir, temporal_memory=False).build_base_dbn().fit_parameters(train, **fit)
    ollama = OllamaClient(cfg.ollama)
    retriever = _TimedRetriever(build_domain_retriever(plugin, dbn, cfg, ollama=ollama))
    runner = BaselineSuiteRunner(plugin.name, dbn, retriever, ollama, base_cfg)
    old_runner = BaselineSuiteRunner(plugin.name, old_dbn, retriever, ollama, base_cfg)
    old_runner.config = base_cfg  # the earlier model was reported with the shared settings
    target, classes = plugin.target_node, list(dbn.nodes[plugin.target_node].states)
    roots = [n for n in dbn.latent_nodes if n != target]
    seqs = plugin.df_to_sequences(test, disc)
    ids, y = sorted(seqs), test[target].tolist()
    if [t for e in ids for t in seqs[e]["targets"]] != y:
        raise RuntimeError("DBN sequences and test rows are not aligned.")
    entity = test["entity_id"].to_numpy()
    gt_paths = [p for e in ids for p in seqs[e]["gt_paths"]]
    contexts = [c for e in ids for c in seqs[e]["contexts"]]
    report: Dict = {"n_test_days": len(y), "n_test_patients": len(ids), "gamma_max": gamma, "kl_max": kl_max}

    # ---- 1. Missing transaminases and co-occurring roots ----
    all_days = pd.concat([train, val, test])
    unordered = all_days["AST_ALT_Spike"] == "__MISSING__"
    liver = all_days["Severe_Liver_Injury"] == "True"
    calm = (all_days[target] == "Stable_Recovery") & (all_days["Illness_Phase"] == "Resorption_D7plus")
    n_roots = (test[roots] == "True").sum(axis=1)
    report["cohort"] = {
        "ast_alt_unordered_share": round(float(unordered.mean()), 4),
        "ast_alt_ordered_on_liver_days": round(float((~unordered)[liver].mean()), 4),
        "ast_alt_ordered_on_stable_resorption_days": round(float((~unordered)[calm].mean()), 4),
        "patients_with_comorbidity": int(
            all_days[all_days["Baseline_Liver_Comorbidity"] == "True"]["entity_id"].nunique()
        ),
        "patients_shock_on_first_recorded_day": int(
            (all_days.groupby("entity_id")["Plasma_Leakage_Shock"].first() == "True").sum()
        ),
        "patients_with_shock": int(all_days[all_days["Plasma_Leakage_Shock"] == "True"]["entity_id"].nunique()),
        "test_days_with_two_or_more_roots": int((n_roots >= 2).sum()),
    }

    # ---- 2. Retrieval on the full test cohort ----
    clf = HistGradientBoostingClassifier(
        max_iter=150, max_depth=5, learning_rate=0.06, min_samples_leaf=20, random_state=42
    ).fit(_encode_tabular_features(train), train[target].astype(str))
    order = [list(clf.classes_).index(c) for c in classes]
    ml_val, ml_test = (clf.predict_proba(_encode_tabular_features(d))[:, order] for d in (val, test))

    def b8_evidence():
        out = []
        for ctx, row in zip(contexts, ml_test):
            p_ml = dict(zip(classes, np.round(row, 6).tolist()))
            paths = [
                ReasoningPath(
                    rank=rank, nodes=[root, target], edges=[(root, target)],
                    active_states={root: ["True"], target: [c]}, joint_posterior_prob=p_ml[c],
                    length_normalized_log_score=round(float(np.log(max(1e-6, p_ml[c])) / 2.0), 6),
                )
                for rank, (c, root) in enumerate(
                    ((c, r) for c in sorted(p_ml, key=p_ml.get, reverse=True) for r in CLASS_TO_ROOTS[c]), 1
                )
            ]
            out.append(
                retriever.retrieve_for_paths(
                    paths[:3], ctx, explaining_away_events=[], top_k_docs=cfg.rag.top_k_docs,
                    target_probs=p_ml, inactive_target_state="Stable_Recovery",
                )
            )
        return out

    doc_nodes = {d.doc_id: list(d.nodes) for d in retriever.inner.corpus.documents}
    is_organ = np.asarray(y) == "Severe_Organ_Hemorrhage"
    gt_root = np.asarray([p[0] if p else "" for p in gt_paths])
    gold_rows, probs = {}, {}
    report["retrieval"] = {}
    for name, run, method in (
        ("B4_Static_BN", runner, "B4_StaticBayesianGraphRAG"),
        ("CAG_DBN_NoMemory", old_runner, "Proposed_CAGDBN"),
        ("CAG_DBN", runner, "Proposed_CAGDBN"),
        ("B8_GBDT_RAG", None, None),
    ):
        retriever.ungated, retriever.log_ungated = [], True
        if run is None:
            gated_docs = b8_evidence()
        else:
            steps = [s for e in ids for s in run.run_sequence(method, seqs[e]["contexts"])]
            gated_docs = [s.evidence for s in steps]
            probs[name] = np.asarray([[s.target_probs[c] for c in classes] for s in steps])
        # Verdicts never influence the ranking, so one pass gives both variants
        verdicts = iter(retriever.ungated)
        ungated_docs = [[d.model_copy(update={"verdict": next(verdicts)}) for d in day] for day in gated_docs]
        retriever.log_ungated = False
        for gate, docs in ((True, gated_docs), (False, ungated_docs)):
            rows = [ground_truth_evidence_metrics([d], [g], doc_nodes, roots) for d, g in zip(docs, gt_paths)]
            m = pd.DataFrame(rows)[["gold_ev_prec_at_1", "gold_ev_recall_at_k", "ver_ev_prec_at_1"]]
            m.columns = ["gold_at_1", "gold_rec_at_3", "ver_at_1"]
            report["retrieval"].setdefault(name, {})["with_gate" if gate else "without_gate"] = {
                "all": m.mean().round(4).to_dict(),
                "organ_hemorrhage": m[is_organ].mean().round(4).to_dict(),
                "liver_days": m[is_organ & (gt_root == "Severe_Liver_Injury")].mean().round(4).to_dict(),
                "hemorrhage_days": m[is_organ & (gt_root == "Hemorrhagic_Risk")].mean().round(4).to_dict(),
                "false_contradict_at_1_days": int((m["gold_at_1"] - m["ver_at_1"]).sum()),
            }
            if gate:
                gold_rows[name] = m["gold_at_1"].to_numpy()
    report["retrieval"]["days"] = {
        "organ_hemorrhage": int(is_organ.sum()),
        "liver_days": int((is_organ & (gt_root == "Severe_Liver_Injury")).sum()),
        "hemorrhage_days": int((is_organ & (gt_root == "Hemorrhagic_Risk")).sum()),
    }
    report["retrieval"]["gold_at_1_cag_dbn_minus"] = {
        m: paired_cluster_bootstrap(entity, gold_rows["CAG_DBN"], v, n_boot=args.bootstrap)
        for m, v in gold_rows.items() if m != "CAG_DBN"
    }

    # ---- 3. Confusion matrix and the missingness-indicator variant ----
    p_dbn = probs["CAG_DBN"]
    pred_dbn = [classes[i] for i in p_dbn.argmax(axis=1)]
    report["confusion_matrix"] = {
        "classes": classes, "rows_reference_columns_predicted": confusion_matrix(y, pred_dbn, labels=classes).tolist()
    }

    def filtered(split_df: pd.DataFrame, use_missing: bool) -> np.ndarray:
        out, split = [], plugin.df_to_sequences(split_df, disc)
        for e in sorted(split):
            belief, prev = None, None
            for ctx in split[e]["contexts"]:
                belief = dbn.filter_step(
                    belief, ctx, gamma_max=gamma, kl_max=kl_max,
                    use_missingness_indicators=use_missing, prev_context=prev,
                ).posterior_belief
                prev = ctx
                marginal = dbn.marginal_probs(belief, target)
                out.append([marginal[c] for c in classes])
        return np.asarray(out)

    p_missing = filtered(test, True)
    np.testing.assert_allclose(filtered(test, False), p_dbn, atol=1e-9)
    loss = {n: row_brier(y, p, classes) for n, p in (("dbn", p_dbn), ("missing", p_missing), ("ml", ml_test))}
    report["cag_dbn"] = scores(y, p_dbn, classes, bins)
    report["cag_dbn_with_missingness"] = {
        **scores(y, p_missing, classes, bins),
        "brier_minus_cag_dbn": paired_cluster_bootstrap(entity, loss["missing"], loss["dbn"], n_boot=args.bootstrap),
    }

    # ---- 4. Agreement with GBDT, risk-coverage and linear pool ----
    truth = np.asarray([classes.index(v) for v in y])
    dbn_wrong, ml_wrong = p_dbn.argmax(axis=1) != truth, ml_test.argmax(axis=1) != truth
    js = np.asarray([
        compute_js_divergence(dict(zip(classes, a)), dict(zip(classes, b))) for a, b in zip(p_dbn, ml_test)
    ])
    flagged = (p_dbn.argmax(axis=1) != ml_test.argmax(axis=1)) | (js > cfg.disagreement.js_threshold)
    report["agreement_with_gbdt"] = {
        "both_right": int((~dbn_wrong & ~ml_wrong).sum()),
        "only_gbdt_right": int((dbn_wrong & ~ml_wrong).sum()),
        "only_dbn_right": int((~dbn_wrong & ml_wrong).sum()),
        "both_wrong": int((dbn_wrong & ml_wrong).sum()),
        "flagged_days": int(flagged.sum()),
        "dbn_accuracy_when_flagged": round(float(1 - dbn_wrong[flagged].mean()), 4),
        "gbdt_accuracy_when_flagged": round(float(1 - ml_wrong[flagged].mean()), 4),
        "dbn_accuracy_when_aligned": round(float(1 - dbn_wrong[~flagged].mean()), 4),
        "gbdt_accuracy_when_aligned": round(float(1 - ml_wrong[~flagged].mean()), 4),
        "either_right_when_flagged": round(float((~dbn_wrong | ~ml_wrong)[flagged].mean()), 4),
    }
    own_dbn, own_ml = 1 - p_dbn.max(axis=1), 1 - ml_test.max(axis=1)
    curves = {
        "dbn_own_confidence": (dbn_wrong, own_dbn),
        "dbn_own_confidence_plus_js": (dbn_wrong, own_dbn + js),
        "gbdt_js_only": (ml_wrong, js),
        "gbdt_own_confidence": (ml_wrong, own_ml),
        "gbdt_own_confidence_plus_js": (ml_wrong, own_ml + js),
    }
    rows_of = [np.flatnonzero(entity == e) for e in ids]
    rng = np.random.default_rng(42)
    draws = [
        np.concatenate([rows_of[i] for i in rng.integers(0, len(ids), len(ids))]) for _ in range(args.bootstrap)
    ]
    boot = {n: np.asarray([aurc(w[d], s[d]) for d in draws]) for n, (w, s) in curves.items()}
    report["risk_coverage"] = {
        n: {
            "aurc": round(aurc(w, s), 4),
            "ci95": interval(boot[n]),
            "error_at_coverage": {str(c): round(selective_error(w, s, c), 4) for c in (0.5, 0.6, 0.7, 0.8, 0.9, 1.0)},
        }
        for n, (w, s) in curves.items()
    }
    for model in ("dbn", "gbdt"):
        a, b = f"{model}_own_confidence_plus_js", f"{model}_own_confidence"
        report["risk_coverage"][a]["aurc_minus_own_confidence"] = {
            "diff": round(aurc(*curves[a]) - aurc(*curves[b]), 4), "ci95": interval(boot[a] - boot[b])
        }
    weight = best_pool_weight(val[target].tolist(), filtered(val, False), ml_val, classes)
    pooled = weight * p_dbn + (1 - weight) * ml_test
    pool_loss = row_brier(y, pooled, classes)
    report["linear_pool"] = {
        "dbn_weight_from_validation": weight,
        **scores(y, pooled, classes, bins),
        "brier_minus_gbdt": paired_cluster_bootstrap(entity, pool_loss, loss["ml"], n_boot=args.bootstrap),
        "brier_minus_cag_dbn": paired_cluster_bootstrap(entity, pool_loss, loss["dbn"], n_boot=args.bootstrap),
    }

    # ---- 5. Case study, chosen from labels only and reported without its ID ----
    case = pick_case_study(seqs, STAGES)
    pipeline = CAGDBNPipeline(plugin.name, dbn, retriever, ollama, base_cfg)
    days = []
    for ctx, label in zip(seqs[case]["contexts"], seqs[case]["targets"]):
        trace = pipeline.process_step(ctx, verbalize=False)
        belief = {b.node: b for b in trace.node_beliefs}
        days.append({
            "t": ctx.t,
            "reference": label,
            "context": {**ctx.context_meta, **ctx.observations},
            "roots": {r: round(belief[r].posterior_active_prob, 3) for r in roots},
            "state_probs": {k: round(v, 3) for k, v in belief[target].state_probs.items()},
            "kl": round(trace.kl_divergence, 3),
            "top_unit": trace.evidence[0].reference_id or trace.evidence[0].doc_id,
            "top_title": trace.evidence[0].title,
            "verdict": trace.evidence[0].verdict,
            "suppressed": sorted({e.suppressed_cause for e in trace.explaining_away_events}),
        })
    report["case_study"] = days

    # ---- 6. Latency; query embeddings are already cached here, so embedding time is excluded ----
    start = time.perf_counter()
    for e in ids:
        dbn.filter_sequence(seqs[e]["contexts"], gamma_max=gamma, kl_max=kl_max)
    t_filter = time.perf_counter() - start
    retriever.seconds, start = 0.0, time.perf_counter()
    for e in ids:
        for ctx in seqs[e]["contexts"]:
            pipeline.process_step(ctx, verbalize=False)
    t_total = time.perf_counter() - start
    report["latency_ms_per_day"] = {
        "belief_states": int(dbn.prior_belief.size),
        "filter": round(1000 * t_filter / len(y), 3),
        "retrieval_and_verdicts": round(1000 * retriever.seconds / len(y), 3),
        "paths_attribution_explaining_away": round(1000 * (t_total - retriever.seconds - t_filter) / len(y), 3),
        "all_without_llm": round(1000 * t_total / len(y), 3),
    }

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(report, indent=2, ensure_ascii=False), encoding="utf-8")
    print(json.dumps({k: v for k, v in report.items() if k != "case_study"}, indent=1))
    print(f"\nSaved to: {out_path}")


if __name__ == "__main__":
    main()
