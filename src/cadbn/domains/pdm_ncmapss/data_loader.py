"""Data loaders for NASA N-CMAPSS (.h5), Classic C-MAPSS (.txt), and synthetic benchmark."""

from __future__ import annotations

from pathlib import Path
from typing import Dict, List, Mapping, Optional, Sequence, Tuple

import numpy as np
import pandas as pd


def _compute_cycle_trends(df: pd.DataFrame, cols: Sequence[str], window: int = 5) -> pd.DataFrame:
    """Compute baseline delta and rolling slope strictly backwards-looking (causal, no future leakage)."""
    out = df.sort_values(["entity_id", "t"]).copy()
    for col in cols:
        # Baseline from first 3 cycles of each engine
        base = out.groupby("entity_id")[col].transform(lambda s: s.iloc[:3].mean())
        delta = out[col] - base
        # Causal backward rolling slope: (x_t - x_{t-w}) / w
        slope = out.groupby("entity_id")[col].transform(
            lambda s: (s - s.shift(window).fillna(s.iloc[0])) / float(window)
        )
        out[f"{col}_delta"] = delta
        out[f"{col}_slope"] = slope
    return out


def _rul_to_health_stage(rul: float, hs: int) -> str:
    if hs == 0 and rul > 45:
        return "Healthy"
    if rul > 30:
        return "Incipient"
    if rul > 12:
        return "Degraded"
    return "Critical"


def load_ncmapss_h5(
    h5_paths: Mapping[str, str | Path],
    val_ratio: float = 0.2,
    seed: int = 42,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Load and aggregate NASA N-CMAPSS .h5 files into cycle-level Train/Val/Test DataFrames.

    Parameters
    ----------
    h5_paths : mapping of fault_mode -> path to .h5 file, e.g.:
        {
            "Turbine": "data/raw/N-CMAPSS_DS01-005.h5",
            "Fan":     "data/raw/N-CMAPSS_DS04.h5",
            "HPC":     "data/raw/N-CMAPSS_DS05.h5",
        }
    """
    try:
        import h5py
    except ImportError as exc:
        raise ImportError("Reading raw N-CMAPSS .h5 files requires 'h5py' (pip install h5py).") from exc

    dev_frames: List[pd.DataFrame] = []
    test_frames: List[pd.DataFrame] = []

    for fault_mode, path in h5_paths.items():
        path = Path(path)
        if not path.exists():
            raise FileNotFoundError(f"N-CMAPSS file not found: {path}")

        with h5py.File(path, "r") as hf:
            for split_tag, target_list in [("dev", dev_frames), ("test", test_frames)]:
                W = np.array(hf[f"W_{split_tag}"])      # [alt, Mach, TRA, T2]
                X_s = np.array(hf[f"X_s_{split_tag}"])  # 14 measured sensors
                Y = np.array(hf[f"Y_{split_tag}"]).ravel()
                A = np.array(hf[f"A_{split_tag}"])      # [unit, cycle, Fc, hs]

                # Standard N-CMAPSS X_s indices:
                # 0:T24, 1:T30, 2:T48, 3:T50, 4:P15, 5:P2, 6:P21, 7:P24, 8:Ps30, 9:P40, 10:P50, 11:Nf, 12:Nc, 13:Wf
                raw_df = pd.DataFrame(
                    {
                        "entity_id": [f"{fault_mode}_{split_tag}_u{int(u)}" for u in A[:, 0]],
                        "t": A[:, 1].astype(int),
                        "Fc": A[:, 2].astype(int),
                        "hs": A[:, 3].astype(int),
                        "RUL": Y.astype(float),
                        "TRA": W[:, 2].astype(float),
                        "T24_T30": 0.5 * (X_s[:, 0] + X_s[:, 1]),
                        "T48_T50": 0.5 * (X_s[:, 2] + X_s[:, 3]),
                        "P30_P50": 0.5 * (X_s[:, 8] + X_s[:, 10]),
                        "Nf_Nc": X_s[:, 11] / np.clip(X_s[:, 12], 1.0, None),
                        "Wf": X_s[:, 13].astype(float),
                    }
                )
                agg = (
                    raw_df.groupby(["entity_id", "t"], as_index=False)
                    .agg(
                        Fc=("Fc", "first"),
                        hs=("hs", "max"),
                        RUL=("RUL", "min"),
                        TRA=("TRA", "mean"),
                        T24_T30=("T24_T30", "mean"),
                        T48_T50=("T48_T50", "mean"),
                        P30_P50=("P30_P50", "mean"),
                        Nf_Nc=("Nf_Nc", "mean"),
                        Wf=("Wf", "mean"),
                    )
                    .sort_values(["entity_id", "t"])
                )
                agg = _compute_cycle_trends(agg, ["T24_T30", "T48_T50", "P30_P50", "Nf_Nc", "Wf"])
                agg["EGT_Temp_Slope_raw"] = agg["T48_T50_slope"]
                agg["Comp_Temp_Slope_raw"] = agg["T24_T30_slope"]
                # Positive Pressure_Drop_raw means pressure decreased relative to baseline
                agg["Pressure_Drop_raw"] = -agg["P30_P50_delta"]
                agg["Fan_Core_Speed_Shift_raw"] = agg["Nf_Nc_delta"].abs()
                agg["Fuel_Flow_Rise_raw"] = agg["Wf_delta"]

                # Relative cycle progress
                max_t = agg.groupby("entity_id")["t"].transform("max").clip(lower=1)
                frac = agg["t"] / max_t
                agg["Cycle_Age_Phase"] = np.where(frac < 0.35, "Early", np.where(frac < 0.7, "Mid", "Late"))

                agg["Flight_Stress_Regime"] = agg["Fc"].map({1: "Low", 2: "Medium", 3: "High"}).fillna("Medium")
                agg["Sensor_Calib_Drift"] = "False"

                # Ground-truth latent fault modes & stages
                active = agg["hs"] == 1
                agg["Fan_Degradation"] = np.where(active & (fault_mode == "Fan"), "True", "False")
                agg["HPC_Degradation"] = np.where(active & (fault_mode == "HPC"), "True", "False")
                agg["Turbine_Degradation"] = np.where(active & (fault_mode == "Turbine"), "True", "False")
                agg["Thermal_Efficiency_Loss"] = np.where(
                    active & (fault_mode == "Turbine"), "True", "False"
                )
                agg["Pressure_Flow_Loss"] = np.where(
                    active & (fault_mode in ("HPC", "Fan")), "True", "False"
                )
                agg["Health_Stage"] = [
                    _rul_to_health_stage(r, int(h)) for r, h in zip(agg["RUL"], agg["hs"])
                ]
                agg["gt_fault_mode"] = fault_mode
                target_list.append(agg)

    dev_df = pd.concat(dev_frames, ignore_index=True)
    test_df = pd.concat(test_frames, ignore_index=True)

    # Leakage-free entity split of dev -> train + val
    rng = np.random.default_rng(seed)
    entities = sorted(dev_df["entity_id"].unique().tolist())
    rng.shuffle(entities)
    n_val = max(1, int(round(len(entities) * val_ratio)))
    val_ids = set(entities[:n_val])
    train_df = dev_df[~dev_df["entity_id"].isin(val_ids)].reset_index(drop=True)
    val_df = dev_df[dev_df["entity_id"].isin(val_ids)].reset_index(drop=True)
    return train_df, val_df, test_df


def load_classic_cmapss(
    data_dir: str | Path,
    subset: str = "FD002",
    val_ratio: float = 0.2,
    seed: int = 42,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Load Classic NASA C-MAPSS (FD001-FD004) into the same cycle-level feature schema."""
    data_dir = Path(data_dir)
    cols = ["unit", "t", "op1", "op2", "op3"] + [f"s{i}" for i in range(1, 22)]
    train_raw = pd.read_csv(data_dir / f"train_{subset}.txt", sep=r"\s+", header=None, names=cols)
    test_raw = pd.read_csv(data_dir / f"test_{subset}.txt", sep=r"\s+", header=None, names=cols)
    rul_test = pd.read_csv(data_dir / f"RUL_{subset}.txt", sep=r"\s+", header=None, names=["rul_end"])

    def _enrich(df: pd.DataFrame, prefix: str, rul_end_map: Optional[Dict[int, float]] = None) -> pd.DataFrame:
        out = df.copy()
        out["entity_id"] = [f"{subset}_{prefix}_u{int(u)}" for u in out["unit"]]
        max_t = out.groupby("entity_id")["t"].transform("max")
        if rul_end_map is None:
            out["RUL"] = (max_t - out["t"]).astype(float)
        else:
            out["RUL"] = [
                float(m - t + rul_end_map[int(u)])
                for m, t, u in zip(max_t, out["t"], out["unit"])
            ]
        out["hs"] = (out["RUL"] <= 55).astype(int)
        # Map classic sensors: s2=T24, s3=T30, s4=T50(EGT), s7=P30, s8=Nf, s9=Nc, s12=phi(fuel ratio)
        out["T24_T30"] = 0.5 * (out["s2"] + out["s3"])
        out["T48_T50"] = out["s4"]
        out["P30_P50"] = out["s7"]
        out["Nf_Nc"] = out["s8"] / np.clip(out["s9"], 1.0, None)
        out["Wf"] = out["s12"]
        out = _compute_cycle_trends(out, ["T24_T30", "T48_T50", "P30_P50", "Nf_Nc", "Wf"])
        out["EGT_Temp_Slope_raw"] = out["T48_T50_slope"]
        out["Comp_Temp_Slope_raw"] = out["T24_T30_slope"]
        out["Pressure_Drop_raw"] = -out["P30_P50_delta"]
        out["Fan_Core_Speed_Shift_raw"] = out["Nf_Nc_delta"].abs()
        out["Fuel_Flow_Rise_raw"] = out["Wf_delta"]

        frac = out["t"] / max_t.clip(lower=1)
        out["Cycle_Age_Phase"] = np.where(frac < 0.35, "Early", np.where(frac < 0.7, "Mid", "Late"))
        # Stress regime from operational setting op1 (altitude proxy) & op3 (TRA)
        stress_score = out["op3"] - 0.02 * out["op1"]
        q1, q2 = stress_score.quantile([0.33, 0.66])
        out["Flight_Stress_Regime"] = np.where(
            stress_score <= q1, "Low", np.where(stress_score <= q2, "Medium", "High")
        )
        out["Sensor_Calib_Drift"] = "False"

        active = out["hs"] == 1
        # FD001 & FD002 have pure HPC degradation
        out["Fan_Degradation"] = "False"
        out["HPC_Degradation"] = np.where(active, "True", "False")
        out["Turbine_Degradation"] = "False"
        out["Thermal_Efficiency_Loss"] = "False"
        out["Pressure_Flow_Loss"] = np.where(active, "True", "False")
        out["Health_Stage"] = [
            _rul_to_health_stage(r, int(h)) for r, h in zip(out["RUL"], out["hs"])
        ]
        out["gt_fault_mode"] = "HPC"
        return out

    dev_df = _enrich(train_raw, "train")
    rul_map = {i + 1: float(r) for i, r in enumerate(rul_test["rul_end"].to_numpy())}
    test_df = _enrich(test_raw, "test", rul_end_map=rul_map)

    rng = np.random.default_rng(seed)
    entities = sorted(dev_df["entity_id"].unique().tolist())
    rng.shuffle(entities)
    n_val = max(1, int(round(len(entities) * val_ratio)))
    val_ids = set(entities[:n_val])
    train_df = dev_df[~dev_df["entity_id"].isin(val_ids)].reset_index(drop=True)
    val_df = dev_df[dev_df["entity_id"].isin(val_ids)].reset_index(drop=True)
    return train_df, val_df, test_df


def generate_synthetic_pdm_splits(
    n_entities: int = 60,
    seed: int = 42,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Generate physics-informed run-to-failure turbofan trajectories across 3 fault modes.

    Strictly mirrors NASA N-CMAPSS structure (Fan / HPC / Turbine degradation + operating
    regime confounding + occasional sensor calibration drift) for rapid, reproducible MVP testing.
    """
    rng = np.random.default_rng(seed)
    fault_modes = ["Fan", "HPC", "Turbine"]
    rows: List[Dict] = []

    for u in range(n_entities):
        mode = fault_modes[u % len(fault_modes)]
        n_cycles = int(rng.integers(32, 55))
        onset = int(rng.integers(int(n_cycles * 0.28), int(n_cycles * 0.48)))
        entity_id = f"ENG_{u:03d}_{mode}"

        for t in range(1, n_cycles + 1):
            rul = float(n_cycles - t)
            hs = 1 if t >= onset else 0
            # Severity grows smoothly from 0 at onset -> 1 at failure
            sev = max(0.0, (t - onset) / max(1.0, float(n_cycles - onset)))

            regime = str(rng.choice(["Low", "Medium", "High"], p=[0.35, 0.40, 0.25]))
            regime_boost = {"Low": 0.0, "Medium": 0.25, "High": 0.85}[regime]
            calib_drift = bool(rng.random() < 0.08)

            # Physical sensor responses with collider confounding
            egt = (1.6 * sev if mode == "Turbine" else 0.25 * sev) + 0.75 * regime_boost + rng.normal(0, 0.18)
            comp = (1.6 * sev if mode == "HPC" else 0.25 * sev) + 0.65 * regime_boost + rng.normal(0, 0.18)
            pdrop = (
                (1.55 * sev if mode == "HPC" else (0.95 * sev if mode == "Fan" else 0.2 * sev))
                + (1.25 if calib_drift else 0.0)
                + rng.normal(0, 0.18)
            )
            nfnc = (1.7 * sev if mode == "Fan" else 0.2 * sev) + 0.45 * regime_boost + rng.normal(0, 0.18)
            wf = 1.45 * sev + 0.30 * regime_boost + rng.normal(0, 0.16)

            frac = t / float(n_cycles)
            age = "Early" if frac < 0.35 else ("Mid" if frac < 0.70 else "Late")

            rows.append(
                {
                    "entity_id": entity_id,
                    "t": t,
                    "RUL": rul,
                    "hs": hs,
                    "Flight_Stress_Regime": regime,
                    "Sensor_Calib_Drift": "True" if calib_drift else "False",
                    "Cycle_Age_Phase": age,
                    "EGT_Temp_Slope_raw": float(egt),
                    "Comp_Temp_Slope_raw": float(comp),
                    "Pressure_Drop_raw": float(pdrop),
                    "Fan_Core_Speed_Shift_raw": float(nfnc),
                    "Fuel_Flow_Rise_raw": float(wf),
                    "Fan_Degradation": "True" if (hs == 1 and mode == "Fan") else "False",
                    "HPC_Degradation": "True" if (hs == 1 and mode == "HPC") else "False",
                    "Turbine_Degradation": "True" if (hs == 1 and mode == "Turbine") else "False",
                    "Thermal_Efficiency_Loss": "True" if (hs == 1 and mode == "Turbine") else "False",
                    "Pressure_Flow_Loss": "True" if (hs == 1 and mode in ("HPC", "Fan")) else "False",
                    "Health_Stage": _rul_to_health_stage(rul, hs),
                    "gt_fault_mode": mode,
                }
            )

    df = pd.DataFrame(rows)
    entities = sorted(df["entity_id"].unique().tolist())
    rng.shuffle(entities)
    n_train = int(len(entities) * 0.6)
    n_val = int(len(entities) * 0.2)
    tr_ids = set(entities[:n_train])
    va_ids = set(entities[n_train : n_train + n_val])
    te_ids = set(entities[n_train + n_val :])

    return (
        df[df["entity_id"].isin(tr_ids)].reset_index(drop=True),
        df[df["entity_id"].isin(va_ids)].reset_index(drop=True),
        df[df["entity_id"].isin(te_ids)].reset_index(drop=True),
    )
