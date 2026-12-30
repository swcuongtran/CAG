"""Live LLM triage notes on the continuous AIT-ADS timelines (Ollama, llama3.1:8b, temperature 0).

80 windows: 20 per stage, drawn at random across the 8 organizations; benign windows contain at least one alert.
Four systems see the same history summary, and the same checks apply to all of them:
  LLM_only, Standard_RAG (the LLM predicts), Predictor_RAG (classifier + stage lookup), Guided_DBN (classifier +
  causal graph). A note counts as valid when the stage is right, a playbook of the true attack step (or the benign
  playbook) is among the 3 documents, and no number or identifier in the text is unsupported. It is complete when it
also states exactly the attack steps that are active. All systems are asked for these steps.
Results are saved after every window, so an interrupted run continues.
"""

from __future__ import annotations

import json
import re
import sys
import time
from pathlib import Path
from typing import Dict, List

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from cadbn.config import load_config
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import NodeRole
from cadbn.evaluation.llm_eval import _parse_llm_json_prediction, audit_explanation_faithfulness, stated_steps
from cadbn.llm.ollama_client import CLASSIFIER_VERBALIZER_SYSTEM_PROMPT, OllamaClient
from cadbn.rag.retriever import build_domain_retriever
from run_ait_stream_report import cause_variants, load_data
from run_cyber_llm_eval import exact_mcnemar_p, wilson_ci95

OUT = Path("outputs/ait_stream_llm_eval.json")
PER_STAGE = 20
SYSTEMS = ("LLM_only", "Standard_RAG", "Predictor_RAG", "Guided_DBN")
TECHNIQUE_RE = re.compile(r"\bT\d{4}(?:\.\d{3})?\b")
STEP_LABELS = {
    "Recon_Discovery_TA0043": "Reconnaissance",
    "Web_Foothold_TA0001": "Web foothold",
    "Cred_PrivEsc_TA0006_0004": "Credential access and privilege escalation",
}
STEPS_RULE = (
    "\n5. Right after the predicted state, write one line that starts with 'Active attack steps:' and repeats every step of "
    "active_attack_steps with its probability, or 'none' if the list is empty. This line is mandatory."
)


def history(te, i: int, channels: List[str]) -> Dict[str, Dict[str, float]]:
    """Counts now and over the last 10 minutes and hour, and minutes since the last alert (at most 4 hours)."""
    past = te.iloc[max(0, i - 479) : i + 1]
    out = {}
    for c in channels:
        v = past[c].to_numpy(dtype=float)
        hit = np.flatnonzero(v > 0)
        out[c.removesuffix("_raw")] = {
            "now": round(float(v[-1]), 1),
            "last_10_min": round(float(v[-20:].sum()), 1),
            "last_60_min": round(float(v[-120:].sum()), 1),
            "minutes_since_last": round((len(v) - 1 - hit[-1]) / 2, 1) if len(hit) else None,
        }
    return out


def numbers(obj) -> List[float]:
    if isinstance(obj, dict):
        return [x for v in obj.values() for x in numbers(v)]
    if isinstance(obj, (list, tuple)):
        return [x for v in obj for x in numbers(v)]
    return [float(obj)] if isinstance(obj, (int, float)) and not isinstance(obj, bool) else []


def main() -> None:
    t0 = time.time()
    cfg = load_config()
    cfg.ollama.offline_fallback = False
    cfg.ollama.num_predict = 400
    ollama = OllamaClient(cfg.ollama)
    if not ollama.is_model_ready():
        raise RuntimeError(f"{ollama.model_name} is not available in Ollama")
    plugin, dbn, classes, data = load_data()
    target, channels = plugin.target_node, list(plugin.continuous_feature_specs)
    roots = [n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT]
    reasoner = ContextualGraphReasoner(dbn)
    retriever = build_domain_retriever(plugin, dbn, cfg, ollama=ollama)
    lookup = {d.doc_id: set(d.nodes) for d in retriever.corpus.documents}

    rng, picked = np.random.default_rng(42), []
    for stage in classes:
        pool = []
        for org, d in data.items():
            te = d["te"]
            mask = te["scored"] & (te[target] == stage)
            if stage == "Benign":
                mask &= te[channels].sum(axis=1) > 0
            pool += [(org, int(i)) for i in np.flatnonzero(mask)]
        picked += [pool[k] for k in sorted(rng.choice(len(pool), PER_STAGE, replace=False))]

    cases = []
    for org, i in picked:
        d = data[org]
        row = d["te"].iloc[[i]].reset_index(drop=True)
        ctx = plugin.df_to_sequences(row, d["disc"])[org]["contexts"][0]
        cases.append((org, i, row.iloc[0], ctx, cause_variants(d, i, dbn, reasoner, classes, roots, target)))
    queries = {retriever.build_path_query_string(v[n][0], c) for _, _, _, c, v in cases for n in ("Stage_lookup", "Guided_DBN")}
    retriever.prewarm_queries(sorted(queries))
    evidence = [
        {
            "Standard_RAG": retriever.retrieve_standard(ctx, top_k_docs=3),
            **{
                system: retriever.retrieve_for_paths(v[n][0], ctx, top_k_docs=3, target_probs=v[n][1], inactive_target_state="Benign")
                for system, n in (("Predictor_RAG", "Stage_lookup"), ("Guided_DBN", "Guided_DBN"))
            },
        }
        for _, _, _, ctx, v in cases
    ]

    ask = (
        "You are a security analyst triaging alerts of one enterprise network. Decide the current attack stage from the "
        f"alert history. The stages are exactly: {classes}. An attack may continue without new alerts. Respond only with "
        "JSON: predicted_state, probabilities (one number per stage, sum 1), cited_references (list of reference_id strings"
        " from the documents, empty if there are none), active_attack_steps (list of the attack steps that are still active now, chosen "
        f"from {list(STEP_LABELS.values())}, empty if there is no attack), explanation (2-4 sentences based only on the input)."
    )
    done = {}
    if OUT.exists():
        done = {(r["org"], r["i"]): r for r in json.loads(OUT.read_text(encoding="utf-8")).get("cases", [])}
    records = []
    for k, ((org, i, row, ctx, variants), evs) in enumerate(zip(cases, evidence), 1):
        if (org, i) in done:
            records.append(done[(org, i)])
            continue
        truth = str(row[target])
        steps = [r for r in roots if row[r] == "True"]
        base = {
            "observations_now": ctx.observations,
            "context": ctx.context_meta,
            "alert_history": history(data[org]["te"], i, channels),
        }
        rec = {"org": org, "i": i, "stage": truth, "steps": steps, "systems": {}}
        for system in SYSTEMS:
            docs = evs.get(system, [])
            shown = [{"reference_id": e.reference_id, "title": e.title} for e in docs]
            payload = dict(base)
            refs: List[str] = []
            if system in ("LLM_only", "Standard_RAG"):
                if docs:
                    payload["documents"] = [{**s, "text": e.snippet[:600]} for s, e in zip(shown, docs)]
                raw = ollama.generate(json.dumps(payload, indent=1), system_prompt=ask, json_mode=True)
                pred, probs, text, refs = _parse_llm_json_prediction(raw, classes)
                try:
                    listed = json.loads(raw).get("active_attack_steps") or []
                except (json.JSONDecodeError, AttributeError):
                    listed = []
                stated = {r for r, label in STEP_LABELS.items() if label.lower() in json.dumps(listed).lower()}
            else:
                _, probs, by_step = variants["Stage_lookup" if system == "Predictor_RAG" else "Guided_DBN"]
                pred = max(probs, key=probs.get)
                payload |= {
                    "predicted_state": pred,
                    "state_probabilities": {c: round(p, 3) for c, p in probs.items()},
                    "retrieved_playbooks": [{**s, "verdict": e.verdict} for s, e in zip(shown, docs)],
                }
                payload["active_attack_steps"] = [
                    {"step": STEP_LABELS[r], "probability": round(p, 3)} for r, p in by_step.items() if p >= 0.5
                ]
                text = ollama.generate(
                    f"Verbalize the following triage result strictly following all rules:\n{json.dumps(payload, indent=1)}",
                    system_prompt=CLASSIFIER_VERBALIZER_SYSTEM_PROMPT + STEPS_RULE,
                )
                stated = stated_steps(text, STEP_LABELS)
            nums = {f"n{j}": x for j, x in enumerate([*numbers(payload), *probs.values()])}
            audit = audit_explanation_faithfulness(
                text, ctx.model_copy(update={"raw_features": nums}), allowed_refs=[e.reference_id or e.doc_id for e in docs],
                cited_refs_explicit=refs, evidence=docs, domain=plugin.name,
            )
            known = set(TECHNIQUE_RE.findall(json.dumps(payload) + " ".join(e.snippet for e in docs)))
            invented = [t for t in TECHNIQUE_RE.findall(text) if t not in known]
            grounded = audit["has_hallucination"] == 0 and not invented
            covered = set().union(*(lookup[e.doc_id] for e in docs)) if docs else set()
            right_doc = (
                any(not lookup[e.doc_id] & set(roots) for e in docs) if truth == "Benign" else str(row["gt_root"]) in covered
            )
            valid = bool(pred == truth and right_doc and grounded)
            rec["systems"][system] = {
                "pred": pred, "p_true": round(float(probs[truth]), 4), "right_doc": right_doc, "grounded": grounded,
                "steps_stated": sorted(stated) if stated is not None else None, "steps_exact": stated == set(steps),
                "all_steps_covered": all(r in covered for r in steps) if steps else None,
                "valid": valid, "complete": valid and stated == set(steps), "text": text,
            }
        records.append(rec)
        OUT.write_text(json.dumps({"cases": records}, indent=1), encoding="utf-8")
        if k % 5 == 0:
            print(f"[{k}/{len(cases)}] {time.time() - t0:.0f}s", flush=True)

    summary = {}
    for s in SYSTEMS:
        rows = [(r, r["systems"][s]) for r in records]
        valid = sum(x["valid"] for _, x in rows)
        attack = [x for r, x in rows if r["stage"] != "Benign"]
        summary[s] = {
            "stage_accuracy": round(float(np.mean([x["pred"] == r["stage"] for r, x in rows])), 4),
            "accuracy_by_stage": {c: round(float(np.mean([x["pred"] == c for r, x in rows if r["stage"] == c])), 4) for c in classes},
            "right_document_at_3": round(float(np.mean([x["right_doc"] for _, x in rows])), 4),
            "unsupported_text_rate": round(float(np.mean([not x["grounded"] for _, x in rows])), 4),
            "all_steps_covered": round(float(np.mean([x["all_steps_covered"] for x in attack])), 4),
            "steps_exact": round(float(np.mean([x["steps_exact"] for _, x in rows])), 4),
            "steps_exact_attack": round(float(np.mean([x["steps_exact"] for x in attack])), 4),
            "no_steps_line": sum(x["steps_stated"] is None for _, x in rows),
            "complete_rate": round(float(np.mean([x["complete"] for _, x in rows])), 4),
            "complete_ci95": list(wilson_ci95(sum(x["complete"] for _, x in rows), len(rows))),
            "valid_rate": round(valid / len(rows), 4),
            "valid_ci95": list(wilson_ci95(valid, len(rows))),
        }
        print(s, summary[s])

    def compare(a: str, b: str, key: str) -> Dict:
        pairs = [(r["systems"][a][key], r["systems"][b][key]) for r in records if r["systems"][a][key] is not None]
        res = exact_mcnemar_p([int(x) for x, _ in pairs], [int(y) for _, y in pairs])
        return {"first_only": res["mc_only_correct"], "second_only": res["competitor_only_correct"], "p": res["p_two_sided"]}

    tests = {
        f"{key}: Guided_DBN vs {b}": compare("Guided_DBN", b, key)
        for key in ("valid", "complete", "steps_exact", "all_steps_covered")
        for b in SYSTEMS[:3]
    }
    print(json.dumps(tests, indent=1))
    OUT.write_text(
        json.dumps({"model": ollama.model_name, "n": len(records), "summary": summary, "mcnemar": tests, "cases": records}, indent=1),
        encoding="utf-8",
    )
    print(f"Saved {OUT} ({time.time() - t0:.0f}s)")


if __name__ == "__main__":
    main()
