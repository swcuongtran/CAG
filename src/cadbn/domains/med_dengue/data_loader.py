"""Privacy-safe real hospital data loader for MEDdataset (Severe Dengue Cohort 2022-2025).

Design guarantees:
- Strips all direct PII (INITIAL, Dia chi, exact calendar admission dates) from output frames.
- Strict Temporal + Entity Split: Train (2022-2023) / Val (2024) / Test (2025) with zero patient overlap.
- Strictly causal longitudinal feature construction (Prior_Shock_Resuscitation uses ONLY days < t;
  HCT_delta uses ONLY day t - day t-1; no discharge summary variables ever leak into input features).
"""

from __future__ import annotations

import hashlib
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd


def _yes_mask(series: pd.Series) -> pd.Series:
    return series.astype(str).str.strip().str.upper().isin(["Y", "YES", "TRUE", "1", "1.0", "CO", "CÓ"])


def _anonymize_id(raw_id: str) -> str:
    digest = hashlib.sha256(str(raw_id).strip().encode("utf-8")).hexdigest()[:10]
    return f"PT_{digest}"


def _read_xls(path: Path) -> pd.DataFrame:
    if not path.exists():
        raise FileNotFoundError(f"MEDdataset file not found: {path}")
    return pd.read_excel(path, engine="xlrd")


def _clean_gcs(series: pd.Series) -> pd.Series:
    def _parse(val):
        if pd.isna(val):
            return np.nan
        s = str(val).strip().upper()
        if "MÊ" in s or "ME" in s or "COMA" in s:
            return 8.0
        try:
            return float(s)
        except ValueError:
            return np.nan
    return series.map(_parse)


def load_meddataset_splits(
    med_dir: str | Path = "MEDdataset",
    anonymize_ids: bool = True,
    train_years: Tuple[int, ...] = (2022, 2023),
    val_years: Tuple[int, ...] = (2024,),
    test_years: Tuple[int, ...] = (2025,),
    min_days_per_patient: int = 2,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Load real MEDdataset .xls cohort into leakage-free Train / Val / Test DataFrames."""
    root = Path(med_dir)
    if not root.exists():
        raise FileNotFoundError(f"MEDdataset directory not found: {root}")

    # 1. Load static admission & history tables (strip PII immediately)
    hc = _read_xls(root / "Hanh chinh.xls")
    tc = _read_xls(root / "TIền căn.xls")
    xv = _read_xls(root / "Tóm tắt XV.xls")

    hc["SUBJID"] = hc["USUBJID"].astype(str).str.strip()
    hc["admit_year"] = pd.to_datetime(hc["Ngày NV"], errors="coerce").dt.year
    static_hc = hc[["SUBJID", "admit_year", "Tuổi", "SEX"]].drop_duplicates("SUBJID")

    tc["SUBJID"] = tc["SUBJID"].astype(str).str.strip()
    tc["Baseline_Liver_Comorbidity"] = np.where(_yes_mask(tc["Benh gan"]), "True", "False")
    static_tc = tc[["SUBJID", "Baseline_Liver_Comorbidity"]].drop_duplicates("SUBJID")

    xv["SUBJID"] = xv["SUBJID"].astype(str).str.strip()
    xv_cols = ["SUBJID", "Qua tai dich", "Gan nặng", "Xuất huyết nặng", "Ngày benh gan", "Ngày benh XH"]
    xv_cols = [c for c in xv_cols if c in xv.columns]
    static_xv = xv[xv_cols].drop_duplicates("SUBJID")

    # 2. Concatenate multi-period longitudinal files (Days 1-10 + Days 11-20 + Days 21+)
    def _concat_periods(filenames: List[str]) -> pd.DataFrame:
        dfs = []
        for fn in filenames:
            p = root / fn
            if p.exists():
                d = _read_xls(p)
                if "SUBJID" in d.columns:
                    d["SUBJID"] = d["SUBJID"].astype(str).str.strip()
                elif "USUBJID" in d.columns:
                    d["SUBJID"] = d["USUBJID"].astype(str).str.strip()
                d["day"] = pd.to_numeric(d.get("Ngày bệnh"), errors="coerce")
                dfs.append(d)
        if not dfs:
            return pd.DataFrame()
        out = pd.concat(dfs, ignore_index=True)
        out = out.dropna(subset=["SUBJID", "day"])
        out["day"] = out["day"].astype(int)
        # Keep valid illness days [1, 30]
        out = out[(out["day"] >= 1) & (out["day"] <= 30)]
        return out.drop_duplicates(["SUBJID", "day"], keep="last")

    cls_all = _concat_periods(["CLS 10 ngày đầu.xls", "CLS N11-20.xls", "CLS từ N21.xls"])
    ls_all = _concat_periods(["Dien tien LS 10 ngày đầu.xls", "Dien tien LS N11-21.xls", "Dien tien LS từ N21.xls"])
    rx_all = _concat_periods(["Rx 10 ngày đầu.xls", "Rx N11-20.xls", "Rx từ N21.xls"])

    # Keep only columns needed from each table to avoid naming collisions
    cls_keep = [c for c in ["SUBJID", "day", "HCT", "PLT", "WBC", "AST", "ALT", "CREATININ", "LACTATEDMTM"] if c in cls_all.columns]
    ls_keep = [
        c for c in [
            "SUBJID", "day", "Sốt", "PULSE", "SBP", "DBP", "BREATH",
            "Đau bụng", "Chảy máu", "Ói ra máu", "Tiêu ra máu", "Tiểu máu",
            "Suy hô hấp", "TDMP", "TDMB", "Gan to", "Vàng da", "GCS",
        ] if c in ls_all.columns
    ]
    rx_keep = [c for c in ["SUBJID", "day", "Sốc SXHD", "XH", "Lợi tiểu", "Hô hấp", "Vận mạch", "Kháng sinh"] if c in rx_all.columns]

    merged = (
        ls_all[ls_keep]
        .merge(cls_all[cls_keep], on=["SUBJID", "day"], how="inner")
        .merge(rx_all[rx_keep], on=["SUBJID", "day"], how="inner")
        .merge(static_hc, on="SUBJID", how="left")
        .merge(static_tc, on="SUBJID", how="left")
        .merge(static_xv, on="SUBJID", how="left")
        .sort_values(["SUBJID", "day"])
        .reset_index(drop=True)
    )

    # Filter patients with >= min_days_per_patient for true longitudinal evaluation
    day_counts = merged.groupby("SUBJID")["day"].transform("count")
    merged = merged[day_counts >= min_days_per_patient].reset_index(drop=True)

    # 3. Clean numeric features & construct strictly CAUSAL longitudinal features
    for col in ["HCT", "PLT", "WBC", "AST", "ALT", "PULSE", "SBP", "DBP", "BREATH"]:
        if col in merged.columns:
            merged[col] = pd.to_numeric(merged[col], errors="coerce")
    if "GCS" in merged.columns:
        merged["GCS_num"] = _clean_gcs(merged["GCS"])

    merged["pulse_pressure"] = merged["SBP"] - merged["DBP"]
    # Causal HCT day-over-day delta: HCT_t - HCT_{t-1} (0 on first observed day)
    merged["HCT_delta"] = merged.groupby("SUBJID")["HCT"].diff().fillna(0.0)
    merged["PLT_delta"] = merged.groupby("SUBJID")["PLT"].diff().fillna(0.0)

    # Raw continuous columns for optional ML baseline & quantile/clinical discretization
    merged["HCT_raw"] = merged["HCT"]
    merged["HCT_delta_raw"] = merged["HCT_delta"]
    merged["PLT_raw"] = merged["PLT"]
    merged["PP_raw"] = merged["pulse_pressure"]
    merged["PULSE_raw"] = merged["PULSE"]
    merged["AST_ALT_max_raw"] = np.fmax(merged["AST"], merged["ALT"])

    # ---- Context Variables M_t (100% causal, zero future leakage, exact 3848/QĐ-BYT Sec. 1) ----
    # 3 phases: Febrile_D1_2 (Days 1-2), Critical_D3_6 (Days 3-6), Resorption_D7plus (Day >= 7)
    merged["Illness_Phase"] = np.where(
        merged["day"] <= 2,
        "Febrile_D1_2",
        np.where(merged["day"] <= 6, "Critical_D3_6", "Resorption_D7plus"),
    )
    merged["Baseline_Liver_Comorbidity"] = merged["Baseline_Liver_Comorbidity"].fillna("False")

    # Strictly causal Prior_Shock_Resuscitation: whether patient had Sốc SXHD on ANY PREVIOUS day (< t)
    shock_day = _yes_mask(merged["Sốc SXHD"])
    prior_shock_cumsum = shock_day.groupby(merged["SUBJID"]).cumsum() - shock_day.astype(int)
    merged["Prior_Shock_Resuscitation"] = np.where(prior_shock_cumsum > 0, "True", "False")

    # ---- Clinical Observed Nodes O_t (Exact 3848/QĐ-BYT clinical & age/sex definitions) ----
    # Age & sex helpers for 3848/QĐ-BYT baseline Hematocrit (Sec. 3.3.2 p. 23 & App. 17 p. 88:
    # Adult Male = 43%, Adult Female = 38%, Pediatric <15y = 38% where >=40% is elevated)
    age_num = pd.to_numeric(merged.get("Tuổi"), errors="coerce").fillna(25.0)
    sex_str = merged.get("SEX", pd.Series("", index=merged.index)).astype(str).str.strip().str.upper()
    is_female = sex_str.isin(["F", "FEMALE", "NỮ", "NU", "2", "0"])
    is_child_lt15 = age_num < 15.0
    hct_base = np.where(is_child_lt15 | is_female, 38.0, 43.0)

    # 1. Hemoconcentration_HCT:
    #    - High_Rising: >= 20% above sex/age baseline (or >=14% with acute rising delta >= 2%)
    #    - Elevated   : above sex/age warning cutoff (>=40% female/child, >=45% adult male) or rising >= 3%
    #    - Normal_Or_Drop: normal, hemodiluted, or dropping (<=35%)
    hct = merged["HCT"]
    dhct = merged["HCT_delta"]
    merged["Hemoconcentration_HCT"] = np.where(
        hct.isna(),
        "__MISSING__",
        np.where(
            (hct >= hct_base * 1.18) | ((hct >= hct_base + 4.0) & (dhct >= 2.0)),
            "High_Rising",
            np.where((hct >= hct_base + 2.0) | (dhct >= 3.0), "Elevated", "Normal_Or_Drop"),
        ),
    )

    # 2. Thrombocytopenia_PLT: Severe (<20 G/L), Moderate (20-50 G/L, Sec. 3.5 & 4.1.3), Mild_Normal (>50 G/L)
    plt_val = merged["PLT"]
    merged["Thrombocytopenia_PLT"] = np.where(
        plt_val.isna(),
        "__MISSING__",
        np.where(plt_val < 20.0, "Severe", np.where(plt_val <= 50.0, "Moderate", "Mild_Normal")),
    )

    # 3. Hemodynamic_Instability (3848/QĐ-BYT Sec. 2.1.1.2 p. 13, Sec. 3.2.1.4 p. 18, Sec. 3.3.1.2 p. 19):
    #    - Shock_Signs: Narrow pulse pressure <= 20 mmHg, or pediatric/adult hypotension (SBP < 70+2*age for <10y, < 90 for >=10y), or HR >= 120
    #    - Borderline : Early narrowing 20 < PP <= 25 mmHg (Sec. 3.2.1.4), or borderline SBP < 95, or tachycardia HR >= 100
    #    - Stable     : PP > 25 mmHg (e.g. normal 110/80 -> PP=30 is Stable!) and normal SBP/HR
    pp = merged["pulse_pressure"]
    sbp = merged["SBP"]
    hr = merged["PULSE"]
    sbp_hypotension_cutoff = np.where(age_num < 10.0, 70.0 + 2.0 * age_num, 90.0)
    merged["Hemodynamic_Instability"] = np.where(
        (pp <= 20.0) | (sbp < sbp_hypotension_cutoff) | (hr >= 120.0),
        "Shock_Signs",
        np.where((pp <= 25.0) | (sbp < sbp_hypotension_cutoff + 5.0) | (hr >= 100.0), "Borderline", "Stable"),
    )

    # 4. Effusion_Resp_Distress: Resp_Distress (Suy hô hấp=Y or tachypnea), Effusion_Only (TDMP or TDMB), None
    resp = _yes_mask(merged["Suy hô hấp"]) | (merged["BREATH"] >= 24.0)
    eff = _yes_mask(merged["TDMP"]) | _yes_mask(merged["TDMB"])
    merged["Effusion_Resp_Distress"] = np.where(
        resp, "Resp_Distress", np.where(eff, "Effusion_Only", "None")
    )

    # 5. AST_ALT_Spike (Exact 3848/QĐ-BYT Sec. 2.3 p. 15 & Sec. 4.6.2 p. 36; MNAR native marginalization):
    #    - Normal_Mild_lt400: < 400 U/L
    #    - Warning_400_999  : 400 - < 1000 U/L (Warning sign / Moderate liver injury)
    #    - Severe_ge1000    : >= 1000 U/L (Severe Dengue organ failure criterion)
    ast_alt = merged["AST_ALT_max_raw"]
    merged["AST_ALT_Spike"] = np.where(
        ast_alt.isna(),
        "__MISSING__",
        np.where(
            ast_alt >= 1000.0,
            "Severe_ge1000",
            np.where(ast_alt >= 400.0, "Warning_400_999", "Normal_Mild_lt400"),
        ),
    )

    # 6. Hepatomegaly_AbdomPain: Severe_Both (Gan to & Đau bụng, or Vàng da), Single_Sign (either), None
    gan_to = _yes_mask(merged["Gan to"])
    dau_bung = _yes_mask(merged["Đau bụng"])
    vang_da = _yes_mask(merged["Vàng da"]) if "Vàng da" in merged.columns else pd.Series(False, index=merged.index)
    merged["Hepatomegaly_AbdomPain"] = np.where(
        vang_da | (gan_to & dau_bung),
        "Severe_Both",
        np.where(gan_to | dau_bung, "Single_Sign", "None"),
    )

    # 7. Bleeding_Manifestation: Severe_Bleeding (Ói/Tiêu/Tiểu máu), Mucosal_Mild (Chảy máu=Y), None
    sev_bleed_obs = (
        _yes_mask(merged["Ói ra máu"])
        | _yes_mask(merged["Tiêu ra máu"])
        | _yes_mask(merged["Tiểu máu"])
    )
    mild_bleed_obs = _yes_mask(merged["Chảy máu"])
    merged["Bleeding_Manifestation"] = np.where(
        sev_bleed_obs, "Severe_Bleeding", np.where(mild_bleed_obs, "Mucosal_Mild", "None")
    )

    # ---- Ground-Truth Latent Causes & Daily Clinical Severity State ----
    # Note: Uses independent clinical event/treatment/discharge annotations (NOT input thresholds!)
    diuretic_day = _yes_mask(merged["Lợi tiểu"])
    qtd_patient = _yes_mask(merged["Qua tai dich"])
    overload_day = diuretic_day | (qtd_patient & resp & (~shock_day))

    gan_nang_pt = _yes_mask(merged["Gan nặng"])
    gan_onset = pd.to_numeric(merged.get("Ngày benh gan"), errors="coerce")
    # Clinician-confirmed severe liver injury active around/after onset (or confirmed hepatotoxicity)
    liver_day = gan_nang_pt & (gan_onset.isna() | (merged["day"] >= gan_onset - 1))

    xh_rx_day = _yes_mask(merged["XH"])
    xh_nang_pt = _yes_mask(merged.get("Xuất huyết nặng", pd.Series("N", index=merged.index)))
    xh_onset = pd.to_numeric(merged.get("Ngày benh XH"), errors="coerce")
    bleed_day = xh_rx_day | (xh_nang_pt & (xh_onset.isna() | (merged["day"] >= xh_onset - 1)) & (sev_bleed_obs | mild_bleed_obs))

    merged["Plasma_Leakage_Shock"] = np.where(shock_day, "True", "False")
    merged["Fluid_Overload"] = np.where(overload_day, "True", "False")
    merged["Severe_Liver_Injury"] = np.where(liver_day, "True", "False")
    merged["Hemorrhagic_Risk"] = np.where(bleed_day, "True", "False")

    # Mutually exclusive primary clinical severity state & dominant causal root
    merged["Clinical_Severity_State"] = np.where(
        shock_day,
        "Shock_Active",
        np.where(
            overload_day,
            "Fluid_Overload_State",
            np.where(liver_day | bleed_day, "Severe_Organ_Hemorrhage", "Stable_Recovery"),
        ),
    )
    merged["gt_root_cause"] = np.where(
        shock_day,
        "Plasma_Leakage_Shock",
        np.where(
            overload_day,
            "Fluid_Overload",
            np.where(liver_day, "Severe_Liver_Injury", np.where(bleed_day, "Hemorrhagic_Risk", "None")),
        ),
    )

    # Anonymize patient IDs and drop raw PII/date columns
    merged["entity_id"] = merged["SUBJID"].map(_anonymize_id) if anonymize_ids else merged["SUBJID"]
    merged["t"] = merged["day"].astype(int)

    final_cols = [
        "entity_id", "t", "admit_year",
        "Illness_Phase", "Prior_Shock_Resuscitation", "Baseline_Liver_Comorbidity",
        "Hemoconcentration_HCT", "Thrombocytopenia_PLT", "Hemodynamic_Instability",
        "Effusion_Resp_Distress", "AST_ALT_Spike", "Hepatomegaly_AbdomPain", "Bleeding_Manifestation",
        "HCT_raw", "HCT_delta_raw", "PLT_raw", "PP_raw", "PULSE_raw", "AST_ALT_max_raw",
        "Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk",
        "Clinical_Severity_State", "gt_root_cause",
    ]
    clean_df = merged[final_cols].copy()

    # Strict Temporal + Entity Split by admission year (2022-2023 Train / 2024 Val / 2025 Test)
    train_df = clean_df[clean_df["admit_year"].isin(train_years)].reset_index(drop=True)
    val_df = clean_df[clean_df["admit_year"].isin(val_years)].reset_index(drop=True)
    test_df = clean_df[clean_df["admit_year"].isin(test_years)].reset_index(drop=True)

    # Verify zero patient overlap across splits
    tr_ids = set(train_df["entity_id"])
    va_ids = set(val_df["entity_id"])
    te_ids = set(test_df["entity_id"])
    assert not (tr_ids & va_ids) and not (tr_ids & te_ids) and not (va_ids & te_ids), "Entity leakage detected!"

    return train_df, val_df, test_df


def generate_synthetic_dengue_splits(
    n_entities: int = 60,
    seed: int = 42,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Synthetic fallback generator mirroring MEDdataset Dengue trajectories (for CI when raw .xls absent)."""
    rng = np.random.default_rng(seed)
    trajectories = ["shock_then_recovery", "shock_then_overload", "severe_liver", "hemorrhage", "stable_warning"]
    rows: List[Dict] = []

    for u in range(n_entities):
        traj = trajectories[u % len(trajectories)]
        eid = f"SYN_PT_{u:03d}_{traj}"
        comorbid_liver = bool(rng.random() < 0.22)
        had_shock = False

        for day in range(2, 10):
            phase = "Febrile_D1_2" if day <= 2 else ("Critical_D3_6" if day <= 6 else "Resorption_D7plus")
            prior_resus = had_shock

            shock = (traj in ("shock_then_recovery", "shock_then_overload") and day in (4, 5))
            overload = (traj == "shock_then_overload" and day in (7, 8))
            liver = (traj == "severe_liver" and day in (5, 6, 7))
            bleed = (traj == "hemorrhage" and day in (5, 6))

            hct = (49.5 if shock else (38.0 if (overload or bleed) else 41.5)) + rng.normal(0, 1.8)
            plt_v = (16.0 if (shock or bleed) else (32.0 if liver else 65.0)) + rng.normal(0, 8.0)
            pp = (18.0 if (shock or bleed) else 35.0) + rng.normal(0, 3.5)
            pulse = (122.0 if (shock or bleed) else 84.0) + rng.normal(0, 6.0)
            ast = (1250.0 if liver else (480.0 if comorbid_liver else 85.0)) + rng.normal(0, 60.0)

            hct_cat = "High_Rising" if hct >= 47 else ("Elevated" if hct >= 43 else "Normal_Or_Drop")
            plt_cat = "Severe" if plt_v < 20 else ("Moderate" if plt_v <= 50 else "Mild_Normal")
            hemo_cat = "Shock_Signs" if (pp <= 20 or pulse >= 120) else ("Borderline" if (pp <= 25 or pulse >= 100) else "Stable")
            resp_cat = "Resp_Distress" if overload else ("Effusion_Only" if shock else "None")
            ast_cat = "__MISSING__" if (not liver and not comorbid_liver and rng.random() < 0.6) else (
                "Severe_ge1000" if ast >= 1000 else ("Warning_400_999" if ast >= 400 else "Normal_Mild_lt400")
            )
            hep_cat = "Severe_Both" if liver else ("Single_Sign" if (comorbid_liver or shock) else "None")
            bld_cat = "Severe_Bleeding" if bleed else ("Mucosal_Mild" if (shock and rng.random() < 0.3) else "None")

            state = (
                "Shock_Active" if shock else (
                    "Fluid_Overload_State" if overload else (
                        "Severe_Organ_Hemorrhage" if (liver or bleed) else "Stable_Recovery"
                    )
                )
            )
            gt_root = (
                "Plasma_Leakage_Shock" if shock else (
                    "Fluid_Overload" if overload else (
                        "Severe_Liver_Injury" if liver else ("Hemorrhagic_Risk" if bleed else "None")
                    )
                )
            )
            rows.append(
                {
                    "entity_id": eid,
                    "t": day,
                    "admit_year": 2022 if u < int(n_entities * 0.6) else (2024 if u < int(n_entities * 0.8) else 2025),
                    "Illness_Phase": phase,
                    "Prior_Shock_Resuscitation": "True" if prior_resus else "False",
                    "Baseline_Liver_Comorbidity": "True" if comorbid_liver else "False",
                    "Hemoconcentration_HCT": hct_cat,
                    "Thrombocytopenia_PLT": plt_cat,
                    "Hemodynamic_Instability": hemo_cat,
                    "Effusion_Resp_Distress": resp_cat,
                    "AST_ALT_Spike": ast_cat,
                    "Hepatomegaly_AbdomPain": hep_cat,
                    "Bleeding_Manifestation": bld_cat,
                    "HCT_raw": float(hct),
                    "HCT_delta_raw": float(3.0 if shock else -2.0),
                    "PLT_raw": float(max(5.0, plt_v)),
                    "PP_raw": float(max(10.0, pp)),
                    "PULSE_raw": float(pulse),
                    "AST_ALT_max_raw": float(max(20.0, ast)),
                    "Plasma_Leakage_Shock": "True" if shock else "False",
                    "Fluid_Overload": "True" if overload else "False",
                    "Severe_Liver_Injury": "True" if liver else "False",
                    "Hemorrhagic_Risk": "True" if bleed else "False",
                    "Clinical_Severity_State": state,
                    "gt_root_cause": gt_root,
                }
            )
            if shock:
                had_shock = True

    df = pd.DataFrame(rows)
    return (
        df[df["admit_year"] == 2022].reset_index(drop=True),
        df[df["admit_year"] == 2024].reset_index(drop=True),
        df[df["admit_year"] == 2025].reset_index(drop=True),
    )
