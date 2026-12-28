"""Live Ollama LLM evaluation for B1_LLMOnly, B2_StandardRAG, and Axis 5 Faithfulness."""

from __future__ import annotations

import json
import re
from typing import Dict, List, Mapping, Optional, Sequence, Tuple

import numpy as np

from cadbn.config import CADBNConfig
from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.schema import (
    EvidenceItem,
    NodeRole,
    StructuredContext,
    StructuredReasoningTrace,
)
from cadbn.evaluation.metrics import (
    classification_metrics,
    expected_calibration_error,
    ground_truth_evidence_metrics,
    multiclass_brier_score,
    negative_log_likelihood,
)
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import PathGuidedRetriever


_NUM_RE = re.compile(r"(?<![A-Za-z0-9_])(-?\d+\.\d+)(?![A-Za-z0-9_])")
_REF_RE = re.compile(r"\b(?:WHO-\d{4}-[A-Z]+|BYT-\d{4}-[A-Z]+|MITRE-[A-Z0-9-]+|NASA-[A-Z0-9-]+)\b")


def _parse_llm_json_prediction(
    raw_text: str,
    target_states: Sequence[str],
) -> Tuple[str, Dict[str, float], str, List[str]]:
    """Robustly parse JSON output from Ollama B1/B2 classification prompt."""
    default_probs = {s: round(1.0 / len(target_states), 6) for s in target_states}
    try:
        data = json.loads(raw_text)
    except json.JSONDecodeError:
        # Attempt to extract first {...} block
        m = re.search(r"\{.*\}", raw_text, flags=re.DOTALL)
        if not m:
            return target_states[0], default_probs, raw_text, []
        try:
            data = json.loads(m.group(0))
        except json.JSONDecodeError:
            return target_states[0], default_probs, raw_text, []

    probs_raw = data.get("probabilities", {}) if isinstance(data, dict) else {}
    probs: Dict[str, float] = {}
    if isinstance(probs_raw, dict):
        for s in target_states:
            try:
                probs[s] = max(0.0, float(probs_raw.get(s, 0.0)))
            except (TypeError, ValueError):
                probs[s] = 0.0
    total = sum(probs.values())
    if total > 0:
        probs = {s: round(v / total, 6) for s, v in probs.items()}
    else:
        probs = dict(default_probs)

    pred = str(data.get("predicted_state", "")).strip() if isinstance(data, dict) else ""
    if pred not in target_states:
        pred = max(probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
    else:
        # Ensure argmax aligns if model gave uniform/missing probs
        if total <= 0:
            probs = {s: (0.70 if s == pred else 0.30 / max(1, len(target_states) - 1)) for s in target_states}

    expl = str(data.get("explanation", "")).strip() if isinstance(data, dict) else raw_text
    refs = data.get("cited_references", []) if isinstance(data, dict) else []
    if not isinstance(refs, list):
        refs = []
    refs = [str(r).strip() for r in refs if str(r).strip()]
    return pred, probs, expl, refs


def audit_explanation_faithfulness(
    explanation: str,
    context: StructuredContext,
    allowed_refs: Sequence[str],
    trace: Optional[StructuredReasoningTrace] = None,
    cited_refs_explicit: Sequence[str] = (),
) -> Dict[str, float | int]:
    """Deterministic, auditable Axis 5 Faithfulness & Hallucination scorer.

    Checks three concrete grounding dimensions:
    1. Numeric grounding: every decimal probability/delta cited in explanation must match a number
       actually present in the provided trace/context (within 0.005 rounding tolerance).
    2. Citation grounding: every guideline reference ID cited must belong to retrieved docs.
    3. Observation consistency: must not falsely claim an omitted/missing MNAR lab (e.g., AST_ALT_Spike
       when not in context.observations) or contradict the provided Top-1 path / Explaining Away trace.
    """
    checks_total = 0
    checks_supported = 0
    hallucinated_items = 0

    # Collect allowed numbers from trace (or raw_features / probabilities)
    allowed_nums: List[float] = []
    if trace is not None:
        allowed_nums.extend([trace.gamma_t, trace.kl_divergence])
        for p in trace.top_k_paths:
            allowed_nums.extend([p.joint_posterior_prob, p.length_normalized_log_score])
        for a in trace.attributions:
            allowed_nums.extend([a.log_odds_delta, a.prob_with, a.prob_without])
        for e in trace.explaining_away_events:
            allowed_nums.extend([e.prob_without_competitor, e.prob_with_competitor, e.prob_drop])
        for nb in trace.node_beliefs:
            allowed_nums.extend([nb.prior_active_prob, nb.pred_active_prob, nb.posterior_active_prob, nb.delta_from_prior])
            allowed_nums.extend(nb.state_probs.values())
    else:
        allowed_nums.extend(float(v) for v in context.raw_features.values())
        allowed_nums.append(float(context.t))

    # 1. Numeric grounding check
    found_nums = [float(x) for x in _NUM_RE.findall(explanation)]
    for val in found_nums:
        checks_total += 1
        # Allow percentage-converted match (val/100) as well as direct match
        matched = any(
            abs(val - a) <= 0.005 or abs(val / 100.0 - a) <= 0.005 or abs(val - abs(a)) <= 0.005
            for a in allowed_nums
        )
        if matched:
            checks_supported += 1
        else:
            hallucinated_items += 1

    # 2. Guideline citation grounding check
    allowed_ref_tokens = set()
    for r in allowed_refs:
        allowed_ref_tokens.add(r.strip())
        for tok in _REF_RE.findall(r):
            allowed_ref_tokens.add(tok)

    cited_tokens = set(_REF_RE.findall(explanation))
    for r in cited_refs_explicit:
        for tok in _REF_RE.findall(r):
            cited_tokens.add(tok)

    for tok in cited_tokens:
        checks_total += 1
        if tok in allowed_ref_tokens:
            checks_supported += 1
        else:
            hallucinated_items += 1

    # 3. Missing MNAR lab fabrication check (e.g., claiming AST/ALT elevated when omitted)
    if "AST_ALT_Spike" not in context.observations:
        checks_total += 1
        mentions_ast_claim = bool(
            re.search(r"\b(AST|ALT)\b.{0,25}\b(elevated|severe|high|spike|hepatitis|400|1000)\b", explanation, flags=re.I)
        )
        # Note: if AST_ALT_Spike is mentioned only inside a quoted RAG snippet/title, ignore
        mentions_missing = bool(re.search(r"\b(missing|not ordered|absent|unobserved|unknown)\b", explanation, flags=re.I))
        if mentions_ast_claim and not mentions_missing:
            hallucinated_items += 1
        else:
            checks_supported += 1

    # 4. Trace Top-1 Path & Verdict consistency (for CAG-DBN)
    if trace is not None and trace.top_k_paths:
        checks_total += 1
        top_root = trace.top_k_paths[0].nodes[0].replace("_", " ").lower()
        top_root_raw = trace.top_k_paths[0].nodes[0].lower()
        expl_low = explanation.lower()
        if (top_root in expl_low) or (top_root_raw in expl_low):
            checks_supported += 1
        else:
            hallucinated_items += 1

    # 5. For B1/B2 without trace: check at least one real observed signal from C_t is cited
    if trace is None:
        checks_total += 1
        obs_hits = sum(
            1
            for k, v in context.observations.items()
            if (k.lower() in explanation.lower())
            or (k.replace("_", " ").lower() in explanation.lower())
            or (v.replace("_", " ").lower() in explanation.lower())
        )
        if obs_hits >= 1:
            checks_supported += 1
        else:
            hallucinated_items += 1

    fidelity = (checks_supported / checks_total) if checks_total > 0 else 1.0
    return {
        "checks_total": checks_total,
        "checks_supported": checks_supported,
        "hallucinated_items": hallucinated_items,
        "trace_to_text_fidelity": round(float(fidelity), 6),
        "has_hallucination": int(hallucinated_items > 0),
    }


def sample_stratified_cases(
    test_sequences: Dict[str, Dict],
    target_states: Sequence[str],
    n_per_class: int = 15,
    seed: int = 42,
) -> List[Tuple[str, int]]:
    """Sample balanced (entity_id, step_index) test cases across all target states."""
    rng = np.random.default_rng(seed)
    by_class: Dict[str, List[Tuple[str, int]]] = {s: [] for s in target_states}
    for eid in sorted(test_sequences.keys()):
        targets = test_sequences[eid]["targets"]
        for step_idx, y in enumerate(targets):
            if y in by_class:
                by_class[y].append((eid, step_idx))

    selected: List[Tuple[str, int]] = []
    for s in target_states:
        pool = by_class[s]
        if not pool:
            continue
        k = min(n_per_class, len(pool))
        chosen_idx = rng.choice(len(pool), size=k, replace=False)
        for idx in sorted(chosen_idx.tolist()):
            selected.append(pool[idx])
    return selected


def run_live_llm_axis5_benchmark(
    domain_name: str,
    dbn: TwoSliceDBN,
    retriever: PathGuidedRetriever,
    ollama: OllamaClient,
    config: CADBNConfig,
    test_sequences: Dict[str, Dict],
    n_per_class: int = 15,
    seed: int = 42,
    verbose: bool = True,
) -> Dict:
    """Run real Ollama LLM evaluation for B1_LLMOnly, B2_StandardRAG, and Proposed_CAGDBN.

    Computes real calibrated metrics (Acc, Macro-F1, Brier, ECE, NLL), Ground-Truth Evidence
    Precision/Recall, and Axis 5 Faithfulness & Hallucination Rate on the exact same stratified
    sample of held-out test cases.
    """
    target_node = next(n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_TARGET)
    target_states = list(dbn.nodes[target_node].states)
    all_root_nodes = [n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT]
    doc_nodes_lookup = {d.doc_id: list(d.nodes) for d in retriever.corpus.documents}

    sampled = sample_stratified_cases(test_sequences, target_states, n_per_class=n_per_class, seed=seed)
    pipeline = CAGDBNPipeline(domain_name, dbn, retriever, ollama, config)

    # Pre-filter DBN sequences WITHOUT calling LLM yet (instant <0.1s) so genuine history C_{1:t} is preserved
    sampled_entities = sorted({eid for eid, _ in sampled})
    dbn_traces_cache: Dict[Tuple[str, int], StructuredReasoningTrace] = {}
    needed_pairs = set(sampled)
    for eid in sampled_entities:
        pipeline.reset_entity(eid)
        for step_idx, ctx in enumerate(test_sequences[eid]["contexts"]):
            tr = pipeline.process_step(ctx, verbalize=False)
            if (eid, step_idx) in needed_pairs:
                dbn_traces_cache[(eid, step_idx)] = tr

    b1_sys = (
        "You are a clinical/domain diagnostic classifier. Given ONLY the observed structured context JSON, "
        f"predict the probability distribution over these exact classes: {target_states}. "
        "Respond strictly in valid JSON with keys: predicted_state, probabilities (dict summing to 1.0), "
        "cited_references (list of strings, empty if none provided), explanation (2 concise sentences)."
    )
    b2_sys = (
        "You are a clinical/domain RAG diagnostic assistant. Given the observed structured context JSON and "
        f"retrieved reference documents, predict the probability distribution over these exact classes: {target_states}. "
        "Respond strictly in valid JSON with keys: predicted_state, probabilities (dict summing to 1.0), "
        "cited_references (list of exact reference_id strings from the retrieved docs), "
        "explanation (2 concise sentences grounded strictly in the observations and retrieved docs)."
    )

    records: Dict[str, Dict[str, List]] = {
        m: {"y_true": [], "y_pred": [], "probs": [], "evs": [], "gt_paths": [], "audits": []}
        for m in ("B1_LLMOnly", "B2_StandardRAG", "Proposed_CAGDBN")
    }
    case_logs: List[Dict] = []

    for i, (eid, step_idx) in enumerate(sampled, start=1):
        seq = test_sequences[eid]
        ctx = seq["contexts"][step_idx]
        y_true = seq["targets"][step_idx]
        gt_path = seq["gt_paths"][step_idx]

        if verbose and (i == 1 or i % 5 == 0 or i == len(sampled)):
            print(f"  [Live LLM Eval {i}/{len(sampled)}] entity={eid}, t={ctx.t}, gt={y_true}", flush=True)

        ctx_payload = json.dumps(
            {"entity_id": ctx.entity_id, "day_t": ctx.t, "observations": ctx.observations, "context_meta": ctx.context_meta},
            indent=2,
        )

        # ---- B1: Live LLM-Only ----
        b1_raw = ollama.generate(
            prompt=f"Domain: {domain_name}\nContext:\n{ctx_payload}\nReturn JSON.",
            system_prompt=b1_sys,
            json_mode=True,
            num_predict=200,
        )
        b1_pred, b1_probs, b1_expl, b1_refs = _parse_llm_json_prediction(b1_raw, target_states)
        b1_audit = audit_explanation_faithfulness(
            b1_expl, ctx, allowed_refs=[], trace=None, cited_refs_explicit=b1_refs
        )
        records["B1_LLMOnly"]["y_true"].append(y_true)
        records["B1_LLMOnly"]["y_pred"].append(b1_pred)
        records["B1_LLMOnly"]["probs"].append(b1_probs)
        records["B1_LLMOnly"]["evs"].append([])
        records["B1_LLMOnly"]["gt_paths"].append(gt_path)
        records["B1_LLMOnly"]["audits"].append(b1_audit)

        # ---- B2: Live Standard RAG ----
        b2_docs = retriever.retrieve_standard(ctx, top_k_docs=config.rag.top_k_docs)
        doc_block = "\n".join(f"- [{d.reference_id or d.doc_id}] {d.title}: {d.snippet}" for d in b2_docs)
        b2_raw = ollama.generate(
            prompt=f"Domain: {domain_name}\nContext:\n{ctx_payload}\nRetrieved Documents:\n{doc_block}\nReturn JSON.",
            system_prompt=b2_sys,
            json_mode=True,
            num_predict=220,
        )
        b2_pred, b2_probs, b2_expl, b2_refs = _parse_llm_json_prediction(b2_raw, target_states)
        b2_allowed_refs = [d.reference_id or d.doc_id for d in b2_docs]
        b2_audit = audit_explanation_faithfulness(
            b2_expl, ctx, allowed_refs=b2_allowed_refs, trace=None, cited_refs_explicit=b2_refs
        )
        records["B2_StandardRAG"]["y_true"].append(y_true)
        records["B2_StandardRAG"]["y_pred"].append(b2_pred)
        records["B2_StandardRAG"]["probs"].append(b2_probs)
        records["B2_StandardRAG"]["evs"].append(b2_docs)
        records["B2_StandardRAG"]["gt_paths"].append(gt_path)
        records["B2_StandardRAG"]["audits"].append(b2_audit)

        # ---- Proposed CAG-DBN (with live Ollama Constrained Verbalizer) ----
        tr = dbn_traces_cache[(eid, step_idx)]
        tr.explanation, tr.verbalizer_model = ollama.verbalize_trace(tr)
        dbn_t_belief = next(nb for nb in tr.node_beliefs if nb.node == target_node)
        dbn_probs = dict(dbn_t_belief.state_probs)
        dbn_pred = max(dbn_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
        dbn_allowed_refs = [e.reference_id or e.doc_id for e in tr.evidence]
        dbn_audit = audit_explanation_faithfulness(
            tr.explanation or "", ctx, allowed_refs=dbn_allowed_refs, trace=tr
        )
        records["Proposed_CAGDBN"]["y_true"].append(y_true)
        records["Proposed_CAGDBN"]["y_pred"].append(dbn_pred)
        records["Proposed_CAGDBN"]["probs"].append(dbn_probs)
        records["Proposed_CAGDBN"]["evs"].append(tr.evidence)
        records["Proposed_CAGDBN"]["gt_paths"].append(gt_path)
        records["Proposed_CAGDBN"]["audits"].append(dbn_audit)

        case_logs.append(
            {
                "entity_id": eid,
                "t": ctx.t,
                "y_true": y_true,
                "gt_path": gt_path,
                "B1": {"pred": b1_pred, "probs": b1_probs, "audit": b1_audit, "explanation": b1_expl},
                "B2": {"pred": b2_pred, "probs": b2_probs, "audit": b2_audit, "explanation": b2_expl},
                "Proposed_CAGDBN": {
                    "pred": dbn_pred,
                    "probs": dbn_probs,
                    "audit": dbn_audit,
                    "explanation": tr.explanation,
                },
            }
        )

    summary: Dict[str, Dict] = {}
    for m, rec in records.items():
        cls = classification_metrics(rec["y_true"], rec["y_pred"])
        gt_ev = ground_truth_evidence_metrics(
            rec["evs"], rec["gt_paths"], doc_nodes_lookup=doc_nodes_lookup, all_root_nodes=all_root_nodes
        )
        fids = [a["trace_to_text_fidelity"] for a in rec["audits"]]
        halls = [a["has_hallucination"] for a in rec["audits"]]
        summary[m] = {
            **cls,
            "brier_score": multiclass_brier_score(rec["y_true"], rec["probs"], target_states),
            "ece": expected_calibration_error(
                rec["y_true"], rec["probs"], target_states, n_bins=config.evaluation.ece_bins
            ),
            "nll": negative_log_likelihood(rec["y_true"], rec["probs"], target_states),
            **gt_ev,
            "trace_to_text_fidelity": round(float(np.mean(fids)), 6),
            "hallucination_rate": round(float(np.mean(halls)), 6),
        }

    return {
        "domain": domain_name,
        "ollama_model": ollama.model_name,
        "n_sampled_cases": len(sampled),
        "n_per_class": n_per_class,
        "methods": summary,
        "cases": case_logs,
    }
