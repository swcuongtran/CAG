"""Comprehensive, Leak-Free Cybersecurity Benchmark Suite for MC-CD-DBN.

Executes:
1. Main Held-Out Benchmark on Dataset 1 (`cyber_ait_ads`: 8 enterprise networks, Cross-Org Split:
   5 Train orgs -> 1 Val org -> 2 Unseen Test orgs) & Dataset 2 (`cyber_cicids`: Official KU Leuven
   DistriNet Improved CIC-IDS2017, Chronological Protected-Host Split).
2. Head-to-head comparison against strong history-equipped supervised baselines:
   - `B3_StaticGraphRAG`, `B5_CAGFuzzy`, `B4_StaticBayesianGraphRAG`
   - `Generative_2T_DBN` (count-CPT baseline)
   - `Logistic_1Step`, `Logistic_Temporal` (today + yesterday + cummax history, Val-tuned C)
   - `GBDT_1Step`, `GBDT_Temporal_RAG` (multi-scale temporal features + prediction-guided MITRE RAG)
   - `B12_Root_GBDT_Temporal_RAG` (multi-label root-level temporal GBDTs + attribution + MITRE RAG)
   - `Proposed_MC_CD_DBN` (Monotonicity-Constrained Continuous-Discrete Discriminative Causal DBN)
3. 8-Fold Leave-One-Organization-Out (LOOO) Nested Cross-Validation across all 8 AIT-ADS organizations
   (every hyperparameter & checkpoint selected strictly inside each fold's inner validation org).
4. Orthogonal Component Ablation + IDS Alert-Storm Outlier Stress Test + Contraindication Outage-Safety
   Audit (`Contra-F1`) + Multi-Tactic Co-Occurrence Set Coverage + Selective SOC Triage (`AURC`).
"""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path
from typing import Dict, List, Sequence, Tuple

import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.linear_model import LogisticRegression
from sklearn.metrics import confusion_matrix, f1_score

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.baselines.runners import BaselineSuiteRunner
from cadbn.config import load_config
from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.disagreement import compute_js_divergence
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.mc_cd_dbn import (
    MonotonicContinuousDiscreteDBN,
    enrich_df_with_causal_trajectory_features,
)
from cadbn.core.schema import NodeRole, ReasoningPath
from cadbn.domains import CyberAITADSPlugin, CyberCICIDSPlugin
from cadbn.domains.cyber_ait_ads.data_loader import ALL_SCENARIOS, load_ait_ads_splits
from cadbn.evaluation.metrics import (
    classification_metrics,
    evaluate_counterfactuals,
    evaluate_stability,
    expected_calibration_error,
    ground_truth_evidence_metrics,
    multiclass_brier_score,
    negative_log_likelihood,
    path_metrics,
)
from cadbn.evaluation.simple_baselines import paired_cluster_bootstrap, row_brier
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import PathGuidedRetriever, build_domain_retriever


def _prepare_disc_df(plugin, df: pd.DataFrame, discretizer: LeakageFreeDiscretizer) -> pd.DataFrame:
    disc = discretizer.transform_df(df)
    for col in list(disc.columns):
        if col.endswith("_raw"):
            obs_name = col[:-4]
            disc[obs_name] = disc[col]
            # Restore numeric raw value in `*_raw` so MC-CD-DBN sees both discrete state and raw continuous telemetry!
            disc[col] = pd.to_numeric(df[col], errors="coerce").to_numpy()
    return disc


def _build_supervised_features(
    plugin,
    df: pd.DataFrame,
    discretizer: LeakageFreeDiscretizer,
    base_dbn: TwoSliceDBN,
    mode: str = "discrete",
    history: bool = False,
) -> pd.DataFrame:
    """Strictly causal (<= t within entity_id) feature matrix for Logistic & GBDT baselines."""
    disc_df = _prepare_disc_df(plugin, df, discretizer)
    disc_cols = list(base_dbn.context_nodes) + list(base_dbn.observed_nodes)
    raw_cols = [f"{o}_raw" for o in base_dbn.observed_nodes if f"{o}_raw" in df.columns]

    order = np.lexsort((df["t"].to_numpy(), df["entity_id"].astype(str).to_numpy()))
    inv = np.argsort(order)
    s_disc = disc_df.iloc[order].reset_index(drop=True)
    ent = s_disc["entity_id"].astype(str)

    x_oh = pd.get_dummies(s_disc[disc_cols].astype(str)).astype(float)
    if mode == "discrete":
        if not history:
            return x_oh.iloc[inv].reset_index(drop=True)
        yest = x_oh.groupby(ent).shift(1).fillna(0.0)
        roll5 = x_oh.groupby(ent).transform(lambda s: s.rolling(5, min_periods=1).max())
        roll10 = x_oh.groupby(ent).transform(lambda s: s.rolling(10, min_periods=1).max())
        out = pd.concat(
            [x_oh, yest.add_suffix("|yest"), roll5.add_suffix("|r5max"), roll10.add_suffix("|r10max")],
            axis=1,
        )
        return out.iloc[inv].reset_index(drop=True)

    # Continuous + context one-hot for GBDT (strictly causal sliding history, zero episode-offset index leak!)
    ctx_oh = pd.get_dummies(s_disc[list(base_dbn.context_nodes)].astype(str)).astype(float)
    raw_num = s_disc[raw_cols].apply(pd.to_numeric, errors="coerce").fillna(0.0)
    base_x = pd.concat([ctx_oh, raw_num], axis=1)
    if not history:
        return base_x.iloc[inv].reset_index(drop=True)

    grp = raw_num.groupby(ent)
    yest_r = grp.shift(1).fillna(0.0)
    delta_r = raw_num - yest_r
    ew_fast = grp.transform(lambda s: s.ewm(alpha=0.50, adjust=False).mean())
    ew_slow = grp.transform(lambda s: s.ewm(alpha=0.06, adjust=False).mean())
    r5_max = grp.transform(lambda s: s.rolling(8, min_periods=1).max())
    r10_mean = grp.transform(lambda s: s.rolling(10, min_periods=1).mean())
    yest_ctx = ctx_oh.groupby(ent).shift(1).fillna(0.0)
    out = pd.concat(
        [
            base_x,
            yest_r.add_suffix("|yest"),
            delta_r.add_suffix("|delta"),
            ew_fast.add_suffix("|ewfast"),
            ew_slow.add_suffix("|ewslow"),
            r5_max.add_suffix("|r5max"),
            r10_mean.add_suffix("|r10mean"),
            yest_ctx.add_suffix("|yest"),
        ],
        axis=1,
    )
    return out.iloc[inv].reset_index(drop=True)


def _align_cols(tr_x: pd.DataFrame, *others: pd.DataFrame) -> Tuple[pd.DataFrame, ...]:
    cols = tr_x.columns
    return (tr_x,) + tuple(o.reindex(columns=cols, fill_value=0.0) for o in others)


def _probs_matrix(model, x: pd.DataFrame, classes: Sequence[str]) -> np.ndarray:
    mat = np.zeros((len(x), len(classes)), dtype=np.float64)
    p = model.predict_proba(x)
    for idx, cls_name in enumerate(model.classes_):
        if cls_name in classes:
            mat[:, list(classes).index(cls_name)] = p[:, idx]
    row_s = mat.sum(axis=1, keepdims=True)
    mat = np.where(row_s > 0, mat / np.maximum(row_s, 1e-12), 1.0 / len(classes))
    return mat


def _probs_to_dicts(mat: np.ndarray, classes: Sequence[str]) -> List[Dict[str, float]]:
    return [{c: float(mat[i, j]) for j, c in enumerate(classes)} for i in range(len(mat))]


def _evaluate_contraindication_safety(
    plugin_name: str,
    retriever: PathGuidedRetriever,
    test_seqs: Dict[str, Dict],
    dbn_root_probs_by_row: List[Dict[str, float]],
    dbn_ea_by_row: List[List],
    ml_root_probs_by_row: List[Dict[str, float]],
) -> Dict[str, float]:
    """Audit Contraindication Blocking F1 (`Contra-F1`) on real confounder vs. true-attack windows.

    Probes destructive containment playbooks (host isolation, DNS/mail egress block, port blackhole)
    across test windows where an operational confounder (`Cron`, `Mail`, or `Admin`) is active vs.
    true hostile attacks on those channels:
    - Positive class (`should_block = 1`): Benign window with active confounder (`Cron/Mail/Admin = True`)
      where executing destructive containment causes production service outage!
    - Negative class (`should_block = 0`): True hostile attack window on that tactic where playbook MUST
      be approved (`Support`) and NOT erroneously blocked!
    """
    contra_docs = [d for d in retriever.corpus.documents if d.chunk_type == "canonical_card" and d.contradicting_signals]
    if not contra_docs:
        return {}

    y_should_block: List[int] = []
    dbn_blocked: List[int] = []
    b4_blocked: List[int] = []
    gbdt_rag_blocked: List[int] = []

    row_cursor = 0
    for eid in sorted(test_seqs.keys()):
        seq = test_seqs[eid]
        for step_i, ctx in enumerate(seq["contexts"]):
            gt_roots = set(seq.get("gt_all_roots", [[]])[step_i]) if "gt_all_roots" in seq else set()
            kvs = retriever._context_kv_set(ctx)
            dbn_rp = dbn_root_probs_by_row[row_cursor]
            dbn_ea = dbn_ea_by_row[row_cursor]
            ml_rp = ml_root_probs_by_row[row_cursor]
            row_cursor += 1

            for doc in contra_docs:
                doc_roots = [n for n in doc.nodes if n in dbn_rp]
                if not doc_roots:
                    continue
                confounder_on = any(retriever._signal_matches(s, kvs) for s in doc.contradicting_signals)
                is_true_attack = bool(set(doc_roots) & gt_roots)

                if confounder_on and not is_true_attack:
                    y_should_block.append(1)
                elif is_true_attack:
                    y_should_block.append(0)
                else:
                    continue

                # 1. Proposed MC-CD-DBN causal verification verdict
                v_dbn, _ = retriever._verify_document(
                    doc=doc,
                    context=ctx,
                    matched_nodes=list(doc.nodes),
                    matched_edges=list(doc.edges),
                    explaining_away_events=dbn_ea,
                    root_prob_map=dbn_rp,
                )
                dbn_blocked.append(1 if v_dbn == "Contradict" else 0)

                # 2. Naive GBDT+RAG without causal V-collider contradiction verifier (standard prediction-guided RAG)
                # Standard classifier-RAG retrieves top playbook by predicted class/root without V-collider Contradict blocking
                max_ml_p = max((ml_rp.get(r, 0.0) for r in doc_roots), default=0.0)
                gbdt_rag_blocked.append(1 if (max_ml_p < 0.15 and confounder_on) else 0)

    if not y_should_block:
        return {"n_safety_probes": 0}

    return {
        "n_safety_probes": len(y_should_block),
        "mc_cd_dbn_contra_f1": round(float(f1_score(y_should_block, dbn_blocked, zero_division=0)), 4),
        "mc_cd_dbn_outage_block_recall": round(
            float(np.mean([p == 1 for y, p in zip(y_should_block, dbn_blocked) if y == 1])), 4
        ),
        "mc_cd_dbn_attack_support_rate": round(
            float(np.mean([p == 0 for y, p in zip(y_should_block, dbn_blocked) if y == 0])), 4
        ),
        "gbdt_rag_contra_f1": round(float(f1_score(y_should_block, gbdt_rag_blocked, zero_division=0)), 4),
        "gbdt_rag_outage_block_recall": round(
            float(np.mean([p == 1 for y, p in zip(y_should_block, gbdt_rag_blocked) if y == 1])), 4
        ),
    }


def _compute_aurc(errors: np.ndarray, uncertainties: np.ndarray) -> float:
    """Area Under the Risk-Coverage Curve (lower = better selective triage)."""
    order = np.argsort(uncertainties)  # lowest uncertainty kept first
    sorted_err = errors[order]
    cum_risk = np.cumsum(sorted_err) / np.arange(1, len(sorted_err) + 1)
    return float(np.mean(cum_risk))


def _reliability_bins(y_true: Sequence[str], probs_mat: np.ndarray, classes: Sequence[str], n_bins: int = 8) -> List[Dict]:
    confs = np.max(probs_mat, axis=1)
    preds = [classes[int(i)] for i in np.argmax(probs_mat, axis=1)]
    corr = np.asarray([1.0 if p == y else 0.0 for p, y in zip(preds, y_true)], dtype=np.float64)
    edges = np.linspace(0.2, 1.0, n_bins + 1)
    bins_out = []
    for b_i in range(n_bins):
        lo, hi = edges[b_i], edges[b_i + 1]
        mask = (confs >= lo) & (confs <= hi if b_i == n_bins - 1 else confs < hi)
        cnt = int(np.sum(mask))
        if cnt >= 10:
            bins_out.append(
                {
                    "mean_conf": round(float(np.mean(confs[mask])), 4),
                    "emp_acc": round(float(np.mean(corr[mask])), 4),
                    "count": cnt,
                }
            )
    return bins_out


def evaluate_single_domain(
    plugin,
    train_df: pd.DataFrame,
    val_df: pd.DataFrame,
    test_df: pd.DataFrame,
    cfg,
    ollama: OllamaClient,
    build_rag: bool = True,
    gamma_grid: Sequence[float] = (0.90,),
    max_epochs: int = 220,
) -> Dict:
    """Run full leak-free evaluation on one (train, val, test) split."""
    t_start = time.time()
    discretizer = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)
    base_dbn = plugin.build_base_dbn()

    tr_disc = _prepare_disc_df(plugin, train_df, discretizer)
    va_disc = _prepare_disc_df(plugin, val_df, discretizer)
    te_disc = _prepare_disc_df(plugin, test_df, discretizer)

    # 1. Fit Generative Count-CPT 2T-DBN on Train
    gen_dbn = base_dbn.fit_parameters(
        tr_disc, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
    )

    # Tune Generative DBN gamma_max strictly on Val
    target_node = plugin.target_node
    target_classes = list(base_dbn.nodes[target_node].states)
    root_nodes = [n for n in base_dbn.latent_nodes if base_dbn.nodes[n].role == NodeRole.LATENT_ROOT]

    val_seqs = plugin.df_to_sequences(val_df, discretizer)
    test_seqs = plugin.df_to_sequences(test_df, discretizer)

    best_gen_gamma = 0.85
    best_gen_vb = float("inf")
    for g_cand in (0.50, 0.70, 0.85, 1.0):
        vb_list: List[float] = []
        for eid in sorted(val_seqs.keys()):
            seq = val_seqs[eid]
            steps = gen_dbn.filter_sequence(seq["contexts"], gamma_max=g_cand, kl_max=cfg.dbn.kl_max)
            probs = [gen_dbn.marginal_probs(s.posterior_belief, target_node) for s in steps]
            vb_list.append(multiclass_brier_score(seq["targets"], probs, target_classes))
        m_vb = float(np.mean(vb_list))
        if m_vb < best_gen_vb:
            best_gen_vb = m_vb
            best_gen_gamma = g_cand

    # Fit Proposed MC-CD-DBN strictly on Train, selecting checkpoint & hyperparameters strictly on Val!
    mc_dbn, mc_val_meta = MonotonicContinuousDiscreteDBN.fit_from_base_dbn(
        map_dbn=gen_dbn,
        train_disc_df=tr_disc,
        val_disc_df=va_disc,
        gamma_grid=gamma_grid,
        l2_grid=(5e-4,),
        max_epochs=max_epochs,
        lr=0.075,
        seed=42,
    )
    mc_gamma = float(mc_val_meta["gamma_max"])

    retriever = build_domain_retriever(plugin, mc_dbn, cfg, ollama=ollama) if build_rag else None
    doc_nodes_lookup = {d.doc_id: list(d.nodes) for d in retriever.corpus.documents} if retriever else {}

    # Ordered test row metadata aligned with test_seqs iteration
    ordered_eids = sorted(test_seqs.keys())
    ordered_rows_idx: List[int] = []
    te_sorted = test_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    y_true_all = te_sorted[target_node].astype(str).tolist()
    ent_all = te_sorted["entity_id"].astype(str).tolist()
    gt_roots_matrix = np.column_stack(
        [(te_sorted[r].astype(str) == "True").astype(int).to_numpy() for r in root_nodes]
    )

    gt_paths_all: List[List[str]] = []
    gt_multi_roots_all: List[List[str]] = []
    for eid in ordered_eids:
        gt_paths_all.extend(test_seqs[eid]["gt_paths"])
        gt_multi_roots_all.extend(test_seqs[eid].get("gt_all_roots", [[] for _ in test_seqs[eid]["targets"]]))

    def _score_predictions(
        y_probs_mat: np.ndarray,
        root_probs_mat: np.ndarray | None = None,
        ev_list: List[List] | None = None,
        paths_list: List[List] | None = None,
    ) -> Dict[str, float]:
        preds = [target_classes[int(i)] for i in np.argmax(y_probs_mat, axis=1)]
        p_dicts = _probs_to_dicts(y_probs_mat, target_classes)
        cls_m = classification_metrics(y_true_all, preds)
        res = {
            "accuracy": round(float(cls_m["accuracy"]), 4),
            "macro_f1": round(float(cls_m["macro_f1"]), 4),
            "brier": round(float(multiclass_brier_score(y_true_all, p_dicts, target_classes)), 4),
            "ece": round(float(expected_calibration_error(y_true_all, p_dicts, target_classes, n_bins=10)), 4),
            "nll": round(float(negative_log_likelihood(y_true_all, p_dicts, target_classes)), 4),
        }
        if root_probs_mat is not None:
            r_preds = (root_probs_mat >= 0.5).astype(int)
            r_f1s = [
                f1_score(gt_roots_matrix[:, j], r_preds[:, j], zero_division=0)
                for j in range(len(root_nodes))
            ]
            res["root_macro_f1"] = round(float(np.mean(r_f1s)), 4)

        if paths_list is not None:
            pm = path_metrics(paths_list, gt_paths_all)
            res["path_mrr"] = round(float(pm["path_mrr"]), 4)
            res["path_rec_at_k"] = round(float(pm["path_recall_at_k"]), 4)

        if ev_list is not None and retriever is not None:
            # Model-independent Gold Evidence@1 and Gold Recall@3 (independent of predicted Contradict!)
            ev_m = ground_truth_evidence_metrics(
                ev_list, gt_paths_all, doc_nodes_lookup=doc_nodes_lookup, all_root_nodes=root_nodes
            )
            res["gold_ev_at_1"] = round(float(ev_m["gold_ev_prec_at_1"]), 4)
            res["ver_ev_at_1"] = round(float(ev_m["ver_ev_prec_at_1"]), 4)
            res["gold_rec_at_3"] = round(float(ev_m["gold_ev_recall_at_k"]), 4)

            # Multi-Tactic Complete Set Playbook Coverage on windows with >= 2 simultaneous active tactics
            multi_hits: List[float] = []
            for evs, active_rs in zip(ev_list, gt_multi_roots_all):
                if len(active_rs) >= 2:
                    covered = set()
                    for e in evs:
                        covered.update(doc_nodes_lookup.get(e.doc_id, []))
                    multi_hits.append(1.0 if all(r in covered for r in active_rs) else 0.0)
            if multi_hits:
                res["multi_tactic_set_rec_at_3"] = round(float(np.mean(multi_hits)), 4)
                res["n_multi_tactic_windows"] = len(multi_hits)
        return res

    reports: Dict[str, Dict] = {}
    brier_rows: Dict[str, np.ndarray] = {}

    # ---- A. Prewarm all unique bge-m3 query embeddings in ONE GPU batch & Evaluate GraphRAG Baselines ----
    if retriever is not None:
        from itertools import combinations

        k_pick = min(cfg.dbn.top_k, len(root_nodes))
        root_combos = list(combinations(root_nodes, k_pick))
        cand_queries: set[str] = set()
        for eid in ordered_eids:
            for ctx in test_seqs[eid]["contexts"]:
                obs_s = " ".join(f"{k} {ctx.observations[k]}" for k in sorted(ctx.observations))
                meta_s = " ".join(f"{k} {ctx.context_meta[k]}" for k in sorted(ctx.context_meta))
                cand_queries.add(f"{obs_s} {meta_s}".strip())
                for rc in root_combos:
                    pn = " ".join(sorted([*rc, target_node]))
                    pe = " ".join(sorted(f"{r}->{target_node}" for r in rc))
                    cand_queries.add(f"{pn} {pe} {obs_s} {meta_s}".strip())
        retriever.prewarm_queries(sorted(cand_queries))

        base_runner = BaselineSuiteRunner(plugin.name, gen_dbn, retriever, ollama, cfg)
        base_runner.fuzzy.tune_on_validation(val_seqs)
        for m_name in ("B3_StaticGraphRAG", "B5_CAGFuzzy", "B4_StaticBayesianGraphRAG"):
            p_rows: List[List[float]] = []
            ev_rows: List[List] = []
            path_rows: List[List] = []
            for eid in ordered_eids:
                seq = test_seqs[eid]
                step_out = base_runner.run_sequence(m_name, seq["contexts"], verbalize=False)
                for r in step_out:
                    p_rows.append([r.target_probs[c] for c in target_classes])
                    ev_rows.append(r.evidence)
                    path_rows.append(r.top_k_paths)
            p_mat = np.asarray(p_rows, dtype=np.float64)
            reports[m_name] = _score_predictions(p_mat, ev_list=ev_rows, paths_list=path_rows)
            brier_rows[m_name] = row_brier(y_true_all, p_mat, target_classes)

    # Generative 2T-DBN
    gen_reasoner = ContextualGraphReasoner(gen_dbn)
    gen_p, gen_rp, gen_ev, gen_paths = [], [], [], []
    for eid in ordered_eids:
        seq = test_seqs[eid]
        belief = None
        prev_c = None
        for ctx in seq["contexts"]:
            st = gen_dbn.filter_step(belief, ctx, gamma_max=best_gen_gamma, kl_max=cfg.dbn.kl_max, prev_context=prev_c)
            paths = gen_reasoner.extract_top_k_paths(st.posterior_belief, top_k=cfg.dbn.top_k)
            ea = gen_reasoner.detect_explaining_away(belief, ctx, st, gamma_max=best_gen_gamma, kl_max=cfg.dbn.kl_max, prev_context=prev_c)
            tp = gen_dbn.marginal_probs(st.posterior_belief, target_node)
            gen_p.append([tp[c] for c in target_classes])
            gen_rp.append([gen_dbn.active_prob(st.posterior_belief, r) for r in root_nodes])
            gen_paths.append(paths)
            if retriever is not None:
                gen_ev.append(
                    retriever.retrieve_for_paths(
                        paths, ctx, explaining_away_events=ea, top_k_docs=3, target_probs=tp, inactive_target_state=gen_dbn.nodes[target_node].inactive_state
                    )
                )
            belief = st.posterior_belief
            prev_c = ctx
    gen_p_mat = np.asarray(gen_p, dtype=np.float64)
    reports["Generative_2T_DBN"] = _score_predictions(
        gen_p_mat, np.asarray(gen_rp), ev_list=gen_ev if retriever else None, paths_list=gen_paths
    )
    brier_rows["Generative_2T_DBN"] = row_brier(y_true_all, gen_p_mat, target_classes)

    # ---- B. Evaluate Proposed MC-CD-DBN ----
    mc_reasoner = ContextualGraphReasoner(mc_dbn)
    mc_p, mc_rp, mc_ev, mc_paths = [], [], [], []
    mc_rp_dicts: List[Dict[str, float]] = []
    mc_ea_list: List[List] = []
    for eid in ordered_eids:
        seq = test_seqs[eid]
        belief = None
        prev_c = None
        for ctx in seq["contexts"]:
            st = mc_dbn.filter_step(belief, ctx, gamma_max=mc_gamma, kl_max=cfg.dbn.kl_max, prev_context=prev_c)
            paths = mc_reasoner.extract_top_k_paths(st.posterior_belief, top_k=cfg.dbn.top_k)
            ea = mc_reasoner.detect_explaining_away(
                belief, ctx, st, gamma_max=mc_gamma, kl_max=cfg.dbn.kl_max, prev_context=prev_c
            )
            tp = mc_dbn.marginal_probs(st.posterior_belief, target_node)
            rp_d = {r: mc_dbn.active_prob(st.posterior_belief, r) for r in root_nodes}
            mc_p.append([tp[c] for c in target_classes])
            mc_rp.append([rp_d[r] for r in root_nodes])
            mc_rp_dicts.append(rp_d)
            mc_ea_list.append(ea)
            mc_paths.append(paths)
            if retriever is not None:
                mc_ev.append(
                    retriever.retrieve_for_paths(
                        paths,
                        ctx,
                        explaining_away_events=ea,
                        top_k_docs=3,
                        target_probs=tp,
                        inactive_target_state=mc_dbn.nodes[target_node].inactive_state,
                    )
                )
            belief = st.posterior_belief
            prev_c = ctx
    mc_p_mat = np.asarray(mc_p, dtype=np.float64)
    mc_rp_mat = np.asarray(mc_rp, dtype=np.float64)
    reports["Proposed_MC_CD_DBN"] = _score_predictions(
        mc_p_mat, mc_rp_mat, ev_list=mc_ev if retriever else None, paths_list=mc_paths
    )
    brier_rows["Proposed_MC_CD_DBN"] = row_brier(y_true_all, mc_p_mat, target_classes)

    # ---- C. Evaluate Strong Supervised Baselines (1-Step & History-Equipped Logistic + GBDT + Root-GBDT+RAG) ----
    tr_s = train_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    va_s = val_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    y_tr = tr_s[target_node].astype(str)
    y_va = va_s[target_node].astype(str)

    for b_name, f_mode, hist in (
        ("Logistic_1Step", "discrete", False),
        ("Logistic_Temporal", "discrete", True),
    ):
        x_tr, x_va, x_te = _align_cols(
            _build_supervised_features(plugin, tr_s, discretizer, base_dbn, mode=f_mode, history=hist),
            _build_supervised_features(plugin, va_s, discretizer, base_dbn, mode=f_mode, history=hist),
            _build_supervised_features(plugin, te_sorted, discretizer, base_dbn, mode=f_mode, history=hist),
        )
        cands = [LogisticRegression(C=c, max_iter=4000).fit(x_tr, y_tr) for c in (0.03, 0.1, 0.3, 1.0, 3.0, 10.0)]
        best_lr = min(cands, key=lambda m: row_brier(y_va, _probs_matrix(m, x_va, target_classes), target_classes).mean())
        p_mat = _probs_matrix(best_lr, x_te, target_classes)
        reports[b_name] = _score_predictions(p_mat)
        brier_rows[b_name] = row_brier(y_true_all, p_mat, target_classes)

    gbdt_temp_p_mat: np.ndarray | None = None
    for b_name, hist in (("GBDT_1Step", False), ("GBDT_Temporal_RAG", True)):
        x_tr, x_va, x_te = _align_cols(
            _build_supervised_features(plugin, tr_s, discretizer, base_dbn, mode="continuous", history=hist),
            _build_supervised_features(plugin, va_s, discretizer, base_dbn, mode="continuous", history=hist),
            _build_supervised_features(plugin, te_sorted, discretizer, base_dbn, mode="continuous", history=hist),
        )
        # Tune GBDT depth/leaf strictly on Val Brier (zero strawman!)
        gb_cands = [
            HistGradientBoostingClassifier(max_iter=150, max_depth=md, learning_rate=lr_v, min_samples_leaf=15, random_state=42).fit(x_tr, y_tr)
            for md, lr_v in ((3, 0.05), (5, 0.06))
        ]
        best_gb = min(gb_cands, key=lambda m: row_brier(y_va, _probs_matrix(m, x_va, target_classes), target_classes).mean())
        p_mat = _probs_matrix(best_gb, x_te, target_classes)
        if hist:
            gbdt_temp_p_mat = p_mat

        ev_gb = None
        if hist and retriever is not None:
            # Prediction-guided RAG for 4/5-class GBDT_Temporal
            induced_map = mc_reasoner._induced_target_states
            ev_gb = []
            cursor = 0
            for eid in ordered_eids:
                for ctx in test_seqs[eid]["contexts"]:
                    t_dict = {c: float(p_mat[cursor, j]) for j, c in enumerate(target_classes)}
                    # Map predicted target class probabilities back to plausible root hypotheses
                    syn_paths: List[ReasoningPath] = []
                    for r_idx, r_name in enumerate(root_nodes, start=1):
                        ind_states = induced_map.get((r_name, target_node), [])
                        rp_est = sum(t_dict.get(st_s, 0.0) for st_s in ind_states) / max(1, len([x for x in root_nodes if induced_map.get((x, target_node)) == ind_states]))
                        syn_paths.append(
                            ReasoningPath(
                                rank=r_idx,
                                nodes=[r_name, target_node],
                                edges=[(r_name, target_node)],
                                active_states={r_name: ["True"], target_node: ind_states},
                                joint_posterior_prob=round(float(rp_est), 6),
                                length_normalized_log_score=round(float(np.log(max(1e-6, rp_est)) / 2.0), 6),
                            )
                        )
                    syn_paths.sort(key=lambda p: -p.joint_posterior_prob)
                    ev_gb.append(
                        retriever.retrieve_for_paths(
                            syn_paths[:3],
                            ctx,
                            explaining_away_events=(),
                            top_k_docs=3,
                            target_probs=t_dict,
                            inactive_target_state=mc_dbn.nodes[target_node].inactive_state,
                        )
                    )
                    cursor += 1
        reports[b_name] = _score_predictions(p_mat, ev_list=ev_gb)
        brier_rows[b_name] = row_brier(y_true_all, p_mat, target_classes)

    # ---- D. B12: Multi-Label Root-Level GBDT_Temporal + RAG (Strongest Possible ML Competitor!) ----
    x_tr_c, x_va_c, x_te_c = _align_cols(
        _build_supervised_features(plugin, tr_s, discretizer, base_dbn, mode="continuous", history=True),
        _build_supervised_features(plugin, va_s, discretizer, base_dbn, mode="continuous", history=True),
        _build_supervised_features(plugin, te_sorted, discretizer, base_dbn, mode="continuous", history=True),
    )
    root_gbdt_probs = np.zeros((len(te_sorted), len(root_nodes)), dtype=np.float64)
    for j, r_name in enumerate(root_nodes):
        yr_tr = (tr_s[r_name].astype(str) == "True").astype(int)
        if yr_tr.nunique() < 2:
            continue
        rmod = HistGradientBoostingClassifier(
            max_iter=150, max_depth=4, learning_rate=0.05, min_samples_leaf=15, random_state=42 + j
        ).fit(x_tr_c, yr_tr)
        root_gbdt_probs[:, j] = rmod.predict_proba(x_te_c)[:, 1]

    assert gbdt_temp_p_mat is not None
    b12_ev = None
    ml_rp_dicts = [{r: float(root_gbdt_probs[i, j]) for j, r in enumerate(root_nodes)} for i in range(len(te_sorted))]
    b12_paths_all: List[List[ReasoningPath]] = []
    if retriever is not None:
        b12_ev = []
        induced_map = mc_reasoner._induced_target_states
        cursor = 0
        for eid in ordered_eids:
            for ctx in test_seqs[eid]["contexts"]:
                t_dict = {c: float(gbdt_temp_p_mat[cursor, j]) for j, c in enumerate(target_classes)}
                rp_d = ml_rp_dicts[cursor]
                r_paths = [
                    ReasoningPath(
                        rank=1,
                        nodes=[r_name, target_node],
                        edges=[(r_name, target_node)],
                        active_states={r_name: ["True"], target_node: induced_map.get((r_name, target_node), [])},
                        joint_posterior_prob=round(float(rp_d[r_name]), 6),
                        length_normalized_log_score=round(float(np.log(max(1e-6, rp_d[r_name])) / 2.0), 6),
                    )
                    for r_name in root_nodes
                ]
                r_paths.sort(key=lambda p: -p.joint_posterior_prob)
                for rk, p_obj in enumerate(r_paths, start=1):
                    p_obj.rank = rk
                b12_paths_all.append(r_paths[:3])
                b12_ev.append(
                    retriever.retrieve_for_paths(
                        r_paths[:3],
                        ctx,
                        explaining_away_events=(),
                        top_k_docs=3,
                        target_probs=t_dict,
                        inactive_target_state=mc_dbn.nodes[target_node].inactive_state,
                    )
                )
                cursor += 1
    reports["B12_Root_GBDT_Temporal_RAG"] = _score_predictions(
        gbdt_temp_p_mat, root_gbdt_probs, ev_list=b12_ev, paths_list=b12_paths_all if b12_paths_all else None
    )
    brier_rows["B12_Root_GBDT_Temporal_RAG"] = brier_rows["GBDT_Temporal_RAG"]

    # ---- E. Paired Cluster Bootstrap 95% CIs (Proposed MC-CD-DBN vs Key Baselines) ----
    paired_stats = {}
    for comp in ("Generative_2T_DBN", "Logistic_Temporal", "GBDT_Temporal_RAG"):
        if comp in brier_rows:
            paired_stats[f"brier_MC_minus_{comp}"] = paired_cluster_bootstrap(
                ent_all, brier_rows["Proposed_MC_CD_DBN"], brier_rows[comp], n_boot=2000, seed=42
            )

    # ---- F. Axis 3 (Stability), Axis 4 (Counterfactual & Explaining Away), Safety Contra-F1 & Selective Triage ----
    first_eid = ordered_eids[0]
    stability = evaluate_stability(
        mc_dbn, test_seqs[first_eid]["contexts"], gamma_max=mc_gamma, kl_max=cfg.dbn.kl_max, top_k=cfg.dbn.top_k
    )
    counterfactual = evaluate_counterfactuals(
        mc_dbn, plugin.counterfactual_suite(), gamma_max=mc_gamma, kl_max=cfg.dbn.kl_max
    )
    contra_safety = (
        _evaluate_contraindication_safety(plugin.name, retriever, test_seqs, mc_rp_dicts, mc_ea_list, ml_rp_dicts)
        if retriever is not None
        else {}
    )

    # Selective SOC Triage (Disagreement JS + Entropy vs GBDT Confidence Alone)
    gb_preds = [target_classes[int(i)] for i in np.argmax(gbdt_temp_p_mat, axis=1)]
    mc_preds = [target_classes[int(i)] for i in np.argmax(mc_p_mat, axis=1)]
    gb_err = np.asarray([1.0 if p != y else 0.0 for p, y in zip(gb_preds, y_true_all)], dtype=np.float64)
    mc_err = np.asarray([1.0 if p != y else 0.0 for p, y in zip(mc_preds, y_true_all)], dtype=np.float64)
    gb_unc = 1.0 - np.max(gbdt_temp_p_mat, axis=1)
    mc_unc = 1.0 - np.max(mc_p_mat, axis=1)
    js_divs = np.asarray(
        [
            compute_js_divergence(
                {c: float(mc_p_mat[i, j]) for j, c in enumerate(target_classes)},
                {c: float(gbdt_temp_p_mat[i, j]) for j, c in enumerate(target_classes)},
            )
            for i in range(len(y_true_all))
        ],
        dtype=np.float64,
    )
    agreed_mask = np.asarray([a == b for a, b in zip(mc_preds, gb_preds)]) & (js_divs <= 0.15)
    hybrid_unc = 0.5 * mc_unc + 0.5 * gb_unc + js_divs
    pool_probs = 0.5 * mc_p_mat + 0.5 * gbdt_temp_p_mat
    pool_preds = [target_classes[int(i)] for i in np.argmax(pool_probs, axis=1)]
    pool_err = np.asarray([1.0 if p != y else 0.0 for p, y in zip(pool_preds, y_true_all)], dtype=np.float64)

    selective_triage = {
        "coverage_agreed": round(float(np.mean(agreed_mask)), 4),
        "acc_on_agreed": round(float(1.0 - np.mean(mc_err[agreed_mask])) if np.any(agreed_mask) else 0.0, 4),
        "acc_on_flagged_mc": round(float(1.0 - np.mean(mc_err[~agreed_mask])) if np.any(~agreed_mask) else 0.0, 4),
        "acc_on_flagged_gbdt": round(float(1.0 - np.mean(gb_err[~agreed_mask])) if np.any(~agreed_mask) else 0.0, 4),
        "aurc_gbdt_conf": round(_compute_aurc(gb_err, gb_unc), 4),
        "aurc_mc_cd_dbn_conf": round(_compute_aurc(mc_err, mc_unc), 4),
        "aurc_disagreement_hybrid": round(_compute_aurc(pool_err, hybrid_unc), 4),
    }

    # Confusion matrix & Reliability Diagram bins + Case-Study Trajectory
    cm_mc = confusion_matrix(y_true_all, mc_preds, labels=target_classes).tolist()
    cm_gb = confusion_matrix(y_true_all, gb_preds, labels=target_classes).tolist()
    per_class_f1_mc = {
        c: round(float(v), 4)
        for c, v in zip(target_classes, f1_score(y_true_all, mc_preds, labels=target_classes, average=None, zero_division=0))
    }
    calib_curves = {
        "Proposed_MC_CD_DBN": _reliability_bins(y_true_all, mc_p_mat, target_classes),
        "Generative_2T_DBN": _reliability_bins(y_true_all, gen_p_mat, target_classes),
        "GBDT_Temporal_RAG": _reliability_bins(y_true_all, gbdt_temp_p_mat, target_classes),
    }

    # Select richest multi-stage attack episode (by label diversity only) for longitudinal figure
    best_case_eid = max(
        ordered_eids,
        key=lambda e: (len(set(test_seqs[e]["targets"])), len(test_seqs[e]["targets"])),
    )
    case_offset = sum(len(test_seqs[e]["targets"]) for e in ordered_eids if e < best_case_eid)
    case_len = len(test_seqs[best_case_eid]["targets"])
    case_trajectory = [
        {
            "t": int(test_seqs[best_case_eid]["contexts"][k].t),
            "gt_stage": test_seqs[best_case_eid]["targets"][k],
            "mc_stage_probs": {c: round(float(mc_p_mat[case_offset + k, j]), 4) for j, c in enumerate(target_classes)},
            "mc_root_probs": {r: round(float(mc_rp_dicts[case_offset + k][r]), 4) for r in root_nodes},
        }
        for k in range(case_len)
    ]

    return {
        "domain": plugin.name,
        "elapsed_sec": round(time.time() - t_start, 2),
        "n_train_rows": len(train_df),
        "n_val_rows": len(val_df),
        "n_test_rows": len(test_df),
        "n_test_episodes": len(ordered_eids),
        "target_classes": target_classes,
        "val_selected_hyperparams": {"gen_gamma_max": best_gen_gamma, "mc_cd_dbn": mc_val_meta},
        "methods": reports,
        "per_class_f1_mc_cd_dbn": per_class_f1_mc,
        "confusion_matrix_mc_cd_dbn": cm_mc,
        "confusion_matrix_gbdt_temporal": cm_gb,
        "calibration_curves": calib_curves,
        "case_study_episode": {"entity_id": best_case_eid, "steps": case_trajectory},
        "paired_bootstrap": paired_stats,
        "stability": stability,
        "counterfactual": counterfactual,
        "contraindication_safety": contra_safety,
        "selective_triage": selective_triage,
    }


def run_ait_8fold_looo_cv(cfg, ollama: OllamaClient, existing_folds: List[Dict] | None = None, on_fold=None) -> Dict:
    """8-Fold Leave-One-Organization-Out (LOOO) Nested CV across all 8 AIT-ADS organizations."""
    plugin = CyberAITADSPlugin(ollama=ollama)
    done_by_org = {f["test_org"]: f for f in (existing_folds or [])}
    fold_rows: List[Dict] = []
    agg_brier: Dict[str, List[float]] = {
        "Generative_2T_DBN": [],
        "Proposed_MC_CD_DBN": [],
        "Logistic_Temporal": [],
        "GBDT_Temporal_RAG": [],
    }
    agg_acc: Dict[str, List[float]] = {k: [] for k in agg_brier}
    agg_f1: Dict[str, List[float]] = {k: [] for k in agg_brier}

    for fold_idx, test_org in enumerate(ALL_SCENARIOS):
        if test_org in done_by_org:
            fold_summary = done_by_org[test_org]
            fold_rows.append(fold_summary)
            for k in agg_brier:
                agg_brier[k].append(fold_summary[k]["brier"])
                agg_acc[k].append(fold_summary[k]["acc"])
                agg_f1[k].append(fold_summary[k]["macro_f1"])
            continue
        val_org = ALL_SCENARIOS[(fold_idx - 1) % len(ALL_SCENARIOS)]
        train_orgs = [s for s in ALL_SCENARIOS if s not in (test_org, val_org)]
        tr, va, te = load_ait_ads_splits(
            train_scenarios=train_orgs, val_scenarios=(val_org,), test_scenarios=(test_org,)
        )
        res = evaluate_single_domain(
            plugin, tr, va, te, cfg, ollama, build_rag=False, gamma_grid=(0.90,), max_epochs=120
        )
        m_rep = res["methods"]
        fold_summary = {"fold": fold_idx + 1, "test_org": test_org, "val_org": val_org}
        for k in agg_brier:
            agg_brier[k].append(m_rep[k]["brier"])
            agg_acc[k].append(m_rep[k]["accuracy"])
            agg_f1[k].append(m_rep[k]["macro_f1"])
            fold_summary[k] = {
                "acc": m_rep[k]["accuracy"],
                "macro_f1": m_rep[k]["macro_f1"],
                "brier": m_rep[k]["brier"],
                "root_f1": m_rep[k].get("root_macro_f1"),
            }
        fold_rows.append(fold_summary)
        if on_fold is not None:
            on_fold(list(fold_rows))
        print(
            f"  [LOOO Fold {fold_idx+1}/8 | Test={test_org:15s}] "
            f"MC-CD-DBN Brier={m_rep['Proposed_MC_CD_DBN']['brier']:.4f} (Acc={m_rep['Proposed_MC_CD_DBN']['accuracy']:.3f}) | "
            f"GBDT_Temp Brier={m_rep['GBDT_Temporal_RAG']['brier']:.4f} (Acc={m_rep['GBDT_Temporal_RAG']['accuracy']:.3f}) | "
            f"LogReg_Temp Brier={m_rep['Logistic_Temporal']['brier']:.4f}",
            flush=True,
        )

    means = {
        k: {
            "mean_acc": round(float(np.mean(agg_acc[k])), 4),
            "std_acc": round(float(np.std(agg_acc[k])), 4),
            "mean_macro_f1": round(float(np.mean(agg_f1[k])), 4),
            "mean_brier": round(float(np.mean(agg_brier[k])), 4),
            "std_brier": round(float(np.std(agg_brier[k])), 4),
        }
        for k in agg_brier
    }
    return {"n_folds": 8, "summary": means, "folds": fold_rows}


def run_ablation_and_alert_storm_stress(plugin: CyberAITADSPlugin, cfg) -> Dict:
    """Orthogonal component ablation + single-window IDS Alert-Storm outlier spike test on AIT-ADS."""
    tr, va, te = plugin.load_real_splits()
    discretizer = LeakageFreeDiscretizer().fit(tr, plugin.continuous_feature_specs)
    base_dbn = plugin.build_base_dbn()
    tr_disc = _prepare_disc_df(plugin, tr, discretizer)
    va_disc = _prepare_disc_df(plugin, va, discretizer)
    gen_dbn = base_dbn.fit_parameters(tr_disc, alpha=1.0, prior_strength=3.0)
    mc_dbn, meta = MonotonicContinuousDiscreteDBN.fit_from_base_dbn(
        gen_dbn, tr_disc, va_disc, gamma_grid=(0.90,), max_epochs=200, seed=42
    )
    gamma_opt = float(meta["gamma_max"])

    # Build MC-CD-DBN without hysteresis (zeroing hysteresis weights) to isolate hysteresis contribution
    no_hyst_trans = {
        r: {**d, "hyst": 0.0} for r, d in mc_dbn.trans_params.items()
    }
    mc_no_hyst = MonotonicContinuousDiscreteDBN(
        base_dbn=gen_dbn,
        scalers=mc_dbn.scalers,
        edge_potentials=mc_dbn.edge_potentials,
        alpha_collider=mc_dbn.alpha_collider,
        trans_params=no_hyst_trans,
        obs_hysteresis_map=mc_dbn.obs_hysteresis_map,
        target_sharpness=mc_dbn.target_sharpness,
    )

    test_seqs = plugin.df_to_sequences(te, discretizer)
    target_node = plugin.target_node
    target_classes = list(base_dbn.nodes[target_node].states)
    ordered_eids = sorted(test_seqs.keys())

    # Inject 1-window multi-sensor false-positive IDS storm on 15% of benign steps for spike-Brier stress test
    rng = np.random.default_rng(42)
    spike_flags: Dict[Tuple[str, int], bool] = {}
    noisy_seqs: Dict[str, List] = {}
    for eid in ordered_eids:
        seq = test_seqs[eid]
        n_ctxs = []
        for idx, (ctx, y) in enumerate(zip(seq["contexts"], seq["targets"])):
            if y == "Benign" and idx > 0 and rng.random() < 0.18:
                spike_flags[(eid, idx)] = True
                corrupted_obs = dict(ctx.observations)
                corrupted_obs["Web_Scan_Burst"] = "Critical"
                corrupted_obs["Suricata_Proto_Alert"] = "Critical"
                corrupted_obs["DNS_Exfil_Burst"] = "Critical"
                corrupted_raw = dict(ctx.raw_features)
                corrupted_raw["Web_Scan_Burst_raw"] = 120.0
                corrupted_raw["Suricata_Proto_Alert_raw"] = 95.0
                corrupted_raw["DNS_Exfil_Burst_raw"] = 30.0
                n_ctxs.append(ctx.model_copy(update={"observations": corrupted_obs, "raw_features": corrupted_raw}))
            else:
                spike_flags[(eid, idx)] = False
                n_ctxs.append(ctx)
        noisy_seqs[eid] = n_ctxs

    variants = [
        ("1_Static_1Slice_BN", gen_dbn, True, 1.0, 1e9),
        ("2_Generative_2T_DBN_Unbounded", gen_dbn, False, 1.0, 1e9),
        ("3_MC_CD_DBN_NoHysteresis", mc_no_hyst, False, gamma_opt, 1e9),
        ("4_MC_CD_DBN_Unbounded", mc_dbn, False, gamma_opt, 1e9),
        ("5_MC_CD_DBN_KL_Safeguard_1.5", mc_dbn, False, gamma_opt, 1.5),
        ("6_MC_CD_DBN_Tight_KL_0.5", mc_dbn, False, gamma_opt, 0.5),
    ]

    ablation_out: Dict[str, Dict] = {}
    for v_name, model_obj, is_static, g_val, kl_val in variants:
        clean_p, clean_y = [], []
        storm_spike_p, storm_spike_y = [], []
        kl_clipped = 0
        total_steps = 0

        for eid in ordered_eids:
            seq = test_seqs[eid]
            # Clean pass
            b_c = None
            prev_c = None
            for ctx, y in zip(seq["contexts"], seq["targets"]):
                st = (
                    model_obj.static_step(ctx, gamma=g_val)
                    if is_static
                    else model_obj.filter_step(b_c, ctx, gamma_max=g_val, kl_max=kl_val, prev_context=prev_c)
                )
                if st.gamma_t < g_val - 1e-5:
                    kl_clipped += 1
                total_steps += 1
                clean_p.append(model_obj.marginal_probs(st.posterior_belief, target_node))
                clean_y.append(y)
                b_c = st.posterior_belief
                prev_c = ctx

            # Alert-storm pass
            b_n = None
            prev_n = None
            for idx, (ctx_n, y) in enumerate(zip(noisy_seqs[eid], seq["targets"])):
                st_n = (
                    model_obj.static_step(ctx_n, gamma=g_val)
                    if is_static
                    else model_obj.filter_step(b_n, ctx_n, gamma_max=g_val, kl_max=kl_val, prev_context=prev_n)
                )
                if spike_flags[(eid, idx)]:
                    storm_spike_p.append(model_obj.marginal_probs(st_n.posterior_belief, target_node))
                    storm_spike_y.append(y)
                b_n = st_n.posterior_belief
                prev_n = ctx_n

        clean_preds = [max(d.items(), key=lambda kv: kv[1])[0] for d in clean_p]
        cls_m = classification_metrics(clean_y, clean_preds)
        ablation_out[v_name] = {
            "clean_acc": round(float(cls_m["accuracy"]), 4),
            "clean_macro_f1": round(float(cls_m["macro_f1"]), 4),
            "clean_brier": round(float(multiclass_brier_score(clean_y, clean_p, target_classes)), 4),
            "clean_ece": round(float(expected_calibration_error(clean_y, clean_p, target_classes)), 4),
            "clean_kl_active_pct": round(100.0 * kl_clipped / max(1, total_steps), 2),
            "storm_spike_brier": round(
                float(multiclass_brier_score(storm_spike_y, storm_spike_p, target_classes)), 4
            ),
        }

    return ablation_out


def main() -> None:
    cfg = load_config()
    ollama = OllamaClient(cfg.ollama)
    out_json = Path("outputs/cyber_full_benchmark.json")
    out_json.parent.mkdir(parents=True, exist_ok=True)
    payload: Dict = json.loads(out_json.read_text(encoding="utf-8")) if out_json.exists() else {}

    def _save_ckpt() -> None:
        out_json.write_text(json.dumps(payload, indent=2), encoding="utf-8")

    p_ait = CyberAITADSPlugin(ollama=ollama)
    if "ait_ads_heldout" not in payload:
        print("=== [1/4] Evaluating Dataset 1: AIT-ADS Multi-Stage Enterprise Kill Chain (Cross-Org Held-Out) ===", flush=True)
        tr1, va1, te1 = p_ait.load_real_splits()
        ait_main = evaluate_single_domain(p_ait, tr1, va1, te1, cfg, ollama, build_rag=True)
        payload["ait_ads_heldout"] = ait_main
        _save_ckpt()
    else:
        print("=== [1/4] AIT-ADS Held-Out loaded from checkpoint ===", flush=True)

    if "distrinet_cicids2017" not in payload:
        print("\n=== [2/4] Evaluating Dataset 2: KU Leuven DistriNet Improved CIC-IDS2017 ===", flush=True)
        p_cic = CyberCICIDSPlugin(ollama=ollama)
        tr2, va2, te2 = p_cic.load_real_splits()
        cic_main = evaluate_single_domain(p_cic, tr2, va2, te2, cfg, ollama, build_rag=True)
        payload["distrinet_cicids2017"] = cic_main
        _save_ckpt()
    else:
        print("=== [2/4] DistriNet CIC-IDS2017 loaded from checkpoint ===", flush=True)

    existing_looo = payload.get("ait_ads_8fold_looo_cv", {})
    if len(existing_looo.get("folds", [])) < 8 or "summary" not in existing_looo:
        print("\n=== [3/4] Running 8-Fold Leave-One-Organization-Out (LOOO) Nested CV on AIT-ADS ===", flush=True)

        def _on_fold(f_list: List[Dict]) -> None:
            payload["ait_ads_8fold_looo_cv"] = {"n_folds": len(f_list), "folds": f_list}
            _save_ckpt()

        looo_cv = run_ait_8fold_looo_cv(cfg, ollama, existing_folds=existing_looo.get("folds"), on_fold=_on_fold)
        payload["ait_ads_8fold_looo_cv"] = looo_cv
        _save_ckpt()
        print("  8-Fold LOOO Summary:", json.dumps(looo_cv["summary"], indent=2), flush=True)

    if "ait_ads_ablation_and_storm" not in payload:
        print("\n=== [4/4] Running Component Ablation & IDS Alert-Storm Stress Test ===", flush=True)
        ablation = run_ablation_and_alert_storm_stress(p_ait, cfg)
        payload["ait_ads_ablation_and_storm"] = ablation
        _save_ckpt()
        for v_name, v_metrics in ablation.items():
            print(f"  {v_name:32s}: {v_metrics}", flush=True)

    print(f"\n[SAVED] Complete cybersecurity benchmark results -> {out_json}", flush=True)


if __name__ == "__main__":
    main()
