"""5-Axis Evaluation Metrics for CAG-DBN (Section 10.4)."""

from __future__ import annotations

from typing import Dict, List, Mapping, Sequence, Tuple

import numpy as np
from sklearn.metrics import accuracy_score, f1_score

from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import EvidenceItem, ReasoningPath, StructuredContext
from cadbn.domains.base import CounterfactualCase


# ---- Axis 1: Reasoning & Path Quality ----

def path_metrics(
    predicted_top_k: Sequence[Sequence[ReasoningPath]],
    ground_truth_paths: Sequence[Sequence[str]],
) -> Dict[str, float]:
    """Compute Path Recall@K, Path Precision@1, and MRR over active fault/attack steps."""
    recalls: List[float] = []
    prec1s: List[float] = []
    mrrs: List[float] = []

    for preds, gt in zip(predicted_top_k, ground_truth_paths):
        if not gt:
            continue
        gt_t = tuple(gt)
        pred_tuples = [tuple(p.nodes) for p in preds]
        if gt_t in pred_tuples:
            rank = pred_tuples.index(gt_t) + 1
            recalls.append(1.0)
            prec1s.append(1.0 if rank == 1 else 0.0)
            mrrs.append(1.0 / rank)
        else:
            recalls.append(0.0)
            prec1s.append(0.0)
            mrrs.append(0.0)

    if not recalls:
        return {"path_recall_at_k": 0.0, "path_precision_at_1": 0.0, "path_mrr": 0.0}
    return {
        "path_recall_at_k": round(float(np.mean(recalls)), 6),
        "path_precision_at_1": round(float(np.mean(prec1s)), 6),
        "path_mrr": round(float(np.mean(mrrs)), 6),
    }


def classification_metrics(
    y_true: Sequence[str],
    y_pred: Sequence[str],
) -> Dict[str, float]:
    if not y_true:
        return {"accuracy": 0.0, "macro_f1": 0.0}
    return {
        "accuracy": round(float(accuracy_score(y_true, y_pred)), 6),
        "macro_f1": round(float(f1_score(y_true, y_pred, average="macro", zero_division=0)), 6),
    }


# ---- Axis 2: Probabilistic Calibration ----

def _probs_matrix(
    prob_dicts: Sequence[Mapping[str, float]],
    classes: Sequence[str],
) -> np.ndarray:
    mat = np.zeros((len(prob_dicts), len(classes)), dtype=np.float64)
    for i, pd in enumerate(prob_dicts):
        for j, c in enumerate(classes):
            mat[i, j] = float(pd.get(c, 0.0))
        s = mat[i].sum()
        if s > 0:
            mat[i] /= s
        else:
            mat[i] = 1.0 / len(classes)
    return mat


def multiclass_brier_score(
    y_true: Sequence[str],
    prob_dicts: Sequence[Mapping[str, float]],
    classes: Sequence[str],
) -> float:
    """Multi-class Brier score: mean_i sum_c (p_{i,c} - y_{i,c})^2 (lower is better)."""
    if not y_true:
        return 0.0
    p = _probs_matrix(prob_dicts, classes)
    c_map = {c: j for j, c in enumerate(classes)}
    y_oh = np.zeros_like(p)
    for i, y in enumerate(y_true):
        if y in c_map:
            y_oh[i, c_map[y]] = 1.0
    return round(float(np.mean(np.sum((p - y_oh) ** 2, axis=1))), 6)


def negative_log_likelihood(
    y_true: Sequence[str],
    prob_dicts: Sequence[Mapping[str, float]],
    classes: Sequence[str],
    eps: float = 1e-12,
) -> float:
    """Mean Negative Log-Likelihood (lower is better)."""
    if not y_true:
        return 0.0
    p = _probs_matrix(prob_dicts, classes)
    c_map = {c: j for j, c in enumerate(classes)}
    losses = [
        -np.log(max(eps, float(p[i, c_map[y]]))) for i, y in enumerate(y_true) if y in c_map
    ]
    return round(float(np.mean(losses)), 6) if losses else 0.0


def expected_calibration_error(
    y_true: Sequence[str],
    prob_dicts: Sequence[Mapping[str, float]],
    classes: Sequence[str],
    n_bins: int = 10,
) -> float:
    """Top-label Expected Calibration Error (ECE) across n_bins equal-width bins."""
    if not y_true:
        return 0.0
    p = _probs_matrix(prob_dicts, classes)
    confidences = np.max(p, axis=1)
    pred_idx = np.argmax(p, axis=1)
    c_map = {c: j for j, c in enumerate(classes)}
    correct = np.array(
        [1.0 if (y in c_map and pred_idx[i] == c_map[y]) else 0.0 for i, y in enumerate(y_true)],
        dtype=np.float64,
    )

    bin_edges = np.linspace(0.0, 1.0, n_bins + 1)
    ece = 0.0
    n = len(y_true)
    for b in range(n_bins):
        lo, hi = bin_edges[b], bin_edges[b + 1]
        if b == n_bins - 1:
            mask = (confidences >= lo) & (confidences <= hi)
        else:
            mask = (confidences >= lo) & (confidences < hi)
        cnt = int(mask.sum())
        if cnt > 0:
            acc_b = float(correct[mask].mean())
            conf_b = float(confidences[mask].mean())
            ece += (cnt / n) * abs(acc_b - conf_b)
    return round(float(ece), 6)


# ---- Axis 3: Stability / Irrelevant Perturbation Test ----

def evaluate_stability(
    dbn: TwoSliceDBN,
    contexts: Sequence[StructuredContext],
    gamma_max: float = 0.85,
    kl_max: float = 1.5,
    top_k: int = 3,
) -> Dict[str, float]:
    """Perturb non-DBN metadata & unknown keys; check Mean Weight Delta ~= 0 and Jaccard@K ~= 1."""
    reasoner = ContextualGraphReasoner(dbn)
    deltas: List[float] = []
    jaccards: List[float] = []

    b_clean = None
    b_pert = None
    prev_clean = None
    prev_pert = None
    for idx, ctx in enumerate(contexts):
        perturbed = StructuredContext(
            entity_id=ctx.entity_id,
            t=ctx.t,
            observations={**ctx.observations, "unrelated_sensor_noise_xyz": "Jitter"},
            context_meta={**ctx.context_meta, "ui_format_style": f"variant_{idx}"},
            raw_features=dict(ctx.raw_features),
            irrelevant_metadata={"host_alias": f"node-{idx}", "free_text": "formatting change"},
        )
        s_clean = dbn.filter_step(b_clean, ctx, gamma_max=gamma_max, kl_max=kl_max, prev_context=prev_clean)
        s_pert = dbn.filter_step(b_pert, perturbed, gamma_max=gamma_max, kl_max=kl_max, prev_context=prev_pert)
        prev_clean, prev_pert = ctx, perturbed
        b_clean = s_clean.posterior_belief
        b_pert = s_pert.posterior_belief

        ew_clean = reasoner.build_edge_weights(s_clean, ctx)
        ew_pert = reasoner.build_edge_weights(s_pert, perturbed)
        step_deltas = [abs(a.posterior_weight - b.posterior_weight) for a, b in zip(ew_clean, ew_pert)]
        deltas.extend(step_deltas)

        p_clean = {tuple(p.nodes) for p in reasoner.extract_top_k_paths(b_clean, top_k=top_k)}
        p_pert = {tuple(p.nodes) for p in reasoner.extract_top_k_paths(b_pert, top_k=top_k)}
        union = p_clean | p_pert
        jaccards.append(len(p_clean & p_pert) / len(union) if union else 1.0)

    return {
        "mean_weight_delta": round(float(np.mean(deltas)) if deltas else 0.0, 8),
        "max_weight_delta": round(float(np.max(deltas)) if deltas else 0.0, 8),
        "topk_path_jaccard": round(float(np.mean(jaccards)) if jaccards else 1.0, 6),
    }


# ---- Axis 4: Counterfactual Responsiveness & Explaining Away ----

def evaluate_counterfactuals(
    dbn: TwoSliceDBN,
    cases: Sequence[CounterfactualCase],
    gamma_max: float = 0.85,
    kl_max: float = 1.5,
) -> Dict[str, float]:
    """Compute Directional Flip Rate and Explaining Away Accuracy on Counterfactual Test Suite."""
    if not cases:
        return {"directional_flip_rate": 0.0, "explaining_away_accuracy": 0.0}

    all_passed = 0
    ea_total = 0
    ea_passed = 0
    for c in cases:
        s_base = dbn.filter_step(None, c.base_context, gamma_max=gamma_max, kl_max=kl_max)
        s_mod = dbn.filter_step(None, c.modified_context, gamma_max=gamma_max, kl_max=kl_max)
        p_base = dbn.active_prob(s_base.posterior_belief, c.target_cause)
        p_mod = dbn.active_prob(s_mod.posterior_belief, c.target_cause)

        ok = (p_mod > p_base + 1e-4) if c.expected_direction == "increase" else (p_mod < p_base - 1e-4)
        if ok:
            all_passed += 1
        if c.is_explaining_away:
            ea_total += 1
            if ok:
                ea_passed += 1

    return {
        "directional_flip_rate": round(all_passed / len(cases), 6),
        "explaining_away_accuracy": round(ea_passed / ea_total, 6) if ea_total > 0 else 1.0,
    }


# ---- Axis 5: Evidence Grounding ----

def evidence_precision(
    retrieved_lists: Sequence[Sequence[EvidenceItem]],
    top_k_path_lists: Sequence[Sequence[ReasoningPath]],
) -> float:
    """Internal alignment: fraction of retrieved docs aligned with predicted Top-K paths."""
    hits = 0
    total = 0
    for docs, paths in zip(retrieved_lists, top_k_path_lists):
        if not docs:
            continue
        p_nodes = {n for p in paths for n in p.nodes}
        p_edges = {f"{u}->{v}" for p in paths for (u, v) in p.edges}
        for d in docs:
            total += 1
            if (set(d.matched_nodes) & p_nodes) or (set(d.matched_edges) & p_edges):
                hits += 1
    return round(hits / total, 6) if total > 0 else 0.0


def ground_truth_evidence_metrics(
    retrieved_lists: Sequence[Sequence[EvidenceItem]],
    ground_truth_paths: Sequence[Sequence[str]],
    doc_nodes_lookup: Mapping[str, Sequence[str]],
    all_root_nodes: Sequence[str],
) -> Dict[str, float]:
    """Decoupled Gold Evidence Retrieval vs. Verification-Aware Evidence metrics.

    To avoid circular evaluation, gold relevance is fixed strictly BEFORE model execution
    solely from the ground-truth root cause and static document-to-node links:
      - Gold-Ev@1 / Gold-Rec@K (verdict-independent): whether retrieved docs belong to the
        pre-fixed gold set G(r_t*) regardless of any model-predicted verdict.
      - Ver-Ev@1 / Ver-Rec@K (verification-aware): joint retrieval + non-self-contradiction
        (gold doc retrieved AND not erroneously tagged 'Contradict' by the verifier).
    """
    root_set = set(all_root_nodes)
    gold_p1: List[float] = []
    gold_pk: List[float] = []
    gold_rk: List[float] = []
    ver_p1: List[float] = []
    ver_rk: List[float] = []

    for docs, gt_path in zip(retrieved_lists, ground_truth_paths):
        if not docs:
            gold_p1.append(0.0)
            gold_pk.append(0.0)
            gold_rk.append(0.0)
            ver_p1.append(0.0)
            ver_rk.append(0.0)
            continue

        gt_root = gt_path[0] if gt_path else None

        def _is_gold_relevant(d: EvidenceItem) -> bool:
            d_nodes = set(doc_nodes_lookup.get(d.doc_id, d.matched_nodes))
            if gt_root is not None:
                return gt_root in d_nodes
            return len(d_nodes & root_set) == 0

        def _is_verified_relevant(d: EvidenceItem) -> bool:
            if not _is_gold_relevant(d):
                return False
            return (d.verdict != "Contradict") if gt_root is not None else True

        g_flags = [1.0 if _is_gold_relevant(d) else 0.0 for d in docs]
        v_flags = [1.0 if _is_verified_relevant(d) else 0.0 for d in docs]
        gold_p1.append(g_flags[0])
        gold_pk.append(float(np.mean(g_flags)))
        gold_rk.append(1.0 if any(f > 0.5 for f in g_flags) else 0.0)
        ver_p1.append(v_flags[0])
        ver_rk.append(1.0 if any(f > 0.5 for f in v_flags) else 0.0)

    if not gold_p1:
        return {
            "gt_ev_prec_at_1": 0.0,
            "gt_ev_prec_at_k": 0.0,
            "gt_ev_recall_at_k": 0.0,
            "gold_ev_prec_at_1": 0.0,
            "gold_ev_recall_at_k": 0.0,
            "ver_ev_prec_at_1": 0.0,
            "ver_ev_recall_at_k": 0.0,
        }
    g1 = round(float(np.mean(gold_p1)), 6)
    gk = round(float(np.mean(gold_pk)), 6)
    gr = round(float(np.mean(gold_rk)), 6)
    v1 = round(float(np.mean(ver_p1)), 6)
    vr = round(float(np.mean(ver_rk)), 6)
    return {
        "gt_ev_prec_at_1": g1,
        "gt_ev_prec_at_k": gk,
        "gt_ev_recall_at_k": gr,
        "gold_ev_prec_at_1": g1,
        "gold_ev_recall_at_k": gr,
        "ver_ev_prec_at_1": v1,
        "ver_ev_recall_at_k": vr,
    }
