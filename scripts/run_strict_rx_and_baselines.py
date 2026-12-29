"""Strict-Rx label sensitivity audit and simple supervised baselines on the real MEDdataset (no LLM needed).

For each label mode (see `dengue_reference_labels`) every model is refitted on Train 2022-2023 and scored on
Test 2025. Differences are paired against CAG-DBN with a patient-level bootstrap. The report holds aggregates only.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Dict

import numpy as np
import pandas as pd
from sklearn.metrics import f1_score

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.domains.med_dengue.data_loader import LABEL_MODES
from cadbn.evaluation.metrics import (
    classification_metrics,
    expected_calibration_error,
    multiclass_brier_score,
    negative_log_likelihood,
)
from cadbn.evaluation.simple_baselines import paired_cluster_bootstrap, predict_simple_baselines, row_brier

REFERENCE = "CAG_DBN"


def dbn_probabilities(dbn, sequences: Dict, target: str, classes, gamma: float, kl_max: float, static: bool):
    """Filtered target probabilities, in patient then day order."""
    rows = []
    for eid in sorted(sequences):
        contexts = sequences[eid]["contexts"]
        if static:
            steps = [dbn.static_step(ctx, gamma=gamma) for ctx in contexts]
        else:
            steps = dbn.filter_sequence(contexts, gamma_max=gamma, kl_max=kl_max)
        for step in steps:
            probs = dbn.marginal_probs(step.posterior_belief, target)
            rows.append([probs[c] for c in classes])
    return np.asarray(rows)


def liver_label_switch_off_rate(df: pd.DataFrame) -> Dict[str, int]:
    """How often the severe-liver label turns off again on a patient's next observed day."""
    on = df.sort_values(["entity_id", "t"])
    active = on["Severe_Liver_Injury"] == "True"
    following = active.groupby(on["entity_id"]).shift(-1)
    has_next = active & following.notna()
    return {"active_days_with_next_day": int(has_next.sum()), "switched_off": int((has_next & (following == False)).sum())}  # noqa: E712


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--med-dir", type=str, default="MEDdataset")
    parser.add_argument("--bootstrap", type=int, default=2000)
    parser.add_argument("--out", type=str, default="outputs/med_dengue_strict_rx_baselines.json")
    args = parser.parse_args()

    plugin = MedDenguePlugin(med_dir=args.med_dir)
    cfg = load_config().for_domain(plugin.name)
    target = plugin.target_node
    classes = list(plugin.build_base_dbn().nodes[target].states)
    report: Dict = {"n_bootstrap": args.bootstrap, "reference_method": REFERENCE, "label_modes": {}}
    paper_labels = None

    for mode in LABEL_MODES:
        splits = [d.sort_values(["entity_id", "t"]).reset_index(drop=True) for d in plugin.load_real_splits(mode)]
        train, val, test = splits
        labels = [d[target] for d in splits]
        if paper_labels is None:
            paper_labels = labels

        disc = LeakageFreeDiscretizer().fit(train, plugin.continuous_feature_specs)
        dbn = plugin.build_base_dbn().fit_parameters(
            train, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
        )
        seqs = plugin.df_to_sequences(test, disc)
        if [y for e in sorted(seqs) for y in seqs[e]["targets"]] != test[target].tolist():
            raise RuntimeError("DBN sequences and test rows are not aligned.")
        old_model = MedDenguePlugin(med_dir=args.med_dir, temporal_memory=False).build_base_dbn().fit_parameters(
            train, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
        )
        shared = load_config().dbn  # settings the earlier model was reported with
        probs = {
            "B4_Static_BN": dbn_probabilities(dbn, seqs, target, classes, 1.0, 1e9, True),
            "Classic_DBN": dbn_probabilities(old_model, seqs, target, classes, 1.0, 1e9, False),
            "CAG_DBN_NoMemory": dbn_probabilities(old_model, seqs, target, classes, shared.gamma_max, shared.kl_max, False),
            REFERENCE: dbn_probabilities(dbn, seqs, target, classes, cfg.dbn.gamma_max, cfg.dbn.kl_max, False),
            **predict_simple_baselines(train, val, test, target, classes),
        }

        y = test[target].tolist()
        brier = {m: row_brier(y, p, classes) for m, p in probs.items()}
        pred = {m: [classes[i] for i in p.argmax(axis=1)] for m, p in probs.items()}
        correct = {m: np.asarray(pred[m]) == np.asarray(y) for m in probs}
        methods = {}
        for m, p in probs.items():
            dicts = [dict(zip(classes, map(float, row))) for row in p]
            methods[m] = {
                **classification_metrics(y, pred[m]),
                "brier_score": multiclass_brier_score(y, dicts, classes),
                "ece": expected_calibration_error(y, dicts, classes, n_bins=cfg.evaluation.ece_bins),
                "nll": negative_log_likelihood(y, dicts, classes),
                "per_class_f1": dict(
                    zip(classes, np.round(f1_score(y, pred[m], labels=classes, average=None, zero_division=0), 4).tolist())
                ),
            }
            if m != REFERENCE:
                methods[m]["brier_minus_cag_dbn"] = paired_cluster_bootstrap(
                    test["entity_id"], brier[m], brier[REFERENCE], n_boot=args.bootstrap
                )
                methods[m]["accuracy_minus_cag_dbn"] = paired_cluster_bootstrap(
                    test["entity_id"], correct[m], correct[REFERENCE], n_boot=args.bootstrap
                )

        report["label_modes"][mode] = {
            "agreement_with_paper_labels_all": round(float((pd.concat(labels).to_numpy() == pd.concat(paper_labels).to_numpy()).mean()), 4),
            "agreement_with_paper_labels_test": round(float((labels[2] == paper_labels[2]).mean()), 4),
            "test_days_per_class": test[target].value_counts().reindex(classes, fill_value=0).to_dict(),
            "liver_label_persistence": liver_label_switch_off_rate(pd.concat(splits)),
            "methods": methods,
        }

        info = report["label_modes"][mode]
        print(f"\n=== {mode} | agreement all={info['agreement_with_paper_labels_all']:.1%} "
              f"test={info['agreement_with_paper_labels_test']:.1%} | test days {info['test_days_per_class']} "
              f"| liver label {info['liver_label_persistence']}")
        print(f"{'Method':<28}{'Acc':>7}{'F1':>7}{'Brier':>7}{'ECE':>7}   Brier - CAG_DBN [95% CI]")
        for m, r in methods.items():
            d = r.get("brier_minus_cag_dbn")
            delta = f"{d['diff']:+.3f} [{d['ci95'][0]:+.3f}, {d['ci95'][1]:+.3f}]" if d else "reference"
            print(f"{m:<28}{r['accuracy']:>7.3f}{r['macro_f1']:>7.3f}{r['brier_score']:>7.3f}{r['ece']:>7.3f}   {delta}", flush=True)

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"\nSaved to: {out_path}")


if __name__ == "__main__":
    main()
