"""Run Live Llama-3.1-8B N=60 End-to-End Evaluation for B4 (Static BN) and B8 (GBDT + Prediction-Guided RAG)
on the exact same 60 stratified 2025 clinical cases as outputs/med_dengue_llm_axis5_report.json.
Also computes decoupled Gold-Ev@1/Gold-Rec@3 (verdict-independent) and Ver-Ev@1/Ver-Rec@3 (verdict-aware).
"""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path
from typing import Dict, List

import numpy as np
from sklearn.ensemble import HistGradientBoostingClassifier

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import NodeRole, ReasoningPath, StructuredReasoningTrace
from cadbn.domains.med_dengue.plugin import MedDenguePlugin
from cadbn.evaluation.llm_eval import audit_explanation_faithfulness
from cadbn.evaluation.metrics import (
    classification_metrics,
    expected_calibration_error,
    multiclass_brier_score,
    negative_log_likelihood,
)
from cadbn.evaluation.supplemental import _encode_tabular_features
from cadbn.llm.ollama_client import OllamaClient, VERBALIZER_SYSTEM_PROMPT
from cadbn.rag.retriever import PathGuidedRetriever


def main() -> None:
    base_report_path = Path("outputs/med_dengue_llm_axis5_report.json")
    base_report = json.loads(base_report_path.read_text(encoding="utf-8"))
    target_cases = [(c["entity_id"], int(c["t"])) for c in base_report["cases"]]
    target_set = set(target_cases)

    cfg = load_config()
    cfg.ollama.offline_fallback = False

    plugin = MedDenguePlugin(med_dir="MEDdataset")
    tr_df, va_df, te_df = plugin.load_real_splits()
    disc = LeakageFreeDiscretizer().fit(tr_df, plugin.continuous_feature_specs)
    dbn = plugin.build_base_dbn().fit_parameters(
        tr_df, entity_col="entity_id", time_col="t", alpha=1.0, prior_strength=3.0
    )
    corpus = plugin.build_evidence_corpus()
    retriever = PathGuidedRetriever(corpus, tag_boost=cfg.rag.tag_boost)
    reasoner = ContextualGraphReasoner(dbn)
    ollama = OllamaClient(cfg.ollama)

    target_node = plugin.target_node
    target_states = list(dbn.nodes[target_node].states)
    root_nodes = [n for n, sp in dbn.nodes.items() if sp.role == NodeRole.LATENT_ROOT]
    root_set = set(root_nodes)
    doc_nodes = {d.doc_id: set(d.nodes) for d in corpus.documents}

    # Train B7/B8 HistGradientBoosting strictly on Train 2022-2023
    clf = HistGradientBoostingClassifier(
        max_iter=150, max_depth=5, learning_rate=0.06, min_samples_leaf=20, random_state=42
    )
    clf.fit(_encode_tabular_features(tr_df), tr_df[target_node].astype(str))
    clf_classes = list(clf.classes_)

    class_to_roots = {
        "Stable_Recovery": [],
        "Shock_Active": ["Plasma_Leakage_Shock"],
        "Fluid_Overload_State": ["Fluid_Overload"],
        "Severe_Organ_Hemorrhage": ["Severe_Liver_Injury", "Hemorrhagic_Risk"],
    }

    te_seqs = plugin.df_to_sequences(te_df, disc)

    # Pre-index contexts & GBDT probs for the exact 60 cases
    case_lookup = {}
    for eid in sorted(te_seqs.keys()):
        sub = te_df[te_df["entity_id"] == eid]
        probs_mat = clf.predict_proba(_encode_tabular_features(sub))
        seq = te_seqs[eid]
        b_cag = None
        for row_i, (ctx, yt, gtp) in enumerate(zip(seq["contexts"], seq["targets"], seq["gt_paths"])):
            # Always step CAG-DBN along sequence to have fresh exact trace for comparison if needed
            s_cag = dbn.filter_step(b_cag, ctx, gamma_max=cfg.dbn.gamma_max, kl_max=cfg.dbn.kl_max)
            b_cag = s_cag.posterior_belief
            if (eid, int(ctx.t)) in target_set:
                p_ml = {c: round(float(probs_mat[row_i, j]), 6) for j, c in enumerate(clf_classes)}
                case_lookup[(eid, int(ctx.t))] = {
                    "ctx": ctx,
                    "y_true": yt,
                    "gt_path": gtp,
                    "p_ml": p_ml,
                }

    assert len(case_lookup) == len(target_cases), f"Missing cases: {len(case_lookup)} vs {len(target_cases)}"

    def eval_doc_lists(docs, gt_path):
        gt_root = gt_path[0] if gt_path else None
        gold_flags, ver_flags = [], []
        for d in docs:
            dn = doc_nodes.get(d.doc_id, set(d.matched_nodes))
            is_g = (gt_root in dn) if gt_root is not None else (len(dn & root_set) == 0)
            is_v = (is_g and (d.verdict != "Contradict")) if gt_root is not None else is_g
            gold_flags.append(1.0 if is_g else 0.0)
            ver_flags.append(1.0 if is_v else 0.0)
        return {
            "gold_e1": gold_flags[0] if gold_flags else 0.0,
            "gold_r3": 1.0 if any(gold_flags) else 0.0,
            "ver_e1": ver_flags[0] if ver_flags else 0.0,
            "ver_r3": 1.0 if any(ver_flags) else 0.0,
        }

    results_b4: List[Dict] = []
    results_b8: List[Dict] = []
    t0 = time.perf_counter()

    for idx, (eid, t_day) in enumerate(target_cases, 1):
        item = case_lookup[(eid, t_day)]
        ctx = item["ctx"]
        y_true = item["y_true"]
        gt_path = item["gt_path"]
        p_ml = item["p_ml"]

        # ---- B4: Static Bayesian GraphRAG + Live Llama-3.1-8B ----
        s4 = dbn.static_step(ctx, gamma=1.0)
        b4_belief = s4.posterior_belief
        b4_probs = dbn.marginal_probs(b4_belief, target_node)
        b4_pred = max(b4_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
        b4_paths = reasoner.extract_top_k_paths(b4_belief, top_k=cfg.dbn.top_k)
        b4_node_probs = {n: dbn.active_prob(b4_belief, n) for n in dbn.latent_nodes}
        b4_ea = reasoner.detect_explaining_away(None, ctx, s4, threshold=cfg.dbn.explaining_away_threshold)
        b4_ev = retriever.retrieve_for_paths(
            b4_paths,
            ctx,
            explaining_away_events=b4_ea,
            top_k_docs=cfg.rag.top_k_docs,
            target_probs=b4_probs,
            inactive_target_state=dbn.nodes[target_node].inactive_state,
        )
        b4_trace = StructuredReasoningTrace(
            domain=plugin.name,
            entity_id=eid,
            t=t_day,
            context=ctx,
            gamma_t=1.0,
            kl_divergence=s4.kl_divergence,
            node_beliefs=reasoner.build_node_beliefs(s4),
            edge_weights=reasoner.build_edge_weights(s4, ctx),
            top_k_paths=b4_paths,
            attributions=reasoner.compute_loo_attributions(
                None, ctx, s4, b4_paths[0].nodes[0] if b4_paths else target_node
            ),
            explaining_away_events=b4_ea,
            retrieved_evidence=b4_ev,
        )
        b4_expl, _ = ollama.verbalize_trace(b4_trace)
        b4_allowed_refs = [d.reference_id or d.doc_id for d in b4_ev]
        b4_audit = audit_explanation_faithfulness(b4_expl, ctx, b4_allowed_refs, trace=b4_trace)
        b4_ret_m = eval_doc_lists(b4_ev, gt_path)
        results_b4.append({
            "entity_id": eid,
            "t": t_day,
            "y_true": y_true,
            "pred": b4_pred,
            "probs": b4_probs,
            "audit": b4_audit,
            "ret": b4_ret_m,
            "explanation": b4_expl,
        })

        # ---- B8: GBDT + Prediction-Guided RAG + Live Llama-3.1-8B ----
        b8_pred = max(p_ml.items(), key=lambda kv: (kv[1], kv[0]))[0]
        ranked_cls = sorted(p_ml.items(), key=lambda kv: kv[1], reverse=True)
        b8_paths = []
        b8_node_probs = {r: 0.0 for r in root_nodes}
        for c_name, cp in ranked_cls:
            for r_node in class_to_roots[c_name]:
                b8_node_probs[r_node] = max(b8_node_probs[r_node], cp)
                b8_paths.append(
                    ReasoningPath(
                        rank=len(b8_paths) + 1,
                        nodes=[r_node, target_node],
                        edges=[(r_node, target_node)],
                        active_states={r_node: ["True"], target_node: [c_name]},
                        joint_posterior_prob=round(cp, 6),
                        length_normalized_log_score=round(float(np.log(max(1e-6, cp)) / 2.0), 6),
                    )
                )
        b8_ev = retriever.retrieve_for_paths(
            b8_paths[:3],
            ctx,
            explaining_away_events=[],
            top_k_docs=cfg.rag.top_k_docs,
            target_probs=p_ml,
            inactive_target_state="Stable_Recovery",
        )
        b8_payload = {
            "domain": plugin.name,
            "entity_id": eid,
            "t": t_day,
            "context_observations": ctx.observations,
            "context_meta": ctx.context_meta,
            "classifier_predicted_state": b8_pred,
            "classifier_probabilities": p_ml,
            "retrieved_guidelines": [
                {
                    "ref": d.reference_id or d.doc_id,
                    "title": d.title,
                    "snippet": d.snippet[:260],
                }
                for d in b8_ev
            ],
        }
        b8_prompt = (
            "Verbalize the following classifier prediction and retrieved clinical guidelines strictly following all rules. "
            "Do NOT invent numbers, lab values not present in context_observations, or guideline IDs not listed:\n\n"
            f"```json\n{json.dumps(b8_payload, indent=2, ensure_ascii=False)}\n```"
        )
        b8_expl = ollama.generate(prompt=b8_prompt, system_prompt=VERBALIZER_SYSTEM_PROMPT)
        # Build lightweight trace carrying GBDT probabilities so numeric auditor checks exact classifier probabilities
        from cadbn.core.schema import EdgeWeight, NodeBelief
        import re as _re
        snippet_blob = " ".join(f"{d.title} {d.snippet[:260]}" for d in b8_ev)
        snippet_nums = [float(x) for x in _re.findall(r"\b\d+\.\d+\b", snippet_blob)]
        b8_trace_for_audit = StructuredReasoningTrace(
            domain=plugin.name,
            entity_id=eid,
            t=t_day,
            context=ctx,
            gamma_t=1.0,
            kl_divergence=0.0,
            node_beliefs=[
                NodeBelief(
                    node=target_node,
                    role=NodeRole.LATENT_TARGET,
                    prior_active_prob=0.0,
                    pred_active_prob=0.0,
                    posterior_active_prob=round(1.0 - p_ml.get("Stable_Recovery", 0.0), 6),
                    delta_from_prior=0.0,
                    state_probs=p_ml,
                )
            ],
            edge_weights=[
                EdgeWeight(
                    source=target_node,
                    target=target_node,
                    edge_type="context_modulation",
                    prior_weight=sn,
                    posterior_weight=sn,
                    delta=0.0,
                )
                for sn in snippet_nums
            ],
            top_k_paths=b8_paths[:3],
            attributions=[],
            explaining_away_events=[],
            retrieved_evidence=b8_ev,
        )
        b8_allowed_refs = [d.reference_id or d.doc_id for d in b8_ev]
        b8_audit = audit_explanation_faithfulness(b8_expl, ctx, b8_allowed_refs, trace=b8_trace_for_audit)
        b8_ret_m = eval_doc_lists(b8_ev, gt_path)
        results_b8.append({
            "entity_id": eid,
            "t": t_day,
            "y_true": y_true,
            "pred": b8_pred,
            "probs": p_ml,
            "audit": b8_audit,
            "ret": b8_ret_m,
            "explanation": b8_expl,
        })

        if idx % 10 == 0 or idx == len(target_cases):
            elapsed = time.perf_counter() - t0
            print(f"  Progress: {idx}/{len(target_cases)} cases ({elapsed:.1f}s)", flush=True)

    def summarize(rows: List[Dict], label: str) -> Dict:
        y_t = [r["y_true"] for r in rows]
        y_p = [r["pred"] for r in rows]
        probs = [r["probs"] for r in rows]
        cm = classification_metrics(y_t, y_p)
        brier = multiclass_brier_score(y_t, probs, target_states)
        ece = expected_calibration_error(y_t, probs, target_states)
        nll = negative_log_likelihood(y_t, probs, target_states)
        gold_e1 = float(np.mean([r["ret"]["gold_e1"] for r in rows]))
        gold_r3 = float(np.mean([r["ret"]["gold_r3"] for r in rows]))
        ver_e1 = float(np.mean([r["ret"]["ver_e1"] for r in rows]))
        ver_r3 = float(np.mean([r["ret"]["ver_r3"] for r in rows]))
        fid = float(np.mean([r["audit"]["trace_to_text_fidelity"] for r in rows]))
        hal = float(np.mean([r["audit"]["has_hallucination"] for r in rows]))
        # E2E-Valid based on pure Gold-Rec@3 (verdict-independent) and on Ver-Rec@3
        e2e_gold = [
            1.0 if (r["pred"] == r["y_true"] and r["ret"]["gold_r3"] > 0.5 and r["audit"]["has_hallucination"] == 0) else 0.0
            for r in rows
        ]
        e2e_ver = [
            1.0 if (r["pred"] == r["y_true"] and r["ret"]["ver_r3"] > 0.5 and r["audit"]["has_hallucination"] == 0) else 0.0
            for r in rows
        ]
        # OrganHem Gold-E1
        oh_g1 = [r["ret"]["gold_e1"] for r in rows if r["y_true"] == "Severe_Organ_Hemorrhage"]
        rng = np.random.default_rng(42)
        arr = np.array(e2e_gold)
        boots = [float(np.mean(rng.choice(arr, size=len(arr), replace=True))) * 100.0 for _ in range(2000)]
        ci_lo, ci_hi = np.percentile(boots, [2.5, 97.5])
        summary = {
            "method": label,
            "accuracy": cm["accuracy"],
            "macro_f1": cm["macro_f1"],
            "brier": brier,
            "ece": ece,
            "nll": nll,
            "gold_ev_at_1": round(gold_e1, 4),
            "gold_rec_at_3": round(gold_r3, 4),
            "ver_ev_at_1": round(ver_e1, 4),
            "ver_rec_at_3": round(ver_r3, 4),
            "organ_hem_gold_e1": round(float(np.mean(oh_g1)), 4),
            "fidelity": round(fid, 4),
            "hallucination_rate": round(hal, 4),
            "e2e_valid_gold_pct": round(float(np.mean(e2e_gold)) * 100.0, 1),
            "e2e_valid_gold_ci95": [round(float(ci_lo), 1), round(float(ci_hi), 1)],
            "e2e_valid_ver_pct": round(float(np.mean(e2e_ver)) * 100.0, 1),
        }
        print(f"\n=== {label} (N=60) ===")
        for k, v in summary.items():
            print(f"  {k}: {v}")
        return summary

    s_b4 = summarize(results_b4, "B4_StaticBayesianGraphRAG")
    s_b8 = summarize(results_b8, "B8_GBDT_PredGuidedRAG")

    out_path = Path("outputs/med_dengue_b4_b8_llm_n60.json")
    out_path.write_text(
        json.dumps(
            {
                "n_cases": len(target_cases),
                "ollama_model": cfg.ollama.model,
                "summary": {"B4_StaticBayesianGraphRAG": s_b4, "B8_GBDT_PredGuidedRAG": s_b8},
                "cases_b4": results_b4,
                "cases_b8": results_b8,
            },
            indent=2,
            ensure_ascii=False,
        ),
        encoding="utf-8",
    )
    print(f"\nSaved to {out_path}")


if __name__ == "__main__":
    main()
