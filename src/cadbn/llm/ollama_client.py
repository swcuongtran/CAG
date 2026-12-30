"""Ollama HTTP client for Constrained Trace Verbalization (Step 8) & LLM Baselines."""

from __future__ import annotations

import json
import time
import warnings
from typing import Dict, List, Optional

import requests

from cadbn.config import OllamaConfig
from cadbn.core.schema import EvidenceItem, StructuredContext, StructuredReasoningTrace


VERBALIZER_SYSTEM_PROMPT = """You are a strict, auditable scientific verbalizer for a Dynamic Bayesian Network (CAG-DBN) reasoning system.
RULES (MANDATORY):
1. Only state facts, probabilities, causal paths, attributions, explaining-away events, disagreement flags, and evidence citations explicitly present in the provided JSON Reasoning Trace.
2. NEVER invent new causes, sensor values, attack techniques, or external numbers not present in the JSON.
3. Explicitly report: (a) the Top-1 causal reasoning path and its posterior probability, (b) the primary driving context signals (attributions), (c) any Explaining Away events if present, (d) the RAG evidence citations and their Support/Contradict/Unknown verdict, and (e) any Disagreement Flag with the external ML predictor.
4. Keep the explanation concise, structured, and faithful (4-6 bullet points)."""


# B8 has no causal trace, so it must not be asked for paths, attributions or verdicts it was never given.
CLASSIFIER_VERBALIZER_SYSTEM_PROMPT = """You are a strict, auditable scientific verbalizer for a risk/threat classifier with playbook/guideline retrieval.
RULES (MANDATORY):
1. Only state facts, probabilities, observations, and guideline citations explicitly present in the provided JSON.
2. NEVER invent new causes, sensor values, or external numbers not present in the JSON. The JSON contains no feature attributions, so do not quantify the contribution of any observation.
3. Explicitly report: (a) the predicted state and its probability, (b) the relevant context observations, and (c) the retrieved guideline citations.
4. Keep the explanation concise, structured, and faithful (4-6 bullet points)."""


class OllamaClient:
    """Thin, model-agnostic Ollama API client with deterministic offline fallback."""

    def __init__(self, config: OllamaConfig) -> None:
        self.config = config
        self._models_cache: Optional[List[str]] = None
        self._session = requests.Session()

    @property
    def model_name(self) -> str:
        return self.config.model

    def list_models(self, refresh: bool = False) -> List[str]:
        """List locally pulled models from the Ollama daemon (cached per client instance)."""
        if self._models_cache is not None and not refresh:
            return self._models_cache
        try:
            resp = self._session.get(f"{self.config.base_url.rstrip('/')}/api/tags", timeout=3)
            resp.raise_for_status()
            data = resp.json()
            self._models_cache = [m.get("name", "") for m in data.get("models", []) if m.get("name")]
            return self._models_cache
        except requests.RequestException:
            self._models_cache = []
            return []

    def is_model_ready(self, model: Optional[str] = None) -> bool:
        target = model or self.config.model
        models = self.list_models()
        return any(
            m == target or m.split(":")[0] == target.split(":")[0]
            for m in models
        )

    def embed(
        self,
        texts: List[str],
        model: Optional[str] = None,
    ) -> Optional[List[List[float]]]:
        """Generate L2-normalized dense embeddings via Ollama /api/embed (or /api/embeddings)."""
        if not texts:
            return []
        models = self.list_models()
        if not models:
            return None

        candidates = [model] if model else []
        candidates += ["bge-m3", "nomic-embed-text", "mxbai-embed-large", "all-minilm", self.config.model]
        chosen: Optional[str] = None
        for cand in candidates:
            if not cand:
                continue
            for m in models:
                if m == cand or m.split(":")[0] == cand.split(":")[0]:
                    chosen = m
                    break
            if chosen:
                break
        if not chosen:
            return None

        base = self.config.base_url.rstrip("/")
        # Modern Ollama batch endpoint (/api/embed) — chunked into batches of 64 for high GPU throughput
        try:
            all_vecs: List[List[float]] = []
            batch_size = 64
            for i in range(0, len(texts), batch_size):
                batch = texts[i : i + batch_size]
                resp = self._session.post(
                    f"{base}/api/embed",
                    json={"model": chosen, "input": batch},
                    timeout=self.config.timeout_seconds,
                )
                if resp.status_code != 200:
                    all_vecs = []
                    break
                embs = resp.json().get("embeddings")
                if not embs or len(embs) != len(batch):
                    all_vecs = []
                    break
                all_vecs.extend(self._l2_norm(v) for v in embs)
            if len(all_vecs) == len(texts):
                return all_vecs
        except requests.RequestException:
            pass

        # Legacy single-prompt Ollama endpoint (/api/embeddings)
        out: List[List[float]] = []
        try:
            for t in texts:
                resp = self._session.post(
                    f"{base}/api/embeddings",
                    json={"model": chosen, "prompt": t},
                    timeout=self.config.timeout_seconds,
                )
                resp.raise_for_status()
                vec = resp.json().get("embedding")
                if not vec:
                    return None
                out.append(self._l2_norm(vec))
            return out
        except requests.RequestException:
            return None

    @staticmethod
    def _l2_norm(vec: List[float]) -> List[float]:
        s = sum(float(x) * float(x) for x in vec) ** 0.5
        if s <= 1e-12:
            return [0.0 for _ in vec]
        return [round(float(x) / s, 6) for x in vec]

    def generate(
        self,
        prompt: str,
        system_prompt: str = "",
        json_mode: bool = False,
        num_predict: Optional[int] = None,
        num_ctx: Optional[int] = None,
        max_retries: int = 3,
    ) -> str:
        """Call Ollama /api/generate with temperature=0, fixed seed, num_ctx cap, and retry."""
        url = f"{self.config.base_url.rstrip('/')}/api/generate"
        num_ctx = num_ctx or self.config.num_ctx
        num_predict = num_predict or self.config.num_predict
        payload: Dict = {
            "model": self.config.model,
            "prompt": prompt,
            "system": system_prompt,
            "stream": False,
            "options": {
                "temperature": self.config.temperature,
                "top_p": self.config.top_p,
                "seed": self.config.seed,
                "num_predict": num_predict,
                "num_ctx": num_ctx,
            },
        }
        if json_mode:
            payload["format"] = "json"

        last_exc: Optional[Exception] = None
        for attempt in range(max_retries):
            try:
                resp = self._session.post(url, json=payload, timeout=self.config.timeout_seconds)
                if resp.status_code >= 500 and attempt < max_retries - 1:
                    time.sleep(2.0 * (attempt + 1))
                    continue
                resp.raise_for_status()
                data = resp.json()
                prompt_tokens = int(data.get("prompt_eval_count") or 0)
                if prompt_tokens + num_predict > num_ctx:
                    # Ollama drops the overflow without an error, so the model may not see the whole prompt
                    warnings.warn(
                        f"Prompt ({prompt_tokens} tokens) + num_predict ({num_predict}) exceeds num_ctx ({num_ctx}).",
                        RuntimeWarning,
                        stacklevel=2,
                    )
                if data.get("done_reason") == "length":
                    warnings.warn(
                        f"Answer cut off at num_predict ({num_predict}); its last item may be incomplete.",
                        RuntimeWarning,
                        stacklevel=2,
                    )
                return str(data.get("response", "")).strip()
            except requests.RequestException as exc:
                last_exc = exc
                if attempt < max_retries - 1:
                    time.sleep(2.0 * (attempt + 1))
                else:
                    raise
        assert last_exc is not None
        raise last_exc

    def verbalize_trace(self, trace: StructuredReasoningTrace) -> tuple[str, str]:
        """Step 8: Constrained LLM Verbalizer (returns explanation_text, model_used).

        Falls back to deterministic trace-faithful rendering if Ollama is unavailable
        or the configured model has not been pulled yet (when offline_fallback=True).
        """
        compact_payload = self._build_compact_trace_json(trace)
        prompt = (
            "Verbalize the following Structured Reasoning Trace strictly following all rules:\n\n"
            f"```json\n{compact_payload}\n```"
        )

        if not self.config.offline_fallback or self.is_model_ready():
            try:
                text = self.generate(prompt=prompt, system_prompt=VERBALIZER_SYSTEM_PROMPT)
                if text:
                    return text, f"ollama:{self.config.model}"
            except requests.RequestException:
                if not self.config.offline_fallback:
                    raise

        return self._deterministic_template_verbalize(trace), "deterministic_trace_template"

    def generate_llm_only_baseline(
        self,
        domain: str,
        context: StructuredContext,
        candidate_targets: List[str],
    ) -> str:
        """Baseline B1: Unconstrained LLM directly given raw context JSON."""
        prompt = (
            f"Domain: {domain}\n"
            f"Observed Context C_t:\n{json.dumps(context.model_dump(exclude={'safety_signals'}), indent=2)}\n\n"
            f"Classify the current target state into one of {candidate_targets} and explain your reasoning."
        )
        if not self.config.offline_fallback or self.is_model_ready():
            try:
                return self.generate(prompt=prompt)
            except requests.RequestException:
                if not self.config.offline_fallback:
                    raise
        return (
            f"[Offline B1 Fallback] Domain={domain}, Entity={context.entity_id}, t={context.t}. "
            f"Observations={context.observations}, Context={context.context_meta}. "
            f"No probabilistic graph or RAG evidence used."
        )

    def generate_standard_rag_baseline(
        self,
        domain: str,
        context: StructuredContext,
        docs: List[EvidenceItem],
    ) -> str:
        """Baseline B2: Standard RAG without DBN probabilistic graph."""
        doc_block = "\n".join(f"- [{d.doc_id}] {d.title}: {d.snippet}" for d in docs)
        prompt = (
            f"Domain: {domain}\n"
            f"Context C_t: {json.dumps({'observations': context.observations, 'context_meta': context.context_meta})}\n"
            f"Retrieved Documents:\n{doc_block}\n\n"
            "Provide a diagnostic explanation grounded in the retrieved documents."
        )
        if not self.config.offline_fallback or self.is_model_ready():
            try:
                return self.generate(prompt=prompt)
            except requests.RequestException:
                if not self.config.offline_fallback:
                    raise
        refs = ", ".join(d.reference_id or d.doc_id for d in docs) or "none"
        return (
            f"[Offline B2 Fallback] Standard RAG retrieved [{refs}] for "
            f"observations={context.observations} without graph path ranking."
        )

    @staticmethod
    def _build_compact_trace_json(trace: StructuredReasoningTrace) -> str:
        compact = {
            "domain": trace.domain,
            "entity_id": trace.entity_id,
            "t": trace.t,
            "context_observations": trace.context.observations,
            "context_meta": trace.context.context_meta,
            "gamma_t": trace.gamma_t,
            "kl_divergence": trace.kl_divergence,
            "top_k_paths": [p.model_dump() for p in trace.top_k_paths],
            "top_attributions": [a.model_dump() for a in trace.attributions[:5]],
            "explaining_away_events": [e.model_dump() for e in trace.explaining_away_events],
            "evidence": [
                {
                    "doc_id": e.doc_id,
                    "reference_id": e.reference_id,
                    "title": e.title,
                    "verdict": e.verdict,
                    "verdict_reason": e.verdict_reason,
                }
                for e in trace.evidence
            ],
            "disagreement": trace.disagreement.model_dump() if trace.disagreement else None,
        }
        return json.dumps(compact, indent=2, ensure_ascii=False)

    @staticmethod
    def _deterministic_template_verbalize(trace: StructuredReasoningTrace) -> str:
        """100% Trace-faithful deterministic explanation (used when Ollama model is not yet active)."""
        lines: List[str] = []
        lines.append(
            f"- **Assessment (`{trace.domain}` | Entity `{trace.entity_id}` | t={trace.t})**: "
            f"KL-bounded DBN update applied (`gamma_t={trace.gamma_t:.3f}`, `D_KL={trace.kl_divergence:.4f}`)."
        )
        if trace.top_k_paths:
            top = trace.top_k_paths[0]
            path_str = " -> ".join(top.nodes)
            lines.append(
                f"- **Top-1 Causal Path**: `{path_str}` "
                f"(joint posterior = `{top.joint_posterior_prob:.4f}`, "
                f"norm log-score = `{top.length_normalized_log_score:.4f}`)."
            )
        if trace.attributions:
            top_attrs = trace.attributions[:3]
            attr_txt = "; ".join(
                f"`{a.variable}={a.value}` ({a.direction}, delta log-odds = `{a.log_odds_delta:+.3f}`)"
                for a in top_attrs
            )
            lines.append(f"- **Primary Context Drivers**: {attr_txt}.")
        if trace.explaining_away_events:
            ea_txt = "; ".join(
                f"`{e.competing_cause}={e.competing_value}` explains away `{e.symptom_node}={e.symptom_value}`, "
                f"reducing `{e.suppressed_cause}` from `{e.prob_without_competitor:.3f}` to `{e.prob_with_competitor:.3f}`"
                for e in trace.explaining_away_events
            )
            lines.append(f"- **Explaining Away Detected**: {ea_txt}.")
        if trace.evidence:
            ev_txt = "; ".join(
                f"[{e.reference_id or e.doc_id}] {e.title} -> **{e.verdict}**"
                for e in trace.evidence
            )
            lines.append(f"- **Verified RAG Evidence**: {ev_txt}.")
        if trace.disagreement is not None:
            d = trace.disagreement
            status = "FLAGGED" if d.disagreement_flag else "ALIGNED"
            lines.append(
                f"- **Independent ML Check ({status})**: DBN predicts `{d.dbn_pred}` vs. ML predicts `{d.ml_pred}` "
                f"(`JS_div={d.js_divergence:.4f}`)."
            )
        return "\n".join(lines)
