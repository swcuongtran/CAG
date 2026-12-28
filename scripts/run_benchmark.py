"""Run the full 6-baseline x 5-axis benchmark across both domains."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.domains import CyberCICIDSPlugin, PdMNCMAPSSPlugin
from cadbn.evaluation.benchmark import run_domain_benchmark


def _print_table(report: dict) -> None:
    print(f"\n=== DOMAIN: {report['domain']} (test entities={report['n_test_entities']}, steps={report['n_test_steps']}) ===")
    header = f"{'Method':<28} {'Acc':>7} {'MacF1':>7} {'Rec@K':>7} {'MRR':>7} {'Brier':>7} {'ECE':>7} {'NLL':>7} {'EvPrec':>7}"
    print(header)
    print("-" * len(header))
    for method, m in report["methods"].items():
        print(
            f"{method:<28} "
            f"{m['accuracy']:>7.3f} "
            f"{m['macro_f1']:>7.3f} "
            f"{m['path_recall_at_k']:>7.3f} "
            f"{m['path_mrr']:>7.3f} "
            f"{m['brier_score']:>7.3f} "
            f"{m['ece']:>7.3f} "
            f"{m['nll']:>7.3f} "
            f"{m['evidence_precision']:>7.3f}"
        )
    print(f"Axis 3 (Stability):      {report['axis3_stability']}")
    print(f"Axis 4 (Counterfactual): {report['axis4_counterfactual']}")
    for k, v in report["statistical_significance"].items():
        print(f"StatSig ({k}): mean_diff={v['mean_diff']:+.4f}, p_t={v['t_pvalue']:.4f}, p_w={v['wilcoxon_pvalue']:.4f}, sig={v['significant_at_alpha']}")


def main() -> None:
    parser = argparse.ArgumentParser(description="Run CAG-DBN 6-baseline multi-domain benchmark.")
    parser.add_argument("--entities", type=int, default=60, help="Number of entities per domain (synthetic mode).")
    parser.add_argument("--seed", type=int, default=42)
    parser.add_argument("--out", type=str, default=None, help="Optional JSON output path.")
    args = parser.parse_args()

    cfg = load_config()
    plugins = [PdMNCMAPSSPlugin(), CyberCICIDSPlugin()]
    all_reports = {}

    for plugin in plugins:
        rep = run_domain_benchmark(plugin, cfg, n_entities=args.entities, fit_cpts=True, seed=args.seed)
        all_reports[plugin.name] = rep
        _print_table(rep)

    if args.out:
        out_path = Path(args.out)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        with open(out_path, "w", encoding="utf-8") as f:
            json.dump(all_reports, f, indent=2)
        print(f"\nSaved benchmark report to: {out_path}")


if __name__ == "__main__":
    main()
