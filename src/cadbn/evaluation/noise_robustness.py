"""Does the KL cap protect the filter from wrong measurements? Noise injection and scoring helpers."""

from __future__ import annotations

from typing import Dict, List, Sequence, Tuple

import numpy as np

from cadbn.core.dbn import TwoSliceDBN
from cadbn.evaluation.simple_baselines import row_brier

NOISE_KINDS = ("wrong_state", "wrong_patient_day", "contradictory_day")


def corrupt_sequences(
    sequences: Dict[str, Dict],
    dbn: TwoSliceDBN,
    kind: str,
    rate: float,
    rng: np.random.Generator,
    target_node: str,
) -> Tuple[Dict[str, Dict], Dict[str, List[bool]]]:
    """Return a noisy copy of the test sequences and, per entity, which days now have wrong measurements.

    Only observations change; labels, dates and context stay as they were.
    - wrong_state: each measured value becomes a different valid state with probability `rate`.
    - wrong_patient_day: with probability `rate` a day gets all measurements of another patient's random day.
    - contradictory_day: with probability `rate` the first three signals of a day are pushed against the true
      label (all alarming on a stable day, all normal on a sick day). The worst case, since it uses the label.
    """
    if kind not in NOISE_KINDS:
        raise ValueError(f"Unknown noise kind '{kind}'; expected one of {NOISE_KINDS}.")
    all_days = [(eid, ctx.observations) for eid in sorted(sequences) for ctx in sequences[eid]["contexts"]]
    stable = dbn.nodes[target_node].inactive_state

    def _noisy_day(eid: str, obs: Dict[str, str], label: str) -> Dict[str, str]:
        if kind == "wrong_state":
            out = dict(obs)
            for node, state in obs.items():
                if rng.random() < rate:
                    out[node] = str(rng.choice([s for s in dbn.nodes[node].states if s != state]))
            return out
        if rng.random() >= rate:
            return dict(obs)
        if kind == "wrong_patient_day":
            while True:
                donor, donor_obs = all_days[rng.integers(len(all_days))]
                if donor != eid:
                    return dict(donor_obs)
        extreme = -1 if label == stable else 0
        return {**obs, **{n: dbn.nodes[n].states[extreme] for n in dbn.observed_nodes[:3]}}

    noisy: Dict[str, Dict] = {}
    hit: Dict[str, List[bool]] = {}
    for eid in sorted(sequences):
        seq = sequences[eid]
        contexts = [
            ctx.model_copy(update={"observations": _noisy_day(eid, ctx.observations, y)})
            for ctx, y in zip(seq["contexts"], seq["targets"])
        ]
        noisy[eid] = {**seq, "contexts": contexts}
        hit[eid] = [new.observations != old.observations for new, old in zip(contexts, seq["contexts"])]
    return noisy, hit


def score_filter(
    dbn: TwoSliceDBN,
    sequences: Dict[str, Dict],
    target_node: str,
    classes: Sequence[str],
    gamma_max: float,
    kl_max: float,
) -> Dict[str, np.ndarray]:
    """Per-day Brier loss, correctness, and whether the KL cap was active; entity order, then day order."""
    probs: List[List[float]] = []
    y_true: List[str] = []
    capped: List[bool] = []
    for eid in sorted(sequences):
        for step in dbn.filter_sequence(sequences[eid]["contexts"], gamma_max=gamma_max, kl_max=kl_max):
            p = dbn.marginal_probs(step.posterior_belief, target_node)
            probs.append([p[c] for c in classes])
            capped.append(step.gamma_t < gamma_max)
        y_true.extend(sequences[eid]["targets"])
    mat = np.asarray(probs)
    predicted = np.asarray(classes)[mat.argmax(axis=1)]
    return {
        "brier": row_brier(y_true, mat, classes),
        "correct": (predicted == np.asarray(y_true)).astype(float),
        "capped": np.asarray(capped, dtype=float),
    }
