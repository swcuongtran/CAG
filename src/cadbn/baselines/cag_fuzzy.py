"""Baseline B5: Context-Adaptive Fuzzy Graph Reasoning (CAG-Fuzzy).

A fair, non-strawman Fuzzy Logic baseline operating on the exact same DAG G_0:
- Maps discrete observations to fuzzy membership degrees mu(x) in [0, 1]
- Aggregates evidence per latent root cause with fuzzy rules & EMA temporal smoothing
- Maps latent root fuzzy scores semantically to target states (inferred from DAG structure)
- Supports Validation-set tuning of (activation_threshold, sharpness, temporal_decay) so B5
  is properly calibrated as a legitimate competitor rather than an untuned strawman
- Retains core Fuzzy Logic limitations vs. DBN: heuristic weights, min/product t-norm path
  scoring, lack of exact Bayesian Explaining Away, and non-probabilistic calibration.
"""

from __future__ import annotations

from typing import Dict, List, Literal, Optional, Sequence, Tuple

import networkx as nx
import numpy as np

from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.schema import NodeRole, ReasoningPath, StructuredContext


class CAGFuzzyReasoner:
    """Context-Adaptive Fuzzy Graph baseline with automatic semantic target mapping & Val tuning."""

    def __init__(
        self,
        dbn: TwoSliceDBN,
        t_norm: Literal["min", "product"] = "min",
        temporal_decay: float = 0.35,
        activation_threshold: float = 0.45,
        sharpness: float = 4.0,
    ) -> None:
        self.dbn = dbn
        self.t_norm = t_norm
        self.temporal_decay = temporal_decay
        self.activation_threshold = activation_threshold
        self.sharpness = sharpness

        self._latent_subgraph: nx.DiGraph = dbn.intra_dag.subgraph(dbn.latent_nodes).copy()
        self._candidate_paths: List[List[str]] = self._enumerate_paths()
        self.target_node: str = next(
            n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_TARGET
        )
        self.target_states: List[str] = list(dbn.nodes[self.target_node].states)
        self.roots: List[str] = [
            n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT
        ]
        # Infer semantic mapping: root -> dominant target state (domain-agnostic via target CPT)
        self._root_to_target_state, self._is_categorical_multi_cause = (
            self._infer_root_target_mapping()
        )

    def _enumerate_paths(self) -> List[List[str]]:
        roots = [n for n in self.dbn.latent_nodes if self.dbn.nodes[n].role == NodeRole.LATENT_ROOT]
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

    def _infer_root_target_mapping(self) -> Tuple[Dict[str, str], bool]:
        """Determine whether target states map semantically to distinct root causes (e.g., Cyber/Dengue)
        or represent an ordinal severity ladder (e.g., PdM Healthy -> Critical)."""
        cpt = self.dbn.initial_cpts[self.target_node]
        # Direct root -> target CPT (e.g., Cyber & MedDengue)
        if all(p in self.roots for p in cpt.parents) and len(cpt.parents) >= 2:
            mapping: Dict[str, str] = {}
            for i, root in enumerate(cpt.parents):
                # Index where ONLY root i is active (state 1) and all other parents are inactive (0)
                idx = [0] * len(cpt.parents)
                idx[i] = min(1, len(cpt.parent_states[i]) - 1)
                probs = cpt.table[tuple(idx)]
                best_state = self.target_states[int(np.argmax(probs))]
                mapping[root] = best_state
            distinct_non_base = {s for s in mapping.values() if s != self.target_states[0]}
            if len(distinct_non_base) >= 2:
                return mapping, True
        return {}, False

    def _state_membership(self, node: str, val: str) -> float:
        """Map ordered discrete states to fuzzy membership in [0.05, 0.95]."""
        states = self.dbn.nodes[node].states
        if val not in states:
            return 0.05
        if len(states) == 1:
            return 0.5
        idx = states.index(val)
        return float(0.05 + 0.90 * (idx / (len(states) - 1)))

    def tune_on_validation(
        self,
        val_sequences: Dict[str, Dict],
    ) -> Dict[str, float]:
        """Tune (activation_threshold, sharpness, temporal_decay) strictly on Validation split."""
        best_brier = float("inf")
        best_params = (self.activation_threshold, self.sharpness, self.temporal_decay)
        classes = self.target_states
        c_map = {c: j for j, c in enumerate(classes)}

        for thresh in (0.30, 0.42, 0.55, 0.68):
            for sharp in (2.0, 4.0, 6.0):
                for decay in (0.15, 0.35, 0.55):
                    self.activation_threshold = thresh
                    self.sharpness = sharp
                    self.temporal_decay = decay

                    sq_errs: List[float] = []
                    for seq in val_sequences.values():
                        prev: Optional[Dict[str, float]] = None
                        for ctx, y_true in zip(seq["contexts"], seq["targets"]):
                            scores, _, probs = self.step(ctx, prev_scores=prev, top_k=1)
                            prev = scores
                            p_vec = np.array([probs.get(c, 0.0) for c in classes], dtype=np.float64)
                            y_vec = np.zeros(len(classes), dtype=np.float64)
                            if y_true in c_map:
                                y_vec[c_map[y_true]] = 1.0
                            sq_errs.append(float(np.sum((p_vec - y_vec) ** 2)))

                    brier = float(np.mean(sq_errs)) if sq_errs else 1.0
                    if brier < best_brier:
                        best_brier = brier
                        best_params = (thresh, sharp, decay)

        self.activation_threshold, self.sharpness, self.temporal_decay = best_params
        return {
            "activation_threshold": self.activation_threshold,
            "sharpness": self.sharpness,
            "temporal_decay": self.temporal_decay,
            "val_brier": round(best_brier, 6),
        }

    def step(
        self,
        context: StructuredContext,
        prev_scores: Optional[Dict[str, float]] = None,
        top_k: int = 3,
    ) -> Tuple[Dict[str, float], List[ReasoningPath], Dict[str, float]]:
        """Compute fuzzy node activation scores, Top-K paths, and normalized target distribution."""
        obs_mu: Dict[str, float] = {
            obs: self._state_membership(obs, val)
            for obs, val in context.observations.items()
            if obs in self.dbn.nodes
        }
        ctx_mu: Dict[str, float] = {
            ctx: self._state_membership(ctx, val)
            for ctx, val in context.context_meta.items()
            if ctx in self.dbn.nodes
        }

        node_scores: Dict[str, float] = {}
        # 1. Score latent roots from their observed children + direct context parents (heuristic fuzzy rules)
        for node in self.dbn.latent_nodes:
            role = self.dbn.nodes[node].role
            if role == NodeRole.LATENT_ROOT:
                obs_children = [
                    c
                    for c in self.dbn.intra_dag.successors(node)
                    if self.dbn.nodes[c].role == NodeRole.OBSERVED and c in obs_mu
                ]
                ctx_parents = [
                    p
                    for p in self.dbn.intra_dag.predecessors(node)
                    if self.dbn.nodes[p].role == NodeRole.CONTEXT and p in ctx_mu
                ]
                if obs_children:
                    # Fuzzy weighted blend of mean and max symptom activation
                    vals = [obs_mu[c] for c in obs_children]
                    raw = 0.65 * float(np.mean(vals)) + 0.35 * float(np.max(vals))
                else:
                    raw = 0.20

                # Heuristic context modulation (lacks true Bayesian collider Explaining Away)
                if ctx_parents:
                    ctx_mod = float(np.mean([ctx_mu[p] for p in ctx_parents]))
                    # Check if parent generally increases or decreases this root in prior CPT
                    cpt = self.dbn.initial_cpts[node]
                    if len(cpt.parents) >= 1 and cpt.parents[0] in ctx_parents:
                        p0_name = cpt.parents[0]
                        p0_spec = self.dbn.nodes[p0_name]
                        inact_i = p0_spec.state_to_idx[p0_spec.inactive_state]  # type: ignore[index]
                        act_i = p0_spec.active_indices[0]
                        low_idx = [0] * len(cpt.parents) + [1]
                        high_idx = [-1] * len(cpt.parents) + [1]
                        low_idx[0] = inact_i
                        high_idx[0] = act_i
                        low_p = float(cpt.table[tuple(low_idx)])
                        high_p = float(cpt.table[tuple(high_idx)])
                        if high_p >= low_p:
                            raw = 0.75 * raw + 0.25 * ctx_mod
                        else:
                            raw = 0.75 * raw + 0.25 * (1.0 - ctx_mod)

                if prev_scores and node in prev_scores:
                    raw = (1.0 - self.temporal_decay) * raw + self.temporal_decay * prev_scores[node]
                node_scores[node] = float(np.clip(raw, 0.02, 0.98))

        # 2. Propagate forward in topological order to mid & target nodes
        for node in self.dbn.latent_nodes:
            if node in node_scores:
                continue
            l_parents = [p for p in self.dbn.intra_dag.predecessors(node) if p in node_scores]
            o_children = [
                c
                for c in self.dbn.intra_dag.successors(node)
                if self.dbn.nodes[c].role == NodeRole.OBSERVED and c in obs_mu
            ]
            components = [node_scores[p] for p in l_parents] + [obs_mu[c] for c in o_children]
            raw = float(np.max(components)) if components else 0.20
            if prev_scores and node in prev_scores:
                raw = (1.0 - self.temporal_decay) * raw + self.temporal_decay * prev_scores[node]
            node_scores[node] = float(np.clip(raw, 0.02, 0.98))

        # 3. Score candidate paths using min or product t-norm
        scored: List[Tuple[float, List[str]]] = []
        for path in self._candidate_paths:
            vals = [node_scores[n] for n in path]
            s = float(np.min(vals)) if self.t_norm == "min" else float(np.prod(vals))
            scored.append((s, path))
        scored.sort(key=lambda x: (-x[0], tuple(x[1])))

        paths_out: List[ReasoningPath] = []
        for rank, (s, path) in enumerate(scored[:top_k], start=1):
            edges = [(path[i], path[i + 1]) for i in range(len(path) - 1)]
            paths_out.append(
                ReasoningPath(
                    rank=rank,
                    nodes=path,
                    edges=edges,
                    active_states={n: list(self.dbn.nodes[n].active_states) for n in path},
                    joint_posterior_prob=round(s, 6),
                    length_normalized_log_score=round(float(np.log(max(1e-6, s))), 6),
                )
            )

        # 4. Semantic & softmax-normalized target distribution
        target_probs = self._compute_target_distribution(node_scores)
        return node_scores, paths_out, target_probs

    def _compute_target_distribution(self, node_scores: Dict[str, float]) -> Dict[str, float]:
        """Produce normalized target state scores via semantic cause mapping or ordinal MFs."""
        states = self.target_states
        if self._is_categorical_multi_cause:
            base_state = states[0]
            # Aggregate maximum fuzzy membership per semantic target class
            class_scores: Dict[str, float] = {s: 0.0 for s in states}
            for root, tgt_state in self._root_to_target_state.items():
                class_scores[tgt_state] = max(class_scores[tgt_state], node_scores.get(root, 0.05))
            # Base/healthy/benign class strength rises when all abnormal causes stay below threshold
            max_abnormal = max(
                (v for k, v in class_scores.items() if k != base_state),
                default=0.0,
            )
            class_scores[base_state] = float(
                np.clip(self.activation_threshold + (self.activation_threshold - max_abnormal), 0.02, 0.98)
            )
            logits = np.array([self.sharpness * class_scores[s] for s in states], dtype=np.float64)
            logits -= np.max(logits)
            exps = np.exp(logits)
            probs = exps / exps.sum()
            return {s: round(float(p), 6) for s, p in zip(states, probs)}

        # Ordinal target (e.g., Healthy -> Incipient -> Degraded -> Critical)
        active_score = node_scores[self.target_node]
        n = len(states)
        if n == 2:
            logits = np.array(
                [self.sharpness * (self.activation_threshold - active_score), self.sharpness * (active_score - self.activation_threshold)],
                dtype=np.float64,
            )
            logits -= np.max(logits)
            p = np.exp(logits) / np.sum(np.exp(logits))
            return {states[0]: round(float(p[0]), 6), states[1]: round(float(p[1]), 6)}

        # Spread centers anchored around tuned activation_threshold
        centers = np.linspace(max(0.10, self.activation_threshold - 0.30), min(0.95, self.activation_threshold + 0.45), n)
        logits = -self.sharpness * np.abs(active_score - centers)
        logits -= np.max(logits)
        probs = np.exp(logits) / np.sum(np.exp(logits))
        return {s: round(float(p), 6) for s, p in zip(states, probs)}
