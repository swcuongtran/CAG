"""Execute all supplemental experiments for the CAG-DBN paper on real MEDdataset:
- KL-Bounded vs Unbounded DBN ablation + Val-2024 grid search + Transient Noise-Spike test
- Continuous lab/vital Gaussian perturbation stability (+/- 3%, +/- 5% sigma_train)
- External ML baseline (B7: HistGradientBoostingClassifier) + Step 7 Disagreement Check audit
- Per-class F1, 95% entity-bootstrap confidence intervals, wall-clock latency (ms/step)
- Reliability Diagram calibration bins + Real 2025 Patient Trajectory (PT_04ca3d963e)
- Optional (--run-b6) Live Ollama Llama-3.1-8B B6: ToG-Style LLM-on-Graph Agent (N=60)
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.baselines.runners import BaselineSuiteRunner
from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.supplemental import (
    compute_detailed_method_breakdown_and_bins,
    compute_reliability_bins,
    evaluate_continuous_sensor_noise_stability,
    evaluate_external_ml_and_disagreement,
    evaluate_kl_ablation_and_spike_noise,
    run_b6_tog_llm_graph_agent,
)
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import build_domain_retriever


def main() -> None:
    parser = argparse.ArgumentParser(description="Run supplemental CAG-DBN experiments on MEDdataset.")
    parser.add_argument("--med-dir", type=str, default="MEDdataset")
    parser.add_argument("--run-b6", action="store_true", help="Also run live Llama-3.1-8B B6 ToG-GraphAgent (N=60)")
    parser.add_argument("--per-class", type=int, default=15)
    parser.add_argument("--out", type=str, default="outputs/med_dengue_supplemental.json")
    args = parser.parse_args()

    cfg = load_config().for_domain("med_dengue")
    plugin = MedDenguePlugin(med_dir=args.med_dir)
    train_df, val_df, test_df = plugin.load_real_splits()
    discretizer = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)
    dbn = plugin.build_base_dbn().fit_parameters(
        train_df, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
    )
    ollama = OllamaClient(cfg.ollama)
    retriever = build_domain_retriever(plugin, dbn, cfg, ollama=ollama)
    runner = BaselineSuiteRunner(plugin.name, dbn, retriever, ollama, cfg)

    val_seqs = plugin.df_to_sequences(val_df, discretizer)
    test_seqs = plugin.df_to_sequences(test_df, discretizer)
    runner.fuzzy.tune_on_validation(val_seqs)
    target_classes = list(dbn.nodes[plugin.target_node].states)

    print("1/5 Running KL-Bounded Ablation + Val-2024 Tuning + Transient Spike Noise Test...", flush=True)
    kl_ablation = evaluate_kl_ablation_and_spike_noise(
        dbn, val_seqs, test_seqs, plugin.target_node, target_classes, ece_bins=cfg.evaluation.ece_bins,
        gamma_max=cfg.dbn.gamma_max, kl_max=cfg.dbn.kl_max,
    )
    print("  Val optimal (gamma_max, kl_max):", kl_ablation["val_best_pair"])
    for k, v in kl_ablation["clean_test_ablation"].items():
        sp = kl_ablation["transient_spike_robustness"][k]
        print(
            f"  {k:<48} | Clean Brier={v['brier_score']:.3f} ECE={v['ece']:.3f} F1={v['macro_f1']:.3f} "
            f"| Spike Brier={sp['spike_day_brier']:.3f} Flip={sp['spurious_flip_rate']*100:4.1f}% KL={sp['mean_spike_kl']:.2f}"
        )

    print("\n2/5 Running Continuous Lab/Vital Gaussian Perturbation Stability (+/-3%, +/-5% sigma_train)...", flush=True)
    cont_stability = evaluate_continuous_sensor_noise_stability(
        plugin, dbn, runner, discretizer, train_df, test_df, noise_scales=(0.03, 0.05), n_trials=5
    )
    for sk, sv in cont_stability.items():
        print(f"  [{sk}]: {sv}")

    print("\n3/5 Running External Tabular ML (B7 HistGradientBoosting) + Step 7 Disagreement Audit...", flush=True)
    b7_metrics, disagreement_audit, b7_probs, b7_y_true = evaluate_external_ml_and_disagreement(
        dbn,
        train_df,
        val_df,
        test_df,
        test_seqs,
        plugin.target_node,
        target_classes,
        gamma_max=cfg.dbn.gamma_max,
        kl_max=cfg.dbn.kl_max,
        js_threshold=cfg.disagreement.js_threshold,
    )
    print("  B7 HistGradientBoosting:", b7_metrics)
    print("  Step 7 Disagreement Audit:", disagreement_audit)

    print("\n4/5 Computing Per-Class F1, 95% Bootstrap CIs, Latency, and Reliability Bins...", flush=True)
    detailed = compute_detailed_method_breakdown_and_bins(
        runner, test_seqs, target_classes, n_bootstrap=1000, n_bins=cfg.evaluation.ece_bins
    )
    detailed["reliability_bins"]["B7_HistGradientBoosting"] = compute_reliability_bins(
        b7_y_true, b7_probs, target_classes, n_bins=cfg.evaluation.ece_bins
    )
    for m, d in detailed["detailed_metrics"].items():
        print(f"  {m:<28} | Latency={d['latency_ms_per_step']:.3f} ms/step | Brier CI={d['brier_ci95']} | PerClassF1={d['per_class_f1']}")

    # Extract exact trajectory of sample patient PT_04ca3d963e for plotting
    sample_eid = next(
        (
            eid
            for eid, seq in sorted(test_seqs.items())
            if "Shock_Active" in seq["targets"] and "Fluid_Overload_State" in seq["targets"]
        ),
        sorted(test_seqs.keys())[0],
    )
    pipeline = CAGDBNPipeline(plugin.name, dbn, retriever, ollama, cfg)
    traj_points = []
    for ctx, gt in zip(test_seqs[sample_eid]["contexts"], test_seqs[sample_eid]["targets"]):
        tr = pipeline.process_step(ctx, verbalize=False)
        root_probs = {nb.node: nb.posterior_active_prob for nb in tr.node_beliefs if nb.role == dbn.nodes[nb.node].role}
        sev_nb = next(nb for nb in tr.node_beliefs if nb.node == plugin.target_node)
        traj_points.append(
            {
                "t": ctx.t,
                "gt_state": gt,
                "state_probs": sev_nb.state_probs,
                "root_probs": {
                    k: root_probs[k]
                    for k in ["Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk"]
                },
                "gamma_t": tr.gamma_t,
                "kl_div": tr.kl_divergence,
            }
        )

    payload = {
        "kl_ablation_and_spike": kl_ablation,
        "continuous_noise_stability": cont_stability,
        "b7_hist_gradient_boosting": b7_metrics,
        "step7_disagreement_audit": disagreement_audit,
        "detailed_per_class_ci_latency": detailed["detailed_metrics"],
        "reliability_diagram_bins": detailed["reliability_bins"],
        "sample_patient_trajectory": {"entity_id": sample_eid, "days": traj_points},
    }

    if args.run_b6:
        print("\n5/5 Running Live Llama-3.1-8B B6: ToG-Style LLM-on-Graph Agent (N=60)...", flush=True)
        cfg.ollama.offline_fallback = False
        b6_report = run_b6_tog_llm_graph_agent(
            plugin.name,
            dbn,
            retriever,
            OllamaClient(cfg.ollama),
            cfg,
            test_seqs,
            n_per_class=args.per_class,
        )
        print("  B6 ToG-GraphAgent:", b6_report)
        payload["b6_tog_llm_graph_agent_n60"] = b6_report

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(payload, f, indent=2)
    print(f"\nSaved supplemental report to: {out_path}", flush=True)


if __name__ == "__main__":
    main()
