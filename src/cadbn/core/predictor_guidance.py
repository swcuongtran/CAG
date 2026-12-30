"""Combine an external stage predictor with the causal graph (Jeffrey's rule).

The predictor decides how likely each stage is. The graph decides, given the stage, which causes are active.
Among all joint beliefs whose stage marginal equals the predictor's, the result is the one closest in KL
divergence to the graph's own belief.

The guided belief is only read out (paths, retrieval, explanation). The DBN filter must continue from its own
belief, so that the predictor never enters the recursion.
"""

from __future__ import annotations

from typing import Mapping

import numpy as np

from cadbn.core.dbn import TwoSliceDBN


def guide_belief(
    dbn: TwoSliceDBN, belief: np.ndarray, target_node: str, stage_probs: Mapping[str, float], floor: float = 1e-9
) -> np.ndarray:
    """Joint latent belief with the predictor's stage marginal and the graph's P(causes | stage)."""
    column = dbn._state_grid[:, dbn.latent_pos[target_node]]
    wanted = np.array([max(float(stage_probs.get(s, 0.0)), 0.0) for s in dbn.nodes[target_node].states])
    if wanted.sum() <= 0:
        raise ValueError("The predictor gives no probability to any stage.")
    wanted = wanted / wanted.sum()
    safe = np.maximum(np.asarray(belief, dtype=float), floor)
    current = np.bincount(column, weights=safe, minlength=len(wanted))
    return safe * (wanted / current)[column]
