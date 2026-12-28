"""Independent Disagreement Check (Anti-Confirmation Bias, Step 7)."""

from __future__ import annotations

from typing import Mapping

import numpy as np

from cadbn.core.schema import DisagreementResult


def compute_js_divergence(
    p_dict: Mapping[str, float],
    q_dict: Mapping[str, float],
    eps: float = 1e-12,
) -> float:
    """Compute symmetric Jensen-Shannon divergence (nats, bounded in [0, ln(2)])."""
    keys = sorted(set(p_dict.keys()) | set(q_dict.keys()))
    p = np.array([max(0.0, float(p_dict.get(k, 0.0))) for k in keys], dtype=np.float64)
    q = np.array([max(0.0, float(q_dict.get(k, 0.0))) for k in keys], dtype=np.float64)
    p = p / p.sum() if p.sum() > 0 else np.full_like(p, 1.0 / len(keys))
    q = q / q.sum() if q.sum() > 0 else np.full_like(q, 1.0 / len(keys))
    m = 0.5 * (p + q)

    def _kl(a: np.ndarray, b: np.ndarray) -> float:
        mask = a > eps
        return float(np.sum(a[mask] * np.log(a[mask] / np.clip(b[mask], eps, 1.0))))

    return 0.5 * (_kl(p, m) + _kl(q, m))


def check_disagreement(
    target_node: str,
    dbn_probs: Mapping[str, float],
    ml_probs: Mapping[str, float],
    js_threshold: float = 0.15,
) -> DisagreementResult:
    """Compare independent DBN posterior against external ML predictor without circularity."""
    dbn_pred = max(dbn_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
    ml_pred = max(ml_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
    js_div = compute_js_divergence(dbn_probs, ml_probs)
    class_mismatch = dbn_pred != ml_pred
    flag = class_mismatch or (js_div > js_threshold)
    return DisagreementResult(
        target_node=target_node,
        dbn_probs={k: round(float(v), 6) for k, v in dbn_probs.items()},
        ml_probs={k: round(float(v), 6) for k, v in ml_probs.items()},
        dbn_pred=dbn_pred,
        ml_pred=ml_pred,
        js_divergence=round(js_div, 6),
        class_mismatch=class_mismatch,
        disagreement_flag=flag,
    )
