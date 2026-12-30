"""Kill-chain tracking on continuous AIT-ADS timelines: 8 leave-one-organization-out folds, every baseline.

Unlike the episode dataset, nothing is cut around the attacks: each organization is one sequence of 4-6 days
in which about 1% of the windows belong to the attack. Hyperparameters and the alarm threshold come from the
validation organization only. Finished jobs are cached in data/cyber/stream_cache/ (--refresh to redo).
"""

from __future__ import annotations

import argparse
import os
import pickle
import sys
import time
from concurrent.futures import ProcessPoolExecutor, as_completed
from pathlib import Path
from typing import Dict, List, Sequence, Tuple

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

CACHE = Path("data/cyber/stream_cache")
OUT = Path("outputs/ait_stream_benchmark.json")
SEEDS = (42, 1, 2)
MC, GEN = "MC_CD_DBN", "Generative_2T_DBN"
WINDOWS_PER_DAY = 2880
FALSE_ALARM_BUDGET = 10  # benign windows per day (5 minutes of false alarms)
GAP = 30  # attack windows further apart than this belong to different incidents


def fold(org: str) -> Tuple[List[str], str]:
    from cadbn.domains.cyber_ait_ads.data_loader import ALL_SCENARIOS

    val = ALL_SCENARIOS[(ALL_SCENARIOS.index(org) - 1) % len(ALL_SCENARIOS)]
    return [s for s in ALL_SCENARIOS if s not in (org, val)], val


def history_features(df: pd.DataFrame, raw: Sequence[str], history: bool = True) -> pd.DataFrame:
    """Telemetry of the current window and its causal history. No clock, no position in the recording."""
    ctx = pd.DataFrame(
        {
            "off_hours": (df["Time_Regime"] == "Off_Hours").astype(float),
            "cron": (df["Scheduled_Maintenance_Cron"] == "True").astype(float),
            "mail": (df["Routine_Mail_Load"] == "True").astype(float),
        }
    )
    x = np.log1p(df[list(raw)].astype(float))
    if not history:
        return pd.concat([x, ctx], axis=1)
    parts = [x, ctx]
    g = x.groupby(df["entity_id"], sort=False)
    for alpha in (0.5, 0.06):
        parts.append(g.transform(lambda s: s.ewm(alpha=alpha, adjust=False).mean()).add_suffix(f"|ewm{alpha}"))
    for w in (10, 40, 120):
        parts.append(g.transform(lambda s: s.rolling(w, min_periods=1).max()).add_suffix(f"|max{w}"))
        parts.append(g.transform(lambda s: s.rolling(w, min_periods=1).mean()).add_suffix(f"|mean{w}"))
    row = pd.Series(np.arange(len(df), dtype=float))
    since = {}
    for c in raw:
        last = row.where(x[c].to_numpy() > 0).groupby(df["entity_id"].to_numpy()).ffill()
        since[f"{c}|since"] = np.log1p((row - last).fillna(480).clip(upper=480))
    return pd.concat(parts + [pd.DataFrame(since)], axis=1)


def run_job(org: str, group: str, seed: int) -> str:
    import torch
    from sklearn.ensemble import HistGradientBoostingClassifier, RandomForestClassifier
    from sklearn.linear_model import LogisticRegression
    from sklearn.pipeline import make_pipeline
    from sklearn.preprocessing import StandardScaler

    from cadbn.baselines.cag_fuzzy import CAGFuzzyReasoner
    from cadbn.config import load_config
    from cadbn.core.discretizer import LeakageFreeDiscretizer
    from cadbn.core.mc_cd_dbn import MonotonicContinuousDiscreteDBN
    from cadbn.domains.cyber_ait_ads.data_loader import load_ait_ads_stream_splits, stream_training_chunks
    from cadbn.domains.cyber_ait_ads.plugin_stream import CyberAITStreamPlugin
    from cadbn.evaluation.sequence_baselines import fit_gru, gru_predict, hmm_filter, hmm_parameters
    from run_cyber_full_benchmark import _prepare_disc_df

    torch.set_num_threads(4)
    cfg, plugin = load_config(), CyberAITStreamPlugin()
    train_orgs, val_org = fold(org)
    tr, va, te = load_ait_ads_stream_splits(train_orgs, (val_org,), (org,))
    target, raw = plugin.target_node, list(plugin.continuous_feature_specs)
    base = plugin.build_base_dbn()
    classes = list(base.nodes[target].states)
    pos = {c: i for i, c in enumerate(classes)}
    keep_tr, keep_va = tr["scored"].to_numpy(), va["scored"].to_numpy()
    y_tr = tr.loc[keep_tr, target].astype(str).to_numpy()
    y_va = va.loc[keep_va, target].astype(str).to_numpy()
    va_idx = np.array([pos[v] for v in y_va])
    out: Dict[str, np.ndarray] = {}

    def val_loss(p: np.ndarray) -> float:
        """Log loss on the scored validation windows."""
        p = np.clip(p[keep_va], 1e-6, 1.0)
        return float(-np.log(p[np.arange(len(p)), va_idx] / p.sum(axis=1)).mean())

    def predict(model, x: pd.DataFrame) -> np.ndarray:
        p = np.zeros((len(x), len(classes)))
        p[:, [pos[c] for c in model.classes_]] = model.predict_proba(x)
        return p

    def keep(name: str, p_va: np.ndarray, p_te: np.ndarray) -> None:
        out[f"va|{name}"], out[f"te|{name}"] = p_va.astype(np.float32), p_te.astype(np.float32)

    def best(name: str, models, xs) -> Tuple[np.ndarray, np.ndarray]:
        fitted = [m.fit(xs[0][keep_tr], y_tr) for m in models]
        scored = [(predict(m, xs[1]), m) for m in fitted]
        p_va, model = min(scored, key=lambda r: val_loss(r[0]))
        keep(name, p_va, predict(model, xs[2]))
        return out[f"va|{name}"], out[f"te|{name}"]

    def gbdts(penalties=(1.0, 10.0, 100.0)):
        # Without L2 the leaf values of the rare stages explode (attack AP 0.43 instead of about 0.75)
        return [
            HistGradientBoostingClassifier(
                max_iter=n, max_depth=3, learning_rate=0.05, min_samples_leaf=15, l2_regularization=l2, random_state=seed
            )
            for n in (60, 150)
            for l2 in penalties
        ]

    def filtered(model, seq: Dict, gamma: float) -> Tuple[np.ndarray, np.ndarray]:
        probs, beliefs, belief, prev = [], [], None, None
        for ctx in seq["contexts"]:
            step = model.filter_step(belief, ctx, gamma_max=gamma, kl_max=cfg.dbn.kl_max, prev_context=prev)
            belief, prev = step.posterior_belief, ctx
            p = model.marginal_probs(belief, target)
            probs.append([p[c] for c in classes])
            beliefs.append(belief)
        return np.asarray(probs), np.asarray(beliefs, dtype=np.float32)

    if group == "roots":
        xs = [history_features(d, raw) for d in (tr, va, te)]
        roots = [n for n in base.latent_nodes if n != target]
        columns = []
        for name in roots:
            fitted = [m.fit(xs[0][keep_tr], tr.loc[keep_tr, name] == "True") for m in gbdts()]
            truth = (va.loc[keep_va, name] == "True").to_numpy()
            q = [np.clip(m.predict_proba(xs[1])[keep_va, 1], 1e-6, 1 - 1e-6) for m in fitted]
            losses = [-np.mean(np.where(truth, np.log(v), np.log(1 - v))) for v in q]
            columns.append(fitted[int(np.argmin(losses))].predict_proba(xs[2])[:, 1])
        out["te|roots"] = np.stack(columns, axis=1).astype(np.float32)
    elif group == "nol2":
        best("GBDT_Temporal_NoL2", gbdts((0.0,)), [history_features(d, raw) for d in (tr, va, te)])
    elif group == "gru":
        xs = [history_features(d, raw, history=False).to_numpy(dtype=np.float32) for d in (tr, va, te)]
        pieces = []
        for d, x in ((tr, xs[0]), (va, xs[1])):
            c = stream_training_chunks(d)
            index = pd.MultiIndex.from_arrays([d["scenario"], d["t"]])
            rows = index.get_indexer(pd.MultiIndex.from_arrays([c["scenario"], c["stream_t"]]))
            pieces.append((c["entity_id"].to_numpy(), x[rows], c[target].astype(str).to_numpy()))
        model = fit_gru(pieces[0], pieces[1], classes, hidden_grid=(32, 64), max_epochs=200, seed=seed)
        keep("GRU", *(gru_predict(model, d["entity_id"].to_numpy(), x) for d, x in ((va, xs[1]), (te, xs[2]))))
    elif group in ("mc", "dbn"):
        disc = LeakageFreeDiscretizer().fit(tr[keep_tr], plugin.continuous_feature_specs)
        chunks = [stream_training_chunks(d) for d in (tr, va)]
        chunks = [_prepare_disc_df(plugin, c, disc) for c in chunks]
        gen = base.fit_parameters(chunks[0], alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0)
        seq_va = plugin.df_to_sequences(va, disc)[val_org]
        seq_te = plugin.df_to_sequences(te, disc)[org]
        if group == "mc":
            mc, meta = MonotonicContinuousDiscreteDBN.fit_from_base_dbn(
                gen, chunks[0], chunks[1], gamma_grid=(0.90,), max_epochs=200, seed=seed
            )
            (p_va, _), (p_te, beliefs) = (filtered(mc, s, float(meta["gamma_max"])) for s in (seq_va, seq_te))
            keep(MC, p_va, p_te)
            out[f"belief|{MC}"] = beliefs
            with open(CACHE / f"{org}__mc__{seed}.pkl", "wb") as f:
                pickle.dump({"dbn": mc, "gamma": float(meta["gamma_max"]), "discretizer": disc}, f)
        else:
            runs = [(g, filtered(gen, seq_va, g)[0]) for g in (0.25, 0.5, 0.85, 1.0)]
            gamma, p_va = min(runs, key=lambda r: val_loss(r[1]))
            p_te, beliefs = filtered(gen, seq_te, gamma)
            keep(GEN, p_va, p_te)
            out[f"belief|{GEN}"] = beliefs

            def static(seq):
                ps = [gen.marginal_probs(gen.static_step(c, gamma=1.0).posterior_belief, target) for c in seq["contexts"]]
                return np.array([[p[c] for c in classes] for p in ps])

            keep("B4_StaticBayesian", static(seq_va), static(seq_te))
            # The fuzzy grid search is slow: tune on the 2000 validation windows around the attack
            hits = np.flatnonzero(keep_va & (va[target] != "Benign").to_numpy())
            lo = max(0, int(np.median(hits)) - 1000)
            window = {val_org: {k: seq_va[k][lo : lo + 2000] for k in ("contexts", "targets")}}
            fuzzy = CAGFuzzyReasoner(gen)
            fuzzy.tune_on_validation(window)

            def fuzz(seq):
                rows, prev = [], None
                for c in seq["contexts"]:
                    prev, _, p = fuzzy.step(c, prev_scores=prev, top_k=cfg.dbn.top_k)
                    rows.append([p[k] for k in classes])
                return np.asarray(rows)

            keep("B5_CAGFuzzy", fuzz(seq_va), fuzz(seq_te))
    else:
        x1 = [history_features(d, raw, history=False) for d in (tr, va, te)]
        xh = [history_features(d, raw) for d in (tr, va, te)]
        clock = [
            pd.DataFrame({"t": d["t"].astype(float), "hour": (d["epoch_min"] * 30 // 3600 % 24).astype(float)})
            for d in (tr, va, te)
        ]
        best("Floor_Clock", gbdts(), clock)
        p1_va, p1_te = best("GBDT_1Step", gbdts(), x1)
        best("GBDT_Temporal", gbdts(), xh)
        best("RandomForest_Temporal", [RandomForestClassifier(300, min_samples_leaf=m, n_jobs=4, random_state=seed) for m in (5, 20)], xh)
        best("Logistic_Temporal", [make_pipeline(StandardScaler(), LogisticRegression(C=c, max_iter=1000)) for c in (0.003, 0.03, 0.3)], xh)
        ent = tr.loc[keep_tr, "entity_id"].to_numpy()
        init, trans, marg = hmm_parameters(ent, y_tr, classes, alpha=0.1)
        va_ent, te_ent = va["entity_id"].to_numpy(), te["entity_id"].to_numpy()
        lik_va, lik_te = (np.clip(p, 1e-6, 1.0) / marg for p in (p1_va, p1_te))
        power = min((0.1, 0.25, 0.5, 1.0), key=lambda k: val_loss(hmm_filter(va_ent, lik_va**k, init, trans)))
        keep("HMM_GBDT", hmm_filter(va_ent, lik_va**power, init, trans), hmm_filter(te_ent, lik_te**power, init, trans))

    path = CACHE / f"{org}__{group}__{seed}.npz"
    tmp = path.with_suffix(".tmp.npz")
    np.savez_compressed(tmp, **out)
    tmp.replace(path)
    return path.stem


def _use_device(device: str) -> None:
    os.environ["CUDA_VISIBLE_DEVICES"] = device
    os.environ["OMP_NUM_THREADS"] = "4"
    sys.path.insert(0, str(Path(__file__).resolve().parent))


JOBS = {"classic": (SEEDS[:1], "-1"), "roots": (SEEDS[:1], "-1"), "nol2": (SEEDS[:1], "-1"), "dbn": (SEEDS[:1], "-1"), "gru": (SEEDS, "-1"), "mc": (SEEDS, "0")}


def main() -> None:
    from cadbn.domains.cyber_ait_ads.data_loader import ALL_SCENARIOS

    ap = argparse.ArgumentParser()
    ap.add_argument("--cpu-workers", type=int, default=3)
    ap.add_argument("--gpu-workers", type=int, default=2)
    ap.add_argument("--refresh", action="store_true")
    ap.add_argument("--jobs", nargs="*", help="only these, for example classic:42 mc:1")
    args = ap.parse_args()
    CACHE.mkdir(parents=True, exist_ok=True)
    t0 = time.time()
    todo = [
        (org, group, seed)
        for group, (seeds, _) in JOBS.items()
        for seed in seeds
        for org in ALL_SCENARIOS
        if not args.jobs or f"{group}:{seed}" in args.jobs
        if args.refresh or not (CACHE / f"{org}__{group}__{seed}.npz").exists()
    ]
    print(f"{len(todo)} jobs to run", flush=True)
    with ProcessPoolExecutor(args.cpu_workers, initializer=_use_device, initargs=("-1",)) as cpu, ProcessPoolExecutor(
        args.gpu_workers, initializer=_use_device, initargs=("0",)
    ) as gpu:
        futures = [(gpu if JOBS[j[1]][1] == "0" else cpu).submit(run_job, *j) for j in todo]
        for i, f in enumerate(as_completed(futures), 1):
            print(f"[{i}/{len(todo)}] {f.result()} ({time.time() - t0:.0f}s)", flush=True)


if __name__ == "__main__":
    main()
