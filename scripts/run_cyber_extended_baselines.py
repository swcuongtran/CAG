"""All prediction baselines on the cyber data: 8 leave-one-organization-out folds, the held-out split, CICIDS2017.

Adds to run_cyber_full_benchmark.py: every baseline in every fold, three seeds for the trained networks,
two sequence baselines (HMM, GRU), a random forest, shortcut floors that see no telemetry, and intervals
that resample whole organizations (AIT-ADS folds) or whole episodes (single splits).

Each finished job is cached in data/cyber/benchmark_cache/, so an interrupted run continues where it stopped.
Use --refresh after changing a model or a loader. Runs on CPU; no Ollama needed.
"""

from __future__ import annotations

import os

os.environ.setdefault("OMP_NUM_THREADS", "3")
os.environ["CUDA_VISIBLE_DEVICES"] = "-1"

import argparse
import json
import sys
import time
from concurrent.futures import ProcessPoolExecutor, as_completed
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

CACHE = Path("data/cyber/benchmark_cache")
OUT = Path("outputs/cyber_extended_baselines.json")
SEEDS = (42, 1, 2)
MC, GRU = "Proposed_MC_CD_DBN", "GRU"
EPISODE_START = 30  # every benign AIT episode has exactly 30 windows, so t >= 30 reveals an attack episode


def _load(split: str):
    from cadbn.domains import CyberAITADSPlugin, CyberCICIDSPlugin
    from cadbn.domains.cyber_ait_ads.data_loader import ALL_SCENARIOS, load_ait_ads_splits

    if split == "cicids":
        plugin = CyberCICIDSPlugin()
        frames = plugin.load_real_splits()
    else:
        plugin = CyberAITADSPlugin()
        if split == "ait_heldout":
            frames = plugin.load_real_splits()
        else:
            i = ALL_SCENARIOS.index(split)
            val = ALL_SCENARIOS[(i - 1) % len(ALL_SCENARIOS)]  # same folds as run_cyber_full_benchmark.py
            train = [s for s in ALL_SCENARIOS if s not in (split, val)]
            frames = load_ait_ads_splits(train_scenarios=train, val_scenarios=(val,), test_scenarios=(split,))
    return plugin, [f.sort_values(["entity_id", "t"]).reset_index(drop=True) for f in frames]


def run_job(split: str, group: str, seed: int) -> str:
    import torch
    from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
    from sklearn.linear_model import LogisticRegression

    from cadbn.baselines.cag_fuzzy import CAGFuzzyReasoner
    from cadbn.config import load_config
    from cadbn.core.discretizer import LeakageFreeDiscretizer
    from cadbn.core.mc_cd_dbn import MonotonicContinuousDiscreteDBN
    from cadbn.evaluation.sequence_baselines import fit_gru, gru_predict, hmm_filter, hmm_parameters
    from cadbn.evaluation.simple_baselines import row_brier
    from run_cyber_full_benchmark import _align_cols, _build_supervised_features, _prepare_disc_df, _probs_matrix

    torch.set_num_threads(int(os.environ["OMP_NUM_THREADS"]))
    cfg = load_config()
    plugin, (tr, va, te) = _load(split)
    target = plugin.target_node
    disc = LeakageFreeDiscretizer().fit(tr, plugin.continuous_feature_specs)
    base = plugin.build_base_dbn()
    classes = list(base.nodes[target].states)
    y_tr, y_va = tr[target].astype(str), va[target].astype(str)
    out: Dict[str, np.ndarray] = {}

    def val_brier(probs: np.ndarray) -> float:
        return float(np.mean(row_brier(y_va, probs, classes)))

    def feats(mode: str, history: bool):
        return _align_cols(*(_build_supervised_features(plugin, d, disc, base, mode=mode, history=history) for d in (tr, va, te)))

    def best(models, x):
        fitted = [m.fit(x[0], y_tr) for m in models]
        model = min(fitted, key=lambda m: val_brier(_probs_matrix(m, x[1], classes)))
        return _probs_matrix(model, x[1], classes), _probs_matrix(model, x[2], classes)

    def gbdts():
        return [
            HistGradientBoostingClassifier(max_iter=150, max_depth=d, learning_rate=lr, min_samples_leaf=15, random_state=seed)
            for d, lr in ((3, 0.05), (5, 0.06))
        ]

    def dbn():
        return base.fit_parameters(_prepare_disc_df(plugin, tr, disc), alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0)

    def filtered(model, seqs, gamma: float) -> np.ndarray:
        rows: List[List[float]] = []
        for eid in sorted(seqs):
            belief = prev = None
            for ctx in seqs[eid]["contexts"]:
                step = model.filter_step(belief, ctx, gamma_max=gamma, kl_max=cfg.dbn.kl_max, prev_context=prev)
                p = model.marginal_probs(step.posterior_belief, target)
                rows.append([p[c] for c in classes])
                belief, prev = step.posterior_belief, ctx
        return np.asarray(rows)

    te_seqs = plugin.df_to_sequences(te, disc)
    if group == "mc":
        mc, meta = MonotonicContinuousDiscreteDBN.fit_from_base_dbn(
            dbn(), _prepare_disc_df(plugin, tr, disc), _prepare_disc_df(plugin, va, disc), gamma_grid=(0.90,), max_epochs=220, seed=seed
        )
        out[MC] = filtered(mc, te_seqs, float(meta["gamma_max"]))
    elif group == "gru":
        raw = [c for c in tr.columns if c.endswith("_raw")]
        xs = []
        for x in feats("continuous", False):
            x = x.copy()
            x[raw] = np.sign(x[raw]) * np.log1p(x[raw].abs())
            xs.append(x.to_numpy(dtype=np.float32))
        ents = [d["entity_id"].astype(str).to_numpy() for d in (tr, va, te)]
        model = fit_gru((ents[0], xs[0], y_tr), (ents[1], xs[1], y_va), classes, seed=seed)
        out[GRU] = gru_predict(model, ents[2], xs[2])
    else:
        # Floors that see no telemetry
        prior = y_tr.value_counts(normalize=True).reindex(classes, fill_value=0.0).to_numpy()
        out["Floor_ClassPrior"] = np.tile(prior, (len(te), 1))
        out["Floor_WindowPosition"] = best(gbdts(), [d[["t"]].astype(float) for d in (tr, va, te)])[1]
        if split == "cicids":
            host = [pd.get_dummies(d["entity_id"].str.replace(r"_ep\d+$", "", regex=True)).astype(float) for d in (tr, va, te)]
            out["Floor_DayAndHost"] = best([LogisticRegression(C=c, max_iter=4000) for c in (0.3, 3.0, 30.0)], _align_cols(*host))[1]

        # Supervised
        for name, history in (("Logistic_1Step", False), ("Logistic_Temporal", True)):
            out[name] = best([LogisticRegression(C=c, max_iter=4000) for c in (0.03, 0.1, 0.3, 1.0, 3.0, 10.0)], feats("discrete", history))[1]
        x_hist = feats("continuous", True)
        va_1step, out["GBDT_1Step"] = best(gbdts(), feats("continuous", False))
        out["GBDT_Temporal"] = best(gbdts(), x_hist)[1]
        out["RandomForest_Temporal"] = best(
            [RandomForestClassifier(400, min_samples_leaf=leaf, n_jobs=3, random_state=seed) for leaf in (1, 5, 15)], x_hist
        )[1]

        # HMM: counted stage transitions + GBDT_1Step as the emission model, p(x|y) ~ p(y|x) / p(y)
        ents = [d["entity_id"].astype(str).to_numpy() for d in (tr, va, te)]
        init, trans, marg = hmm_parameters(ents[0], y_tr, classes)
        lik = [(np.clip(p, 1e-6, 1.0) / marg) for p in (va_1step, out["GBDT_1Step"])]
        power = min((0.1, 0.25, 0.5, 1.0), key=lambda k: val_brier(hmm_filter(ents[1], lik[0] ** k, init, trans)))
        out["HMM_GBDT"] = hmm_filter(ents[2], lik[1] ** power, init, trans)

        # Graph and Bayesian
        gen = dbn()
        va_seqs = plugin.df_to_sequences(va, disc)
        ctxs = [c for eid in sorted(te_seqs) for c in te_seqs[eid]["contexts"]]
        static = [gen.marginal_probs(gen.static_step(c, gamma=1.0).posterior_belief, target) for c in ctxs]
        out["B4_StaticBayesian"] = np.array([[p[c] for c in classes] for p in static])
        prior_b3 = gen.marginal_probs(gen.prior_belief, target)
        out["B3_StaticGraph"] = np.tile([prior_b3[c] for c in classes], (len(te), 1))
        gamma = min((0.50, 0.70, 0.85, 1.0), key=lambda g: val_brier(filtered(gen, va_seqs, g)))
        out["Generative_2T_DBN"] = filtered(gen, te_seqs, gamma)
        fuzzy = CAGFuzzyReasoner(gen)
        fuzzy.tune_on_validation(va_seqs)
        rows = []
        for eid in sorted(te_seqs):
            prev = None
            for c in te_seqs[eid]["contexts"]:
                prev, _, p = fuzzy.step(c, prev_scores=prev, top_k=cfg.dbn.top_k)
                rows.append([p[k] for k in classes])
        out["B5_CAGFuzzy"] = np.asarray(rows)

    # Sequence models iterate over sorted episode ids: check that this is the row order of the frame
    order = [(eid, c.t) for eid in sorted(te_seqs) for c in te_seqs[eid]["contexts"]]
    assert order == list(zip(te["entity_id"].astype(str), te["t"])), "test rows and sequences are misaligned"
    path = CACHE / f"{split}__{group}__{seed}.npz"
    tmp = path.with_suffix(".tmp.npz")
    np.savez_compressed(tmp, **out)
    tmp.replace(path)
    return path.stem


def _metrics(y: np.ndarray, probs: np.ndarray, classes: List[str], silent: np.ndarray, early: np.ndarray) -> Dict:
    from cadbn.evaluation.metrics import classification_metrics, expected_calibration_error
    from cadbn.evaluation.simple_baselines import row_brier
    from sklearn.metrics import roc_auc_score

    pred = np.array(classes)[probs.argmax(axis=1)]
    ok = pred == y
    benign = classes.index("Benign")
    m = classification_metrics(list(y), list(pred))
    return {
        "accuracy": float(m["accuracy"]),
        "macro_f1": float(m["macro_f1"]),
        "brier": float(np.mean(row_brier(y, probs, classes))),
        "ece": float(expected_calibration_error(list(y), [dict(zip(classes, p)) for p in probs], classes, n_bins=10)),
        "attack_auroc": float(roc_auc_score(y != "Benign", 1.0 - probs[:, benign])),
        "false_alarm_rate": float(np.mean(pred[y == "Benign"] != "Benign")),
        "missed_attack_rate": float(np.mean(pred[y != "Benign"] == "Benign")),
        "acc_silent_windows": float(ok[silent].mean()) if silent.any() else None,
        "acc_first_30_windows": float(ok[early].mean()),
        "brier_first_30_windows": float(np.mean(row_brier(y[early], probs[early], classes))),
        "attack_auroc_first_30_windows": float(roc_auc_score(y[early] != "Benign", 1.0 - probs[early, benign])),
        "recall": {c: float(ok[y == c].mean()) for c in classes if (y == c).any()},
    }


def _mean_over_seeds(reps: List[Dict]) -> Dict:
    out: Dict = {}
    for k, v in reps[0].items():
        if isinstance(v, dict):
            out[k] = {c: round(float(np.mean([r[k][c] for r in reps])), 4) for c in v}
        elif v is None:
            out[k] = None
        else:
            vals = [r[k] for r in reps]
            out[k] = round(float(np.mean(vals)), 4)
            if len(reps) > 1 and k in ("accuracy", "macro_f1", "brier"):
                out[f"{k}_by_seed"] = [round(x, 4) for x in vals]
    return out


def summarize(splits: List[str], cluster: str) -> Dict:
    from cadbn.evaluation.simple_baselines import paired_cluster_bootstrap, row_brier

    frames, preds = [], {}
    for split in splits:
        plugin, (_, _, te) = _load(split)
        frames.append(te)
        for group in ("classic", "mc", "gru"):
            for seed in SEEDS if group != "classic" else SEEDS[:1]:
                with np.load(CACHE / f"{split}__{group}__{seed}.npz") as z:
                    for name in z.files:
                        preds.setdefault((name, seed), []).append(z[name])
    df = pd.concat(frames, ignore_index=True)
    classes = list(plugin.build_base_dbn().nodes[plugin.target_node].states)
    y = df[plugin.target_node].astype(str).to_numpy()
    raw = [c for c in df if c.endswith("_raw")]
    silent = (df[raw].abs().sum(axis=1) == 0).to_numpy()
    early = (df["t"] < EPISODE_START).to_numpy()
    clusters = df[cluster].astype(str).to_numpy()

    methods, rows = {}, {}
    for name in dict.fromkeys(n for n, _ in preds):
        mats = [np.concatenate(v) for (n, _), v in preds.items() if n == name]
        methods[name] = _mean_over_seeds([_metrics(y, m, classes, silent, early) for m in mats])
        rows[name] = np.mean([row_brier(y, m, classes) for m in mats], axis=0)
        if len(splits) > 1:
            methods[name]["brier_by_org"] = {o: round(float(rows[name][clusters == o].mean()), 4) for o in splits}
    return {
        "n_windows": len(df),
        "n_clusters": int(len(set(clusters))),
        "cluster": cluster,
        "share_silent": round(float(silent.mean()), 4),
        "share_first_30": round(float(early.mean()), 4),
        "methods": methods,
        "brier_proposed_minus": {
            n: paired_cluster_bootstrap(clusters, rows[MC], rows[n]) for n in methods if n != MC
        },
    }


def main() -> None:
    from cadbn.domains.cyber_ait_ads.data_loader import ALL_SCENARIOS

    ap = argparse.ArgumentParser()
    ap.add_argument("--workers", type=int, default=5)
    ap.add_argument("--refresh", action="store_true")
    args = ap.parse_args()
    CACHE.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    splits = [*ALL_SCENARIOS, "ait_heldout", "cicids"]
    jobs: List[Tuple[str, str, int]] = [(s, "mc", k) for k in SEEDS for s in splits]
    jobs += [(s, "gru", k) for k in SEEDS for s in splits] + [(s, "classic", SEEDS[0]) for s in splits]
    todo = [j for j in jobs if args.refresh or not (CACHE / f"{j[0]}__{j[1]}__{j[2]}.npz").exists()]
    print(f"{len(todo)} of {len(jobs)} jobs to run", flush=True)
    with ProcessPoolExecutor(max_workers=args.workers) as pool:
        futures = [pool.submit(run_job, *j) for j in todo]
        for i, f in enumerate(as_completed(futures), 1):
            print(f"[{i}/{len(todo)}] {f.result()} ({time.time() - t0:.0f}s)", flush=True)

    report = {
        "seeds": list(SEEDS),
        "ait_ads_leave_one_org_out": summarize(list(ALL_SCENARIOS), "scenario"),
        "ait_ads_heldout": summarize(["ait_heldout"], "entity_id"),
        "cicids2017": summarize(["cicids"], "entity_id"),
    }
    OUT.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8")
    for part, r in report.items():
        if part == "seeds":
            continue
        print(f"\n=== {part}: {r['n_windows']} windows, {r['n_clusters']} clusters ({r['cluster']}) ===")
        print(f"{'method':24}{'acc':>7}{'F1':>7}{'Brier':>7}{'ECE':>7}{'AUROC':>7}{'FAR':>7}{'miss':>7}{'silent':>8}{'t<30':>7}{'AUR<30':>7}{'Bri<30':>7}  proposed-method Brier [95% CI]")
        for n, m in sorted(r["methods"].items(), key=lambda kv: kv[1]["brier"]):
            d = r["brier_proposed_minus"].get(n)
            keys = ("accuracy", "macro_f1", "brier", "ece", "attack_auroc", "false_alarm_rate", "missed_attack_rate")
            silent = m["acc_silent_windows"]
            line = "".join(f"{m[k]:7.3f}" for k in keys) + (f"{'-':>8}" if silent is None else f"{silent:8.3f}")
            line += "".join(f"{m[k + '_first_30_windows']:7.3f}" for k in ("acc", "attack_auroc", "brier"))
            print(f"{n:24}{line}  " + (f"{d['diff']:+.3f} [{d['ci95'][0]:+.3f}, {d['ci95'][1]:+.3f}]" if d else "-"))
    print(f"\nSaved {OUT} ({time.time() - t0:.0f}s)")


if __name__ == "__main__":
    main()
