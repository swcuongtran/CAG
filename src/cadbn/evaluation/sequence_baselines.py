"""Causal sequence baselines for the cyber benchmark: a hybrid HMM and a GRU.

Both predict window t from windows 0..t of the same episode. Rows must be sorted by (entity, t).
"""

from __future__ import annotations

from typing import Dict, List, Sequence, Tuple

import numpy as np
import torch
import torch.nn.functional as F
from torch import nn

Split = Tuple[np.ndarray, np.ndarray, np.ndarray]  # entity ids, features, labels


def _episodes(entity: np.ndarray) -> List[np.ndarray]:
    """Row indices of each run of equal entity ids."""
    entity = np.asarray(entity)
    cuts = np.flatnonzero(entity[1:] != entity[:-1]) + 1
    return np.split(np.arange(len(entity)), cuts)


def hmm_parameters(
    entity: np.ndarray, y: Sequence[str], classes: Sequence[str], alpha: float = 1.0
) -> Tuple[np.ndarray, np.ndarray, np.ndarray]:
    """Initial, transition and marginal class distributions from labeled episodes."""
    pos = {c: i for i, c in enumerate(classes)}
    lab = np.array([pos[v] for v in y])
    k = len(classes)
    init, trans = np.full(k, alpha), np.full((k, k), alpha)
    for rows in _episodes(entity):
        init[lab[rows[0]]] += 1
        np.add.at(trans, (lab[rows[:-1]], lab[rows[1:]]), 1)
    prior = np.bincount(lab, minlength=k) + alpha
    return init / init.sum(), trans / trans.sum(axis=1, keepdims=True), prior / prior.sum()


def hmm_filter(entity: np.ndarray, likelihood: np.ndarray, init: np.ndarray, trans: np.ndarray) -> np.ndarray:
    """Forward filtering only (no smoothing), restarted for every episode."""
    out = np.zeros_like(likelihood, dtype=float)
    for rows in _episodes(entity):
        belief = init
        for step, i in enumerate(rows):
            pred = belief if step == 0 else belief @ trans
            post = pred * likelihood[i]
            belief = post / post.sum()
            out[i] = belief
    return out


class _GRUClassifier(nn.Module):
    def __init__(self, n_in: int, hidden: int, n_out: int, mean: torch.Tensor, std: torch.Tensor) -> None:
        super().__init__()
        self.register_buffer("mean", mean)
        self.register_buffer("std", std)
        self.gru = nn.GRU(n_in, hidden, batch_first=True)
        self.head = nn.Linear(hidden, n_out)

    def forward(self, x: torch.Tensor) -> torch.Tensor:
        return self.head(self.gru((x - self.mean) / self.std)[0])


def _pad(entity: np.ndarray, values: np.ndarray, fill: float) -> np.ndarray:
    eps = _episodes(entity)
    out = np.full((len(eps), max(map(len, eps))) + values.shape[1:], fill, dtype=values.dtype)
    for i, rows in enumerate(eps):
        out[i, : len(rows)] = values[rows]
    return out


def gru_predict(model: nn.Module, entity: np.ndarray, x: np.ndarray) -> np.ndarray:
    model.eval()
    with torch.no_grad():
        padded = torch.from_numpy(_pad(entity, np.asarray(x, dtype=np.float32), 0.0))
        probs = F.softmax(model(padded), dim=-1).double().numpy()
    return np.concatenate([probs[i, : len(rows)] for i, rows in enumerate(_episodes(entity))])


def fit_gru(
    train: Split,
    val: Split,
    classes: Sequence[str],
    hidden_grid: Sequence[int] = (32, 64),
    max_epochs: int = 200,
    lr: float = 0.01,
    weight_decay: float = 1e-3,
    seed: int = 42,
) -> nn.Module:
    """Train on `train`; choose the hidden size and epoch by Brier score on `val`."""
    pos = {c: i for i, c in enumerate(classes)}
    x_tr = np.asarray(train[1], dtype=np.float32)
    mean, std = x_tr.mean(axis=0), x_tr.std(axis=0)
    std[std < 1e-6] = 1.0
    x_pad = torch.from_numpy(_pad(train[0], x_tr, 0.0))
    y_pad = torch.from_numpy(_pad(train[0], np.array([pos[v] for v in train[2]], dtype=np.int64), -1))
    val_onehot = np.eye(len(classes))[[pos[v] for v in val[2]]]

    best_brier, best_model = float("inf"), None
    for hidden in hidden_grid:
        torch.manual_seed(seed)
        model = _GRUClassifier(x_tr.shape[1], hidden, len(classes), torch.from_numpy(mean), torch.from_numpy(std))
        opt = torch.optim.Adam(model.parameters(), lr=lr, weight_decay=weight_decay)
        best_state: Dict[str, torch.Tensor] | None = None
        for epoch in range(1, max_epochs + 1):
            model.train()
            opt.zero_grad()
            F.cross_entropy(model(x_pad).flatten(0, 1), y_pad.flatten(), ignore_index=-1).backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 5.0)
            opt.step()
            if epoch % 5 == 0 or epoch == max_epochs:
                brier = float(((gru_predict(model, val[0], val[1]) - val_onehot) ** 2).sum(axis=1).mean())
                if brier < best_brier:
                    best_brier = brier
                    best_state = {k: v.detach().clone() for k, v in model.state_dict().items()}
        if best_state is not None:
            model.load_state_dict(best_state)
            best_model = model
    assert best_model is not None
    return best_model
