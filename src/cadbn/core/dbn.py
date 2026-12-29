"""Exact Two-Time-Slice Dynamic Bayesian Network (2T-DBN) with KL-Bounded Tempered Filtering."""

from __future__ import annotations

from dataclasses import dataclass
from itertools import product
from typing import Dict, Iterable, List, Mapping, Optional, Sequence, Tuple

import networkx as nx
import numpy as np
import pandas as pd

from cadbn.core.schema import NodeRole, NodeSpec, StructuredContext


@dataclass(frozen=True)
class CPT:
    """Conditional Probability Table P(child | parents).

    table shape: (*parent_cardinalities, child_cardinality), summing to 1 along axis=-1.
    Parent names may use the suffix '_prev' to denote time slice (t-1). In transition CPTs a latent
    parent may also use '_prev2' for (t-2); before the first slice it counts as inactive.
    """

    child: str
    parents: Tuple[str, ...]
    child_states: Tuple[str, ...]
    parent_states: Tuple[Tuple[str, ...], ...]
    table: np.ndarray

    def __post_init__(self) -> None:
        expected_shape = tuple(len(ps) for ps in self.parent_states) + (len(self.child_states),)
        if self.table.shape != expected_shape:
            raise ValueError(
                f"CPT '{self.child}' shape mismatch: expected {expected_shape}, got {self.table.shape}."
            )
        if np.any(self.table < -1e-12):
            raise ValueError(f"CPT '{self.child}' contains negative probabilities.")
        row_sums = self.table.sum(axis=-1)
        if not np.allclose(row_sums, 1.0, atol=1e-5):
            raise ValueError(
                f"CPT '{self.child}' rows must sum to 1.0 (min={row_sums.min():.6f}, max={row_sums.max():.6f})."
            )
        # Enforce read-only immutability (Isolation property)
        self.table.setflags(write=False)


@dataclass(frozen=True)
class FilterStepResult:
    """Exact probabilistic output of a single KL-bounded filtering step."""

    pred_belief: np.ndarray
    posterior_belief: np.ndarray
    gamma_t: float
    kl_divergence: float
    log_likelihood: np.ndarray


def kl_divergence_discrete(p: np.ndarray, q: np.ndarray, eps: float = 1e-12) -> float:
    """Compute D_KL(p || q) in nats for discrete probability vectors."""
    p_safe = np.clip(p, 0.0, 1.0)
    q_safe = np.clip(q, eps, 1.0)
    mask = p_safe > eps
    return float(np.sum(p_safe[mask] * np.log(p_safe[mask] / q_safe[mask])))


class TwoSliceDBN:
    """Exact 2T-DBN inference engine over small-to-medium causal DAGs (10-25 nodes).

    Guarantees:
    - Exact vectorized forward filtering over joint latent space Omega(S_t), extended with S_{t-1} for
      nodes that have second-order ('_prev2') transitions.
    - Deterministic KL-bounded likelihood tempering via exact binary search.
    - Immutability of base model G_0 during inference (Isolation).
    - Zero sensitivity to non-DBN metadata keys (Stability).
    """

    def __init__(
        self,
        nodes: Sequence[NodeSpec],
        intra_edges: Sequence[Tuple[str, str]],
        inter_edges: Sequence[Tuple[str, str]],
        initial_cpts: Mapping[str, CPT],
        transition_cpts: Mapping[str, CPT],
        missingness_cpts: Optional[Mapping[str, CPT]] = None,
        eps: float = 1e-6,
        first_slice_cpts: Optional[Mapping[str, CPT]] = None,
        context_transition_cpts: Optional[Mapping[str, CPT]] = None,
    ) -> None:
        """
        first_slice_cpts: optional latent CPTs used only on an entity's first observed slice, where the
            all-slice marginals in `initial_cpts` can be badly off. Missing nodes fall back to `initial_cpts`.
        context_transition_cpts: optional P(M_t | S_{t-1}, M_{t-1}) for context nodes that record what
            happened earlier. A change in M_t then counts as evidence about the previous latent state.
        """
        self.eps = eps
        self.nodes: Dict[str, NodeSpec] = {n.name: n for n in nodes}
        self.intra_edges: Tuple[Tuple[str, str], ...] = tuple(intra_edges)
        self.inter_edges: Tuple[Tuple[str, str], ...] = tuple(inter_edges)

        # Validate intra-slice DAG
        self.intra_dag = nx.DiGraph()
        for n in nodes:
            self.intra_dag.add_node(n.name, role=n.role)
        for u, v in self.intra_edges:
            if u not in self.nodes or v not in self.nodes:
                raise ValueError(f"Unknown node in intra_edge ({u}, {v}).")
            self.intra_dag.add_edge(u, v)
        if not nx.is_directed_acyclic_graph(self.intra_dag):
            raise ValueError("Intra-slice graph G_0 must be a DAG.")

        self.initial_cpts: Dict[str, CPT] = dict(initial_cpts)
        self.transition_cpts: Dict[str, CPT] = dict(transition_cpts)
        self.missingness_cpts: Dict[str, CPT] = dict(missingness_cpts or {})
        self.first_slice_cpts: Dict[str, CPT] = dict(first_slice_cpts or {})
        self.context_transition_cpts: Dict[str, CPT] = dict(context_transition_cpts or {})

        # Validate inter-slice edges (must point into latent nodes or modelled context transitions)
        for u, v in self.inter_edges:
            if u not in self.nodes or v not in self.nodes:
                raise ValueError(f"Unknown node in inter_edge ({u}, {v}).")
            v_ok = self.nodes[v].role.is_latent or v in self.context_transition_cpts
            if not self.nodes[u].role.is_latent or not v_ok:
                raise ValueError(f"Inter-slice edge ({u} -> {v}) must connect latent nodes.")

        # Ordered latent nodes in topological order
        topo = list(nx.topological_sort(self.intra_dag))
        self.latent_nodes: Tuple[str, ...] = tuple(
            n for n in topo if self.nodes[n].role.is_latent
        )
        self.observed_nodes: Tuple[str, ...] = tuple(
            n for n in topo if self.nodes[n].role == NodeRole.OBSERVED
        )
        self.context_nodes: Tuple[str, ...] = tuple(
            n for n in topo if self.nodes[n].role == NodeRole.CONTEXT
        )

        self.latent_pos: Dict[str, int] = {n: i for i, n in enumerate(self.latent_nodes)}
        # Latent nodes whose previous value is carried in the belief vector, so that '_prev2' parents keep
        # filtering exact. This memory is internal: it adds no node to the graph.
        self.memory_nodes: Tuple[str, ...] = tuple(
            n
            for n in self.latent_nodes
            if any(f"{n}_prev2" in cpt.parents for cpt in self.transition_cpts.values())
        )
        self._memory_pos: Dict[str, int] = {
            n: len(self.latent_nodes) + i for i, n in enumerate(self.memory_nodes)
        }
        self.latent_cards: Tuple[int, ...] = tuple(
            len(self.nodes[n].states) for n in self.latent_nodes + self.memory_nodes
        )
        self.n_latent_states: int = int(np.prod(self.latent_cards))

        if self.n_latent_states > 65536:
            raise ValueError(
                f"Joint latent state space ({self.n_latent_states}) exceeds exact vector cap (65536)."
            )

        # State index grid: shape (n_latent_states, len(latent_nodes) + len(memory_nodes))
        self._state_grid: np.ndarray = np.array(
            list(product(*[range(c) for c in self.latent_cards])), dtype=np.int32
        )

        # Caches for exact transition matrices keyed by context_meta tuple
        self._transition_cache: Dict[Tuple[Tuple[str, int], ...], np.ndarray] = {}
        self._unconditioned_prior: np.ndarray = self._compute_unconditioned_prior()

    def _context_indices(self, context_meta: Mapping[str, str]) -> Dict[str, int]:
        """Extract ONLY known context variables and ignore irrelevant metadata."""
        idx_map: Dict[str, int] = {}
        for cname in self.context_nodes:
            if cname in context_meta:
                val = context_meta[cname]
                spec = self.nodes[cname]
                if val in spec.state_to_idx:
                    idx_map[cname] = spec.state_to_idx[val]
        return idx_map

    def _compute_unconditioned_prior(self) -> np.ndarray:
        """Compute marginal prior P_0(S_0) by marginalizing over context nodes M_0."""
        if not self.context_nodes:
            return self.initial_prior({})
        ctx_cards = [len(self.nodes[c].states) for c in self.context_nodes]
        total = np.zeros(self.n_latent_states, dtype=np.float64)
        for combo in product(*[range(k) for k in ctx_cards]):
            p_m = 1.0
            meta_dict: Dict[str, str] = {}
            for cname, cidx in zip(self.context_nodes, combo):
                spec = self.nodes[cname]
                meta_dict[cname] = spec.states[cidx]
                cpt = self.initial_cpts.get(cname)
                if cpt is not None and len(cpt.parents) == 0:
                    p_m *= float(cpt.table[cidx])
                else:
                    p_m *= 1.0 / len(spec.states)
            total += p_m * self.initial_prior(meta_dict)
        s = total.sum()
        return total / s if s > 0 else np.full(self.n_latent_states, 1.0 / self.n_latent_states)

    @property
    def prior_belief(self) -> np.ndarray:
        """Read-only unconditioned prior P_0(S_0)."""
        return self._unconditioned_prior.copy()

    def _eval_cpt_on_grid(
        self,
        cpt: CPT,
        curr_grid: np.ndarray,
        context_idx: Mapping[str, int],
        prev_grid: Optional[np.ndarray] = None,
    ) -> np.ndarray:
        """Evaluate P(child | parents) across all rows of curr_grid (or broadcast prev x curr)."""
        child_col = self.latent_pos[cpt.child]
        is_pair = prev_grid is not None

        indices: List[np.ndarray | int] = []
        for pname in cpt.parents:
            if pname.endswith("_prev2"):
                if not is_pair:
                    raise ValueError(f"CPT '{cpt.child}' needs prev_grid for parent '{pname}'.")
                indices.append(prev_grid[:, self._memory_pos[pname[:-6]]][:, None])
            elif pname.endswith("_prev"):
                base = pname[:-5]
                if not is_pair:
                    raise ValueError(f"CPT '{cpt.child}' needs prev_grid for parent '{pname}'.")
                indices.append(prev_grid[:, self.latent_pos[base]][:, None])
            elif pname in self.latent_pos:
                col = curr_grid[:, self.latent_pos[pname]]
                indices.append(col[None, :] if is_pair else col)
            elif pname in context_idx:
                indices.append(context_idx[pname])
            elif pname in self.context_nodes:
                # Marginalize missing context variable using its prior
                return self._eval_cpt_marginalizing_missing_context(
                    cpt, curr_grid, context_idx, prev_grid
                )
            else:
                raise ValueError(f"Unsupported parent '{pname}' in CPT '{cpt.child}'.")

        child_vals = curr_grid[:, child_col]
        indices.append(child_vals[None, :] if is_pair else child_vals)
        return np.asarray(cpt.table[tuple(indices)], dtype=np.float64)

    def _eval_cpt_marginalizing_missing_context(
        self,
        cpt: CPT,
        curr_grid: np.ndarray,
        context_idx: Mapping[str, int],
        prev_grid: Optional[np.ndarray],
    ) -> np.ndarray:
        missing = [p for p in cpt.parents if p in self.context_nodes and p not in context_idx]
        cards = [len(self.nodes[m].states) for m in missing]
        out_shape = (
            (len(prev_grid), len(curr_grid)) if prev_grid is not None else (len(curr_grid),)
        )
        acc = np.zeros(out_shape, dtype=np.float64)
        for combo in product(*[range(c) for c in cards]):
            w = 1.0
            extended = dict(context_idx)
            for m, idx in zip(missing, combo):
                extended[m] = idx
                mcpt = self.initial_cpts.get(m)
                w *= float(mcpt.table[idx]) if (mcpt is not None and not mcpt.parents) else (1.0 / len(self.nodes[m].states))
            acc += w * self._eval_cpt_on_grid(cpt, curr_grid, extended, prev_grid)
        return acc

    def initial_prior(self, context_meta: Mapping[str, str], first_slice: bool = False) -> np.ndarray:
        """Compute exact initial joint distribution P_0(S_0 | m_0).

        `first_slice=True` uses the first-observed-slice tables where they exist; the default is the
        marginal over all slices, which the static model and the reference graph view need.
        """
        ctx_idx = self._context_indices(context_meta)
        prob = np.ones(self.n_latent_states, dtype=np.float64)
        for node in self.latent_nodes:
            cpt = self.first_slice_cpts.get(node, self.initial_cpts[node]) if first_slice else self.initial_cpts[node]
            prob *= self._eval_cpt_on_grid(cpt, self._state_grid, ctx_idx)
        for node, col in self._memory_pos.items():
            prob *= self._state_grid[:, col] == self._inactive_index(node)
        total = prob.sum()
        if total <= 0:
            return np.full(self.n_latent_states, 1.0 / self.n_latent_states)
        return prob / total

    def _inactive_index(self, node: str) -> int:
        spec = self.nodes[node]
        return spec.state_to_idx[spec.inactive_state]  # type: ignore[index]

    def transition_matrix(self, context_meta: Mapping[str, str]) -> np.ndarray:
        """Return exact transition matrix T[i, j] = P(S_t = j | S_{t-1} = i, m_t)."""
        ctx_idx = self._context_indices(context_meta)
        cache_key = tuple(sorted(ctx_idx.items()))
        if cache_key in self._transition_cache:
            return self._transition_cache[cache_key]

        mat = np.ones((self.n_latent_states, self.n_latent_states), dtype=np.float64)
        for node in self.latent_nodes:
            cpt = self.transition_cpts.get(node, self.initial_cpts[node])
            mat *= self._eval_cpt_on_grid(
                cpt,
                curr_grid=self._state_grid,
                context_idx=ctx_idx,
                prev_grid=self._state_grid,
            )
        # Memory columns copy yesterday's value of their node
        for node, col in self._memory_pos.items():
            mat *= self._state_grid[:, self.latent_pos[node]][:, None] == self._state_grid[:, col][None, :]
        # Normalize each row for numerical cleanliness
        row_sums = mat.sum(axis=1, keepdims=True)
        row_sums = np.where(row_sums > 0, row_sums, 1.0)
        mat = mat / row_sums
        mat.setflags(write=False)
        self._transition_cache[cache_key] = mat
        return mat

    def _context_change_likelihood(
        self, prev_context_meta: Mapping[str, str], context_meta: Mapping[str, str]
    ) -> np.ndarray:
        """P(m_t | S_{t-1}, m_{t-1}) for every previous latent state; unknown context values are skipped."""
        now, before = self._context_indices(context_meta), self._context_indices(prev_context_meta)
        lik = np.ones(self.n_latent_states, dtype=np.float64)
        for child, cpt in self.context_transition_cpts.items():
            bases = [p[:-5] for p in cpt.parents]
            if child not in now or any(b not in self.latent_pos and b not in before for b in bases):
                continue
            idx = [self._state_grid[:, self.latent_pos[b]] if b in self.latent_pos else before[b] for b in bases]
            lik *= cpt.table[tuple(idx) + (now[child],)]
        return lik

    def predict_step(
        self,
        prev_belief: Optional[np.ndarray],
        context_meta: Mapping[str, str],
        prev_context_meta: Optional[Mapping[str, str]] = None,
        evidence_context_meta: Optional[Mapping[str, str]] = None,
    ) -> np.ndarray:
        """Time update: P_pred(S_t | C_{1:t-1}, m_t).

        `evidence_context_meta` is the context that tells us about yesterday; it defaults to `context_meta`.
        A counterfactual passes the context that was really observed, because forcing today's driver to
        another value must not change what is known about yesterday.
        """
        if prev_belief is None:
            return self.initial_prior(context_meta, first_slice=True)
        if self.context_transition_cpts:
            if prev_context_meta is None:
                raise ValueError("This DBN learns from context changes: pass the previous step's context.")
            evidence = context_meta if evidence_context_meta is None else evidence_context_meta
            weighted = prev_belief * self._context_change_likelihood(prev_context_meta, evidence)
            if weighted.sum() > 0:
                prev_belief = weighted / weighted.sum()
        T = self.transition_matrix(context_meta)
        pred = prev_belief @ T
        s = pred.sum()
        return pred / s if s > 0 else self.initial_prior(context_meta)

    def observation_log_likelihood(
        self,
        observations: Mapping[str, str],
        context_meta: Mapping[str, str],
        use_missingness_indicators: bool = False,
    ) -> np.ndarray:
        """Compute exact log-likelihood across all joint latent states.

        - Default (`use_missingness_indicators=False`): omits unobserved factors log P(O_k | Pa(O_k)),
          performing exact marginalization sum_{o_k} P(O_k=o_k | Pa(O_k)) = 1. Statistically unbiased
          under MAR (ignorable missingness) and immune to prospective clinician-ordering shortcut bias.
        - Selection Model (`use_missingness_indicators=True`): augments the marginalized likelihood with
          explicit missingness-indicator factors log P(R_{k,t} | Pa(O_k), m_t) learned on training data
          to capture state-dependent / informative observation patterns (Rubin selection factorization).
        """
        ctx_idx = self._context_indices(context_meta)
        log_lik = np.zeros(self.n_latent_states, dtype=np.float64)

        for oname in self.observed_nodes:
            spec = self.nodes[oname]
            is_observed = oname in observations and observations[oname] in spec.state_to_idx
            if is_observed:
                obs_idx = spec.state_to_idx[observations[oname]]
                cpt = self.initial_cpts[oname]
                prob_o = self._eval_obs_cpt(cpt, obs_idx, ctx_idx)
                log_lik += np.log(np.clip(prob_o, self.eps, 1.0))

            if use_missingness_indicators and oname in self.missingness_cpts:
                r_cpt = self.missingness_cpts[oname]
                r_idx = 1 if is_observed else 0  # ("Absent", "Observed")
                prob_r = self._eval_obs_cpt(r_cpt, r_idx, ctx_idx)
                log_lik += np.log(np.clip(prob_r, self.eps, 1.0))

        return log_lik

    def _eval_obs_cpt(
        self,
        cpt: CPT,
        obs_idx: int,
        ctx_idx: Mapping[str, int],
    ) -> np.ndarray:
        missing = [p for p in cpt.parents if p in self.context_nodes and p not in ctx_idx]
        if missing:
            cards = [len(self.nodes[m].states) for m in missing]
            acc = np.zeros(self.n_latent_states, dtype=np.float64)
            for combo in product(*[range(c) for c in cards]):
                w = 1.0
                ext = dict(ctx_idx)
                for m, idx in zip(missing, combo):
                    ext[m] = idx
                    mcpt = self.initial_cpts.get(m)
                    w *= float(mcpt.table[idx]) if (mcpt is not None and not mcpt.parents) else (1.0 / len(self.nodes[m].states))
                acc += w * self._eval_obs_cpt(cpt, obs_idx, ext)
            return acc

        indices: List[np.ndarray | int] = []
        for pname in cpt.parents:
            if pname in self.latent_pos:
                indices.append(self._state_grid[:, self.latent_pos[pname]])
            elif pname in ctx_idx:
                indices.append(ctx_idx[pname])
            else:
                raise ValueError(f"Unsupported observation parent '{pname}' in '{cpt.child}'.")
        indices.append(obs_idx)
        return np.asarray(cpt.table[tuple(indices)], dtype=np.float64)

    def kl_bounded_update(
        self,
        pred_belief: np.ndarray,
        log_lik: np.ndarray,
        gamma_max: float = 0.85,
        kl_max: float = 1.5,
    ) -> Tuple[float, np.ndarray, float]:
        """Exact KL-bounded tempered Bayesian update.

        Finds the unique maximum gamma_t in (0, gamma_max] such that:
            D_KL( P_gamma || P_pred ) <= kl_max
        Guaranteed deterministic by monotonicity of exponential tilting KL.
        """
        log_pred = np.log(np.clip(pred_belief, 1e-15, 1.0))

        def _posterior(gamma: float) -> Tuple[np.ndarray, float]:
            log_unnorm = log_pred + gamma * log_lik
            log_unnorm -= np.max(log_unnorm)
            unnorm = np.exp(log_unnorm)
            q = unnorm / np.sum(unnorm)
            kl = kl_divergence_discrete(q, pred_belief)
            return q, kl

        q_max, kl_at_max = _posterior(gamma_max)
        if kl_at_max <= kl_max:
            return float(gamma_max), q_max, float(kl_at_max)

        # Exact monotonic binary search over [0, gamma_max]
        lo, hi = 0.0, float(gamma_max)
        best_q, best_kl = pred_belief.copy(), 0.0
        for _ in range(32):
            mid = 0.5 * (lo + hi)
            q_mid, kl_mid = _posterior(mid)
            if kl_mid <= kl_max:
                lo = mid
                best_q, best_kl = q_mid, kl_mid
            else:
                hi = mid
        return float(lo), best_q, float(best_kl)

    def filter_step(
        self,
        prev_belief: Optional[np.ndarray],
        context: StructuredContext,
        gamma_max: float = 0.85,
        kl_max: float = 1.5,
        use_missingness_indicators: bool = False,
        prev_context: Optional[StructuredContext] = None,
        evidence_context: Optional[StructuredContext] = None,
    ) -> FilterStepResult:
        """Run one exact KL-bounded 2T-DBN filtering step for C_t.

        `prev_context` (C_{t-1}) is required after the first step when the DBN has context transitions.
        See `predict_step` for `evidence_context`.
        """
        pred = self.predict_step(
            prev_belief,
            context.context_meta,
            prev_context_meta=None if prev_context is None else prev_context.context_meta,
            evidence_context_meta=None if evidence_context is None else evidence_context.context_meta,
        )
        log_lik = self.observation_log_likelihood(
            context.observations,
            context.context_meta,
            use_missingness_indicators=use_missingness_indicators,
        )
        gamma_t, post, kl = self.kl_bounded_update(
            pred_belief=pred,
            log_lik=log_lik,
            gamma_max=gamma_max,
            kl_max=kl_max,
        )
        return FilterStepResult(
            pred_belief=pred,
            posterior_belief=post,
            gamma_t=gamma_t,
            kl_divergence=kl,
            log_likelihood=log_lik,
        )

    def filter_sequence(
        self,
        contexts: Sequence[StructuredContext],
        gamma_max: float = 0.85,
        kl_max: float = 1.5,
    ) -> List[FilterStepResult]:
        """Filter one entity's time-ordered contexts C_1..C_T, starting from its first-slice prior."""
        steps: List[FilterStepResult] = []
        for i, ctx in enumerate(contexts):
            steps.append(
                self.filter_step(
                    prev_belief=steps[-1].posterior_belief if steps else None,
                    context=ctx,
                    gamma_max=gamma_max,
                    kl_max=kl_max,
                    prev_context=contexts[i - 1] if i else None,
                )
            )
        return steps

    def static_step(
        self,
        context: StructuredContext,
        gamma: float = 1.0,
        use_missingness_indicators: bool = False,
    ) -> FilterStepResult:
        """Single-slice Static Bayesian inference (no temporal state carry-over; Baseline B4)."""
        pred = self.initial_prior(context.context_meta)
        log_lik = self.observation_log_likelihood(
            context.observations,
            context.context_meta,
            use_missingness_indicators=use_missingness_indicators,
        )
        gamma_t, post, kl = self.kl_bounded_update(
            pred_belief=pred,
            log_lik=log_lik,
            gamma_max=gamma,
            kl_max=1e9,
        )
        return FilterStepResult(
            pred_belief=pred,
            posterior_belief=post,
            gamma_t=gamma_t,
            kl_divergence=kl,
            log_likelihood=log_lik,
        )

    # ---- Marginal & Joint Query Helpers ----

    def marginal_probs(self, belief: np.ndarray, node: str) -> Dict[str, float]:
        """Exact marginal distribution P(node = s) from joint belief vector."""
        col = self.latent_pos[node]
        spec = self.nodes[node]
        vals = self._state_grid[:, col]
        return {
            state: float(belief[vals == idx].sum())
            for idx, state in enumerate(spec.states)
        }

    def active_prob(self, belief: np.ndarray, node: str) -> float:
        """Exact marginal probability P(node in active_states)."""
        col = self.latent_pos[node]
        active_idx = self.nodes[node].active_indices
        mask = np.isin(self._state_grid[:, col], active_idx)
        return float(belief[mask].sum())

    def joint_active_prob(
        self,
        belief: np.ndarray,
        nodes: Sequence[str],
        state_overrides: Optional[Mapping[str, Sequence[str]]] = None,
    ) -> float:
        """Exact joint probability P(all v in nodes are in their active/specified states)."""
        mask = np.ones(self.n_latent_states, dtype=bool)
        for node in nodes:
            col = self.latent_pos[node]
            if state_overrides and node in state_overrides:
                s_map = self.nodes[node].state_to_idx
                active_idx = [s_map[s] for s in state_overrides[node] if s in s_map]
            else:
                active_idx = self.nodes[node].active_indices
            mask &= np.isin(self._state_grid[:, col], active_idx)
        return float(belief[mask].sum())

    def obs_likelihood_given_parent_active(
        self,
        parent: str,
        obs_node: str,
        obs_val: str,
        belief: np.ndarray,
        context_meta: Mapping[str, str],
    ) -> float:
        """Compute P(O = obs_val | parent in active_states, m_t) marginalized over other parents."""
        spec_o = self.nodes[obs_node]
        if obs_val not in spec_o.state_to_idx:
            return 0.0
        obs_idx = spec_o.state_to_idx[obs_val]
        ctx_idx = self._context_indices(context_meta)
        cpt = self.initial_cpts[obs_node]
        p_o_given_s = self._eval_obs_cpt(cpt, obs_idx, ctx_idx)

        col = self.latent_pos[parent]
        mask = np.isin(self._state_grid[:, col], self.nodes[parent].active_indices)
        denom = float(belief[mask].sum())
        if denom <= 1e-12:
            # Fall back to uniform over active states
            return float(np.mean(p_o_given_s[mask])) if np.any(mask) else 0.0
        return float(np.sum(belief[mask] * p_o_given_s[mask]) / denom)

    # ---- Dirichlet-Smoothed MAP Parameter Learning ----

    def fit_parameters(
        self,
        train_df: pd.DataFrame,
        entity_col: str = "entity_id",
        time_col: str = "t",
        alpha: float = 1.0,
        prior_strength: float = 2.0,
    ) -> "TwoSliceDBN":
        """Return a NEW TwoSliceDBN with CPTs learned via Dirichlet MAP strictly on train_df.

        Combines expert prior tables (weighted by prior_strength) with empirical counts + alpha,
        preventing zero-probability collapse and preserving G_0 immutability.
        """
        df = train_df.sort_values([entity_col, time_col]).reset_index(drop=True)

        # Build shifted previous-slice columns within each entity
        prev_df = df.copy()
        by_entity = df.groupby(entity_col)
        nth_row = by_entity.cumcount()
        for node in self.latent_nodes + self.context_nodes:
            if node in df.columns:
                prev_df[f"{node}_prev"] = by_entity[node].shift(1)
        for node in self.memory_nodes:
            if node in df.columns:
                # On an entity's second row, two steps ago lies before the first slice: inactive
                prev_df[f"{node}_prev2"] = by_entity[node].shift(2).mask(nth_row == 1, self.nodes[node].inactive_state)

        def _fit_single_cpt(old_cpt: CPT, data: pd.DataFrame) -> CPT:
            needed_cols = list(old_cpt.parents) + [old_cpt.child]
            if any(c not in data.columns for c in needed_cols):
                return old_cpt
            sub = data[needed_cols].dropna()
            if len(sub) == 0:
                return old_cpt

            counts = np.zeros_like(old_cpt.table, dtype=np.float64)
            child_map = {s: i for i, s in enumerate(old_cpt.child_states)}
            parent_maps = [{s: i for i, s in enumerate(ps)} for ps in old_cpt.parent_states]

            for row in sub.itertuples(index=False):
                *pvals, cval = row
                if cval not in child_map:
                    continue
                try:
                    idx = tuple(pm[pv] for pm, pv in zip(parent_maps, pvals)) + (child_map[cval],)
                except KeyError:
                    continue
                counts[idx] += 1.0

            # Dirichlet MAP combining expert prior + uniform smoothing alpha
            pseudo = prior_strength * old_cpt.table + alpha
            smoothed = counts + pseudo
            probs = smoothed / smoothed.sum(axis=-1, keepdims=True)
            return CPT(
                child=old_cpt.child,
                parents=old_cpt.parents,
                child_states=old_cpt.child_states,
                parent_states=old_cpt.parent_states,
                table=probs,
            )

        new_initial: Dict[str, CPT] = {}
        for name, cpt in self.initial_cpts.items():
            new_initial[name] = _fit_single_cpt(cpt, df)

        new_trans: Dict[str, CPT] = {}
        for name, cpt in self.transition_cpts.items():
            new_trans[name] = _fit_single_cpt(cpt, prev_df)

        new_first = {name: _fit_single_cpt(cpt, df[nth_row == 0]) for name, cpt in self.first_slice_cpts.items()}
        new_context = {name: _fit_single_cpt(cpt, prev_df) for name, cpt in self.context_transition_cpts.items()}

        # Learn optional Rubin selection-model missingness CPTs P(R_{k,t} | Pa(O_k), M_t)
        new_missingness: Dict[str, CPT] = {}
        valid_states_by_obs = {o: set(self.nodes[o].states) for o in self.observed_nodes}
        for oname in self.observed_nodes:
            if oname not in df.columns or oname not in self.initial_cpts:
                continue
            cand_parents = list(dict.fromkeys(list(self.initial_cpts[oname].parents) + list(self.context_nodes)))
            r_parents = tuple(p for p in cand_parents if p in df.columns and p in self.nodes)
            if not r_parents:
                continue
            parent_states = tuple(tuple(self.nodes[p].states) for p in r_parents)
            parent_maps = [{s: i for i, s in enumerate(ps)} for ps in parent_states]
            shape = tuple(len(ps) for ps in parent_states) + (2,)
            r_counts = np.zeros(shape, dtype=np.float64)
            sub_r = df[list(r_parents) + [oname]].dropna(subset=list(r_parents))
            valid_o = valid_states_by_obs[oname]
            for row in sub_r.itertuples(index=False):
                *pvals, oval = row
                try:
                    p_idx = tuple(pm[pv] for pm, pv in zip(parent_maps, pvals))
                except KeyError:
                    continue
                r_val = 1 if (pd.notna(oval) and oval in valid_o) else 0
                r_counts[p_idx + (r_val,)] += 1.0
            r_smoothed = r_counts + alpha
            r_probs = r_smoothed / r_smoothed.sum(axis=-1, keepdims=True)
            new_missingness[oname] = CPT(
                child=f"R_{oname}",
                parents=r_parents,
                child_states=("Absent", "Observed"),
                parent_states=parent_states,
                table=r_probs,
            )

        return TwoSliceDBN(
            nodes=list(self.nodes.values()),
            intra_edges=self.intra_edges,
            inter_edges=self.inter_edges,
            initial_cpts=new_initial,
            transition_cpts=new_trans,
            missingness_cpts=new_missingness,
            eps=self.eps,
            first_slice_cpts=new_first,
            context_transition_cpts=new_context,
        )
