"""End-to-end 8-step CAG-DBN Pipeline Orchestrator."""

from __future__ import annotations

from typing import Callable, Dict, List, Mapping, Optional, Set

import numpy as np

from cadbn.config import CADBNConfig
from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.disagreement import check_disagreement
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import NodeRole, SafetyAlert, StructuredContext, StructuredReasoningTrace
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import PathGuidedRetriever


class CAGDBNPipeline:
    """Executes Steps 3-8 of the CAG-DBN architecture per entity while keeping G_0 immutable."""

    def __init__(
        self,
        domain_name: str,
        dbn: TwoSliceDBN,
        retriever: PathGuidedRetriever,
        ollama: OllamaClient,
        config: CADBNConfig,
        safety_rules: Optional[Callable[[StructuredContext, Mapping[str, float], str], List[SafetyAlert]]] = None,
    ) -> None:
        """`safety_rules` is usually `plugin.safety_alerts`; without it the traces carry no alerts."""
        self.domain_name = domain_name
        self.dbn = dbn
        self.reasoner = ContextualGraphReasoner(dbn)
        self.retriever = retriever
        self.ollama = ollama
        self.config = config.for_domain(domain_name)
        self.target_node = next(
            n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_TARGET
        )
        # Isolated per-entity belief state cache (never modifies G_0)
        self._entity_beliefs: Dict[str, np.ndarray] = {}
        self._entity_contexts: Dict[str, StructuredContext] = {}
        self.safety_rules = safety_rules
        self._entity_alert_codes: Dict[str, Set[str]] = {}

    def reset_entity(self, entity_id: str) -> None:
        self._entity_beliefs.pop(entity_id, None)
        self._entity_contexts.pop(entity_id, None)
        self._entity_alert_codes.pop(entity_id, None)

    def reset_all(self) -> None:
        self._entity_beliefs.clear()
        self._entity_contexts.clear()
        self._entity_alert_codes.clear()

    def process_step(
        self,
        context: StructuredContext,
        external_ml_probs: Optional[Mapping[str, float]] = None,
        verbalize: bool = True,
    ) -> StructuredReasoningTrace:
        """Process a single structured context C_t through Steps 3 -> 8.

        NOTE (Anti-Confirmation Bias): external_ml_probs is NEVER passed into Step 3 (DBN).
        It is strictly compared independently in Step 7 (Disagreement Check).
        """
        prev_belief = self._entity_beliefs.get(context.entity_id)
        prev_context = self._entity_contexts.get(context.entity_id)

        # Step 3: KL-Bounded DBN Probabilistic Adaptation
        step_res = self.dbn.filter_step(
            prev_belief=prev_belief,
            context=context,
            gamma_max=self.config.dbn.gamma_max,
            kl_max=self.config.dbn.kl_max,
            prev_context=prev_context,
        )
        self._entity_beliefs[context.entity_id] = step_res.posterior_belief
        self._entity_contexts[context.entity_id] = context

        # Step 4: Temporary Contextual Causal Graph View G_t (G_0 remains untouched)
        node_beliefs = self.reasoner.build_node_beliefs(step_res)
        edge_weights = self.reasoner.build_edge_weights(step_res, context)

        # Step 5: Exact Top-K Probabilistic Graph Reasoning
        top_k_paths = self.reasoner.extract_top_k_paths(
            step_res.posterior_belief, top_k=self.config.dbn.top_k
        )

        # Step 7a (Pre-RAG): Attribution & Explaining Away detection
        primary_cause = top_k_paths[0].nodes[0] if top_k_paths else self.target_node
        attributions = self.reasoner.compute_loo_attributions(
            prev_belief=prev_belief,
            context=context,
            full_step=step_res,
            target_node=primary_cause,
            gamma_max=self.config.dbn.gamma_max,
            kl_max=self.config.dbn.kl_max,
            prev_context=prev_context,
        )
        explaining_away = self.reasoner.detect_explaining_away(
            prev_belief=prev_belief,
            context=context,
            full_step=step_res,
            gamma_max=self.config.dbn.gamma_max,
            kl_max=self.config.dbn.kl_max,
            threshold=self.config.dbn.explaining_away_threshold,
            prev_context=prev_context,
        )

        # Step 6: Path-Guided Evidence RAG
        dbn_target_probs = self.dbn.marginal_probs(step_res.posterior_belief, self.target_node)
        evidence = self.retriever.retrieve_for_paths(
            top_k_paths=top_k_paths,
            context=context,
            explaining_away_events=explaining_away,
            top_k_docs=self.config.rag.top_k_docs,
            target_probs=dbn_target_probs,
            inactive_target_state=self.dbn.nodes[self.target_node].inactive_state,
        )

        # Step 7b: Independent Disagreement Check with External ML Predictor
        disagreement = None
        if external_ml_probs is not None:
            disagreement = check_disagreement(
                target_node=self.target_node,
                dbn_probs=dbn_target_probs,
                ml_probs=external_ml_probs,
                js_threshold=self.config.disagreement.js_threshold,
            )

        # Step 7c: Guideline red alerts. One-way: they read the DBN result and nothing reads them back.
        safety_alerts: List[SafetyAlert] = []
        if self.safety_rules is not None:
            active_probs = {n: self.dbn.active_prob(step_res.posterior_belief, n) for n in self.dbn.latent_nodes}
            predicted = max(dbn_target_probs, key=dbn_target_probs.get)
            before = self._entity_alert_codes.get(context.entity_id, set())
            safety_alerts = [
                a.model_copy(update={"is_new": a.code not in before})
                for a in self.safety_rules(context, active_probs, predicted)
            ]
            self._entity_alert_codes[context.entity_id] = {a.code for a in safety_alerts}

        trace = StructuredReasoningTrace(
            domain=self.domain_name,
            entity_id=context.entity_id,
            t=context.t,
            context=context,
            gamma_t=round(step_res.gamma_t, 6),
            kl_divergence=round(step_res.kl_divergence, 6),
            node_beliefs=node_beliefs,
            edge_weights=edge_weights,
            top_k_paths=top_k_paths,
            attributions=attributions,
            explaining_away_events=explaining_away,
            evidence=evidence,
            disagreement=disagreement,
            safety_alerts=safety_alerts,
        )

        # Step 8: Constrained LLM Verbalizer
        if verbalize:
            explanation, model_used = self.ollama.verbalize_trace(trace)
            trace.explanation = explanation
            trace.verbalizer_model = model_used

        return trace
