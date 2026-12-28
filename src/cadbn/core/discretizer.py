"""Leakage-free continuous feature discretization for DBN observations."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Dict, List, Literal, Optional, Sequence

import numpy as np
import pandas as pd
from pydantic import BaseModel


class FeatureDiscretizer(BaseModel):
    """Single-feature discretizer with frozen bin edges."""

    feature: str
    states: List[str]
    edges: List[float]  # interior thresholds: len(edges) == len(states) - 1

    def transform_value(self, value: float) -> str:
        if np.isnan(value):
            return self.states[0]
        idx = int(np.searchsorted(self.edges, value, side="right"))
        idx = max(0, min(idx, len(self.states) - 1))
        return self.states[idx]

    def transform_series(self, series: pd.Series) -> pd.Series:
        arr = series.to_numpy(dtype=float)
        idx = np.searchsorted(self.edges, arr, side="right")
        idx = np.clip(idx, 0, len(self.states) - 1)
        state_arr = np.asarray(self.states, dtype=object)
        out = state_arr[idx]
        out[np.isnan(arr)] = self.states[0]
        return pd.Series(out, index=series.index, dtype=str)


class LeakageFreeDiscretizer:
    """Fits discretization thresholds strictly on training data and freezes them."""

    def __init__(self) -> None:
        self.features: Dict[str, FeatureDiscretizer] = {}
        self.is_fitted: bool = False

    def fit(
        self,
        train_df: pd.DataFrame,
        specs: Dict[str, Dict],
    ) -> "LeakageFreeDiscretizer":
        """Fit bin edges ONLY on train_df.

        specs format:
            {
              "col_name": {
                  "states": ["Normal", "Elevated", "Critical"],
                  "method": "quantile" | "fixed",
                  "quantiles": [0.7, 0.9],      # if method == "quantile"
                  "edges": [0.5, 1.5],          # if method == "fixed"
              }
            }
        """
        fitted: Dict[str, FeatureDiscretizer] = {}
        for col, spec in specs.items():
            states = list(spec["states"])
            n_edges = len(states) - 1
            method: Literal["quantile", "fixed"] = spec.get("method", "quantile")
            if method == "fixed":
                edges = [float(x) for x in spec["edges"]]
            else:
                quantiles: Sequence[float] = spec.get(
                    "quantiles",
                    np.linspace(0, 1, len(states) + 1)[1:-1].tolist(),
                )
                vals = train_df[col].dropna().to_numpy(dtype=float)
                if len(vals) == 0:
                    edges = [0.0] * n_edges
                else:
                    edges = [float(np.quantile(vals, q)) for q in quantiles]
                    # Ensure strictly non-decreasing & break ties cleanly
                    for i in range(1, len(edges)):
                        if edges[i] <= edges[i - 1]:
                            edges[i] = edges[i - 1] + 1e-6

            if len(edges) != n_edges:
                raise ValueError(
                    f"Feature '{col}' expects {n_edges} edges for {len(states)} states, got {len(edges)}."
                )
            fitted[col] = FeatureDiscretizer(feature=col, states=states, edges=edges)

        self.features = fitted
        self.is_fitted = True
        return self

    def transform_dict(self, raw: Dict[str, float]) -> Dict[str, str]:
        if not self.is_fitted:
            raise RuntimeError("Discretizer must be fitted on training split before transform.")
        out: Dict[str, str] = {}
        for col, disc in self.features.items():
            if col in raw:
                out[col] = disc.transform_value(float(raw[col]))
        return out

    def transform_df(self, df: pd.DataFrame, suffix: str = "") -> pd.DataFrame:
        if not self.is_fitted:
            raise RuntimeError("Discretizer must be fitted on training split before transform.")
        res = df.copy()
        for col, disc in self.features.items():
            if col in res.columns:
                res[f"{col}{suffix}"] = disc.transform_series(res[col])
        return res

    def save(self, path: str | Path) -> None:
        payload = {k: v.model_dump() for k, v in self.features.items()}
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            json.dump(payload, f, indent=2)

    @classmethod
    def load(cls, path: str | Path) -> "LeakageFreeDiscretizer":
        with open(path, "r", encoding="utf-8") as f:
            payload = json.load(f)
        obj = cls()
        obj.features = {k: FeatureDiscretizer.model_validate(v) for k, v in payload.items()}
        obj.is_fitted = True
        return obj
