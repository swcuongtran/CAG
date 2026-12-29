"""Does the KL cap make CAG-DBN more robust when wrong measurements are fed in? (real MEDdataset, no LLM)

Noise is injected into Val 2024 and Test 2025; training stays clean. For every noise type and rate:
- "no cap" picks only gamma_max on the noisy validation days (KL = inf);
- "with cap" picks (gamma_max, kl_max) together on the same days;
- both are scored on the noisy test days, paired by patient bootstrap.
A second table keeps gamma_max as tuned on clean validation data and varies only the cap, which is what happens
when noise appears unexpectedly after deployment. Lowering gamma_max also dampens wrong measurements, so each cap
is compared with the lower gamma (no cap) that costs the same Brier on clean validation days.
The report holds aggregates only.
"""

from __future__ import annotations

import argparse
import json
import sys
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.noise_robustness import NOISE_KINDS, corrupt_sequences, score_filter
from cadbn.evaluation.simple_baselines import paired_cluster_bootstrap

GAMMAS = (0.2, 0.35, 0.5, 0.65, 0.85, 1.0)
MATCHING_GAMMAS = tuple(round(0.2 + 0.05 * i, 2) for i in range(17))
CAPS = (0.1, 0.25, 0.5, 1.0, 1.5)
NO_CAP = 1e9
CLEAN = ("clean", 0.0)

_worker: Dict = {}


def _init_worker(dbn, sequences: Dict, target: str, classes: List[str]) -> None:
    _worker.update(dbn=dbn, sequences=sequences, target=target, classes=classes)


def _score(job: Tuple) -> Dict[str, np.ndarray]:
    key, gamma, kl = job
    return score_filter(_worker["dbn"], _worker["sequences"][key], _worker["target"], _worker["classes"], gamma, kl)


def _cap_name(kl: float):
    return "none" if kl == NO_CAP else kl


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--med-dir", type=str, default="MEDdataset")
    parser.add_argument("--rates", type=float, nargs="+", default=[0.1, 0.3])
    parser.add_argument("--test-seeds", type=int, default=3, help="Noisy copies of the test set to average over")
    parser.add_argument("--workers", type=int, default=8)
    parser.add_argument("--ablation", action="store_true", help="Use the earlier model without temporal memory")
    parser.add_argument("--out", type=str, default="outputs/med_dengue_kl_noise.json")
    args = parser.parse_args()

    plugin = MedDenguePlugin(med_dir=args.med_dir, temporal_memory=not args.ablation)
    train, val, test = plugin.load_real_splits()
    disc = LeakageFreeDiscretizer().fit(train, plugin.continuous_feature_specs)
    dbn = plugin.build_base_dbn().fit_parameters(train, alpha=1.0, prior_strength=3.0)
    target, classes = plugin.target_node, list(dbn.nodes[plugin.target_node].states)
    clean = {"val": plugin.df_to_sequences(val, disc), "test": plugin.df_to_sequences(test, disc)}

    conditions = [CLEAN] + [(kind, rate) for kind in NOISE_KINDS for rate in args.rates]
    sequences: Dict = {}
    hits: Dict = {}
    for c, (kind, rate) in enumerate(conditions):
        for split, n_seeds in (("val", 1), ("test", args.test_seeds)):
            for seed in range(1 if kind == "clean" else n_seeds):
                key = (split, kind, rate, seed)
                if kind == "clean":
                    sequences[key], hits[key] = clean[split], None
                else:
                    rng = np.random.default_rng([c, seed, split == "test"])
                    sequences[key], hits[key] = corrupt_sequences(clean[split], dbn, kind, rate, rng, target)

    grid = [(g, k) for g in GAMMAS for k in CAPS + (NO_CAP,)]
    with ProcessPoolExecutor(args.workers, initializer=_init_worker, initargs=(dbn, sequences, target, classes)) as pool:
        val_jobs = [(key, g, k) for key in sequences if key[0] == "val" for g, k in grid]
        val_jobs += [(("val", *CLEAN, 0), g, NO_CAP) for g in MATCHING_GAMMAS if g not in GAMMAS]
        val_brier = {j: r["brier"].mean() for j, r in zip(val_jobs, pool.map(_score, val_jobs, chunksize=4))}

        def best(cond, caps):
            key = ("val", *cond, 0)
            return min(((g, k) for g in GAMMAS for k in caps), key=lambda gk: val_brier[(key, *gk)])

        picks = {c: {"no_cap": best(c, (NO_CAP,)), "with_cap": best(c, CAPS + (NO_CAP,))} for c in conditions}
        deployed_gamma = picks[CLEAN]["no_cap"][0]
        on_clean = {(g, k): b for (key, g, k), b in val_brier.items() if key[1:3] == CLEAN}
        same_cost = {
            cap: min(
                (g for g in MATCHING_GAMMAS if g <= deployed_gamma),
                key=lambda g: abs(on_clean[(g, NO_CAP)] - on_clean[(deployed_gamma, cap)]),
            )
            for cap in CAPS
        }
        # One setting for a mostly clean ward: best average over clean and lightly noisy validation days
        light = [CLEAN] + [(kind, min(args.rates)) for kind in NOISE_KINDS]
        robust = min(grid, key=lambda gk: np.mean([val_brier[(("val", *c, 0), *gk)] for c in light]))
        test_keys = {c: [k for k in sequences if k[0] == "test" and k[1:3] == c] for c in conditions}
        test_jobs = sorted(
            {
                (key, g, k)
                for c in conditions
                for key in test_keys[c]
                for g, k in [*picks[c].values(), *((deployed_gamma, k) for k in CAPS + (NO_CAP,)),
                             *((g, NO_CAP) for g in same_cost.values()), robust]
            }
        )
        test_runs = dict(zip(test_jobs, pool.map(_score, test_jobs, chunksize=4)))

    entity = np.array([eid for eid in sorted(clean["test"]) for _ in clean["test"][eid]["contexts"]])
    first_day = np.r_[True, entity[1:] != entity[:-1]]

    def pooled(cond, setting, field):
        return np.concatenate([test_runs[(key, *setting)][field] for key in test_keys[cond]])

    report: Dict = {
        "model": "without temporal memory" if args.ablation else "with temporal memory",
        "deployed_gamma": deployed_gamma,
        "test_seeds": args.test_seeds,
        "gamma_with_same_clean_cost": {str(k): g for k, g in same_cost.items()},
        "robust_setting_from_validation": {"gamma_max": robust[0], "kl_max": _cap_name(robust[1])},
        "conditions": [],
    }
    print(f"Model {report['model']}; gamma tuned on clean validation = {deployed_gamma}")
    print(f"Gamma with the same clean validation cost as each cap: {same_cost}")
    print(f"Best average on clean + lightly noisy validation: gamma={robust[0]}, KL={_cap_name(robust[1])}")
    for cond in conditions:
        keys = test_keys[cond]
        who = np.tile(entity, len(keys))
        if hits[keys[0]] is None:
            hit = np.zeros(len(who), dtype=bool)
        else:
            hit = np.concatenate([[h for eid in sorted(hits[key]) for h in hits[key][eid]] for key in keys])
        after = np.r_[False, hit[:-1]] & ~np.tile(first_day, len(keys)) & ~hit

        def compare(a, b, mask=None):
            m = np.ones(len(who), dtype=bool) if mask is None else mask
            if not m.any():
                return None
            return paired_cluster_bootstrap(who[m], pooled(cond, a, "brier")[m], pooled(cond, b, "brier")[m])

        def summary(setting):
            brier = pooled(cond, setting, "brier")
            return {
                "gamma_max": setting[0],
                "kl_max": _cap_name(setting[1]),
                "accuracy": round(float(pooled(cond, setting, "correct").mean()), 4),
                "brier": round(float(brier.mean()), 4),
                "brier_noisy_days": round(float(brier[hit].mean()), 4) if hit.any() else None,
                "brier_day_after": round(float(brier[after].mean()), 4) if after.any() else None,
                "cap_active_share": round(float(pooled(cond, setting, "capped").mean()), 4),
            }

        plain = (deployed_gamma, NO_CAP)
        row = {
            "noise": cond[0],
            "rate": cond[1],
            "share_of_days_changed": round(float(hit.mean()), 4),
            "tuned_on_noisy_val": {name: summary(s) for name, s in picks[cond].items()},
            "robust_setting": summary(robust),
            "tuned_cap_minus_no_cap": compare(picks[cond]["with_cap"], picks[cond]["no_cap"]),
            "fixed_gamma": [
                {
                    **summary((deployed_gamma, k)),
                    "minus_no_cap": compare((deployed_gamma, k), plain),
                    "minus_no_cap_noisy_days": compare((deployed_gamma, k), plain, hit),
                    "minus_no_cap_day_after": compare((deployed_gamma, k), plain, after),
                    "minus_robust_setting": compare((deployed_gamma, k), robust),
                    "minus_same_cost_gamma": compare((deployed_gamma, k), (same_cost.get(k, deployed_gamma), NO_CAP)),
                    "minus_same_cost_gamma_noisy_days": compare(
                        (deployed_gamma, k), (same_cost.get(k, deployed_gamma), NO_CAP), hit
                    ),
                }
                for k in CAPS + (NO_CAP,)
            ],
        }
        report["conditions"].append(row)

        def ci(d):
            return "-" if d is None else f"{d['diff']:+.4f} [{d['ci95'][0]:+.4f}, {d['ci95'][1]:+.4f}]"

        print(f"\n=== {cond[0]} rate={cond[1]:g} | days changed {hit.mean():.0%}")
        for name, s in row["tuned_on_noisy_val"].items():
            print(f"  tuned {name:<9} gamma={s['gamma_max']:<5} KL={s['kl_max']:<5} acc={s['accuracy']:.3f} Brier={s['brier']:.3f}")
        print(f"  tuned cap - no cap: {ci(row['tuned_cap_minus_no_cap'])}")
        r = row["robust_setting"]
        print(f"  robust setting: acc={r['accuracy']:.3f} Brier={r['brier']:.3f}")
        for s in row["fixed_gamma"]:
            print(
                f"  gamma={s['gamma_max']} KL={s['kl_max']:<5} active {s['cap_active_share']:>4.0%} acc={s['accuracy']:.3f} "
                f"Brier={s['brier']:.3f} | all {ci(s['minus_no_cap'])} | noisy days {ci(s['minus_no_cap_noisy_days'])} "
                f"| day after {ci(s['minus_no_cap_day_after'])} | vs same-cost gamma: all {ci(s['minus_same_cost_gamma'])}, "
                f"noisy days {ci(s['minus_same_cost_gamma_noisy_days'])}"
            )

    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"\nSaved to: {out_path}")


if __name__ == "__main__":
    main()
