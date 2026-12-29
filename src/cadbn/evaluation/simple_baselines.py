"""Simple supervised baselines for the dengue cohort, and a paired patient-level bootstrap.

These answer whether the 2T-DBN adds anything over off-the-shelf models that see the same inputs:
- Logistic_1Day: today's discretized DBN inputs, one-hot encoded.
- Logistic_1Day_NoMissingFlag: same, but without telling the model that a lab was not ordered.
- Logistic_Temporal: adds yesterday's states and every state seen before today.
- GBDT_1Day: the paper's B7. GBDT_Temporal: B7 plus lags, last values and running extremes.

Every feature for day t uses days <= t of the same patient, and reference labels are never features.
"""

from __future__ import annotations

from typing import Dict, Sequence, Tuple

import numpy as np
import pandas as pd
from sklearn.ensemble import HistGradientBoostingClassifier
from sklearn.linear_model import LogisticRegression

from cadbn.evaluation.supplemental import _encode_tabular_features

DISCRETE_INPUTS = (
    "Illness_Phase", "Prior_Shock_Resuscitation", "Baseline_Liver_Comorbidity",
    "Hemoconcentration_HCT", "Thrombocytopenia_PLT", "Hemodynamic_Instability",
    "Effusion_Resp_Distress", "AST_ALT_Spike", "Hepatomegaly_AbdomPain", "Bleeding_Manifestation",
)
_HISTORY_COLUMNS = (
    "HCT_raw", "PLT_raw", "PP_raw", "PULSE_raw", "AST_ALT_max_raw", "effusion_resp", "hep_pain", "bleeding",
)
_LOGISTIC_C_GRID = (0.03, 0.1, 0.3, 1.0, 3.0, 10.0)


def _in_day_order(x: pd.DataFrame, df: pd.DataFrame) -> Tuple[pd.DataFrame, pd.Series, np.ndarray]:
    """Return x sorted by patient and day, the sorted patient IDs, and the inverse row order."""
    order = np.lexsort((df["t"].to_numpy(), df["entity_id"].astype(str).to_numpy()))
    entity = df["entity_id"].iloc[order].reset_index(drop=True)
    return x.iloc[order].reset_index(drop=True), entity, np.argsort(order)


def _one_hot(df: pd.DataFrame, missing_flag: bool = True, history: bool = False) -> pd.DataFrame:
    x = pd.get_dummies(df[list(DISCRETE_INPUTS)].astype(str)).astype(float).reset_index(drop=True)
    if not missing_flag:
        x = x[[c for c in x.columns if not c.endswith("__MISSING__")]]
    if not history:
        return x
    x, entity, inverse = _in_day_order(x, df)
    yesterday = x.groupby(entity).shift(1).fillna(0.0)
    before = yesterday.groupby(entity).cummax()
    x = pd.concat([x, yesterday.add_suffix("|yesterday"), before.add_suffix("|before")], axis=1)
    return x.iloc[inverse].reset_index(drop=True)


def _tabular(df: pd.DataFrame, history: bool = False) -> pd.DataFrame:
    x = _encode_tabular_features(df).reset_index(drop=True)
    if not history:
        return x
    x, entity, inverse = _in_day_order(x, df)
    past = x[list(_HISTORY_COLUMNS)].groupby(entity)
    last = past.ffill()
    running = last.groupby(entity)
    x = pd.concat(
        [
            x,
            past.shift(1).add_suffix("|yesterday"),
            last.add_suffix("|last"),
            running.cummax().add_suffix("|max"),
            running.cummin().add_suffix("|min"),
        ],
        axis=1,
    )
    x["days_observed"] = entity.groupby(entity).cumcount().astype(float)
    return x.iloc[inverse].reset_index(drop=True)


def _class_matrix(model, x: pd.DataFrame, classes: Sequence[str]) -> np.ndarray:
    """Predicted probabilities in `classes` order, with 0 for classes absent from training."""
    out = np.zeros((len(x), len(classes)))
    out[:, [list(classes).index(c) for c in model.classes_]] = model.predict_proba(x)
    return out


def row_brier(y_true: Sequence[str], probs: np.ndarray, classes: Sequence[str]) -> np.ndarray:
    """Multiclass Brier loss of each row."""
    truth = np.asarray(y_true)[:, None] == np.asarray(classes)[None, :]
    return ((probs - truth) ** 2).sum(axis=1)


def predict_simple_baselines(
    train_df: pd.DataFrame,
    val_df: pd.DataFrame,
    test_df: pd.DataFrame,
    target_col: str,
    classes: Sequence[str],
) -> Dict[str, np.ndarray]:
    """Fit every baseline on Train and return its test probabilities, one row per test_df row.

    Only the logistic regularization strength is tuned, by Brier score on Val. The GBDTs keep B7's settings.
    """
    y_train = train_df[target_col].astype(str)
    y_val = val_df[target_col].astype(str)
    out: Dict[str, np.ndarray] = {}

    for name, options in (
        ("Logistic_1Day", {}),
        ("Logistic_1Day_NoMissingFlag", {"missing_flag": False}),
        ("Logistic_Temporal", {"history": True}),
    ):
        x_train = _one_hot(train_df, **options)
        x_val, x_test = (
            _one_hot(d, **options).reindex(columns=x_train.columns, fill_value=0.0) for d in (val_df, test_df)
        )
        models = [LogisticRegression(C=c, max_iter=5000).fit(x_train, y_train) for c in _LOGISTIC_C_GRID]
        best = min(models, key=lambda m: row_brier(y_val, _class_matrix(m, x_val, classes), classes).mean())
        out[name] = _class_matrix(best, x_test, classes)

    for name, history in (("GBDT_1Day", False), ("GBDT_Temporal", True)):
        model = HistGradientBoostingClassifier(
            max_iter=150, max_depth=5, learning_rate=0.06, min_samples_leaf=20, random_state=42
        ).fit(_tabular(train_df, history), y_train)
        out[name] = _class_matrix(model, _tabular(test_df, history), classes)
    return out


def paired_cluster_bootstrap(
    entity: Sequence, values_a: Sequence[float], values_b: Sequence[float], n_boot: int = 2000, seed: int = 42
) -> Dict[str, object]:
    """Mean of (a - b) over rows with a 95% interval from resampling whole patients."""
    diff = np.asarray(values_a, dtype=float) - np.asarray(values_b, dtype=float)
    _, idx = np.unique(np.asarray(entity), return_inverse=True)
    sums, counts = np.bincount(idx, weights=diff), np.bincount(idx)
    draws = np.random.default_rng(seed).integers(0, len(sums), size=(n_boot, len(sums)))
    boots = sums[draws].sum(axis=1) / counts[draws].sum(axis=1)
    return {
        "diff": round(float(diff.mean()), 6),
        "ci95": [round(float(v), 6) for v in np.percentile(boots, [2.5, 97.5])],
    }
