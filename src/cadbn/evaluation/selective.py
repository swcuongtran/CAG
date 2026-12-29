"""Selective prediction (risk-coverage), linear pooling with an external model, and case-study selection."""

from __future__ import annotations

from itertools import groupby
from typing import Dict, Optional, Sequence

import numpy as np

from cadbn.evaluation.simple_baselines import row_brier


def _risk_curve(wrong: Sequence[bool], score: Sequence[float]) -> np.ndarray:
    """Error rate among the k days with the lowest rejection score, for k = 1..n.

    Days with equal scores share their mean error, so the curve does not depend on row order.
    """
    _, group = np.unique(np.asarray(score, dtype=float), return_inverse=True)
    counts = np.bincount(group)
    mean_error = np.bincount(group, weights=np.asarray(wrong, dtype=float)) / counts
    return np.cumsum(np.repeat(mean_error, counts)) / np.arange(1, len(group) + 1)


def aurc(wrong: Sequence[bool], score: Sequence[float]) -> float:
    """Area under the risk-coverage curve; a high score is rejected first and a low area is better."""
    return float(_risk_curve(wrong, score).mean())


def selective_error(wrong: Sequence[bool], score: Sequence[float], coverage: float) -> float:
    """Error rate on the `coverage` share of days with the lowest rejection score."""
    curve = _risk_curve(wrong, score)
    return float(curve[max(1, int(round(coverage * len(curve)))) - 1])


def best_pool_weight(y_val: Sequence[str], p_a: np.ndarray, p_b: np.ndarray, classes: Sequence[str]) -> float:
    """Weight w in {0, 0.05, ..., 1} of w * p_a + (1 - w) * p_b with the lowest validation Brier score."""
    grid = np.round(np.linspace(0.0, 1.0, 21), 2)
    return float(min(grid, key=lambda w: row_brier(y_val, w * p_a + (1.0 - w) * p_b, classes).mean()))


def pick_case_study(sequences: Dict[str, Dict], stages: Sequence[str]) -> Optional[str]:
    """ID of the longest stay whose reference states go through exactly `stages` in order (ties: first ID).

    Only labels are used, so the choice cannot favour a patient on whom the model does well.
    """
    matches = [
        eid for eid in sorted(sequences) if [state for state, _ in groupby(sequences[eid]["targets"])] == list(stages)
    ]
    return max(matches, key=lambda eid: len(sequences[eid]["targets"])) if matches else None
