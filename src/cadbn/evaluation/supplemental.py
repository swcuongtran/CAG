"""Supplemental experimental analyses for paper completeness:
1. KL-Bounded Tempered Filtering Ablation + Val-2024 grid search + Transient Noise-Spike Robustness
2. Continuous Sensor/Lab Gaussian Perturbation Stability (Axis 3b: +/- 5% sigma_train)
3. Step 7 Disagreement Check Audit + External Tabular ML Baseline (HistGradientBoostingClassifier)
4. Per-Class F1 Breakdown, Entity-Bootstrap 95% CIs, and Wall-Clock Latency (ms/step)
5. Reliability Diagram calibration curve bins & Longitudinal Patient Trajectory extraction
6. Baseline B6: ToG-style LLM-on-Graph Agent on Live Ollama (Llama-3.1-8B, N=60 stratified cases)
"""

from __future__ import annotations

import copy
import json
import time
from typing import Dict, List, Mapping, Optional, Sequence, Tuple

import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.metrics import accuracy_score, f1_score

from cadbn.baselines.runners import BaselineSuiteRunner
from cadbn.config import CADBNConfig
from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.disagreement import check_disagreement
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import NodeRole, ReasoningPath, StructuredContext
from cadbn.domains.base import DomainPlugin
from cadbn.evaluation.llm_eval import (
    _parse_llm_json_prediction,
    audit_explanation_faithfulness,
    sample_stratified_cases,
)
from cadbn.evaluation.metrics import (
    classification_metrics,
    expected_calibration_error,
    ground_truth_evidence_metrics,
    multiclass_brier_score,
    negative_log_likelihood,
    path_metrics,
)
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import PathGuidedRetriever


# ============================================================================
# 1. KL-Bounded Tempered Filtering Ablation & Transient Spike Robustness
# ============================================================================

def _eval_dbn_variant_on_sequences(
    dbn: TwoSliceDBN,
    sequences: Dict[str, Dict],
    target_node: str,
    target_classes: Sequence[str],
    gamma_max: float,
    kl_max: float,
    static_mode: bool = False,
    ece_bins: int = 10,
    top_k: int = 3,
) -> Dict[str, float]:
    reasoner = ContextualGraphReasoner(dbn)
    y_true_all: List[str] = []
    y_pred_all: List[str] = []
    probs_all: List[Dict[str, float]] = []
    paths_all: List[List[ReasoningPath]] = []
    gt_paths_all: List[List[str]] = []
    kls: List[float] = []

    for eid in sorted(sequences.keys()):
        seq = sequences[eid]
        belief: Optional[np.ndarray] = None
        for ctx, y_true, gt_p in zip(seq["contexts"], seq["targets"], seq["gt_paths"]):
            if static_mode:
                step = dbn.static_step(ctx, gamma=gamma_max)
            else:
                step = dbn.filter_step(belief, ctx, gamma_max=gamma_max, kl_max=kl_max)
            belief = step.posterior_belief
            kls.append(step.kl_divergence)
            t_probs = dbn.marginal_probs(belief, target_node)
            t_pred = max(t_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
            paths = reasoner.extract_top_k_paths(belief, top_k=top_k)

            y_true_all.append(y_true)
            y_pred_all.append(t_pred)
            probs_all.append(t_probs)
            paths_all.append(paths)
            gt_paths_all.append(gt_p)

    cls_m = classification_metrics(y_true_all, y_pred_all)
    pm = path_metrics(paths_all, gt_paths_all)
    return {
        **cls_m,
        **pm,
        "brier_score": multiclass_brier_score(y_true_all, probs_all, target_classes),
        "ece": expected_calibration_error(y_true_all, probs_all, target_classes, n_bins=ece_bins),
        "nll": negative_log_likelihood(y_true_all, probs_all, target_classes),
        "mean_step_kl": round(float(np.mean(kls)) if kls else 0.0, 6),
        "max_step_kl": round(float(np.max(kls)) if kls else 0.0, 6),
    }


def evaluate_kl_ablation_and_spike_noise(
    dbn: TwoSliceDBN,
    val_sequences: Dict[str, Dict],
    test_sequences: Dict[str, Dict],
    target_node: str,
    target_classes: Sequence[str],
    ece_bins: int = 10,
    seed: int = 42,
) -> Dict:
    """Tune (gamma_max, kl_max) on Val 2024 and evaluate clean + transient noise-spike ablations."""
    # Grid search on Validation 2024
    val_grid: List[Dict] = []
    best_val_obj = float("inf")
    best_pair = (0.85, 0.50)
    for g in (0.65, 0.75, 0.85, 0.95, 1.00):
        for kl_c in (0.35, 0.50, 0.80, 1.50, 1e9):
            m = _eval_dbn_variant_on_sequences(
                dbn, val_sequences, target_node, target_classes, gamma_max=g, kl_max=kl_c, ece_bins=ece_bins
            )
            # Joint calibration objective on Val: Brier + 0.5 * ECE
            obj = m["brier_score"] + 0.5 * m["ece"]
            val_grid.append({"gamma_max": g, "kl_max": (None if kl_c > 1e6 else kl_c), **m})
            if obj < best_val_obj:
                best_val_obj = obj
                best_pair = (g, kl_c)

    variants = {
        "Static_BN_NoMarkov": (1.0, 1e9, True),
        "Unbounded_2T_DBN (gamma=1, KL=inf)": (1.0, 1e9, False),
        "KL_TrustRegion_Only (gamma=1, KL=0.50)": (1.0, 0.50, False),
        "Tempering_Only (gamma=0.85, KL=inf)": (0.85, 1e9, False),
        "CAG_DBN_TightKL (gamma=0.85, KL=0.50)": (0.85, 0.50, False),
        "CAG_DBN_Default (gamma=0.85, KL=1.50)": (0.85, 1.50, False),
        f"CAG_DBN_ValOptimal (gamma={best_pair[0]}, KL={'inf' if best_pair[1]>1e6 else best_pair[1]})": (
            best_pair[0],
            best_pair[1],
            False,
        ),
    }

    clean_results: Dict[str, Dict] = {}
    for vname, (g, kl_c, is_static) in variants.items():
        clean_results[vname] = _eval_dbn_variant_on_sequences(
            dbn,
            test_sequences,
            target_node,
            target_classes,
            gamma_max=g,
            kl_max=kl_c,
            static_mode=is_static,
            ece_bins=ece_bins,
        )

    # Transient Single-Step Clinical Artifact / Spike Noise Test on Test 2025:
    # For each patient with >= 3 days, inject a contradictory transient 1-day artifact on middle day t_mid
    # (simulating an isolated erroneous lab/vital entry) while true clinical state does not flip.
    rng = np.random.default_rng(seed)
    obs_extreme_map = {
        oname: dbn.nodes[oname].states[-1] for oname in dbn.observed_nodes
    }
    obs_normal_map = {
        oname: dbn.nodes[oname].states[0] for oname in dbn.observed_nodes
    }

    spike_results: Dict[str, Dict[str, float]] = {}
    for vname, (g, kl_c, is_static) in variants.items():
        spike_briers: List[float] = []
        spurious_flips: List[float] = []
        spike_kls: List[float] = []
        spike_probs_list: List[Dict[str, float]] = []
        spike_y_true: List[str] = []

        for eid in sorted(test_sequences.keys()):
            seq = test_sequences[eid]
            n_steps = len(seq["contexts"])
            if n_steps < 3:
                continue
            mid = n_steps // 2
            y_mid = seq["targets"][mid]

            # Run clean up to mid to know clean prediction, and run corrupted at mid
            b_clean: Optional[np.ndarray] = None
            b_corr: Optional[np.ndarray] = None
            for idx, ctx in enumerate(seq["contexts"]):
                if idx == mid:
                    # Flip 3 observed channels to opposite extreme (transient measurement glitch)
                    corr_obs = dict(ctx.observations)
                    if y_mid == target_classes[0]:
                        # Stable patient gets spurious extreme alarms on 3 channels
                        for k in list(obs_extreme_map.keys())[:3]:
                            corr_obs[k] = obs_extreme_map[k]
                    else:
                        # Sick patient gets spurious normal readings on 3 channels
                        for k in list(obs_normal_map.keys())[:3]:
                            corr_obs[k] = obs_normal_map[k]
                    corr_ctx = StructuredContext(
                        entity_id=ctx.entity_id,
                        t=ctx.t,
                        observations=corr_obs,
                        context_meta=dict(ctx.context_meta),
                    )
                else:
                    corr_ctx = ctx

                sc = dbn.static_step(ctx, gamma=g) if is_static else dbn.filter_step(b_clean, ctx, gamma_max=g, kl_max=kl_c)
                sr = dbn.static_step(corr_ctx, gamma=g) if is_static else dbn.filter_step(b_corr, corr_ctx, gamma_max=g, kl_max=kl_c)
                b_clean = sc.posterior_belief
                b_corr = sr.posterior_belief

                if idx == mid:
                    p_clean = dbn.marginal_probs(b_clean, target_node)
                    p_corr = dbn.marginal_probs(b_corr, target_node)
                    pred_clean = max(p_clean.items(), key=lambda kv: (kv[1], kv[0]))[0]
                    pred_corr = max(p_corr.items(), key=lambda kv: (kv[1], kv[0]))[0]
                    spurious_flips.append(1.0 if pred_corr != pred_clean else 0.0)
                    spike_kls.append(sr.kl_divergence)
                    spike_probs_list.append(p_corr)
                    spike_y_true.append(y_mid)

        spike_results[vname] = {
            "spike_day_brier": multiclass_brier_score(spike_y_true, spike_probs_list, target_classes),
            "spike_day_nll": negative_log_likelihood(spike_y_true, spike_probs_list, target_classes),
            "spurious_flip_rate": round(float(np.mean(spurious_flips)), 6),
            "mean_spike_kl": round(float(np.mean(spike_kls)), 6),
        }

    return {
        "val_best_pair": {"gamma_max": best_pair[0], "kl_max": (None if best_pair[1] > 1e6 else best_pair[1])},
        "clean_test_ablation": clean_results,
        "transient_spike_robustness": spike_results,
    }


# ============================================================================
# 2. Continuous Lab/Vital Gaussian Perturbation Stability (Axis 3b)
# ============================================================================

def _reclassify_perturbed_dengue_df(
    df: pd.DataFrame,
    train_stds: Mapping[str, float],
    noise_scale: float,
    rng: np.random.Generator,
) -> pd.DataFrame:
    """Perturb raw continuous clinical variables by N(0, (noise_scale * sigma_train)^2) and re-discretize."""
    p = df.copy()
    n = len(p)

    hct = p["HCT_raw"].to_numpy(dtype=float) + rng.normal(0.0, noise_scale * train_stds["HCT_raw"], size=n)
    dhct = p["HCT_delta_raw"].to_numpy(dtype=float) + rng.normal(0.0, noise_scale * train_stds["HCT_delta_raw"], size=n)
    plt_v = p["PLT_raw"].to_numpy(dtype=float) + rng.normal(0.0, noise_scale * train_stds["PLT_raw"], size=n)
    pp = p["PP_raw"].to_numpy(dtype=float) + rng.normal(0.0, noise_scale * train_stds["PP_raw"], size=n)
    hr = p["PULSE_raw"].to_numpy(dtype=float) + rng.normal(0.0, noise_scale * train_stds["PULSE_raw"], size=n)
    ast_alt = p["AST_ALT_max_raw"].to_numpy(dtype=float) + rng.normal(0.0, noise_scale * train_stds["AST_ALT_max_raw"], size=n)

    p["Hemoconcentration_HCT"] = np.where(
        np.isnan(p["HCT_raw"].to_numpy(dtype=float)),
        "__MISSING__",
        np.where(
            (hct >= 48.0) | ((hct >= 45.0) & (dhct >= 2.0)),
            "High_Rising",
            np.where((hct >= 43.0) | (dhct >= 3.0), "Elevated", "Normal_Or_Drop"),
        ),
    )
    p["Thrombocytopenia_PLT"] = np.where(
        np.isnan(p["PLT_raw"].to_numpy(dtype=float)),
        "__MISSING__",
        np.where(plt_v < 20.0, "Severe", np.where(plt_v <= 50.0, "Moderate", "Mild_Normal")),
    )
    p["Hemodynamic_Instability"] = np.where(
        (pp <= 25.0) | (hr >= 115.0),
        "Shock_Signs",
        np.where((pp <= 30.0) | (hr >= 100.0), "Borderline", "Stable"),
    )
    p["AST_ALT_Spike"] = np.where(
        np.isnan(p["AST_ALT_max_raw"].to_numpy(dtype=float)),
        "__MISSING__",
        np.where(ast_alt >= 400.0, "Severe_Hepatitis", np.where(ast_alt >= 120.0, "Elevated", "Normal")),
    )
    return p


def evaluate_continuous_sensor_noise_stability(
    plugin: DomainPlugin,
    dbn: TwoSliceDBN,
    runner: BaselineSuiteRunner,
    discretizer: LeakageFreeDiscretizer,
    train_df: pd.DataFrame,
    test_df: pd.DataFrame,
    noise_scales: Sequence[float] = (0.03, 0.05),
    n_trials: int = 5,
    seed: int = 42,
) -> Dict[str, Dict]:
    """Measure Mean Edge Weight Delta, Top-K Path Jaccard, and Label Consistency under raw lab/vital Gaussian noise."""
    raw_cols = ["HCT_raw", "HCT_delta_raw", "PLT_raw", "PP_raw", "PULSE_raw", "AST_ALT_max_raw"]
    train_stds = {
        c: float(np.nanstd(train_df[c].to_numpy(dtype=float))) for c in raw_cols
    }
    clean_seqs = plugin.df_to_sequences(test_df, discretizer)
    rng = np.random.default_rng(seed)

    out: Dict[str, Dict] = {}
    methods_to_check = ["Proposed_CAGDBN", "B4_StaticBayesianGraphRAG", "B5_CAGFuzzy"]

    # Pre-run clean trajectories
    clean_runs: Dict[str, Dict[str, List]] = {m: {} for m in methods_to_check}
    for m in methods_to_check:
        for eid, seq in clean_seqs.items():
            clean_runs[m][eid] = runner.run_sequence(m, seq["contexts"], verbalize=False)

    for scale in noise_scales:
        scale_key = f"sigma_{int(round(scale * 100))}pct"
        out[scale_key] = {}
        accum = {m: {"weight_deltas": [], "jaccards": [], "pred_consistency": []} for m in methods_to_check}

        for _ in range(n_trials):
            pert_df = _reclassify_perturbed_dengue_df(test_df, train_stds, scale, rng)
            pert_seqs = plugin.df_to_sequences(pert_df, discretizer)

            for m in methods_to_check:
                for eid in sorted(clean_seqs.keys()):
                    c_res = clean_runs[m][eid]
                    p_res = runner.run_sequence(m, pert_seqs[eid]["contexts"], verbalize=False)
                    for cr, pr in zip(c_res, p_res):
                        accum[m]["pred_consistency"].append(1.0 if cr.target_pred == pr.target_pred else 0.0)
                        c_paths = {tuple(p.nodes) for p in cr.top_k_paths}
                        p_paths = {tuple(p.nodes) for p in pr.top_k_paths}
                        u = c_paths | p_paths
                        accum[m]["jaccards"].append(len(c_paths & p_paths) / len(u) if u else 1.0)
                        if cr.edge_weights and pr.edge_weights:
                            accum[m]["weight_deltas"].extend(
                                abs(a.posterior_weight - b.posterior_weight)
                                for a, b in zip(cr.edge_weights, pr.edge_weights)
                            )

        for m in methods_to_check:
            wds = accum[m]["weight_deltas"]
            out[scale_key][m] = {
                "mean_weight_delta": round(float(np.mean(wds)), 6) if wds else None,
                "topk_path_jaccard": round(float(np.mean(accum[m]["jaccards"])), 6),
                "prediction_consistency": round(float(np.mean(accum[m]["pred_consistency"])), 6),
            }

    return out


# ============================================================================
# 3. External Tabular ML Baseline (B7: HistGradientBoosting) & Step 7 Disagreement Audit
# ============================================================================

def _encode_tabular_features(df: pd.DataFrame) -> pd.DataFrame:
    """Encode strictly causal day-t clinical features (preserving NaNs for MNAR native handling)."""
    x = pd.DataFrame(index=df.index)
    x["t"] = df["t"].astype(float)
    for raw_c in ["HCT_raw", "HCT_delta_raw", "PLT_raw", "PP_raw", "PULSE_raw", "AST_ALT_max_raw"]:
        x[raw_c] = df[raw_c].astype(float)

    x["is_resorption"] = (df["Illness_Phase"] == "Resorption_D7plus").astype(float)
    x["prior_shock"] = (df["Prior_Shock_Resuscitation"] == "True").astype(float)
    x["liver_comorbid"] = (df["Baseline_Liver_Comorbidity"] == "True").astype(float)

    eff_map = {"None": 0.0, "Effusion_Only": 1.0, "Resp_Distress": 2.0}
    hep_map = {"None": 0.0, "Single_Sign": 1.0, "Severe_Both": 2.0}
    bld_map = {"None": 0.0, "Mucosal_Mild": 1.0, "Severe_Bleeding": 2.0}
    x["effusion_resp"] = df["Effusion_Resp_Distress"].map(eff_map).fillna(0.0)
    x["hep_pain"] = df["Hepatomegaly_AbdomPain"].map(hep_map).fillna(0.0)
    x["bleeding"] = df["Bleeding_Manifestation"].map(bld_map).fillna(0.0)
    return x


def evaluate_external_ml_and_disagreement(
    dbn: TwoSliceDBN,
    train_df: pd.DataFrame,
    val_df: pd.DataFrame,
    test_df: pd.DataFrame,
    test_sequences: Dict[str, Dict],
    target_node: str,
    target_classes: Sequence[str],
    gamma_max: float = 0.85,
    kl_max: float = 1.5,
    js_threshold: float = 0.15,
    ece_bins: int = 10,
    seed: int = 42,
) -> Tuple[Dict, Dict, List[Dict[str, float]], List[str]]:
    """Train B7 HistGradientBoosting on Train 2022-23 and audit Step 7 Disagreement Check on Test 2025."""
    X_train = _encode_tabular_features(train_df)
    y_train = train_df[target_node].astype(str)

    clf = HistGradientBoostingClassifier(
        max_iter=150,
        max_depth=5,
        learning_rate=0.06,
        min_samples_leaf=20,
        random_state=seed,
    )
    clf.fit(X_train, y_train)
    clf_classes = list(clf.classes_)

    # Evaluate aligned per-(entity_id, t) with DBN sequential trajectory
    test_sorted = test_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    X_test = _encode_tabular_features(test_sorted)
    t0 = time.perf_counter()
    ml_proba_mat = clf.predict_proba(X_test)
    ml_elapsed_ms = (time.perf_counter() - t0) * 1000.0 / max(1, len(X_test))

    ml_lookup: Dict[Tuple[str, int], Dict[str, float]] = {}
    for idx, row in enumerate(test_sorted.itertuples(index=False)):
        p_dict = {c: float(ml_proba_mat[idx, j]) for j, c in enumerate(clf_classes)}
        for tc in target_classes:
            p_dict.setdefault(tc, 0.0)
        ml_lookup[(str(row.entity_id), int(row.t))] = p_dict

    y_true_all: List[str] = []
    ml_preds: List[str] = []
    ml_probs_list: List[Dict[str, float]] = []

    flagged_flags: List[bool] = []
    ml_err_flags: List[bool] = []
    dbn_err_flags: List[bool] = []
    is_transition_day: List[bool] = []
    js_divs: List[float] = []
    dbn_wins_on_class_mismatch = 0
    ml_wins_on_class_mismatch = 0
    total_class_mismatch = 0

    for eid in sorted(test_sequences.keys()):
        seq = test_sequences[eid]
        belief: Optional[np.ndarray] = None
        prev_gt: Optional[str] = None
        for ctx, y_true in zip(seq["contexts"], seq["targets"]):
            step = dbn.filter_step(belief, ctx, gamma_max=gamma_max, kl_max=kl_max)
            belief = step.posterior_belief
            dbn_p = dbn.marginal_probs(belief, target_node)
            ml_p = ml_lookup[(eid, ctx.t)]

            dis = check_disagreement(target_node, dbn_p, ml_p, js_threshold=js_threshold)

            y_true_all.append(y_true)
            ml_preds.append(dis.ml_pred)
            ml_probs_list.append(ml_p)

            flagged_flags.append(dis.disagreement_flag)
            ml_err_flags.append(dis.ml_pred != y_true)
            dbn_err_flags.append(dis.dbn_pred != y_true)
            is_transition_day.append(prev_gt is not None and y_true != prev_gt)
            js_divs.append(dis.js_divergence)
            prev_gt = y_true

            if dis.class_mismatch:
                total_class_mismatch += 1
                if dis.dbn_pred == y_true and dis.ml_pred != y_true:
                    dbn_wins_on_class_mismatch += 1
                elif dis.ml_pred == y_true and dis.dbn_pred != y_true:
                    ml_wins_on_class_mismatch += 1

    per_cls_f1 = f1_score(y_true_all, ml_preds, labels=list(target_classes), average=None, zero_division=0)
    b7_metrics = {
        **classification_metrics(y_true_all, ml_preds),
        "per_class_f1": {c: round(float(v), 6) for c, v in zip(target_classes, per_cls_f1)},
        "brier_score": multiclass_brier_score(y_true_all, ml_probs_list, target_classes),
        "ece": expected_calibration_error(y_true_all, ml_probs_list, target_classes, n_bins=ece_bins),
        "nll": negative_log_likelihood(y_true_all, ml_probs_list, target_classes),
        "latency_ms_per_step": round(float(ml_elapsed_ms), 4),
    }

    f_arr = np.asarray(flagged_flags, dtype=bool)
    ml_err = np.asarray(ml_err_flags, dtype=float)
    dbn_err = np.asarray(dbn_err_flags, dtype=float)
    trans_arr = np.asarray(is_transition_day, dtype=bool)
    js_arr = np.asarray(js_divs, dtype=float)

    err_flagged = float(ml_err[f_arr].mean()) if f_arr.any() else 0.0
    err_aligned = float(ml_err[~f_arr].mean()) if (~f_arr).any() else 0.0
    consensus_acc = float(1.0 - dbn_err[~f_arr].mean()) if (~f_arr).any() else 0.0

    disagreement_audit = {
        "n_total_steps": len(y_true_all),
        "n_flagged": int(f_arr.sum()),
        "flag_rate": round(float(f_arr.mean()), 6),
        "n_class_mismatch": total_class_mismatch,
        "ml_error_rate_when_aligned": round(err_aligned, 6),
        "ml_error_rate_when_flagged": round(err_flagged, 6),
        "ml_error_risk_ratio": round(err_flagged / max(1e-6, err_aligned), 4),
        "consensus_accuracy_when_aligned": round(consensus_acc, 6),
        "flag_rate_on_transition_days": round(float(f_arr[trans_arr].mean()) if trans_arr.any() else 0.0, 6),
        "flag_rate_on_steady_days": round(float(f_arr[~trans_arr].mean()) if (~trans_arr).any() else 0.0, 6),
        "mean_js_aligned": round(float(js_arr[~f_arr].mean()) if (~f_arr).any() else 0.0, 6),
        "mean_js_flagged": round(float(js_arr[f_arr].mean()) if f_arr.any() else 0.0, 6),
        "dbn_correct_on_mismatch": dbn_wins_on_class_mismatch,
        "ml_correct_on_mismatch": ml_wins_on_class_mismatch,
    }
    return b7_metrics, disagreement_audit, ml_probs_list, y_true_all


# ============================================================================
# 4. Per-Class F1, Bootstrap 95% CIs, Latency, and Calibration Curve Bins
# ============================================================================

def compute_detailed_method_breakdown_and_bins(
    runner: BaselineSuiteRunner,
    test_sequences: Dict[str, Dict],
    target_classes: Sequence[str],
    n_bootstrap: int = 1000,
    n_bins: int = 10,
    seed: int = 42,
) -> Dict:
    """Compute per-class F1, 95% entity-bootstrap CIs, latency (ms/step), and reliability diagram bins."""
    methods = ["B3_StaticGraphRAG", "B5_CAGFuzzy", "B4_StaticBayesianGraphRAG", "Proposed_CAGDBN"]
    eids = sorted(test_sequences.keys())
    rng = np.random.default_rng(seed)

    results: Dict[str, Dict] = {}
    reliability_bins: Dict[str, List[Dict]] = {}

    for m in methods:
        per_ent_y_true: List[List[str]] = []
        per_ent_y_pred: List[List[str]] = []
        per_ent_probs: List[List[Dict[str, float]]] = []

        t0 = time.perf_counter()
        for eid in eids:
            seq = test_sequences[eid]
            res = runner.run_sequence(m, seq["contexts"], verbalize=False)
            per_ent_y_true.append(list(seq["targets"]))
            per_ent_y_pred.append([r.target_pred for r in res])
            per_ent_probs.append([r.target_probs for r in res])
        total_steps = sum(len(x) for x in per_ent_y_true)
        latency_ms = (time.perf_counter() - t0) * 1000.0 / max(1, total_steps)

        flat_true = [y for sub in per_ent_y_true for y in sub]
        flat_pred = [y for sub in per_ent_y_pred for y in sub]
        flat_probs = [p for sub in per_ent_probs for p in sub]

        per_cls = f1_score(flat_true, flat_pred, labels=list(target_classes), average=None, zero_division=0)

        # Entity-level cluster bootstrap for 95% CIs
        n_ent = len(eids)
        b_accs, b_f1s, b_briers = [], [], []
        for _ in range(n_bootstrap):
            idxs = rng.integers(0, n_ent, size=n_ent)
            bt = [y for i in idxs for y in per_ent_y_true[i]]
            bp = [y for i in idxs for y in per_ent_y_pred[i]]
            bpr = [p for i in idxs for p in per_ent_probs[i]]
            b_accs.append(float(accuracy_score(bt, bp)))
            b_f1s.append(float(f1_score(bt, bp, average="macro", zero_division=0)))
            b_briers.append(multiclass_brier_score(bt, bpr, target_classes))

        results[m] = {
            "per_class_f1": {c: round(float(v), 6) for c, v in zip(target_classes, per_cls)},
            "acc_ci95": [round(float(x), 4) for x in np.quantile(b_accs, [0.025, 0.975])],
            "macro_f1_ci95": [round(float(x), 4) for x in np.quantile(b_f1s, [0.025, 0.975])],
            "brier_ci95": [round(float(x), 4) for x in np.quantile(b_briers, [0.025, 0.975])],
            "latency_ms_per_step": round(float(latency_ms), 4),
        }
        reliability_bins[m] = compute_reliability_bins(flat_true, flat_probs, target_classes, n_bins=n_bins)

    return {"detailed_metrics": results, "reliability_bins": reliability_bins}


def compute_reliability_bins(
    y_true: Sequence[str],
    prob_dicts: Sequence[Mapping[str, float]],
    classes: Sequence[str],
    n_bins: int = 10,
) -> List[Dict[str, float | int]]:
    """Return non-empty calibration bins (bin_center, mean_conf, emp_acc, count) for Reliability Diagram."""
    c_map = {c: j for j, c in enumerate(classes)}
    mat = np.zeros((len(prob_dicts), len(classes)), dtype=np.float64)
    for i, pd_i in enumerate(prob_dicts):
        for j, c in enumerate(classes):
            mat[i, j] = float(pd_i.get(c, 0.0))
        s = mat[i].sum()
        mat[i] = mat[i] / s if s > 0 else (1.0 / len(classes))

    confs = np.max(mat, axis=1)
    preds = np.argmax(mat, axis=1)
    corr = np.array([1.0 if (y in c_map and preds[i] == c_map[y]) else 0.0 for i, y in enumerate(y_true)])

    edges = np.linspace(0.0, 1.0, n_bins + 1)
    bins_out: List[Dict[str, float | int]] = []
    for b in range(n_bins):
        lo, hi = edges[b], edges[b + 1]
        mask = (confs >= lo) & (confs <= hi if b == n_bins - 1 else confs < hi)
        cnt = int(mask.sum())
        if cnt > 0:
            bins_out.append(
                {
                    "bin_low": round(float(lo), 2),
                    "bin_high": round(float(hi), 2),
                    "mean_conf": round(float(confs[mask].mean()), 4),
                    "emp_acc": round(float(corr[mask].mean()), 4),
                    "count": cnt,
                }
            )
    return bins_out


# ============================================================================
# 5. Baseline B6: ToG-Style LLM-on-Graph Agent (Live Ollama Llama-3.1-8B, N=60)
# ============================================================================

def run_b6_tog_llm_graph_agent(
    domain_name: str,
    dbn: TwoSliceDBN,
    retriever: PathGuidedRetriever,
    ollama: OllamaClient,
    config: CADBNConfig,
    test_sequences: Dict[str, Dict],
    n_per_class: int = 15,
    seed: int = 42,
    verbose: bool = True,
) -> Dict:
    """Evaluate B6: ToG-style LLM-on-Graph Agent on the exact same N=60 stratified 2025 sample.

    Gives Llama-3.1-8B explicit access to the causal DAG G_0 (all candidate root->target paths,
    symptom links, and collider relationships) so the LLM itself acts as the graph path reasoner,
    followed by Path-Guided RAG on the LLM's selected paths.
    """
    target_node = next(n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_TARGET)
    target_states = list(dbn.nodes[target_node].states)
    all_root_nodes = [n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT]
    doc_nodes_lookup = {d.doc_id: list(d.nodes) for d in retriever.corpus.documents}
    reasoner = ContextualGraphReasoner(dbn)
    candidate_paths = [" -> ".join(p) for p in reasoner._candidate_paths]
    dag_edges_str = ", ".join(f"{u}->{v}" for u, v in dbn.intra_edges)

    sampled = sample_stratified_cases(test_sequences, target_states, n_per_class=n_per_class, seed=seed)

    tog_plan_sys = (
        "You are a Think-on-Graph (ToG) causal graph reasoning agent. You are given the exact causal DAG G_0 "
        f"(edges: {dag_edges_str}) and candidate causal pathways: {candidate_paths}. "
        "Given the patient's longitudinal history summary and current day structured context, traverse/rank the "
        f"top-2 most plausible causal roots from {all_root_nodes} (or empty list if Stable_Recovery) and predict "
        f"probabilities over {target_states}. Respond strictly in valid JSON with keys: "
        "ranked_roots (list of root node names), predicted_state, probabilities (dict summing to 1.0)."
    )
    tog_gen_sys = (
        "You are a ToG graph-grounded clinical assistant. Given the context, your selected causal graph path, "
        "and the path-retrieved guidelines, write a concise 2-sentence diagnostic explanation citing the exact "
        "reference_id from the retrieved documents. Respond strictly in JSON with keys: cited_references (list), explanation (string)."
    )

    y_true_list: List[str] = []
    y_pred_list: List[str] = []
    probs_list: List[Dict[str, float]] = []
    paths_list: List[List[ReasoningPath]] = []
    gt_paths_list: List[List[str]] = []
    evs_list: List[List] = []
    audits_list: List[Dict] = []
    latencies_s: List[float] = []

    for i, (eid, step_idx) in enumerate(sampled, start=1):
        seq = test_sequences[eid]
        ctx = seq["contexts"][step_idx]
        y_true = seq["targets"][step_idx]
        gt_path = seq["gt_paths"][step_idx]
        prev_ctx = seq["contexts"][step_idx - 1] if step_idx > 0 else None

        if verbose and (i == 1 or i % 5 == 0 or i == len(sampled)):
            print(f"  [B6 ToG-GraphAgent {i}/{len(sampled)}] entity={eid}, t={ctx.t}, gt={y_true}", flush=True)

        hist_summary = (
            {"prev_day_t": prev_ctx.t, "prev_observations": prev_ctx.observations, "prev_context": prev_ctx.context_meta}
            if prev_ctx is not None
            else "first_observed_day"
        )
        prompt_plan = json.dumps(
            {
                "entity_id": ctx.entity_id,
                "day_t": ctx.t,
                "previous_step": hist_summary,
                "current_observations": ctx.observations,
                "current_context_meta": ctx.context_meta,
            },
            indent=2,
        )

        t0 = time.perf_counter()
        raw_plan = ollama.generate(
            prompt=f"Traverse causal DAG G_0 for:\n{prompt_plan}\nReturn JSON.",
            system_prompt=tog_plan_sys,
            json_mode=True,
            num_predict=180,
        )
        pred, probs, _, _ = _parse_llm_json_prediction(raw_plan, target_states)
        try:
            plan_obj = json.loads(raw_plan)
            ranked_roots = [r for r in plan_obj.get("ranked_roots", []) if r in all_root_nodes]
        except Exception:
            ranked_roots = []
        if not ranked_roots:
            ranked_roots = list(all_root_nodes[:2])

        # Build ReasoningPath objects from LLM's selected roots
        llm_paths: List[ReasoningPath] = []
        for r_idx, r_name in enumerate(ranked_roots[: config.dbn.top_k], start=1):
            sc = max(0.05, 0.80 / r_idx)
            llm_paths.append(
                ReasoningPath(
                    rank=r_idx,
                    nodes=[r_name, target_node],
                    edges=[(r_name, target_node)],
                    active_states={r_name: ["True"], target_node: list(dbn.nodes[target_node].active_states)},
                    joint_posterior_prob=round(sc, 4),
                    length_normalized_log_score=round(float(np.log(sc) / 2.0), 4),
                )
            )

        # Path-Guided RAG using LLM-chosen paths
        docs = retriever.retrieve_for_paths(llm_paths, ctx, top_k_docs=config.rag.top_k_docs)
        doc_block = "\n".join(f"- [{d.reference_id or d.doc_id}] {d.title}: {d.snippet}" for d in docs)

        raw_gen = ollama.generate(
            prompt=(
                f"Context: {json.dumps({'day_t': ctx.t, 'observations': ctx.observations, 'context_meta': ctx.context_meta})}\n"
                f"Selected Path: {ranked_roots[0]} -> {target_node} (Predicted: {pred})\n"
                f"Retrieved Guidelines:\n{doc_block}\nReturn JSON."
            ),
            system_prompt=tog_gen_sys,
            json_mode=True,
            num_predict=180,
        )
        latencies_s.append(time.perf_counter() - t0)
        _, _, expl, cited_refs = _parse_llm_json_prediction(raw_gen, target_states)
        allowed_refs = [d.reference_id or d.doc_id for d in docs]
        audit = audit_explanation_faithfulness(
            expl, ctx, allowed_refs=allowed_refs, trace=None, cited_refs_explicit=cited_refs
        )

        y_true_list.append(y_true)
        y_pred_list.append(pred)
        probs_list.append(probs)
        paths_list.append(llm_paths)
        gt_paths_list.append(gt_path)
        evs_list.append(docs)
        audits_list.append(audit)

    cls_m = classification_metrics(y_true_list, y_pred_list)
    pm = path_metrics(paths_list, gt_paths_list)
    gt_ev = ground_truth_evidence_metrics(
        evs_list, gt_paths_list, doc_nodes_lookup=doc_nodes_lookup, all_root_nodes=all_root_nodes
    )
    return {
        **cls_m,
        **pm,
        "brier_score": multiclass_brier_score(y_true_list, probs_list, target_states),
        "ece": expected_calibration_error(
            y_true_list, probs_list, target_states, n_bins=config.evaluation.ece_bins
        ),
        "nll": negative_log_likelihood(y_true_list, probs_list, target_states),
        **gt_ev,
        "trace_to_text_fidelity": round(float(np.mean([a["trace_to_text_fidelity"] for a in audits_list])), 6),
        "hallucination_rate": round(float(np.mean([a["has_hallucination"] for a in audits_list])), 6),
        "mean_latency_s_per_case": round(float(np.mean(latencies_s)), 3),
    }
