"""Run CAG-DBN 6-baseline benchmark + real-patient clinical trace demo on MEDdataset."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.safety import render_safety_alerts
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.benchmark import run_domain_benchmark
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import build_domain_retriever


def _print_table(report: dict) -> None:
    print(
        f"\n=== DOMAIN: {report['domain']} "
        f"(2025 Held-Out Test Patients={report['n_test_entities']}, Patient-Days={report['n_test_steps']}) ==="
    )
    header = (
        f"{'Method':<28} {'Acc':>6} {'MacF1':>6} {'Rec@K':>6} {'MRR':>6} "
        f"{'Brier':>6} {'ECE':>6} {'NLL':>6} {'EvP':>6} {'GT-E1':>6} {'GT-RK':>6}"
    )
    print(header)
    print("-" * len(header))
    for method, m in report["methods"].items():
        print(
            f"{method:<28} "
            f"{m['accuracy']:>6.3f} "
            f"{m['macro_f1']:>6.3f} "
            f"{m['path_recall_at_k']:>6.3f} "
            f"{m['path_mrr']:>6.3f} "
            f"{m['brier_score']:>6.3f} "
            f"{m['ece']:>6.3f} "
            f"{m['nll']:>6.3f} "
            f"{m['evidence_precision']:>6.3f} "
            f"{m['gt_ev_prec_at_1']:>6.3f} "
            f"{m['gt_ev_recall_at_k']:>6.3f}"
        )
    if "b5_fuzzy_val_tuning" in report:
        print(f"B5_CAGFuzzy Val Tuning:  {report['b5_fuzzy_val_tuning']}")
    print(f"Axis 3 (Stability):      {report['axis3_stability']}")
    print(f"Axis 4 (Counterfactual): {report['axis4_counterfactual']}")
    for k, v in report["statistical_significance"].items():
        print(
            f"StatSig ({k}): mean_diff={v['mean_diff']:+.4f}, "
            f"p_t={v['t_pvalue']:.4f}, p_w={v['wilcoxon_pvalue']:.4f}, sig={v['significant_at_alpha']}"
        )


def main() -> None:
    parser = argparse.ArgumentParser(description="Run CAG-DBN on real MEDdataset (Severe Dengue).")
    parser.add_argument("--med-dir", type=str, default="MEDdataset", help="Path to MEDdataset folder.")
    parser.add_argument("--model", type=str, default=None, help="Optional Ollama model override.")
    parser.add_argument("--no-fallback", action="store_true", help="Require live Ollama server.")
    parser.add_argument("--use-neo4j", action="store_true", help="Store & query guidelines live from Neo4j Graph+Vector DB.")
    parser.add_argument("--neo4j-uri", type=str, default=None, help="Neo4j URI override (e.g. bolt://localhost:7687 or neo4j+s://...).")
    parser.add_argument("--neo4j-user", type=str, default=None, help="Neo4j username override.")
    parser.add_argument("--neo4j-password", type=str, default=None, help="Neo4j password (or set NEO4J_PASSWORD env var).")
    parser.add_argument("--skip-trace", action="store_true", help="Skip printing sample patient LLM trace.")
    parser.add_argument("--out", type=str, default=None, help="Optional JSON report path.")
    args = parser.parse_args()

    sys.stdout.reconfigure(encoding="utf-8")  # alerts are in Vietnamese; the default Windows codepage cannot print them
    cfg = load_config()
    if args.model:
        cfg.ollama.model = args.model
    if args.no_fallback:
        cfg.ollama.offline_fallback = False
    if args.use_neo4j:
        cfg.neo4j.enabled = True
    if args.neo4j_uri:
        cfg.neo4j.uri = args.neo4j_uri
    if args.neo4j_user:
        cfg.neo4j.user = args.neo4j_user
    if args.neo4j_password:
        cfg.neo4j.password = args.neo4j_password

    plugin = MedDenguePlugin(med_dir=args.med_dir)
    try:
        train_df, val_df, test_df = plugin.load_real_splits()
        cohort_label = "MEDdataset (PII stripped, Temporal+Entity Split)"
    except FileNotFoundError:
        print(
            "[Notice] Private hospital .xls files are not included in the public repository for patient privacy.\n"
            "         Falling back automatically to clinically calibrated synthetic Severe Dengue trajectories\n"
            "         paired with the official MOH Decision 3848/QD-BYT PDF & Neo4j Graph+Vector store."
        )
        train_df, val_df, test_df = plugin.generate_synthetic_splits(
            n_entities=120, seed=cfg.evaluation.random_seed
        )
        cohort_label = "Synthetic Severe Dengue Cohort (Public Fallback Mode)"
    print(
        f"Loaded {cohort_label}:\n"
        f"  Train: {train_df['entity_id'].nunique()} patients, {len(train_df)} patient-days\n"
        f"  Val:   {val_df['entity_id'].nunique()} patients, {len(val_df)} patient-days\n"
        f"  Test:  {test_df['entity_id'].nunique()} patients, {len(test_df)} patient-days"
    )
    print("  Test target distribution:", test_df["Clinical_Severity_State"].value_counts().to_dict())

    report = run_domain_benchmark(
        plugin=plugin,
        config=cfg,
        splits=(train_df, val_df, test_df),
        fit_cpts=True,
        seed=cfg.evaluation.random_seed,
    )
    _print_table(report)

    # Demonstrate real-patient longitudinal trace on a 2025 patient who progressed from Shock -> Fluid Overload
    discretizer = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)
    learned_dbn = plugin.build_base_dbn().fit_parameters(
        train_df, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
    )
    ollama_client = OllamaClient(cfg.ollama)
    pipeline = CAGDBNPipeline(
        domain_name=plugin.name,
        dbn=learned_dbn,
        retriever=build_domain_retriever(plugin, learned_dbn, cfg, ollama=ollama_client),
        ollama=ollama_client,
        config=cfg,
        safety_rules=plugin.safety_alerts,
    )

    test_seqs = plugin.df_to_sequences(test_df, discretizer)
    # Pick a 2025 patient who has both Shock_Active and Fluid_Overload_State across their hospital stay
    sample_eid = next(
        (
            eid
            for eid, seq in sorted(test_seqs.items())
            if "Shock_Active" in seq["targets"] and "Fluid_Overload_State" in seq["targets"]
        ),
        sorted(test_seqs.keys())[0],
    )
    if not args.skip_trace:
        print(f"\n=== SAMPLE 2025 HELD-OUT PATIENT LONGITUDINAL TRACE ({sample_eid}) ===", flush=True)
        for ctx, gt_state in zip(test_seqs[sample_eid]["contexts"], test_seqs[sample_eid]["targets"]):
            print(
                f"\n--- Illness Day t={ctx.t} | Clinician Ground Truth: {gt_state} "
                f"(calling {cfg.ollama.model}...) ---",
                flush=True,
            )
            trace = pipeline.process_step(ctx, verbalize=True)
            if trace.safety_alerts:
                print(render_safety_alerts(trace.safety_alerts), flush=True)
            print(f"[Verbalizer: {trace.verbalizer_model}]", flush=True)
            print(trace.explanation, flush=True)

    if args.out:
        out_path = Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(report, f, indent=2)
        print(f"\nSaved MEDdataset benchmark report to: {out_path}")


if __name__ == "__main__":
    main()
