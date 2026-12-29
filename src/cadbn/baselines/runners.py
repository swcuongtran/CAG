"""Unified runner for all 6 experimental methods (B1-B5 + Proposed CAG-DBN)."""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Dict, List, Optional, Sequence

import numpy as np

from cadbn.baselines.cag_fuzzy import CAGFuzzyReasoner
from cadbn.config import CADBNConfig
from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import (
    EdgeWeight,
    EvidenceItem,
    NodeRole,
    ReasoningPath,
    StructuredContext,
)
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import PathGuidedRetriever


@dataclass
class MethodStepResult:
    """Standardized output of any baseline or proposed method at time step t."""

    method: str
    entity_id: str
    t: int
    target_probs: Dict[str, float]
    target_pred: str
    top_k_paths: List[ReasoningPath] = field(default_factory=list)
    edge_weights: List[EdgeWeight] = field(default_factory=list)
    evidence: List[EvidenceItem] = field(default_factory=list)
    explanation: str = ""


class BaselineSuiteRunner:
    """Executes all 6 Table 10.3 methods on identical entity sequences for fair comparison."""

    def __init__(
        self,
        domain_name: str,
        dbn: TwoSliceDBN,
        retriever: PathGuidedRetriever,
        ollama: OllamaClient,
        config: CADBNConfig,
    ) -> None:
        self.domain_name = domain_name
        self.dbn = dbn
        self.reasoner = ContextualGraphReasoner(dbn)
        self.fuzzy = CAGFuzzyReasoner(dbn)
        self.retriever = retriever
        self.ollama = ollama
        self.config = config.for_domain(domain_name)
        self.target_node = next(
            n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_TARGET
        )
        self.target_states = list(dbn.nodes[self.target_node].states)

    def run_sequence(
        self,
        method: str,
        contexts: Sequence[StructuredContext],
        verbalize: bool = False,
    ) -> List[MethodStepResult]:
        """Run a single method across an entity's time-ordered contexts C_1..C_T."""
        if method == "Proposed_CAGDBN":
            return self._run_cag_dbn(contexts, verbalize=verbalize)
        if method == "B4_StaticBayesianGraphRAG":
            return self._run_static_bayesian(contexts, verbalize=verbalize)
        if method == "B5_CAGFuzzy":
            return self._run_cag_fuzzy(contexts)
        if method == "B3_StaticGraphRAG":
            return self._run_static_graph_rag(contexts)
        if method == "B2_StandardRAG":
            return self._run_standard_rag(contexts, verbalize=verbalize)
        if method == "B1_LLMOnly":
            return self._run_llm_only(contexts, verbalize=verbalize)
        raise ValueError(f"Unknown method: '{method}'.")

    def _run_cag_dbn(
        self,
        contexts: Sequence[StructuredContext],
        verbalize: bool = False,
    ) -> List[MethodStepResult]:
        results: List[MethodStepResult] = []
        belief: Optional[np.ndarray] = None
        prev_ctx: Optional[StructuredContext] = None
        for ctx in contexts:
            prev_belief = belief
            step = self.dbn.filter_step(
                prev_belief=prev_belief,
                context=ctx,
                gamma_max=self.config.dbn.gamma_max,
                kl_max=self.config.dbn.kl_max,
                prev_context=prev_ctx,
            )
            belief = step.posterior_belief
            paths = self.reasoner.extract_top_k_paths(belief, top_k=self.config.dbn.top_k)
            edges = self.reasoner.build_edge_weights(step, ctx)
            ea = self.reasoner.detect_explaining_away(
                prev_belief=prev_belief,
                context=ctx,
                full_step=step,
                gamma_max=self.config.dbn.gamma_max,
                kl_max=self.config.dbn.kl_max,
                threshold=self.config.dbn.explaining_away_threshold,
                prev_context=prev_ctx,
            )
            prev_ctx = ctx
            t_probs = self.dbn.marginal_probs(belief, self.target_node)
            t_pred = max(t_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
            ev = self.retriever.retrieve_for_paths(
                paths,
                ctx,
                explaining_away_events=ea,
                top_k_docs=self.config.rag.top_k_docs,
                target_probs=t_probs,
                inactive_target_state=self.dbn.nodes[self.target_node].inactive_state,
            )
            results.append(
                MethodStepResult(
                    method="Proposed_CAGDBN",
                    entity_id=ctx.entity_id,
                    t=ctx.t,
                    target_probs=t_probs,
                    target_pred=t_pred,
                    top_k_paths=paths,
                    edge_weights=edges,
                    evidence=ev,
                )
            )
        return results

    def _run_static_bayesian(
        self,
        contexts: Sequence[StructuredContext],
        verbalize: bool = False,
    ) -> List[MethodStepResult]:
        results: List[MethodStepResult] = []
        for ctx in contexts:
            step = self.dbn.static_step(ctx, gamma=1.0)
            post = step.posterior_belief
            paths = self.reasoner.extract_top_k_paths(post, top_k=self.config.dbn.top_k)
            edges = self.reasoner.build_edge_weights(step, ctx)
            t_probs = self.dbn.marginal_probs(post, self.target_node)
            t_pred = max(t_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
            ev = self.retriever.retrieve_for_paths(
                paths,
                ctx,
                top_k_docs=self.config.rag.top_k_docs,
                target_probs=t_probs,
                inactive_target_state=self.dbn.nodes[self.target_node].inactive_state,
            )
            results.append(
                MethodStepResult(
                    method="B4_StaticBayesianGraphRAG",
                    entity_id=ctx.entity_id,
                    t=ctx.t,
                    target_probs=t_probs,
                    target_pred=t_pred,
                    top_k_paths=paths,
                    edge_weights=edges,
                    evidence=ev,
                )
            )
        return results

    def _run_cag_fuzzy(self, contexts: Sequence[StructuredContext]) -> List[MethodStepResult]:
        results: List[MethodStepResult] = []
        prev: Optional[Dict[str, float]] = None
        for ctx in contexts:
            scores, paths, t_probs = self.fuzzy.step(ctx, prev_scores=prev, top_k=self.config.dbn.top_k)
            prev = scores
            ev = self.retriever.retrieve_for_paths(
                paths,
                ctx,
                top_k_docs=self.config.rag.top_k_docs,
                target_probs=t_probs,
                inactive_target_state=self.dbn.nodes[self.target_node].inactive_state,
            )
            t_pred = max(t_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
            results.append(
                MethodStepResult(
                    method="B5_CAGFuzzy",
                    entity_id=ctx.entity_id,
                    t=ctx.t,
                    target_probs=t_probs,
                    target_pred=t_pred,
                    top_k_paths=paths,
                    evidence=ev,
                )
            )
        return results

    def _run_static_graph_rag(self, contexts: Sequence[StructuredContext]) -> List[MethodStepResult]:
        """Static GraphRAG: fixed prior G_0 without context-adaptive probabilistic updates."""
        prior = self.dbn.prior_belief
        static_paths = self.reasoner.extract_top_k_paths(prior, top_k=self.config.dbn.top_k)
        prior_t_probs = self.dbn.marginal_probs(prior, self.target_node)
        prior_pred = max(prior_t_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]

        results: List[MethodStepResult] = []
        for ctx in contexts:
            ev = self.retriever.retrieve_for_paths(
                static_paths,
                ctx,
                top_k_docs=self.config.rag.top_k_docs,
                target_probs=prior_t_probs,
                inactive_target_state=self.dbn.nodes[self.target_node].inactive_state,
            )
            results.append(
                MethodStepResult(
                    method="B3_StaticGraphRAG",
                    entity_id=ctx.entity_id,
                    t=ctx.t,
                    target_probs=dict(prior_t_probs),
                    target_pred=prior_pred,
                    top_k_paths=static_paths,
                    evidence=ev,
                )
            )
        return results

    def _run_standard_rag(
        self,
        contexts: Sequence[StructuredContext],
        verbalize: bool = False,
    ) -> List[MethodStepResult]:
        uniform = {s: round(1.0 / len(self.target_states), 6) for s in self.target_states}
        results: List[MethodStepResult] = []
        for ctx in contexts:
            ev = self.retriever.retrieve_standard(ctx, top_k_docs=self.config.rag.top_k_docs)
            expl = (
                self.ollama.generate_standard_rag_baseline(self.domain_name, ctx, ev)
                if verbalize
                else ""
            )
            results.append(
                MethodStepResult(
                    method="B2_StandardRAG",
                    entity_id=ctx.entity_id,
                    t=ctx.t,
                    target_probs=dict(uniform),
                    target_pred=self.target_states[0],
                    evidence=ev,
                    explanation=expl,
                )
            )
        return results

    def _run_llm_only(
        self,
        contexts: Sequence[StructuredContext],
        verbalize: bool = False,
    ) -> List[MethodStepResult]:
        uniform = {s: round(1.0 / len(self.target_states), 6) for s in self.target_states}
        results: List[MethodStepResult] = []
        for ctx in contexts:
            expl = (
                self.ollama.generate_llm_only_baseline(self.domain_name, ctx, self.target_states)
                if verbalize
                else ""
            )
            results.append(
                MethodStepResult(
                    method="B1_LLMOnly",
                    entity_id=ctx.entity_id,
                    t=ctx.t,
                    target_probs=dict(uniform),
                    target_pred=self.target_states[0],
                    explanation=expl,
                )
            )
        return results
