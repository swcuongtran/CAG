"""Paired statistical significance tests (Paired t-test, Wilcoxon signed-rank, Bootstrap CI)."""

from __future__ import annotations

from typing import Dict, Sequence

import numpy as np
from scipy import stats


def paired_significance_test(
    proposed_scores: Sequence[float],
    baseline_scores: Sequence[float],
    alpha: float = 0.05,
    n_bootstrap: int = 1000,
    seed: int = 42,
) -> Dict[str, float | bool]:
    """Compare per-entity or per-step paired scores (Proposed vs. Baseline)."""
    a = np.asarray(proposed_scores, dtype=np.float64)
    b = np.asarray(baseline_scores, dtype=np.float64)
    if len(a) != len(b) or len(a) < 2:
        return {
            "mean_diff": float(np.mean(a - b)) if len(a) == len(b) and len(a) > 0 else 0.0,
            "t_pvalue": 1.0,
            "wilcoxon_pvalue": 1.0,
            "significant_at_alpha": False,
        }

    diff = a - b
    mean_diff = float(np.mean(diff))

    if np.allclose(diff, 0.0):
        t_p = 1.0
        w_p = 1.0
    else:
        _, t_p_val = stats.ttest_rel(a, b)
        t_p = float(t_p_val) if not np.isnan(t_p_val) else 1.0
        try:
            _, w_p_val = stats.wilcoxon(a, b, zero_method="wilcox")
            w_p = float(w_p_val) if not np.isnan(w_p_val) else 1.0
        except ValueError:
            w_p = 1.0

    # Bootstrap 95% confidence interval for mean difference
    rng = np.random.default_rng(seed)
    boot_means = np.empty(n_bootstrap, dtype=np.float64)
    n = len(diff)
    for i in range(n_bootstrap):
        idx = rng.integers(0, n, size=n)
        boot_means[i] = float(np.mean(diff[idx]))
    ci_lo, ci_hi = np.quantile(boot_means, [0.025, 0.975])

    return {
        "mean_diff": round(mean_diff, 6),
        "ci_95_low": round(float(ci_lo), 6),
        "ci_95_high": round(float(ci_hi), 6),
        "t_pvalue": round(t_p, 6),
        "wilcoxon_pvalue": round(w_p, 6),
        "significant_at_alpha": bool((t_p < alpha) or (w_p < alpha)),
    }
