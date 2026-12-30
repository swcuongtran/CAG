"""Score the continuous AIT-ADS runs, and measure what the causal graph adds to a strong predictor.

Reads data/cyber/stream_cache/ (written by run_ait_stream_benchmark.py). Two parts:
1. Prediction: every method, 8 organizations, alarm threshold set on the validation organization.
2. Causes and evidence on the attack windows. All variants share one retriever; they differ in where the
   attack steps come from: the predicted stage alone, one classifier per step, the DBN alone, or the DBN guided
   by the predictor (Jeffrey's rule). Needs Ollama for the bge-m3 query embeddings.
"""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path
from typing import Dict, List, Tuple

import numpy as np
import pandas as pd
from sklearn.metrics import average_precision_score, f1_score, roc_auc_score

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.predictor_guidance import guide_belief
from cadbn.core.schema import NodeRole, ReasoningPath
from cadbn.domains.cyber_ait_ads.data_loader import ALL_SCENARIOS, load_ait_ads_all_windows, load_ait_ads_stream_splits
from cadbn.domains.cyber_ait_ads.plugin_stream import CyberAITStreamPlugin
from cadbn.evaluation.metrics import expected_calibration_error, ground_truth_evidence_metrics
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import build_domain_retriever
from run_ait_stream_benchmark import CACHE, FALSE_ALARM_BUDGET, GAP, GEN, MC, OUT, SEEDS, WINDOWS_PER_DAY, fold

PREDICTOR = "Selected_Predictor"  # per fold, the candidate with the lowest validation log loss
EPISODE_CACHE = Path("data/cyber/benchmark_cache")
CANDIDATES = ("Logistic_Temporal", "RandomForest_Temporal", "GBDT_Temporal", "GRU")
ENSEMBLE = "Mean_Predictor_and_DBN"
# Techniques that the dataset's authors give for each step (Landauer et al., arXiv 2203.08580, Table 4)
TECHNIQUES = {
    "network_scans": ("T1595", "T1590"),
    "service_scans": ("T1595", "T1590"),
    "wpscan": ("T1595", "T1592"),
    "dirb": ("T1595", "T1592"),
    "webshell": ("T1203", "T1505"),
    "cracking": ("T1110",),
    "privilege_escalation": ("T1078",),
    "reverse_shell": ("T1059",),
}


def runs(index: np.ndarray, gap: int) -> List[np.ndarray]:
    return np.split(index, np.flatnonzero(np.diff(index) > gap) + 1) if len(index) else []


def score_org(y: np.ndarray, p: np.ndarray, y_va: np.ndarray, p_va: np.ndarray, t: np.ndarray, classes: List[str]) -> Dict:
    attack, a, a_va = y != "Benign", 1.0 - p[:, 0], 1.0 - p_va[:, 0]
    benign_va = np.sort(a_va[y_va == "Benign"])[::-1]
    thr = benign_va[int(FALSE_ALARM_BUDGET * len(benign_va) / WINDOWS_PER_DAY)]
    alarm = a > thr
    stage = np.array(classes)[np.where(alarm, 1 + p[:, 1:].argmax(axis=1), 0)]
    days = (~attack).sum() / WINDOWS_PER_DAY
    incidents = runs(t[attack], GAP)
    alarm_t = set(t[alarm])
    first = [next((w for w in inc if w in alarm_t), None) for inc in incidents]
    return {
        "attack_ap": float(average_precision_score(attack, a)),
        "attack_auroc": float(roc_auc_score(attack, a)),
        "stage_ap": {c: float(average_precision_score(y == c, p[:, i])) for i, c in enumerate(classes) if i and (y == c).any()},
        "macro_f1_argmax": float(f1_score(y, np.array(classes)[p.argmax(axis=1)], labels=classes, average="macro", zero_division=0)),
        "window_recall": float(alarm[attack].mean()),
        "false_windows_per_day": float((alarm & ~attack).sum() / days),
        "false_alarms_per_day": float(len(runs(t[alarm & ~attack], 10)) / days),
        "incidents": len(incidents),
        "detected": sum(f is not None for f in first),
        "delay_minutes": [float((f - inc[0]) / 2) for f, inc in zip(first, incidents) if f is not None],
        "_stage": stage,
        "_y": y,
        "_a": a,
        "_p": p,
    }


def prediction_report(data: Dict, classes: List[str]) -> Dict:
    methods: Dict[str, Dict] = {}
    per_org_ap: Dict[str, np.ndarray] = {}
    names = [n for n in data[ALL_SCENARIOS[0]]["probs"]]
    for name in names:
        reps = []
        for k in range(len(data[ALL_SCENARIOS[0]]["probs"][name])):
            res = {}
            for org, d in data.items():
                p_va, p = d["probs"][name][k]
                res[org] = score_org(d["y"], p[d["keep"]], d["y_va"], p_va[d["keep_va"]], d["t"], classes)
            y, stage, a, p = (np.concatenate([r[c] for r in res.values()]) for c in ("_y", "_stage", "_a", "_p"))
            delays = [x for r in res.values() for x in r["delay_minutes"]]
            reps.append(
                {
                    "mean_attack_ap": np.mean([r["attack_ap"] for r in res.values()]),
                    "mean_attack_auroc": np.mean([r["attack_auroc"] for r in res.values()]),
                    "pooled_attack_ap": average_precision_score(y != "Benign", a),
                    "stage_ap": {c: np.mean([r["stage_ap"][c] for r in res.values() if c in r["stage_ap"]]) for c in classes[1:]},
                    "macro_f1_argmax": f1_score(y, np.array(classes)[p.argmax(axis=1)], labels=classes, average="macro", zero_division=0),
                    "macro_f1_at_budget": f1_score(y, stage, labels=classes, average="macro", zero_division=0),
                    "ece": expected_calibration_error(list(y), [dict(zip(classes, r)) for r in p], classes, n_bins=10),
                    "window_recall": np.mean([r["window_recall"] for r in res.values()]),
                    "false_windows_per_day": np.mean([r["false_windows_per_day"] for r in res.values()]),
                    "false_alarms_per_day": np.mean([r["false_alarms_per_day"] for r in res.values()]),
                    "incidents_detected": sum(r["detected"] for r in res.values()),
                    "incidents": sum(r["incidents"] for r in res.values()),
                    "median_delay_minutes": np.median(delays) if delays else None,
                    "_ap": np.array([r["attack_ap"] for r in res.values()]),
                }
            )
        per_org_ap[name] = np.mean([r.pop("_ap") for r in reps], axis=0)

        def mean(key):
            vals = [r[key] for r in reps]
            if isinstance(vals[0], dict):
                return {c: round(float(np.mean([v[c] for v in vals])), 4) for c in vals[0]}
            vals = [v for v in vals if v is not None]
            return round(float(np.mean(vals)), 4) if vals else None

        methods[name] = {k: mean(k) for k in reps[0]}
        methods[name]["attack_ap_by_org"] = dict(zip(data, per_org_ap[name].round(4).tolist()))
        if len(reps) > 1:
            methods[name]["mean_attack_ap_by_seed"] = [round(float(r["mean_attack_ap"]), 4) for r in reps]

    draws = np.random.default_rng(42).integers(0, len(data), size=(5000, len(data)))

    def compare(a: str, b: str) -> Dict:
        diff = per_org_ap[a] - per_org_ap[b]
        lo, hi = np.percentile(diff[draws].mean(axis=1), [2.5, 97.5])
        return {"diff": round(float(diff.mean()), 4), "ci95": [round(float(lo), 4), round(float(hi), 4)], "wins": int((diff > 0).sum())}

    return {
        "methods": methods,
        "ap_minus_predictor": {n: compare(n, PREDICTOR) for n in names if n != PREDICTOR},
        "ap_minus_dbn": {n: compare(n, MC) for n in names if n != MC},
    }


def cause_variants(d: Dict, i: int, dbn, reasoner, classes: List[str], roots: List[str], target: str) -> Dict:
    """For window i: variant -> (paths, stage probabilities, probability of each attack step)."""
    induced = reasoner._induced_target_states

    def paths_from(scores: Dict[str, float], stage: Dict[str, float]) -> List[ReasoningPath]:
        """The step that explains the current stage first, then the other active steps by probability.

        Ranking only by P(step and its own stage), as `extract_top_k_paths` does, would drop a foothold that is
        still active while the stage has moved on to escalation. The same order is used for every variant.
        """
        lead = max(roots, key=lambda r: (sum(stage[s] for s in induced[(r, target)]), scores[r]))
        ranked = sorted(scores.items(), key=lambda kv: (kv[0] != lead, -kv[1], kv[0]))
        return [
            ReasoningPath(
                rank=k, nodes=[r, target], edges=[(r, target)], active_states={r: ["True"], target: induced[(r, target)]},
                joint_posterior_prob=round(float(s), 6), length_normalized_log_score=round(float(np.log(max(s, 1e-9)) / 2), 6),
            )
            for k, (r, s) in enumerate(ranked, 1)
        ]

    def from_belief(b: np.ndarray, stage: Dict[str, float]):
        steps = {r: dbn.active_prob(b, r) for r in roots}
        return paths_from(steps, stage), stage, steps

    def from_steps(steps: Dict[str, float]):
        return paths_from(steps, p_ml), p_ml, steps

    p_ml = dict(zip(classes, map(float, d["probs"][PREDICTOR][0][1][i])))
    belief, belief_gen = d["belief"][i].astype(float), d["belief_gen"][i].astype(float)
    return {
        "Stage_lookup": from_steps({r: sum(p_ml[s] for s in induced[(r, target)]) for r in roots}),
        "Stage_table": from_steps({r: sum(p_ml[s] * d["step_table"][s][r] for s in classes) for r in roots}),
        "Classifier_per_step": from_steps(dict(zip(roots, map(float, d["roots"][i])))),
        "DBN_alone": from_belief(belief, dbn.marginal_probs(belief, target)),
        "Guided_MC_DBN": from_belief(guide_belief(dbn, belief, target, p_ml), p_ml),
        "Guided_DBN": from_belief(guide_belief(dbn, belief_gen, target, p_ml), p_ml),
    }


def evidence_report(data: Dict, plugin, dbn, classes: List[str]) -> Dict:
    cfg = load_config()
    reasoner = ContextualGraphReasoner(dbn)
    target = plugin.target_node
    roots = [n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT]
    retriever = build_domain_retriever(plugin, dbn, cfg, ollama=OllamaClient(cfg.ollama))
    corpus = retriever.corpus.documents
    lookup = {d.doc_id: list(d.nodes) for d in corpus}
    official = {d.doc_id: str(d.reference_id).removeprefix("MITRE-").split(".")[0] for d in corpus if d.chunk_type != "canonical_card"}
    rng = np.random.default_rng(42)

    cases = []
    for org, d in data.items():
        te = d["te"]
        attack = np.flatnonzero(te["scored"] & (te[target] != "Benign"))
        noisy = np.flatnonzero(te["scored"] & (te[target] == "Benign") & (te[list(plugin.continuous_feature_specs)].sum(axis=1) > 0))
        picked = np.concatenate([attack, np.sort(rng.choice(noisy, 125, replace=False))])
        rows = te.iloc[picked].reset_index(drop=True)
        ctxs = [c for s in plugin.df_to_sequences(rows.assign(entity_id="x", t=range(len(rows))), d["disc"]).values() for c in s["contexts"]]
        for i, row, ctx in zip(picked, rows.to_dict("records"), ctxs):
            cases.append((org, i, row, ctx))

    variants = ("Context_only_RAG", "Stage_lookup", "Stage_table", "Classifier_per_step", "DBN_alone", "Guided_MC_DBN", "Guided_DBN")
    ev: Dict[str, List] = {v: [] for v in variants}
    prob: Dict[str, List] = {v: [] for v in variants[1:]}
    plan, queries = [], set()
    for org, i, row, ctx in cases:
        d = data[org]
        options = cause_variants(d, i, dbn, reasoner, classes, roots, target)
        plan.append(options)
        queries.update(retriever.build_path_query_string(o[0], ctx) for o in options.values())
        queries.add(" ".join([*(f"{k} {ctx.observations[k]}" for k in sorted(ctx.observations)), *(f"{k} {ctx.context_meta[k]}" for k in sorted(ctx.context_meta))]))
    print(f"{len(cases)} windows, {len(queries)} distinct queries", flush=True)
    retriever.prewarm_queries(sorted(queries))
    for (_, _, _, ctx), options in zip(cases, plan):
        ev["Context_only_RAG"].append(retriever.retrieve_standard(ctx, top_k_docs=10))
        for v, (paths, probs, step_probs) in options.items():
            ev[v].append(retriever.retrieve_for_paths(paths, ctx, top_k_docs=10, target_probs=probs, inactive_target_state="Benign"))
            prob[v].append([step_probs[r] for r in roots])

    is_attack = np.array([row[target] != "Benign" for _, _, row, _ in cases])
    silent = np.array([sum(row[c] for c in plugin.continuous_feature_specs) == 0 for _, _, row, _ in cases])
    truth = np.array([[row[r] == "True" for r in roots] for _, _, row, _ in cases])
    gold_path = [[row["gt_root"], target] if row["gt_root"] != "Benign" else [] for _, _, row, _ in cases]
    org_of = np.array([org for org, *_ in cases])
    out: Dict[str, Dict] = {}
    per_case: Dict[str, Dict[str, np.ndarray]] = {}
    for v in variants:
        top3 = [e[:3] for e in ev[v]]
        sub = [i for i in range(len(cases)) if is_attack[i]]
        ben = [i for i in range(len(cases)) if not is_attack[i]]
        g = ground_truth_evidence_metrics([top3[i] for i in sub], [gold_path[i] for i in sub], lookup, roots)
        b = ground_truth_evidence_metrics([top3[i] for i in ben], [gold_path[i] for i in ben], lookup, roots)
        cover = np.array([all(any(r in lookup[e.doc_id] for e in top3[i]) for r, on in zip(roots, truth[i]) if on) for i in sub])
        tech = []
        for i in sub:
            gold = {t for a in cases[i][2]["gt_attacks"].split("|") for t in TECHNIQUES[a]}
            found = {official[e.doc_id] for e in ev[v][i] if e.doc_id in official}
            tech.append(bool(gold & found))
        res = {
            "attack_step_at_1": g["gold_ev_prec_at_1"],
            "attack_all_steps_at_3": float(cover.mean()),
            "technique_hit_at_10": float(np.mean(tech)),
            "benign_playbook_at_1": b["gold_ev_prec_at_1"],
        }
        per_case[v] = {"all_steps": cover.astype(float), "technique": np.array(tech, dtype=float)}
        if v in prob:
            p = np.array(prob[v])
            pred = p[sub] >= 0.5
            exact = (pred == truth[sub]).all(axis=1)
            res["step_set_exact"] = float(exact.mean())
            res["step_set_exact_silent"] = float(exact[silent[sub]].mean())
            res["step_f1"] = {r: float(f1_score(truth[sub][:, j], pred[:, j], zero_division=0)) for j, r in enumerate(roots)}
            per_case[v]["step_set"] = exact.astype(float)
        out[v] = {k: ({a: round(x, 4) for a, x in val.items()} if isinstance(val, dict) else round(float(val), 4)) for k, val in res.items()}

    orgs = org_of[is_attack]
    tests = {}
    draws = np.random.default_rng(42).integers(0, len(ALL_SCENARIOS), size=(5000, len(ALL_SCENARIOS)))
    for other in ("Stage_lookup", "Stage_table", "Classifier_per_step", "DBN_alone"):
        for m in ("step_set", "all_steps", "technique"):
            diff = per_case["Guided_DBN"][m] - per_case[other][m]
            by_org = np.array([diff[orgs == o].mean() for o in ALL_SCENARIOS])
            lo, hi = np.percentile(by_org[draws].mean(axis=1), [2.5, 97.5])
            tests[f"{m}: guided - {other}"] = {"diff": round(float(by_org.mean()), 4), "ci95": [round(float(lo), 4), round(float(hi), 4)]}
    return {"n_attack": int(is_attack.sum()), "n_benign": int((~is_attack).sum()), "variants": out, "guided_minus": tests}


def load_data() -> Tuple[CyberAITStreamPlugin, object, List[str], Dict[str, Dict]]:
    """Test data, cached predictions and beliefs of every organization."""
    plugin = CyberAITStreamPlugin()
    dbn = plugin.build_base_dbn()
    target = plugin.target_node
    classes = list(dbn.nodes[target].states)
    data: Dict[str, Dict] = {}
    for org in ALL_SCENARIOS:
        train, val = fold(org)
        tr, va, te = load_ait_ads_stream_splits(train, (val,), (org,))
        d = data[org] = {
            "te": te, "keep": te["scored"].to_numpy(), "keep_va": va["scored"].to_numpy(),
            "disc": LeakageFreeDiscretizer().fit(tr[tr["scored"]], plugin.continuous_feature_specs),
        }
        d["y"], d["t"] = te.loc[d["keep"], target].astype(str).to_numpy(), te.loc[d["keep"], "t"].to_numpy()
        d["y_va"] = va.loc[d["keep_va"], target].astype(str).to_numpy()
        prior = tr.loc[tr["scored"], target].value_counts(normalize=True).reindex(classes).to_numpy()
        probs = d["probs"] = {"Floor_ClassPrior": [(np.tile(prior, (len(va), 1)), np.tile(prior, (len(te), 1)))]}
        for group in ("classic", "nol2", "dbn", "gru", "mc"):
            for seed in SEEDS if group in ("gru", "mc") else SEEDS[:1]:
                with np.load(CACHE / f"{org}__{group}__{seed}.npz") as z:
                    for n in z.files:
                        if n.startswith("te|"):
                            probs.setdefault(n[3:], []).append((z["va|" + n[3:]].astype(float), z[n].astype(float)))
                    if group == "mc" and seed == SEEDS[0]:
                        d["belief"] = z[f"belief|{MC}"]
                    if group == "dbn":
                        d["belief_gen"] = z[f"belief|{GEN}"]
        with np.load(CACHE / f"{org}__roots__{SEEDS[0]}.npz") as z:
            d["roots"] = z["te|roots"]
        va_idx = [classes.index(v) for v in d["y_va"]]

        def val_loss(name: str) -> float:
            p = np.clip(probs[name][0][0][d["keep_va"]], 1e-6, 1.0)
            return float(-np.log(p[np.arange(len(p)), va_idx] / p.sum(axis=1)).mean())

        d["chosen"] = min(CANDIDATES, key=val_loss)
        probs[PREDICTOR] = probs[d["chosen"]][:1]
        d["step_table"] = {
            c: {n: float((tr.loc[tr["scored"] & (tr[target] == c), n] == "True").mean()) for n in dbn.latent_nodes if n != target}
            for c in classes
        }
        gb_va, gb_te = probs[PREDICTOR][0]
        probs[ENSEMBLE] = [((gb_va + a) / 2, (gb_te + b) / 2) for a, b in probs[MC]]
    return plugin, dbn, classes, data


def episode_scores() -> Dict[str, Dict[str, float]]:
    """The same scores on the older episode data, from the cache of run_cyber_extended_baselines.py (mean over seeds)."""
    full = load_ait_ads_all_windows().sort_values(["scenario", "entity_id", "t"])
    names = {
        "Floor_WindowPosition": "classic", "Logistic_Temporal": "classic", "GBDT_Temporal": "classic",
        "RandomForest_Temporal": "classic", "Proposed_MC_CD_DBN": "mc", "GRU": "gru",
    }
    out = {}
    for name, group in names.items():
        aps, aucs = [], []
        for org in ALL_SCENARIOS:
            attack = (full.loc[full["scenario"] == org, "KillChain_Stage"] != "Benign").to_numpy()
            for seed in SEEDS if group != "classic" else SEEDS[:1]:
                with np.load(EPISODE_CACHE / f"{org}__{group}__{seed}.npz") as z:
                    score = 1 - z[name][:, 0]
                aps.append(average_precision_score(attack, score))
                aucs.append(roc_auc_score(attack, score))
        out[name] = {"mean_attack_ap": round(float(np.mean(aps)), 4), "mean_attack_auroc": round(float(np.mean(aucs)), 4)}
    late = full[full["t"] >= 30]
    out["attack_share"] = round(float((full["KillChain_Stage"] != "Benign").mean()), 4)
    out["attack_share_after_window_30"] = round(float((late["KillChain_Stage"] != "Benign").mean()), 4)
    return out


def data_facts(data: Dict, plugin, classes: List[str]) -> Dict:
    """Shares that describe the timelines: silent windows, unscored labels, overlap of the attack steps."""
    te = pd.concat([d["te"] for d in data.values()], ignore_index=True)
    silent = te[list(plugin.continuous_feature_specs)].sum(axis=1) == 0
    stage, scored = te[plugin.target_node].astype(str), te["scored"].astype(bool)
    slow = te["scenario"].eq("russellmitchell") & scored & (stage != "Benign")
    steps = [n for n in te.columns if n in ("Recon_Discovery_TA0043", "Web_Foothold_TA0001", "Cred_PrivEsc_TA0006_0004")]
    share = {
        "silent_by_stage": {c: float(silent[scored & (stage == c)].mean()) for c in classes},
        "silent_unscored": float(silent[~scored].mean()),
        "steps_active_by_stage": {c: {n: float((te.loc[scored & (stage == c), n] == "True").mean()) for n in steps} for c in classes[1:]},
        "russellmitchell_network_scan_share": float(te.loc[slow, "gt_attacks"].eq("network_scans").mean()),
        "russellmitchell_network_scan_silent": float(silent[slow & te["gt_attacks"].eq("network_scans")].mean()),
    }
    share = {k: ({a: ({n: round(z, 4) for n, z in x.items()} if isinstance(x, dict) else round(x, 4)) for a, x in v.items()} if isinstance(v, dict) else round(v, 4)) for k, v in share.items()}
    return {"windows_by_stage": {c: int((scored & (stage == c)).sum()) for c in classes}, **share}


def main() -> None:
    t0 = time.time()
    plugin, dbn, classes, data = load_data()

    report = {
        "windows": int(sum(len(d["te"]) for d in data.values())),
        "scored_windows": int(sum(d["keep"].sum() for d in data.values())),
        "attack_windows": int(sum((d["y"] != "Benign").sum() for d in data.values())),
        "data": data_facts(data, plugin, classes),
        "false_alarm_budget_windows_per_day": FALSE_ALARM_BUDGET,
        "chosen_predictor": {org: d["chosen"] for org, d in data.items()},
        "prediction": prediction_report(data, classes),
    }
    if (EPISODE_CACHE / f"{ALL_SCENARIOS[0]}__classic__{SEEDS[0]}.npz").exists():
        report["episode_data"] = episode_scores()
        print("episode data:", json.dumps(report["episode_data"], indent=1))
    pr = report["prediction"]
    print("chosen on validation:", report["chosen_predictor"])
    print(f"{report['windows']} windows, {report['scored_windows']} scored, {report['attack_windows']} attack")
    print(f"{'method':24}{'AP':>7}{'pooled':>7}{'F1arg':>7}{'F1bud':>7}{'ECE':>7}{'recall':>7}{'FW/d':>7}{'FA/d':>7}{'found':>7}{'delay':>7}  stage AP | minus predictor")
    for n, m in sorted(pr["methods"].items(), key=lambda kv: -kv[1]["mean_attack_ap"]):
        c = pr["ap_minus_predictor"].get(n)
        print(
            f"{n:24}" + "".join(f"{m[k]:7.3f}" for k in ("mean_attack_ap", "pooled_attack_ap", "macro_f1_argmax", "macro_f1_at_budget", "ece", "window_recall"))
            + f"{m['false_windows_per_day']:7.1f}{m['false_alarms_per_day']:7.1f}{m['incidents_detected']:5.1f}/{m['incidents']:.0f}{m['median_delay_minutes'] if m['median_delay_minutes'] is not None else float('nan'):7.1f}  "
            + " ".join(f"{v:.2f}" for v in m["stage_ap"].values()) + (f" | {c['diff']:+.3f} {c['ci95']} wins {c['wins']}/8" if c else "")
        )
    report["evidence"] = evidence_report(data, plugin, dbn, classes)
    for v, m in report["evidence"]["variants"].items():
        print(f"{v:22}", {k: x for k, x in m.items()})
    for k, x in report["evidence"]["guided_minus"].items():
        print(f"{k:44}{x['diff']:+.3f} {x['ci95']}")
    OUT.write_text(json.dumps(report, indent=2, allow_nan=False), encoding="utf-8")
    print(f"Saved {OUT} ({time.time() - t0:.0f}s)")


if __name__ == "__main__":
    main()
