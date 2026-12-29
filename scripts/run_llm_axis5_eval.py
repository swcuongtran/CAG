"""Run live Ollama LLM evaluation (B1_LLMOnly, B2_StandardRAG, Proposed_CAGDBN) + Axis 5 Faithfulness on MEDdataset."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.llm_eval import run_live_llm_axis5_benchmark
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import build_domain_retriever


def main() -> None:
    parser = argparse.ArgumentParser(description="Live Ollama B1/B2/CAG-DBN + Axis 5 Evaluation on MEDdataset.")
    parser.add_argument("--med-dir", type=str, default="MEDdataset")
    parser.add_argument("--model", type=str, default=None, help="Ollama model override (default from config/default.yaml)")
    parser.add_argument("--per-class", type=int, default=15, help="Stratified test cases per clinical class (15x4 = 60 cases)")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--out", type=str, default="outputs/med_dengue_llm_axis5_report.json")
    args = parser.parse_args()

    cfg = load_config()
    if args.model:
        cfg.ollama.model = args.model
    cfg.ollama.offline_fallback = False

    plugin = MedDenguePlugin(med_dir=args.med_dir)
    train_df, val_df, test_df = plugin.load_real_splits()
    discretizer = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)
    learned_dbn = plugin.build_base_dbn().fit_parameters(
        train_df, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
    )
    ollama = OllamaClient(cfg.ollama)
    # Same bge-m3 retriever as B4 and B8; without an embedder it would silently rank by TF-IDF
    retriever = build_domain_retriever(plugin, learned_dbn, cfg, ollama=ollama)
    test_seqs = plugin.df_to_sequences(test_df, discretizer)

    print(
        f"Running Live Ollama ({cfg.ollama.model}) Stratified Evaluation on 2025 Held-Out Test Set "
        f"({args.per_class} cases/class = {args.per_class * 4} cases)...",
        flush=True,
    )
    report = run_live_llm_axis5_benchmark(
        domain_name=plugin.name,
        dbn=learned_dbn,
        retriever=retriever,
        ollama=ollama,
        config=cfg,
        test_sequences=test_seqs,
        n_per_class=args.per_class,
        seed=args.seed,
        verbose=True,
    )

    print(f"\n=== LIVE OLLAMA ({report['ollama_model']}) + AXIS 5 FAITHFULNESS (N={report['n_sampled_cases']}) ===")
    header = (
        f"{'Method':<20} {'Acc':>6} {'MacF1':>6} {'Brier':>6} {'ECE':>6} {'NLL':>6} "
        f"{'GT-Ev@1':>8} {'GT-RecK':>8} {'Fidelity':>9} {'Halluc%':>8}"
    )
    print(header)
    print("-" * len(header))
    for method, m in report["methods"].items():
        print(
            f"{method:<20} "
            f"{m['accuracy']:>6.3f} "
            f"{m['macro_f1']:>6.3f} "
            f"{m['brier_score']:>6.3f} "
            f"{m['ece']:>6.3f} "
            f"{m['nll']:>6.3f} "
            f"{m['gt_ev_prec_at_1']:>8.3f} "
            f"{m['gt_ev_recall_at_k']:>8.3f} "
            f"{m['trace_to_text_fidelity']:>9.3f} "
            f"{m['hallucination_rate'] * 100:>7.1f}%"
        )

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2)
    print(f"\nSaved live LLM + Axis 5 report to: {out_path}")


if __name__ == "__main__":
    main()
