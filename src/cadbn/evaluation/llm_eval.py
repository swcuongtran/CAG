"""Live Ollama LLM evaluation for B1_LLMOnly, B2_StandardRAG, and Axis 5 Faithfulness."""

from __future__ import annotations

import json
import re
import unicodedata
from typing import Dict, List, Mapping, Optional, Sequence, Set, Tuple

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


# A decimal number, optionally a percentage. Dotted section numbers such as 2.1.1.2 are not decimals.
_NUM_RE = re.compile(r"(?<![\w.])(-?\d+\.\d+)(?!\w|\.\d)(\s*(?:%|percent\b))?")
# Numbers in source text, where Vietnamese guidelines also write decimals with a comma (0,9%).
_SOURCE_NUM_RE = re.compile(r"(?<![\w.,])\d+(?:\.\d+|,\d{1,2})(?![\w]|[.,]\d)")
_DOC_ID_RE = re.compile(
    r"\b(?:(?:WHO|BYT|MOH|PAHO|CDC|MITRE|NIST|NASA|FAA|CWE)-[A-Za-z0-9]+(?:-[A-Za-z0-9.]+)*"
    r"|T\d{4}(?:\.\d{3})?|TA\d{4}|M\d{4})\b"
)
_SECTION_RE = re.compile(r"(?:\b(?:M[ụu]c|Section|Sec\.)|§)\s*(\d+(?:\.\d+)*)", re.IGNORECASE)
_APPENDIX_RE = re.compile(r"\b(?:Phụ lục|Appendix)\s*(\d+)", re.IGNORECASE)
_SEVERE = r"(?:elevated|severe|high|raised|increased|spike|hepatitis|400|1000)"
_AST_CLAIM_RE = re.compile(
    rf"\b(?:AST|ALT)\b.{{0,25}}?(?<![A-Za-z]){_SEVERE}(?![A-Za-z])"
    r"|\b(?:elevated|severe|high|raised|increased)\s+(?:serum\s+|levels?\s+of\s+)?(?:AST|ALT)\b",
    re.IGNORECASE,
)
_AST_MISSING_RE = re.compile(
    r"\b(?:missing|absent|unobserved|unmeasured|unavailable|not (?:been )?(?:ordered|measured|observed|available|tested)"
    r"|(?:is|are|was|were|remains?|status|levels?) unknown)\b",
    re.IGNORECASE,
)


def _citation_tokens(text: str) -> Set[str]:
    """Atomic guideline citations in a text: document IDs, section numbers and appendix numbers."""
    text = unicodedata.normalize("NFC", text)
    tokens = {m.upper() for m in _DOC_ID_RE.findall(text)}
    tokens |= {f"section {m}" for m in _SECTION_RE.findall(text)}
    tokens |= {f"appendix {m}" for m in _APPENDIX_RE.findall(text)}
    return tokens


def _is_supported_citation(token: str, allowed: Set[str]) -> bool:
    """Exact match, or a shortened document ID (BYT-3848 for BYT-3848-2026)."""
    return token in allowed or any(a.startswith(token + "-") for a in allowed)


def stated_steps(text: str, labels: Mapping[str, str]) -> Optional[Set[str]]:
    """Attack steps on the 'Active attack steps' line (or in the bullets right after it); None if there is no such line."""
    m = re.search(r"active attack steps\W*(.*)", text, flags=re.IGNORECASE | re.DOTALL)
    if not m:
        return None
    lines = [ln.strip() for ln in m.group(1).split("\n") if ln.strip()]
    if not lines or re.search(r":\W*$", lines[0]):  # nothing written, the next heading follows
        return set()
    kept = lines[:1]
    for ln in lines[1:]:
        if not re.match(r"[-*•]\s", ln):
            break
        kept.append(ln)
    segment = " ".join(kept).lower()
    return {k for k, label in labels.items() if label.lower() in segment}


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
    evidence: Sequence[EvidenceItem] = (),
    domain: str = "med_dengue",
) -> Dict[str, float | int]:
    """Deterministic, auditable Axis 5 Faithfulness & Hallucination scorer.

    Only claims that are present in the text are checked; omitting something is never penalized:
    1. Numbers: every decimal must match a number in the trace/context within 0.005, or appear in the
       retrieved guidelines. Only values written as percentages are also compared after dividing by 100.
    2. Citations: every cited guideline ID, section or appendix must belong to the retrieved documents.
    3. Unmeasured labs: AST/ALT must not be called abnormal when it was not measured.

    `evidence` holds the documents shown to the LLM when there is no trace to carry them. `domain` says which
    domain-specific checks apply (3 is dengue only) and is likewise used only without a trace.
    """
    checks_total = 0
    checks_supported = 0
    hallucinated_items = 0

    docs = [*evidence, *(trace.evidence if trace is not None else [])]
    source_texts = [f"{d.title} {d.snippet} {d.verdict_reason}" for d in docs]

    # Collect allowed numbers from trace (or raw_features / probabilities) and the retrieved documents
    allowed_nums: List[float] = [
        float(m.replace(",", ".")) for text in source_texts for m in _SOURCE_NUM_RE.findall(text)
    ]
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
        if trace.disagreement is not None:
            allowed_nums.append(trace.disagreement.js_divergence)
            allowed_nums.extend(trace.disagreement.dbn_probs.values())
            allowed_nums.extend(trace.disagreement.ml_probs.values())
    else:
        allowed_nums.extend(float(v) for v in context.raw_features.values())
        allowed_nums.append(float(context.t))

    # 1. Numeric grounding check
    for num, percent in _NUM_RE.findall(explanation):
        val = float(num)
        candidates = [val, val / 100.0] if percent else [val]
        checks_total += 1
        if any(min(abs(c - a), abs(c - abs(a))) <= 0.005 + 1e-9 for c in candidates for a in allowed_nums):
            checks_supported += 1
        else:
            hallucinated_items += 1

    # 2. Guideline citation grounding check
    allowed_tokens: Set[str] = set()
    for text in [*allowed_refs, *source_texts]:
        allowed_tokens |= _citation_tokens(text)
    allowed_names = {r.strip().lower() for r in allowed_refs} | {d.title.strip().lower() for d in docs}

    cited_tokens = _citation_tokens(explanation)
    for ref in cited_refs_explicit:
        tokens = _citation_tokens(ref)
        if tokens or ref.strip().lower() in allowed_names:
            cited_tokens |= tokens
        else:
            cited_tokens.add(ref.strip())  # names no retrieved document

    for tok in cited_tokens:
        checks_total += 1
        if _is_supported_citation(tok, allowed_tokens):
            checks_supported += 1
        else:
            hallucinated_items += 1

    # 3. Unmeasured lab fabrication check (quoted document titles are not claims about the patient)
    if (trace.domain if trace is not None else domain) == "med_dengue" and "AST_ALT_Spike" not in context.observations:
        checks_total += 1
        claims = explanation
        for d in docs:
            claims = claims.replace(d.title, "")
        claims = claims.replace("AST_ALT_Spike", "AST")
        sentences = re.split(r"(?<=[.!?;])\s+|\n", claims)
        if any(_AST_CLAIM_RE.search(s) and not _AST_MISSING_RE.search(s) for s in sentences):
            hallucinated_items += 1
        else:
            checks_supported += 1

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
        )
        b2_pred, b2_probs, b2_expl, b2_refs = _parse_llm_json_prediction(b2_raw, target_states)
        b2_allowed_refs = [d.reference_id or d.doc_id for d in b2_docs]
        b2_audit = audit_explanation_faithfulness(
            b2_expl, ctx, allowed_refs=b2_allowed_refs, trace=None, cited_refs_explicit=b2_refs, evidence=b2_docs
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
