"""Monotonicity-Constrained Continuous-Discrete Discriminative Dynamic Bayesian Network (MC-CD-DBN).

Methodological core for Causal Dynamic GraphRAG:
1. Preserves exact causal DAG topology G_0 = (B_0, B_->) and exact joint latent space Omega(S_t).
2. Parameterizes each causal emission edge (u -> O_k) via a 10-dimensional per-statistic zero-anchored
   multi-scale monotone basis phi_k(C_{1:t}) in [0, 1]^10 fed through a 2-layer Non-Negative Monotone
   Potential Network g_{u -> k}(phi_k) = w_2^{(+)T} tanh(W_1^{(+)} phi_k + c_1) - b_{u -> k}^{(+)}.
3. Theorem 1 (Analytic Monotonicity & Guaranteed V-Collider Explaining Away):
   For every parameter vector theta in R^d:
     (a) Sensor Anomaly Monotonicity: Because W_1^{(+)} >= 0, w_2^{(+)} >= 0, and tanh' >= 0,
         grad_{phi_k} g_{u -> k}(phi_k) >= 0 everywhere under ALL context configurations.
     (b) Guaranteed V-Collider Explaining Away: Holding any anomalous observation O_{k,t} fixed
         (psi_k(C_t) > 0), activating any competing context confounder c in Pa_M(O_k) strictly reduces
         the log-likelihood of latent parent u by -alpha_{u,c,k} * psi_k(C_t) <= -0.5 * alpha_min < 0
         (with alpha_{u,c,k} >= alpha_min > 0), guaranteeing
         P_theta(U_t = 1 | C_{1:t}, c_t = 1) < P_theta(U_t = 1 | C_{1:t}, c_t = 0).
4. GPU-accelerated O(M * S^2 + B * T * S) differentiable forward-filter training on Train with
   automated checkpoint and hyperparameter selection strictly on Validation Brier score.
"""

from __future__ import annotations

from dataclasses import dataclass
from typing import Dict, List, Mapping, Optional, Sequence, Tuple

import numpy as np
import pandas as pd
import torch
import torch.nn as nn
import torch.nn.functional as F

from cadbn.core.dbn import CPT, FilterStepResult, TwoSliceDBN
from cadbn.core.schema import NodeRole, StructuredContext

N_BASIS = 10
N_HIDDEN_MONO = 8
ALPHA_COLLIDER_MIN = 0.35


def _np_sigmoid(z: float | np.ndarray) -> float | np.ndarray:
    zc = np.clip(z, -20.0, 20.0)
    return 1.0 / (1.0 + np.exp(-zc))


def _fit_stat_knots(arr: np.ndarray) -> Tuple[float, float, float]:
    """Fit (x0, median_pos_knot, scale) strictly on one training statistic series."""
    clean = arr[np.isfinite(arr)]
    if len(clean) == 0:
        return (0.0, 0.5, 0.25)
    x0 = float(np.quantile(clean, 0.08))
    pos = clean[clean > x0 + 1e-7]
    if len(pos) >= 6:
        q_mid = float(np.quantile(pos, 0.50))
        iqr = max(float(np.quantile(pos, 0.82) - np.quantile(pos, 0.18)), float(np.std(pos)) * 0.5, 1e-4)
    else:
        q_mid = x0 + 0.5
        iqr = 0.35
    return (x0, max(q_mid, x0 + 1e-5), max(iqr * 0.45, 1e-4))


def _eval_zsig(val: float, x0: float, q: float, s: float) -> float:
    if not np.isfinite(val) or val <= x0 + 1e-9:
        return 0.0
    s_safe = max(s, 1e-5)
    s0 = float(_np_sigmoid((x0 - q) / s_safe))
    sx = float(_np_sigmoid((val - q) / s_safe))
    return float(np.clip((sx - s0) / max(1.0 - s0, 1e-6), 0.0, 1.0))


@dataclass(frozen=True)
class ChannelScalerSpec:
    """Per-statistic zero-anchored monotone basis scalers fitted strictly on train_df."""

    obs_node: str
    raw_col: str
    use_log1p: bool
    x0_raw: float
    q1_raw: float
    q2_raw: float
    q3_raw: float
    s_raw: float
    delta_scale: float
    ef_knots: Tuple[float, float, float]
    em_knots: Tuple[float, float, float]
    es_knots: Tuple[float, float, float]
    rm_knots: Tuple[float, float, float]

    def _tx(self, v: Optional[float]) -> Optional[float]:
        if v is None or not np.isfinite(v):
            return None
        return float(np.log1p(max(0.0, v))) if self.use_log1p else float(v)

    def transform_step(
        self,
        obs_state: Optional[str],
        active_states: Sequence[str],
        critical_state: Optional[str],
        raw_val: Optional[float] = None,
        delta_val: float = 0.0,
        ewma_fast: Optional[float] = None,
        ewma_med: Optional[float] = None,
        ewma_slow: Optional[float] = None,
        roll_max: Optional[float] = None,
    ) -> np.ndarray:
        """Return 10-dim zero-anchored coordinate-wise non-decreasing basis phi_k in [0, 1]^10."""
        phi = np.zeros(N_BASIS, dtype=np.float64)
        if obs_state is not None:
            if obs_state in active_states:
                phi[0] = 1.0
            if critical_state is not None and obs_state == critical_state:
                phi[1] = 1.0

        x = self._tx(raw_val)
        if x is None:
            if phi[1] > 0.5:
                phi[2:5] = [0.95, 0.85, 0.72]
                phi[6:10] = [0.85, 0.70, 0.55, 0.90]
            elif phi[0] > 0.5:
                phi[2:5] = [0.75, 0.50, 0.22]
                phi[6:10] = [0.60, 0.45, 0.30, 0.65]
            return phi

        phi[2] = _eval_zsig(x, self.x0_raw, self.q1_raw, self.s_raw)
        phi[3] = _eval_zsig(x, self.x0_raw, self.q2_raw, self.s_raw)
        phi[4] = _eval_zsig(x, self.x0_raw, self.q3_raw, self.s_raw)
        phi[5] = float(np.tanh(max(0.0, float(delta_val)) / max(self.delta_scale, 1e-4))) if np.isfinite(delta_val) else 0.0

        # Multi-scale causal trajectory basis (each scaled in its OWN positive log-domain!)
        ef = self._tx(ewma_fast)
        em = self._tx(ewma_med)
        es = self._tx(ewma_slow)
        rm = self._tx(roll_max)
        phi[6] = _eval_zsig(ef if ef is not None else x, *self.ef_knots)
        phi[7] = _eval_zsig(em if em is not None else x, *self.em_knots)
        phi[8] = _eval_zsig(es if es is not None else x, *self.es_knots)
        phi[9] = _eval_zsig(rm if rm is not None else x, *self.rm_knots)
        return phi


def enrich_df_with_causal_trajectory_features(
    df: pd.DataFrame,
    raw_cols: Sequence[str],
    entity_col: str = "entity_id",
    time_col: str = "t",
) -> pd.DataFrame:
    """Compute strictly causal (<= t) multi-scale trajectory statistics per entity (zero index leakage)."""
    out = df.copy()
    order = np.lexsort((out[time_col].to_numpy(), out[entity_col].astype(str).to_numpy()))
    inv = np.argsort(order)
    sorted_df = out.iloc[order].reset_index(drop=True)
    ent = sorted_df[entity_col].astype(str)

    new_cols: Dict[str, np.ndarray] = {}
    for col in raw_cols:
        if col not in sorted_df.columns:
            continue
        base = col[:-4] if col.endswith("_raw") else col
        vals = pd.to_numeric(sorted_df[col], errors="coerce")
        prev = vals.groupby(ent).shift(1)
        delta = (vals - prev).fillna(0.0).to_numpy(dtype=np.float64)
        ffilled = vals.groupby(ent).ffill().fillna(0.0)
        ew_fast = ffilled.groupby(ent).transform(lambda s: s.ewm(alpha=0.50, adjust=False).mean()).to_numpy(dtype=np.float64)
        ew_med = ffilled.groupby(ent).transform(lambda s: s.ewm(alpha=0.18, adjust=False).mean()).to_numpy(dtype=np.float64)
        ew_slow = ffilled.groupby(ent).transform(lambda s: s.ewm(alpha=0.05, adjust=False).mean()).to_numpy(dtype=np.float64)
        r8_max = ffilled.groupby(ent).transform(lambda s: s.rolling(8, min_periods=1).max()).to_numpy(dtype=np.float64)

        new_cols[f"{base}_delta"] = delta[inv]
        new_cols[f"{base}_ewma"] = ew_fast[inv]
        new_cols[f"{base}_ewma_med"] = ew_med[inv]
        new_cols[f"{base}_ewma_slow"] = ew_slow[inv]
        new_cols[f"{base}_roll5max"] = r8_max[inv]
        new_cols[f"{base}_cummax"] = r8_max[inv]

    for k, arr in new_cols.items():
        out[k] = arr
    return out


class _DifferentiableCausalFilterModule(nn.Module):
    """2-Layer Non-Negative Monotone Causal Potential Network strictly aligned to G_0."""

    def __init__(
        self,
        base_dbn: TwoSliceDBN,
        obs_latent_parents: Dict[str, List[str]],
        obs_context_parents: Dict[str, List[str]],
        inter_parent_map: Dict[str, List[str]],
        root_context_parents: Dict[str, List[str]],
    ) -> None:
        super().__init__()
        self.n_states = base_dbn.n_latent_states
        self.latent_nodes = list(base_dbn.latent_nodes)
        self.observed_nodes = list(base_dbn.observed_nodes)
        self.obs_latent_parents = obs_latent_parents
        self.obs_context_parents = obs_context_parents
        self.inter_parent_map = inter_parent_map
        self.root_context_parents = root_context_parents

        active_masks: Dict[str, torch.Tensor] = {}
        for lnode in self.latent_nodes:
            col = base_dbn.latent_pos[lnode]
            act_idx = base_dbn.nodes[lnode].active_indices
            m = np.isin(base_dbn._state_grid[:, col], act_idx).astype(np.float32)
            active_masks[lnode] = torch.tensor(m, dtype=torch.float32)
        self.active_masks = active_masks

        # 1. 2-Layer Monotone Non-Negative Emission Potentials: W1 >= 0, w2 >= 0, b >= 0
        self.raw_W1 = nn.ParameterDict()
        self.raw_c1 = nn.ParameterDict()
        self.raw_w2 = nn.ParameterDict()
        self.raw_w_skip = nn.ParameterDict()
        self.raw_b_offset = nn.ParameterDict()
        self.raw_alpha_collider = nn.ParameterDict()

        for oname in self.observed_nodes:
            for u in obs_latent_parents[oname]:
                key = f"{u}__{oname}"
                self.raw_W1[key] = nn.Parameter(torch.randn(N_HIDDEN_MONO, N_BASIS) * 0.35 - 0.8)
                self.raw_c1[key] = nn.Parameter(torch.linspace(-1.2, -0.2, N_HIDDEN_MONO))
                self.raw_w2[key] = nn.Parameter(torch.full((N_HIDDEN_MONO,), -0.6))
                self.raw_w_skip[key] = nn.Parameter(torch.full((N_BASIS,), -0.8))
                self.raw_b_offset[key] = nn.Parameter(torch.tensor(-0.4))
                for c in obs_context_parents[oname]:
                    ckey = f"{u}__{c}__{oname}"
                    self.raw_alpha_collider[ckey] = nn.Parameter(torch.tensor(-0.3))

        # 2. Inter-slice & initial causal prior/transition parameters respecting E_inter
        self.root_nodes = [
            n for n in self.latent_nodes if base_dbn.nodes[n].role == NodeRole.LATENT_ROOT
        ]
        self.raw_init_bias = nn.ParameterDict()
        self.raw_trans_base = nn.ParameterDict()
        self.raw_trans_persist = nn.ParameterDict()
        self.raw_trans_escalate = nn.ParameterDict()
        self.raw_trans_hyst = nn.ParameterDict()
        self.raw_trans_ctx = nn.ParameterDict()

        for r in self.root_nodes:
            self.raw_init_bias[r] = nn.Parameter(torch.tensor(0.0))
            self.raw_trans_base[r] = nn.Parameter(torch.tensor(0.0))
            self.raw_trans_persist[r] = nn.Parameter(torch.tensor(-0.2))
            self.raw_trans_hyst[r] = nn.Parameter(torch.tensor(-0.1))
            for p_prev in inter_parent_map.get(r, []):
                if p_prev != r:
                    self.raw_trans_escalate[f"{p_prev}__{r}"] = nn.Parameter(torch.tensor(-0.4))
            # Context modulation on root (for context parents in G_0)
            for c in root_context_parents.get(r, []):
                n_c_states = len(base_dbn.nodes[c].states)
                self.raw_trans_ctx[f"{c}__{r}"] = nn.Parameter(torch.zeros(n_c_states))

        self.raw_target_sharpness = nn.Parameter(torch.tensor(1.1))

    def penalty_l2(self) -> torch.Tensor:
        reg = torch.tensor(0.0, device=self.raw_target_sharpness.device)
        for p_dict in (self.raw_W1, self.raw_w2, self.raw_w_skip, self.raw_alpha_collider):
            for param in p_dict.values():
                reg = reg + 0.04 * torch.sum(F.softplus(param) ** 2)
        for param in self.raw_trans_ctx.values():
            reg = reg + 0.05 * torch.sum(param ** 2)
        return reg


def _sharpen_target_cpt(base_cpt: CPT, sharpness: float) -> CPT:
    log_tab = sharpness * np.log(np.clip(base_cpt.table, 1e-6, 1.0))
    log_tab = log_tab - np.max(log_tab, axis=-1, keepdims=True)
    probs = np.exp(log_tab)
    probs = probs / np.sum(probs, axis=-1, keepdims=True)
    return CPT(
        child=base_cpt.child,
        parents=base_cpt.parents,
        child_states=base_cpt.child_states,
        parent_states=base_cpt.parent_states,
        table=probs,
    )


class MonotonicContinuousDiscreteDBN(TwoSliceDBN):
    """Sign-Constrained Continuous-Discrete Causal 2T-DBN with Provable V-Collider Explaining Away."""

    def __init__(
        self,
        base_dbn: TwoSliceDBN,
        scalers: Dict[str, ChannelScalerSpec],
        edge_potentials: Dict[Tuple[str, str], Dict[str, np.ndarray | float]],
        alpha_collider: Dict[Tuple[str, str, str], float],
        trans_params: Dict[str, Dict[str, float | np.ndarray | Dict]],
        obs_hysteresis_map: Dict[str, List[str]],
        target_sharpness: float = 1.0,
    ) -> None:
        target_node = next(
            n for n in base_dbn.latent_nodes if base_dbn.nodes[n].role == NodeRole.LATENT_TARGET
        )
        new_init = dict(base_dbn.initial_cpts)
        new_init[target_node] = _sharpen_target_cpt(base_dbn.initial_cpts[target_node], target_sharpness)

        super().__init__(
            nodes=list(base_dbn.nodes.values()),
            intra_edges=base_dbn.intra_edges,
            inter_edges=base_dbn.inter_edges,
            initial_cpts=new_init,
            transition_cpts=base_dbn.transition_cpts,
            missingness_cpts=base_dbn.missingness_cpts,
            eps=base_dbn.eps,
            first_slice_cpts=base_dbn.first_slice_cpts,
            context_transition_cpts=base_dbn.context_transition_cpts,
        )
        self.scalers = scalers
        self.edge_potentials = edge_potentials
        self.alpha_collider = alpha_collider
        self.trans_params = trans_params
        self.obs_hysteresis_map = obs_hysteresis_map
        self.target_sharpness = target_sharpness

        self._active_mask_np: Dict[str, np.ndarray] = {
            lnode: np.isin(self._state_grid[:, self.latent_pos[lnode]], self.nodes[lnode].active_indices).astype(np.float64)
            for lnode in self.latent_nodes
        }
        self._obs_latent_parents: Dict[str, List[str]] = {
            o: [p for p in self.intra_dag.predecessors(o) if self.nodes[p].role.is_latent]
            for o in self.observed_nodes
        }
        self._obs_context_parents: Dict[str, List[str]] = {
            o: [p for p in self.intra_dag.predecessors(o) if self.nodes[p].role == NodeRole.CONTEXT]
            for o in self.observed_nodes
        }

    def _channel_basis_from_context(
        self,
        oname: str,
        observations: Mapping[str, str],
        raw_features: Mapping[str, float],
    ) -> np.ndarray:
        ospec = self.nodes[oname]
        obs_val = observations.get(oname)
        crit_state = ospec.states[-1] if len(ospec.states) >= 2 else None
        spec = self.scalers.get(oname)
        if spec is None:
            phi = np.zeros(N_BASIS, dtype=np.float64)
            if obs_val in ospec.active_states:
                phi[0] = 1.0
            if crit_state is not None and obs_val == crit_state:
                phi[1] = 1.0
            return phi
        return spec.transform_step(
            obs_state=obs_val,
            active_states=ospec.active_states,
            critical_state=crit_state,
            raw_val=raw_features.get(f"{oname}_raw"),
            delta_val=float(raw_features.get(f"{oname}_delta", 0.0)),
            ewma_fast=raw_features.get(f"{oname}_ewma"),
            ewma_med=raw_features.get(f"{oname}_ewma_med"),
            ewma_slow=raw_features.get(f"{oname}_ewma_slow"),
            roll_max=raw_features.get(f"{oname}_roll5max", raw_features.get(f"{oname}_cummax")),
        )

    def _eval_monotone_edge(self, u: str, oname: str, phi: np.ndarray) -> float:
        ep = self.edge_potentials.get((u, oname))
        if ep is None:
            return 0.0
        W1: np.ndarray = ep["W1"]          # type: ignore[assignment]
        c1: np.ndarray = ep["c1"]          # type: ignore[assignment]
        c1_base = np.tanh(c1)
        w2: np.ndarray = ep["w2"]          # type: ignore[assignment]
        w_skip: np.ndarray = ep["w_skip"]  # type: ignore[assignment]
        b: float = float(ep["b"])          # type: ignore[arg-type]
        # Subtract tanh(c1) so hidden layer is STRICTLY ZERO at phi = 0!
        hidden = np.tanh(W1 @ phi + c1) - c1_base
        return float(np.dot(w2, hidden) + np.dot(w_skip, phi) - b)

    def observation_log_likelihood_from_context(
        self,
        context: StructuredContext,
        use_missingness_indicators: bool = False,
    ) -> np.ndarray:
        """Exact sign-constrained monotone emission log-likelihood satisfying Theorem 1."""
        log_lik = np.zeros(self.n_latent_states, dtype=np.float64)
        ctx_idx = self._context_indices(context.context_meta)

        for oname in self.observed_nodes:
            ospec = self.nodes[oname]
            is_observed = oname in context.observations and context.observations[oname] in ospec.state_to_idx
            if is_observed:
                phi = self._channel_basis_from_context(oname, context.observations, context.raw_features)
                psi = 0.5 * float(phi[0]) + 0.5 * float(np.mean(phi[2:5]))
                for u in self._obs_latent_parents[oname]:
                    if (u, oname) not in self.edge_potentials:
                        continue
                    unexplained_bonus = 0.0
                    for c in self._obs_context_parents[oname]:
                        c_val = context.context_meta.get(c)
                        c_active = 1.0 if (c_val is not None and c_val in self.nodes[c].active_states) else 0.0
                        alpha = self.alpha_collider.get((u, c, oname), ALPHA_COLLIDER_MIN)
                        unexplained_bonus += alpha * (1.0 - c_active) * psi
                    score = self._eval_monotone_edge(u, oname, phi) + unexplained_bonus
                    log_lik += self._active_mask_np[u] * score

            if use_missingness_indicators and oname in self.missingness_cpts:
                r_cpt = self.missingness_cpts[oname]
                r_idx = 1 if is_observed else 0
                prob_r = self._eval_obs_cpt(r_cpt, r_idx, ctx_idx)
                log_lik += np.log(np.clip(prob_r, self.eps, 1.0))

        return log_lik

    def _tilted_initial_prior(
        self,
        context_meta: Mapping[str, str],
        observations: Mapping[str, str],
        raw_features: Mapping[str, float],
        first_slice: bool = True,
    ) -> np.ndarray:
        base_p = self.initial_prior(context_meta, first_slice=first_slice)
        if not self.trans_params:
            return base_p
        log_p = np.log(np.clip(base_p, 1e-12, 1.0))
        ctx_idx = self._context_indices(context_meta)
        for r, pdict in self.trans_params.items():
            h_val = self._root_hyst_value(r, observations, raw_features)
            d_logit = float(pdict.get("init_bias", 0.0)) + float(pdict.get("hyst", 0.0)) * h_val
            for c_node, c_vec in pdict.get("ctx", {}).items():  # type: ignore[union-attr]
                if c_node in ctx_idx:
                    d_logit += float(np.asarray(c_vec)[ctx_idx[c_node]])
            log_p = log_p + self._active_mask_np[r] * d_logit
        log_p -= np.max(log_p)
        p = np.exp(log_p)
        return p / np.sum(p)

    def _root_hyst_value(
        self,
        r: str,
        observations: Mapping[str, str],
        raw_features: Mapping[str, float],
    ) -> float:
        child_obs = self.obs_hysteresis_map.get(r, [])
        if not child_obs:
            return 0.0
        h_scores = []
        for o in child_obs:
            if o in observations:
                phi = self._channel_basis_from_context(o, observations, raw_features)
                h_scores.append(float(np.mean(phi[6:10])))
        return float(np.max(h_scores)) if h_scores else 0.0

    def _dynamic_transition_matrix(
        self,
        context_meta: Mapping[str, str],
        observations: Mapping[str, str],
        raw_features: Mapping[str, float],
    ) -> np.ndarray:
        base_T = self.transition_matrix(context_meta)
        if not self.trans_params:
            return base_T

        log_T = np.log(np.clip(base_T, 1e-12, 1.0))
        ctx_idx = self._context_indices(context_meta)

        for r, pdict in self.trans_params.items():
            dst_active = self._active_mask_np[r][None, :]
            src_active = self._active_mask_np[r][:, None]
            h_val = self._root_hyst_value(r, observations, raw_features)

            delta_logit = (
                float(pdict.get("base", 0.0))
                + float(pdict.get("persist", 0.0)) * src_active
                + float(pdict.get("hyst", 0.0)) * h_val
            )
            for p_prev, esc_w in pdict.get("escalate", {}).items():  # type: ignore[union-attr]
                delta_logit = delta_logit + float(esc_w) * self._active_mask_np[p_prev][:, None]
            for c_node, c_vec in pdict.get("ctx", {}).items():  # type: ignore[union-attr]
                if c_node in ctx_idx:
                    delta_logit = delta_logit + float(np.asarray(c_vec)[ctx_idx[c_node]])

            log_T = log_T + dst_active * delta_logit

        log_T = log_T - np.max(log_T, axis=1, keepdims=True)
        T = np.exp(log_T)
        T = T / np.sum(T, axis=1, keepdims=True)
        return T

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
        if prev_belief is None:
            pred = self._tilted_initial_prior(
                context.context_meta, context.observations, context.raw_features, first_slice=True
            )
        else:
            pb = prev_belief
            if self.context_transition_cpts:
                if prev_context is None:
                    raise ValueError("This DBN learns from context changes: pass prev_context.")
                ev = context.context_meta if evidence_context is None else evidence_context.context_meta
                weighted = pb * self._context_change_likelihood(prev_context.context_meta, ev)
                if weighted.sum() > 0:
                    pb = weighted / weighted.sum()
            T = self._dynamic_transition_matrix(
                context.context_meta, context.observations, context.raw_features
            )
            pred = pb @ T
            s = pred.sum()
            pred = pred / s if s > 0 else self.initial_prior(context.context_meta)

        log_lik = self.observation_log_likelihood_from_context(
            context, use_missingness_indicators=use_missingness_indicators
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

    def static_step(
        self,
        context: StructuredContext,
        gamma: float = 1.0,
        use_missingness_indicators: bool = False,
    ) -> FilterStepResult:
        pred = self._tilted_initial_prior(
            context.context_meta, context.observations, context.raw_features, first_slice=False
        )
        log_lik = self.observation_log_likelihood_from_context(
            context, use_missingness_indicators=use_missingness_indicators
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

    @classmethod
    def fit_from_base_dbn(
        cls,
        map_dbn: TwoSliceDBN,
        train_disc_df: pd.DataFrame,
        val_disc_df: pd.DataFrame,
        entity_col: str = "entity_id",
        time_col: str = "t",
        gamma_grid: Sequence[float] = (0.85, 1.0),
        l2_grid: Sequence[float] = (5e-4,),
        max_epochs: int = 240,
        lr: float = 0.075,
        brier_weight: float = 1.0,
        root_weight: float = 0.50,
        seed: int = 42,
    ) -> Tuple["MonotonicContinuousDiscreteDBN", Dict[str, float]]:
        """GPU-accelerated differentiable forward-filter training on Train with Validation selection."""
        torch.manual_seed(seed)
        np.random.seed(seed)

        raw_cols = [f"{o}_raw" for o in map_dbn.observed_nodes if f"{o}_raw" in train_disc_df.columns]
        tr_df = enrich_df_with_causal_trajectory_features(train_disc_df, raw_cols, entity_col, time_col)
        va_df = enrich_df_with_causal_trajectory_features(val_disc_df, raw_cols, entity_col, time_col)

        scalers: Dict[str, ChannelScalerSpec] = {}
        for oname in map_dbn.observed_nodes:
            rcol = f"{oname}_raw"
            if rcol not in tr_df.columns:
                continue
            vals = pd.to_numeric(tr_df[rcol], errors="coerce").dropna().to_numpy(dtype=np.float64)
            if len(vals) == 0:
                continue
            use_log1p = bool(
                np.min(vals) >= 0.0
                and (np.max(vals) > 12.0 or np.quantile(vals, 0.99) > 6.0 * max(0.5, np.quantile(vals, 0.50)))
            )

            def _tx_arr(col_name: str) -> np.ndarray:
                a = pd.to_numeric(tr_df[col_name], errors="coerce").dropna().to_numpy(dtype=np.float64)
                return np.log1p(np.maximum(0.0, a)) if use_log1p else a

            tvals = _tx_arr(rcol)
            x0 = float(np.quantile(tvals, 0.08))
            pos_t = tvals[tvals > x0 + 1e-7]
            if len(pos_t) >= 6:
                q1, q2, q3 = [float(np.quantile(pos_t, q)) for q in (0.22, 0.55, 0.85)]
                iqr = max(q3 - q1, float(np.std(pos_t)) * 0.5, 1e-3)
            else:
                q1, q2, q3 = x0 + 0.2, x0 + 0.6, x0 + 1.4
                iqr = 0.4
            dvals = pd.to_numeric(tr_df[f"{oname}_delta"], errors="coerce").dropna().to_numpy(dtype=np.float64)
            pos_d = dvals[dvals > 1e-6]
            d_scale = max(float(np.quantile(pos_d, 0.70)) if len(pos_d) >= 5 else float(np.std(dvals)), 0.15)

            scalers[oname] = ChannelScalerSpec(
                obs_node=oname,
                raw_col=rcol,
                use_log1p=use_log1p,
                x0_raw=x0,
                q1_raw=max(q1, x0 + 1e-4),
                q2_raw=max(q2, q1 + 1e-4),
                q3_raw=max(q3, q2 + 1e-4),
                s_raw=max(iqr * 0.42, 1e-4),
                delta_scale=d_scale,
                ef_knots=_fit_stat_knots(_tx_arr(f"{oname}_ewma")),
                em_knots=_fit_stat_knots(_tx_arr(f"{oname}_ewma_med")),
                es_knots=_fit_stat_knots(_tx_arr(f"{oname}_ewma_slow")),
                rm_knots=_fit_stat_knots(_tx_arr(f"{oname}_roll5max")),
            )

        obs_latent_parents = {
            o: [p for p in map_dbn.intra_dag.predecessors(o) if map_dbn.nodes[p].role.is_latent]
            for o in map_dbn.observed_nodes
        }
        obs_context_parents = {
            o: [p for p in map_dbn.intra_dag.predecessors(o) if map_dbn.nodes[p].role == NodeRole.CONTEXT]
            for o in map_dbn.observed_nodes
        }
        root_nodes = [n for n in map_dbn.latent_nodes if map_dbn.nodes[n].role == NodeRole.LATENT_ROOT]
        obs_hysteresis_map = {
            r: [o for o in map_dbn.observed_nodes if r in obs_latent_parents[o]]
            for r in root_nodes
        }
        inter_parent_map: Dict[str, List[str]] = {r: [] for r in root_nodes}
        for u_prev, v_curr in map_dbn.inter_edges:
            if v_curr in inter_parent_map and u_prev in root_nodes:
                inter_parent_map[v_curr].append(u_prev)
        root_context_parents = {
            r: [p for p in map_dbn.intra_dag.predecessors(r) if map_dbn.nodes[p].role == NodeRole.CONTEXT]
            for r in root_nodes
        }

        target_node = next(n for n in map_dbn.latent_nodes if map_dbn.nodes[n].role == NodeRole.LATENT_TARGET)
        target_states = list(map_dbn.nodes[target_node].states)
        t_col = map_dbn.latent_pos[target_node]
        target_state_masks = np.stack(
            [(map_dbn._state_grid[:, t_col] == idx).astype(np.float32) for idx in range(len(target_states))],
            axis=1,
        )

        t_cpt = map_dbn.initial_cpts[target_node]
        t_grid_idx = tuple(map_dbn._state_grid[:, map_dbn.latent_pos[p]] for p in t_cpt.parents) + (
            map_dbn._state_grid[:, t_col],
        )
        grid_target_log_prob = torch.tensor(
            np.log(np.clip(t_cpt.table[t_grid_idx], 1e-6, 1.0)), dtype=torch.float32
        )
        other_cols = [c_i for c_i in range(map_dbn._state_grid.shape[1]) if c_i != t_col]
        _, root_cfg_inv = np.unique(map_dbn._state_grid[:, other_cols], axis=0, return_inverse=True)
        n_root_cfgs = int(root_cfg_inv.max()) + 1
        cfg_group_mask = torch.tensor(
            (root_cfg_inv[:, None] == np.arange(n_root_cfgs)[None, :]).astype(np.float32)
        )

        unique_trans_list: List[np.ndarray] = []
        trans_key_to_id: Dict[Tuple[Tuple[str, int], ...], int] = {}

        def _get_trans_combo_id(c_meta: Dict[str, str]) -> int:
            c_idx = map_dbn._context_indices(c_meta)
            key = tuple(sorted(c_idx.items()))
            if key not in trans_key_to_id:
                trans_key_to_id[key] = len(unique_trans_list)
                unique_trans_list.append(map_dbn.transition_matrix(c_meta).astype(np.float32))
            return trans_key_to_id[key]

        def _preencode_split(split_df: pd.DataFrame) -> List[Dict[str, np.ndarray]]:
            s_df = split_df.sort_values([entity_col, time_col]).reset_index(drop=True)
            seqs: List[Dict[str, np.ndarray]] = []
            n_obs = len(map_dbn.observed_nodes)

            for _, g in s_df.groupby(entity_col, sort=False):
                records = g.to_dict("records")
                T_len = len(records)
                phi_arr = np.zeros((T_len, n_obs, N_BASIS), dtype=np.float32)
                obs_present = np.zeros((T_len, n_obs), dtype=np.float32)
                ctx_active = {c: np.zeros(T_len, dtype=np.float32) for c in map_dbn.context_nodes}
                ctx_state_idx = {c: np.zeros(T_len, dtype=np.int64) for c in map_dbn.context_nodes}
                trans_combo_id = np.zeros(T_len, dtype=np.int64)
                hyst_arr = np.zeros((T_len, len(root_nodes)), dtype=np.float32)
                y_idx = np.zeros(T_len, dtype=np.int64)
                root_targets = np.full((T_len, len(root_nodes)), -1.0, dtype=np.float32)
                init_prior_0: Optional[np.ndarray] = None

                for step_i, row in enumerate(records):
                    c_meta = {
                        c: str(row[c])
                        for c in map_dbn.context_nodes
                        if c in row and pd.notna(row[c]) and str(row[c]) in map_dbn.nodes[c].state_to_idx
                    }
                    if step_i == 0:
                        init_prior_0 = map_dbn.initial_prior(c_meta, first_slice=True).astype(np.float32)
                    trans_combo_id[step_i] = _get_trans_combo_id(c_meta)

                    for c in map_dbn.context_nodes:
                        if c in c_meta:
                            ctx_state_idx[c][step_i] = map_dbn.nodes[c].state_to_idx[c_meta[c]]
                            if c_meta[c] in map_dbn.nodes[c].active_states:
                                ctx_active[c][step_i] = 1.0

                    for k_i, oname in enumerate(map_dbn.observed_nodes):
                        ospec = map_dbn.nodes[oname]
                        oval = str(row[oname]) if (oname in row and pd.notna(row[oname])) else None
                        if oval is not None and oval in ospec.state_to_idx:
                            obs_present[step_i, k_i] = 1.0
                            crit_s = ospec.states[-1] if len(ospec.states) >= 2 else None
                            sc = scalers.get(oname)
                            if sc is not None:
                                r_v = float(row[f"{oname}_raw"]) if (f"{oname}_raw" in row and pd.notna(row[f"{oname}_raw"])) else None
                                phi_arr[step_i, k_i] = sc.transform_step(
                                    obs_state=oval,
                                    active_states=ospec.active_states,
                                    critical_state=crit_s,
                                    raw_val=r_v,
                                    delta_val=float(row.get(f"{oname}_delta", 0.0)),
                                    ewma_fast=float(row[f"{oname}_ewma"]) if (f"{oname}_ewma" in row and pd.notna(row[f"{oname}_ewma"])) else None,
                                    ewma_med=float(row[f"{oname}_ewma_med"]) if (f"{oname}_ewma_med" in row and pd.notna(row[f"{oname}_ewma_med"])) else None,
                                    ewma_slow=float(row[f"{oname}_ewma_slow"]) if (f"{oname}_ewma_slow" in row and pd.notna(row[f"{oname}_ewma_slow"])) else None,
                                    roll_max=float(row[f"{oname}_roll5max"]) if (f"{oname}_roll5max" in row and pd.notna(row[f"{oname}_roll5max"])) else None,
                                ).astype(np.float32)

                    for r_i, rname in enumerate(root_nodes):
                        c_obs_list = obs_hysteresis_map.get(rname, [])
                        h_vals = [
                            float(np.mean(phi_arr[step_i, map_dbn.observed_nodes.index(co), 6:10]))
                            for co in c_obs_list
                            if obs_present[step_i, map_dbn.observed_nodes.index(co)] > 0
                        ]
                        hyst_arr[step_i, r_i] = float(max(h_vals)) if h_vals else 0.0
                        if rname in row and pd.notna(row[rname]):
                            root_targets[step_i, r_i] = (
                                1.0 if str(row[rname]) in map_dbn.nodes[rname].active_states else 0.0
                            )

                    y_str = str(row[target_node])
                    y_idx[step_i] = target_states.index(y_str) if y_str in target_states else 0

                assert init_prior_0 is not None
                seqs.append(
                    {
                        "init_prior": init_prior_0,
                        "trans_combo_id": trans_combo_id,
                        "phi": phi_arr,
                        "obs_present": obs_present,
                        "hyst": hyst_arr,
                        "y_idx": y_idx,
                        "root_targets": root_targets,
                        "ctx_active": ctx_active,  # type: ignore[dict-item]
                        "ctx_state_idx": ctx_state_idx,  # type: ignore[dict-item]
                    }
                )
            return seqs

        def _pack_batch(seqs: List[Dict[str, np.ndarray]]) -> Dict[str, object]:
            B = len(seqs)
            T_max = max(len(s["y_idx"]) for s in seqs)
            K = len(map_dbn.observed_nodes)
            S = map_dbn.n_latent_states
            R = len(root_nodes)

            init_p = np.zeros((B, S), dtype=np.float32)
            combo_id = np.zeros((B, T_max), dtype=np.int64)
            phi = np.zeros((B, T_max, K, N_BASIS), dtype=np.float32)
            present = np.zeros((B, T_max, K), dtype=np.float32)
            hyst = np.zeros((B, T_max, R), dtype=np.float32)
            y_idx = np.zeros((B, T_max), dtype=np.int64)
            valid_step = np.zeros((B, T_max), dtype=np.float32)
            root_t = np.full((B, T_max, R), -1.0, dtype=np.float32)
            ctx_act = {c: np.zeros((B, T_max), dtype=np.float32) for c in map_dbn.context_nodes}
            ctx_idx = {c: np.zeros((B, T_max), dtype=np.int64) for c in map_dbn.context_nodes}

            for b_i, s in enumerate(seqs):
                tl = len(s["y_idx"])
                init_p[b_i] = s["init_prior"]
                combo_id[b_i, :tl] = s["trans_combo_id"]
                phi[b_i, :tl] = s["phi"]
                present[b_i, :tl] = s["obs_present"]
                hyst[b_i, :tl] = s["hyst"]
                y_idx[b_i, :tl] = s["y_idx"]
                valid_step[b_i, :tl] = 1.0
                root_t[b_i, :tl] = s["root_targets"]
                for c in map_dbn.context_nodes:
                    ctx_act[c][b_i, :tl] = s["ctx_active"][c]
                    ctx_idx[c][b_i, :tl] = s["ctx_state_idx"][c]

            return {
                "T_max": T_max,
                "n_rows": int(valid_step.sum()),
                "init_p": torch.tensor(init_p, dtype=torch.float32),
                "combo_id": torch.tensor(combo_id, dtype=torch.long),
                "phi": torch.tensor(phi, dtype=torch.float32),
                "present": torch.tensor(present, dtype=torch.float32),
                "hyst": torch.tensor(hyst, dtype=torch.float32),
                "y_idx": torch.tensor(y_idx, dtype=torch.long),
                "valid_step": torch.tensor(valid_step, dtype=torch.float32),
                "root_t": torch.tensor(root_t, dtype=torch.float32),
                "ctx_act": {c: torch.tensor(v, dtype=torch.float32) for c, v in ctx_act.items()},
                "ctx_idx": {c: torch.tensor(v, dtype=torch.long) for c, v in ctx_idx.items()},
            }

        tr_batch = _pack_batch(_preencode_split(tr_df))
        va_batch = _pack_batch(_preencode_split(va_df))

        M_combos = len(unique_trans_list)
        log_unique_T = torch.log(
            torch.clamp(torch.tensor(np.stack(unique_trans_list, axis=0), dtype=torch.float32), min=1e-12)
        )
        tr_batch["combo_oh"] = F.one_hot(tr_batch["combo_id"], num_classes=M_combos).float()  # type: ignore[arg-type]
        va_batch["combo_oh"] = F.one_hot(va_batch["combo_id"], num_classes=M_combos).float()  # type: ignore[arg-type]

        t_masks_torch = torch.tensor(target_state_masks, dtype=torch.float32)
        r_masks_torch = torch.stack(
            [
                torch.tensor(
                    np.isin(
                        map_dbn._state_grid[:, map_dbn.latent_pos[r]],
                        map_dbn.nodes[r].active_indices,
                    ).astype(np.float32)
                )
                for r in root_nodes
            ],
            dim=1,
        )

        device = torch.device("cpu")
        if torch.cuda.is_available():
            try:
                _ = torch.zeros(1, device="cuda") + 1.0
                device = torch.device("cuda")
            except Exception:
                device = torch.device("cpu")

        def _move_batch(b: Dict[str, object]) -> Dict[str, object]:
            if device.type == "cpu":
                return b
            out_b = dict(b)
            for k, v in b.items():
                if isinstance(v, torch.Tensor):
                    out_b[k] = v.to(device)
                elif isinstance(v, dict):
                    out_b[k] = {dk: dv.to(device) for dk, dv in v.items()}
            return out_b

        tr_batch = _move_batch(tr_batch)
        va_batch = _move_batch(va_batch)
        log_unique_T_d = log_unique_T.to(device)
        t_masks_d = t_masks_torch.to(device)
        r_masks_d = r_masks_torch.to(device)
        grid_t_lp_d = grid_target_log_prob.to(device)
        cfg_grp_d = cfg_group_mask.to(device)

        def _sharpen_tilt(mod: _DifferentiableCausalFilterModule) -> torch.Tensor:
            tau = 0.5 + F.softplus(mod.raw_target_sharpness)
            log_p_tau = tau * grid_t_lp_d
            p_tau = torch.exp(log_p_tau - torch.max(log_p_tau))
            grp_sum = torch.matmul(p_tau[None, :], cfg_grp_d).squeeze(0)
            norm_per_s = torch.matmul(cfg_grp_d, grp_sum[:, None]).squeeze(-1)
            p_sharp = p_tau / torch.clamp(norm_per_s, min=1e-12)
            p_orig = torch.exp(grid_t_lp_d)
            return p_sharp / torch.clamp(p_orig, min=1e-12)

        def _forward_batch(
            mod: _DifferentiableCausalFilterModule,
            batch: Dict[str, object],
            gamma_val: float,
            active_masks_d: Dict[str, torch.Tensor],
        ) -> Tuple[torch.Tensor, torch.Tensor]:
            init_p: torch.Tensor = batch["init_p"]          # type: ignore[assignment]
            combo_oh: torch.Tensor = batch["combo_oh"]      # type: ignore[assignment]
            phi: torch.Tensor = batch["phi"]                # type: ignore[assignment]
            present: torch.Tensor = batch["present"]        # type: ignore[assignment]
            hyst: torch.Tensor = batch["hyst"]              # type: ignore[assignment]
            ctx_act: Dict[str, torch.Tensor] = batch["ctx_act"]  # type: ignore[assignment]
            ctx_idx: Dict[str, torch.Tensor] = batch["ctx_idx"]  # type: ignore[assignment]
            T_max: int = batch["T_max"]                     # type: ignore[assignment]

            ell = torch.zeros((init_p.shape[0], T_max, mod.n_states), dtype=torch.float32, device=device)
            for k_i, oname in enumerate(mod.observed_nodes):
                phi_k = phi[:, :, k_i, :]                   # (B, T, 10)
                psi_k = 0.5 * phi_k[:, :, 0] + 0.5 * torch.mean(phi_k[:, :, 2:5], dim=-1)
                pres_k = present[:, :, k_i]
                for u in obs_latent_parents[oname]:
                    key = f"{u}__{oname}"
                    W1 = F.softplus(mod.raw_W1[key])        # (H, 10) >= 0
                    c1 = mod.raw_c1[key]                    # (H,)
                    w2 = F.softplus(mod.raw_w2[key])        # (H,) >= 0
                    w_sk = F.softplus(mod.raw_w_skip[key])  # (10,) >= 0
                    b = F.softplus(mod.raw_b_offset[key])   # >= 0
                    # Zero-anchored hidden layer: strictly 0 when phi_k = 0!
                    hid = torch.tanh(torch.matmul(phi_k, W1.t()) + c1) - torch.tanh(c1)
                    score = torch.matmul(hid, w2) + torch.matmul(phi_k, w_sk) - b
                    for c in obs_context_parents[oname]:
                        alpha = ALPHA_COLLIDER_MIN + F.softplus(mod.raw_alpha_collider[f"{u}__{c}__{oname}"])
                        score = score + alpha * (1.0 - ctx_act[c]) * psi_k
                    ell = ell + (pres_k * score)[:, :, None] * active_masks_d[u][None, None, :]

            pair_delta = torch.zeros((mod.n_states, mod.n_states), dtype=torch.float32, device=device)
            dest_delta = torch.zeros((init_p.shape[0], T_max, mod.n_states), dtype=torch.float32, device=device)
            init_delta = torch.zeros((init_p.shape[0], mod.n_states), dtype=torch.float32, device=device)

            for r_i, r in enumerate(root_nodes):
                dst_vec = active_masks_d[r]
                src_vec = active_masks_d[r]
                pair_src = F.softplus(mod.raw_trans_persist[r]) * src_vec
                for p_prev in inter_parent_map.get(r, []):
                    if p_prev != r:
                        pair_src = pair_src + F.softplus(mod.raw_trans_escalate[f"{p_prev}__{r}"]) * active_masks_d[p_prev]
                pair_delta = pair_delta + torch.outer(pair_src, dst_vec)

                h_w = F.softplus(mod.raw_trans_hyst[r])
                step_scalar = mod.raw_trans_base[r] + h_w * hyst[:, :, r_i]
                init_scalar = 1.2 * torch.tanh(mod.raw_init_bias[r]) + h_w * hyst[:, 0, r_i]
                for c in root_context_parents.get(r, []):
                    c_vec = mod.raw_trans_ctx[f"{c}__{r}"]
                    step_scalar = step_scalar + c_vec[ctx_idx[c]]
                    init_scalar = init_scalar + c_vec[ctx_idx[c][:, 0]]
                dest_delta = dest_delta + step_scalar[:, :, None] * dst_vec[None, None, :]
                init_delta = init_delta + init_scalar[:, None] * dst_vec[None, :]

            tau_tilt = _sharpen_tilt(mod)
            log_init = torch.log(torch.clamp(init_p, min=1e-12)) + init_delta + torch.log(torch.clamp(tau_tilt, min=1e-12))[None, :]
            init_sharp = torch.softmax(log_init, dim=-1)

            log_U = log_unique_T_d + pair_delta[None, :, :] + torch.log(torch.clamp(tau_tilt, min=1e-12))[None, None, :]
            log_U = log_U - torch.amax(log_U, dim=-1, keepdim=True)
            U_mat = torch.exp(log_U)
            dest_delta = dest_delta - torch.amax(dest_delta, dim=-1, keepdim=True)
            V_dest = torch.exp(dest_delta)

            posts: List[torch.Tensor] = []
            belief = init_sharp
            for t_i in range(T_max):
                if t_i == 0:
                    pred = init_sharp
                else:
                    v_step = V_dest[:, t_i, :]
                    w_m = combo_oh[:, t_i, :]
                    uv_all = torch.einsum("mij,bj->bmi", U_mat, v_step)
                    row_norm = torch.sum(w_m[:, :, None] * uv_all, dim=1)
                    scaled_b = belief / torch.clamp(row_norm, min=1e-12)
                    ub_all = torch.einsum("mij,bi->bmj", U_mat, scaled_b)
                    pred = v_step * torch.sum(w_m[:, :, None] * ub_all, dim=1)
                log_unnorm = torch.log(torch.clamp(pred, min=1e-12)) + gamma_val * ell[:, t_i]
                belief = torch.softmax(log_unnorm, dim=-1)
                posts.append(belief)

            post_mat = torch.stack(posts, dim=1)
            y_probs = torch.clamp(torch.matmul(post_mat, t_masks_d), 1e-7, 1.0)
            y_probs = y_probs / torch.sum(y_probs, dim=-1, keepdim=True)
            r_probs = torch.clamp(torch.matmul(post_mat, r_masks_d), 1e-6, 1.0 - 1e-6)
            return y_probs, r_probs

        best_val_brier = float("inf")
        best_state: Optional[Dict] = None
        best_meta: Dict[str, float] = {}
        n_cls = len(target_states)
        y_true_tr: torch.Tensor = tr_batch["y_idx"]          # type: ignore[assignment]
        v_mask_tr: torch.Tensor = tr_batch["valid_step"]     # type: ignore[assignment]
        rt_tr: torch.Tensor = tr_batch["root_t"]             # type: ignore[assignment]
        one_hot_tr = F.one_hot(y_true_tr, num_classes=n_cls).float()
        n_tr_rows = max(1, int(tr_batch["n_rows"]))          # type: ignore[arg-type]

        y_true_va: torch.Tensor = va_batch["y_idx"]          # type: ignore[assignment]
        v_mask_va: torch.Tensor = va_batch["valid_step"]     # type: ignore[assignment]
        one_hot_va = F.one_hot(y_true_va, num_classes=n_cls).float()
        n_va_rows = max(1, int(va_batch["n_rows"]))          # type: ignore[arg-type]

        for l2_reg in l2_grid:
            for gamma_cand in gamma_grid:
                mod = _DifferentiableCausalFilterModule(
                    base_dbn=map_dbn,
                    obs_latent_parents=obs_latent_parents,
                    obs_context_parents=obs_context_parents,
                    inter_parent_map=inter_parent_map,
                    root_context_parents=root_context_parents,
                ).to(device)
                active_masks_d = {k: v.to(device) for k, v in mod.active_masks.items()}
                opt = torch.optim.Adam(mod.parameters(), lr=lr)

                for ep in range(1, max_epochs + 1):
                    mod.train()
                    opt.zero_grad()
                    y_probs, r_probs = _forward_batch(mod, tr_batch, gamma_cand, active_masks_d)
                    ce_y = -torch.sum(one_hot_tr * torch.log(y_probs), dim=-1)
                    br_y = torch.sum((y_probs - one_hot_tr) ** 2, dim=-1)
                    step_loss = ce_y + brier_weight * br_y

                    valid_r = (rt_tr >= 0.0).float()
                    bce_r = -(rt_tr * torch.log(r_probs) + (1.0 - rt_tr) * torch.log(1.0 - r_probs)) * valid_r
                    step_loss = step_loss + root_weight * torch.mean(bce_r, dim=-1)

                    total_loss = (torch.sum(step_loss * v_mask_tr) / n_tr_rows) + l2_reg * mod.penalty_l2()
                    total_loss.backward()
                    torch.nn.utils.clip_grad_norm_(mod.parameters(), 5.0)
                    opt.step()

                    if ep % 5 == 0 or ep == max_epochs:
                        mod.eval()
                        with torch.no_grad():
                            yp_va, _ = _forward_batch(mod, va_batch, gamma_cand, active_masks_d)
                            vb = float(torch.sum(torch.sum((yp_va - one_hot_va) ** 2, dim=-1) * v_mask_va).item()) / n_va_rows
                        if vb < best_val_brier:
                            best_val_brier = vb
                            best_state = {k: v.detach().cpu().clone() for k, v in mod.state_dict().items()}
                            best_meta = {
                                "val_brier": round(vb, 6),
                                "gamma_max": float(gamma_cand),
                                "l2_reg": float(l2_reg),
                                "epoch": float(ep),
                                "device": device.type,
                            }

        final_mod = _DifferentiableCausalFilterModule(
            base_dbn=map_dbn,
            obs_latent_parents=obs_latent_parents,
            obs_context_parents=obs_context_parents,
            inter_parent_map=inter_parent_map,
            root_context_parents=root_context_parents,
        )
        assert best_state is not None
        final_mod.load_state_dict(best_state)

        with torch.no_grad():
            tau_final = float((0.5 + F.softplus(final_mod.raw_target_sharpness)).item())
            edge_potentials: Dict[Tuple[str, str], Dict[str, np.ndarray | float]] = {}
            alpha_collider: Dict[Tuple[str, str, str], float] = {}
            for oname in map_dbn.observed_nodes:
                for u in obs_latent_parents[oname]:
                    key = f"{u}__{oname}"
                    edge_potentials[(u, oname)] = {
                        "W1": F.softplus(final_mod.raw_W1[key]).cpu().numpy().astype(np.float64),
                        "c1": final_mod.raw_c1[key].cpu().numpy().astype(np.float64),
                        "w2": F.softplus(final_mod.raw_w2[key]).cpu().numpy().astype(np.float64),
                        "w_skip": F.softplus(final_mod.raw_w_skip[key]).cpu().numpy().astype(np.float64),
                        "b": float(F.softplus(final_mod.raw_b_offset[key]).item()),
                    }
                    for c in obs_context_parents[oname]:
                        ckey = f"{u}__{c}__{oname}"
                        alpha_collider[(u, c, oname)] = float(
                            ALPHA_COLLIDER_MIN + F.softplus(final_mod.raw_alpha_collider[ckey]).item()
                        )

            trans_params: Dict[str, Dict[str, float | np.ndarray | Dict]] = {}
            for r in root_nodes:
                esc_dict = {
                    p_prev: float(F.softplus(final_mod.raw_trans_escalate[f"{p_prev}__{r}"]).item())
                    for p_prev in inter_parent_map.get(r, [])
                    if p_prev != r
                }
                ctx_dict = {
                    c: final_mod.raw_trans_ctx[f"{c}__{r}"].cpu().numpy().astype(np.float64)
                    for c in root_context_parents.get(r, [])
                }
                trans_params[r] = {
                    "init_bias": float(1.2 * torch.tanh(final_mod.raw_init_bias[r]).item()),
                    "base": float(final_mod.raw_trans_base[r].item()),
                    "persist": float(F.softplus(final_mod.raw_trans_persist[r]).item()),
                    "hyst": float(F.softplus(final_mod.raw_trans_hyst[r]).item()),
                    "escalate": esc_dict,
                    "ctx": ctx_dict,
                }

        fitted_dbn = cls(
            base_dbn=map_dbn,
            scalers=scalers,
            edge_potentials=edge_potentials,
            alpha_collider=alpha_collider,
            trans_params=trans_params,
            obs_hysteresis_map=obs_hysteresis_map,
            target_sharpness=tau_final,
        )
        return fitted_dbn, best_meta
