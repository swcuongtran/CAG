"""Contextual Causal Graph View G_t, Exact Top-K Paths, LOO Attribution & Explaining Away."""

from __future__ import annotations

from typing import Dict, List, Optional, Tuple

import networkx as nx
import numpy as np

from cadbn.core.dbn import FilterStepResult, TwoSliceDBN
from cadbn.core.schema import (
    AttributionItem,
    EdgeWeight,
    ExplainingAwayEvent,
    NodeBelief,
    NodeRole,
    ReasoningPath,
    StructuredContext,
)


def _safe_logit(p: float, eps: float = 1e-6) -> float:
    p_c = float(np.clip(p, eps, 1.0 - eps))
    return float(np.log(p_c / (1.0 - p_c)))


class ContextualGraphReasoner:
    """Computes temporary Contextual Graph View G_t, Top-K paths, attributions & colliders."""

    def __init__(self, dbn: TwoSliceDBN) -> None:
        self.dbn = dbn
        self._latent_subgraph: nx.DiGraph = dbn.intra_dag.subgraph(dbn.latent_nodes).copy()
        self._candidate_paths: List[List[str]] = self._enumerate_causal_paths()
        self._colliders: List[Tuple[str, str, str]] = self._detect_colliders()
        self._induced_target_states: Dict[Tuple[str, str], List[str]] = (
            self._derive_induced_target_states()
        )

    def _derive_induced_target_states(self) -> Dict[Tuple[str, str], List[str]]:
        """Derive outcome-specific target states A_v(u) <= A_v directly from target CPTs in G_0.

        Prevents probability-mass bleeding across mutually exclusive multi-class target outcomes
        when multiple historical causes persist simultaneously across time slices.
        """
        mapping: Dict[Tuple[str, str], List[str]] = {}
        for v in self.dbn.latent_nodes:
            v_spec = self.dbn.nodes[v]
            if v_spec.role != NodeRole.LATENT_TARGET or v not in self.dbn.initial_cpts:
                continue
            cpt = self.dbn.initial_cpts[v]
            base_idx: List[int] = []
            valid = True
            for p in cpt.parents:
                p_spec = self.dbn.nodes.get(p)
                if p_spec is None or p_spec.inactive_state not in p_spec.state_to_idx:
                    valid = False
                    break
                base_idx.append(p_spec.state_to_idx[p_spec.inactive_state])
            if not valid:
                continue
            base_dist = cpt.table[tuple(base_idx)]
            for ax, p in enumerate(cpt.parents):
                p_spec = self.dbn.nodes[p]
                induced: List[str] = []
                for act_i in p_spec.active_indices:
                    idx = list(base_idx)
                    idx[ax] = act_i
                    dist = cpt.table[tuple(idx)]
                    for s_i, s_name in enumerate(v_spec.states):
                        if s_name in v_spec.active_states and float(dist[s_i]) > float(base_dist[s_i]) + 0.05:
                            if s_name not in induced:
                                induced.append(s_name)
                mapping[(p, v)] = induced if induced else list(v_spec.active_states)
        return mapping

    def _enumerate_causal_paths(self) -> List[List[str]]:
        """Enumerate all simple directed causal paths from LATENT_ROOT -> LATENT_TARGET."""
        roots = [
            n for n in self.dbn.latent_nodes if self.dbn.nodes[n].role == NodeRole.LATENT_ROOT
        ]
        targets = [
            n for n in self.dbn.latent_nodes if self.dbn.nodes[n].role == NodeRole.LATENT_TARGET
        ]
        paths: List[List[str]] = []
        for r in roots:
            for tgt in targets:
                if r == tgt:
                    paths.append([r])
                else:
                    for p in nx.all_simple_paths(self._latent_subgraph, source=r, target=tgt):
                        paths.append(list(p))
        return paths

    def _detect_colliders(self) -> List[Tuple[str, str, str]]:
        """Find v-structures (latent_cause -> symptom <- competing_cause/context) in G_0."""
        colliders: List[Tuple[str, str, str]] = []
        for obs in self.dbn.observed_nodes:
            parents = list(self.dbn.intra_dag.predecessors(obs))
            latent_parents = [p for p in parents if self.dbn.nodes[p].role.is_latent]
            context_parents = [p for p in parents if self.dbn.nodes[p].role == NodeRole.CONTEXT]
            # Latent cause vs Context confounder collider
            for lp in latent_parents:
                for cp in context_parents:
                    colliders.append((lp, obs, cp))
            # Competing latent causes collider
            for i, p1 in enumerate(latent_parents):
                for p2 in latent_parents[i + 1 :]:
                    colliders.append((p1, obs, p2))
                    colliders.append((p2, obs, p1))
        return colliders

    def build_node_beliefs(self, step: FilterStepResult) -> List[NodeBelief]:
        prior = self.dbn.prior_belief
        beliefs: List[NodeBelief] = []
        for node in self.dbn.latent_nodes:
            p0 = self.dbn.active_prob(prior, node)
            ppred = self.dbn.active_prob(step.pred_belief, node)
            ppost = self.dbn.active_prob(step.posterior_belief, node)
            beliefs.append(
                NodeBelief(
                    node=node,
                    role=self.dbn.nodes[node].role,
                    prior_active_prob=round(p0, 6),
                    pred_active_prob=round(ppred, 6),
                    posterior_active_prob=round(ppost, 6),
                    delta_from_prior=round(ppost - p0, 6),
                    state_probs={
                        k: round(v, 6)
                        for k, v in self.dbn.marginal_probs(step.posterior_belief, node).items()
                    },
                )
            )
        return beliefs

    def build_edge_weights(
        self,
        step: FilterStepResult,
        context: StructuredContext,
    ) -> List[EdgeWeight]:
        """Compute temporary edge weights w_e^t for Contextual Graph View G_t."""
        prior = self.dbn.prior_belief
        post = step.posterior_belief
        weights: List[EdgeWeight] = []

        for u, v in self.dbn.intra_edges:
            u_role = self.dbn.nodes[u].role
            v_role = self.dbn.nodes[v].role

            if u_role.is_latent and v_role.is_latent:
                ov = {v: self._induced_target_states[(u, v)]} if (u, v) in self._induced_target_states else None
                w0 = self.dbn.joint_active_prob(prior, [u, v], state_overrides=ov)
                wt = self.dbn.joint_active_prob(post, [u, v], state_overrides=ov)
                etype = "latent_causal"
            elif u_role.is_latent and v_role == NodeRole.OBSERVED:
                obs_val = context.observations.get(v)
                if obs_val is None:
                    w0 = self.dbn.active_prob(prior, u)
                    wt = self.dbn.active_prob(post, u)
                else:
                    p_u0 = self.dbn.active_prob(prior, u)
                    p_ut = self.dbn.active_prob(post, u)
                    lik0 = self.dbn.obs_likelihood_given_parent_active(
                        u, v, obs_val, prior, {}
                    )
                    likt = self.dbn.obs_likelihood_given_parent_active(
                        u, v, obs_val, post, context.context_meta
                    )
                    w0 = p_u0 * lik0
                    wt = p_ut * likt
                etype = "diagnostic_evidence"
            else:
                # context -> latent or context -> observed
                if v_role.is_latent:
                    w0 = self.dbn.active_prob(prior, v)
                    wt = self.dbn.active_prob(post, v)
                else:
                    w0 = 0.5
                    wt = 0.5 if v not in context.observations else 1.0
                etype = "context_modulation"

            weights.append(
                EdgeWeight(
                    source=u,
                    target=v,
                    edge_type=etype,
                    prior_weight=round(float(w0), 6),
                    posterior_weight=round(float(wt), 6),
                    delta=round(float(wt - w0), 6),
                )
            )
        return weights

    def extract_top_k_paths(
        self,
        belief: np.ndarray,
        top_k: int = 3,
    ) -> List[ReasoningPath]:
        """Rank all causal paths by exact outcome-coupled length-normalized joint log-posterior."""
        scored: List[Tuple[float, float, List[str], Optional[Dict[str, List[str]]]]] = []
        for path in self._candidate_paths:
            ov: Optional[Dict[str, List[str]]] = None
            if len(path) >= 2 and (path[-2], path[-1]) in self._induced_target_states:
                ov = {path[-1]: self._induced_target_states[(path[-2], path[-1])]}
            joint_p = self.dbn.joint_active_prob(belief, path, state_overrides=ov)
            log_score = float(np.log(max(self.dbn.eps, joint_p)) / len(path))
            scored.append((log_score, joint_p, path, ov))

        # Deterministic tie-breaking by lexicographic path string
        scored.sort(key=lambda item: (-item[0], -item[1], tuple(item[2])))

        out: List[ReasoningPath] = []
        for rank, (log_score, joint_p, path, ov) in enumerate(scored[:top_k], start=1):
            edges = [(path[i], path[i + 1]) for i in range(len(path) - 1)]
            act_map = {n: list(self.dbn.nodes[n].active_states) for n in path}
            if ov:
                act_map.update({k: list(v) for k, v in ov.items()})
            out.append(
                ReasoningPath(
                    rank=rank,
                    nodes=path,
                    edges=edges,
                    active_states=act_map,
                    joint_posterior_prob=round(joint_p, 6),
                    length_normalized_log_score=round(log_score, 6),
                )
            )
        return out

    def compute_loo_attributions(
        self,
        prev_belief: Optional[np.ndarray],
        context: StructuredContext,
        full_step: FilterStepResult,
        target_node: str,
        gamma_max: float = 0.85,
        kl_max: float = 1.5,
        prev_context: Optional[StructuredContext] = None,
    ) -> List[AttributionItem]:
        """Exact Leave-One-Out Log-Odds Attribution for each evidence/context variable in C_t."""
        p_full = self.dbn.active_prob(full_step.posterior_belief, target_node)
        logit_full = _safe_logit(p_full, eps=self.dbn.eps)
        items: List[AttributionItem] = []

        # 1. Observed variables
        for var, val in context.observations.items():
            if var not in self.dbn.nodes:
                continue
            reduced_obs = {k: v for k, v in context.observations.items() if k != var}
            reduced_raw = {
                rk: rv
                for rk, rv in context.raw_features.items()
                if not (rk == var or rk.startswith(f"{var}_"))
            }
            reduced_ctx = StructuredContext(
                entity_id=context.entity_id,
                t=context.t,
                observations=reduced_obs,
                context_meta=dict(context.context_meta),
                raw_features=reduced_raw,
            )
            step_wo = self.dbn.filter_step(
                prev_belief=prev_belief,
                context=reduced_ctx,
                gamma_max=gamma_max,
                kl_max=kl_max,
                prev_context=prev_context,
            )
            p_wo = self.dbn.active_prob(step_wo.posterior_belief, target_node)
            delta = logit_full - _safe_logit(p_wo, eps=self.dbn.eps)
            direction = "support" if delta > 0.02 else ("refute" if delta < -0.02 else "neutral")
            items.append(
                AttributionItem(
                    variable=var,
                    value=val,
                    target_node=target_node,
                    log_odds_delta=round(delta, 6),
                    prob_with=round(p_full, 6),
                    prob_without=round(p_wo, 6),
                    direction=direction,
                )
            )

        # 2. Context metadata variables (set to inactive baseline to measure contextual shift)
        for var, val in context.context_meta.items():
            if var not in self.dbn.nodes:
                continue
            reduced_meta = {k: v for k, v in context.context_meta.items() if k != var}
            reduced_ctx = StructuredContext(
                entity_id=context.entity_id,
                t=context.t,
                observations=dict(context.observations),
                context_meta=reduced_meta,
                raw_features=dict(context.raw_features),
            )
            step_wo = self.dbn.filter_step(
                prev_belief=prev_belief,
                context=reduced_ctx,
                gamma_max=gamma_max,
                kl_max=kl_max,
                prev_context=prev_context,
            )
            p_wo = self.dbn.active_prob(step_wo.posterior_belief, target_node)
            delta = logit_full - _safe_logit(p_wo, eps=self.dbn.eps)
            direction = "support" if delta > 0.02 else ("refute" if delta < -0.02 else "neutral")
            items.append(
                AttributionItem(
                    variable=var,
                    value=val,
                    target_node=target_node,
                    log_odds_delta=round(delta, 6),
                    prob_with=round(p_full, 6),
                    prob_without=round(p_wo, 6),
                    direction=direction,
                )
            )

        items.sort(key=lambda x: -abs(x.log_odds_delta))
        return items

    def detect_explaining_away(
        self,
        prev_belief: Optional[np.ndarray],
        context: StructuredContext,
        full_step: FilterStepResult,
        gamma_max: float = 0.85,
        kl_max: float = 1.5,
        threshold: float = 0.05,
        prev_context: Optional[StructuredContext] = None,
    ) -> List[ExplainingAwayEvent]:
        """Detect Explaining Away on active colliders (Cause -> Symptom <- Confounder)."""
        events: List[ExplainingAwayEvent] = []
        seen = set()

        for cause, symptom, competitor in self._colliders:
            if symptom not in context.observations:
                continue
            sym_val = context.observations[symptom]
            # Only inspect when symptom is in an active/anomalous state
            if sym_val not in self.dbn.nodes[symptom].active_states:
                continue

            # Check context-confounder colliders (direct or via competing latent cause)
            comp_candidates: List[Tuple[str, str]] = []
            if self.dbn.nodes[competitor].role == NodeRole.CONTEXT:
                comp_candidates.append((competitor, competitor))
            elif self.dbn.nodes[competitor].role.is_latent:
                # Indirect collider: cause -> symptom <- competing_latent <- context_driver
                for ctx_parent in self.dbn.intra_dag.predecessors(competitor):
                    if self.dbn.nodes[ctx_parent].role == NodeRole.CONTEXT:
                        comp_candidates.append((ctx_parent, f"{ctx_parent} (via {competitor})"))

            for ctx_var, comp_label in comp_candidates:
                comp_val = context.context_meta.get(ctx_var)
                comp_spec = self.dbn.nodes[ctx_var]
                if comp_val is None or comp_val not in comp_spec.active_states:
                    continue

                # Counterfactual: what if competitor context driver were inactive?
                cf_meta = dict(context.context_meta)
                cf_meta[ctx_var] = comp_spec.inactive_state or comp_spec.states[0]
                cf_ctx = StructuredContext(
                    entity_id=context.entity_id,
                    t=context.t,
                    observations=dict(context.observations),
                    context_meta=cf_meta,
                    raw_features=dict(context.raw_features),
                )
                cf_step = self.dbn.filter_step(
                    prev_belief=prev_belief,
                    context=cf_ctx,
                    gamma_max=gamma_max,
                    kl_max=kl_max,
                    prev_context=prev_context,
                    evidence_context=context,
                )
                p_with = self.dbn.active_prob(full_step.posterior_belief, cause)
                p_without = self.dbn.active_prob(cf_step.posterior_belief, cause)
                drop = p_without - p_with
                key = (symptom, cause, ctx_var)
                if drop >= threshold and key not in seen:
                    seen.add(key)
                    events.append(
                        ExplainingAwayEvent(
                            symptom_node=symptom,
                            symptom_value=sym_val,
                            suppressed_cause=cause,
                            competing_cause=comp_label,
                            competing_value=comp_val,
                            prob_without_competitor=round(p_without, 6),
                            prob_with_competitor=round(p_with, 6),
                            prob_drop=round(drop, 6),
                        )
                    )

        events.sort(key=lambda e: -e.prob_drop)
        return events
