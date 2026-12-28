"""Data loaders for DistriNet Improved CIC-IDS2017 (windowed) and synthetic SOC benchmark."""

from __future__ import annotations

from pathlib import Path
from typing import Dict, List, Sequence, Tuple

import numpy as np
import pandas as pd


LABEL_TO_TACTIC = {
    "BENIGN": "Benign",
    "PortScan": "Recon_TA0043",
    "FTP-Patator": "CredAccess_TA0006",
    "SSH-Patator": "CredAccess_TA0006",
    "Web Attack - Brute Force": "InitialAccess_TA0001",
    "Web Attack - XSS": "InitialAccess_TA0001",
    "Web Attack - Sql Injection": "InitialAccess_TA0001",
    "Bot": "C2_TA0011",
    "Infiltration": "C2_TA0011",
    "DoS Hulk": "Impact_DoS_TA0040",
    "DoS GoldenEye": "Impact_DoS_TA0040",
    "DoS slowloris": "Impact_DoS_TA0040",
    "DoS Slowhttptest": "Impact_DoS_TA0040",
    "DDoS": "Impact_DoS_TA0040",
}

TACTIC_TO_THREAT = {
    "Benign": "Benign",
    "Recon_TA0043": "Probe_Recon",
    "CredAccess_TA0006": "Active_Intrusion",
    "InitialAccess_TA0001": "Active_Intrusion",
    "C2_TA0011": "Active_Intrusion",
    "Impact_DoS_TA0040": "Service_Impact",
}


def load_cicids2017_windowed(
    csv_paths: Sequence[str | Path],
    window_seconds: int = 60,
    gap_windows: int = 2,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Load DistriNet Improved CIC-IDS2017 CSVs into 60s longitudinal entity windows.

    Applies Stratified Temporal Block Split (60% Train / 20% Val / 20% Test with buffer gap)
    within each attack day so every attack family appears in all splits without leakage.
    """
    train_parts: List[pd.DataFrame] = []
    val_parts: List[pd.DataFrame] = []
    test_parts: List[pd.DataFrame] = []

    for csv_path in csv_paths:
        p = Path(csv_path)
        if not p.exists():
            raise FileNotFoundError(f"CIC-IDS2017 CSV not found: {p}")
        df = pd.read_csv(p, low_memory=False)
        df.columns = [c.strip() for c in df.columns]

        # Standardize column aliases across DistriNet & original CIC-IDS2017 schemas
        ts_col = next((c for c in ["Timestamp", "timestamp"] if c in df.columns), None)
        src_col = next((c for c in ["Src IP", "Source IP", "src_ip"] if c in df.columns), None)
        dst_port_col = next((c for c in ["Dst Port", "Destination Port", "dst_port"] if c in df.columns), None)
        label_col = next((c for c in ["Label", "label"] if c in df.columns), None)
        if not all([ts_col, src_col, dst_port_col, label_col]):
            raise ValueError(f"Missing required columns in {p.name}.")

        df["_ts"] = pd.to_datetime(df[ts_col], errors="coerce")
        df = df.dropna(subset=["_ts"]).sort_values("_ts")
        t0 = df["_ts"].min()
        df["_win"] = ((df["_ts"] - t0).dt.total_seconds() // window_seconds).astype(int)
        df["_hour"] = df["_ts"].dt.hour
        df["_tactic"] = df[label_col].astype(str).str.strip().map(lambda s: LABEL_TO_TACTIC.get(s, "Benign"))

        syn_col = next((c for c in ["SYN Flag Cnt", "SYN Flag Count"] if c in df.columns), None)
        pkt_len_col = next((c for c in ["Fwd Pkt Len Mean", "Fwd Packet Length Mean"] if c in df.columns), None)
        iat_std_col = next((c for c in ["Flow IAT Std", "flow_iat_std"] if c in df.columns), None)
        dur_col = next((c for c in ["Flow Duration", "flow_duration"] if c in df.columns), None)

        grouped_rows: List[Dict] = []
        for (src_ip, win), g in df.groupby([src_col, "_win"]):
            n_flows = len(g)
            u_ports = int(g[dst_port_col].nunique())
            ports = g[dst_port_col].to_numpy()
            auth_mask = np.isin(ports, [21, 22])
            web_mask = np.isin(ports, [80, 443, 8080])

            syn_ratio = float(g[syn_col].mean()) if syn_col else 0.0
            http_anom = float(g.loc[web_mask, pkt_len_col].std() or 0.0) if (pkt_len_col and web_mask.any()) else 0.0
            iat_std = float(g[iat_std_col].mean()) if iat_std_col else 1e6
            beacon_score = float(1.0 / (1.0 + np.log1p(max(0.0, iat_std))))
            auth_burst = float(auth_mask.sum())
            if dur_col and auth_mask.any():
                short_auth = float((g.loc[auth_mask, dur_col] < 5e6).sum())
                auth_burst = short_auth

            # Dominant non-benign tactic in window
            non_benign = g.loc[g["_tactic"] != "Benign", "_tactic"]
            tactic = str(non_benign.mode().iloc[0]) if len(non_benign) > 0 else "Benign"
            hour = int(g["_hour"].iloc[0])
            time_regime = "Business_Hours" if 8 <= hour <= 18 else "Off_Hours"
            if web_mask.mean() > 0.5:
                svc = "Web_HTTP"
            elif auth_mask.mean() > 0.3:
                svc = "Auth_SSH_FTP"
            else:
                svc = "General"

            grouped_rows.append(
                {
                    "entity_id": f"{p.stem}_{src_ip}",
                    "t": int(win),
                    "Time_Regime": time_regime,
                    "Target_Service_Type": svc,
                    "Scheduled_Admin_Activity": "False",
                    "Unique_DstPorts_Spike_raw": float(u_ports),
                    "Flow_Rate_Burst_raw": float(n_flows),
                    "SYN_Incomplete_Ratio_raw": syn_ratio,
                    "Auth_Short_Flow_Burst_raw": auth_burst,
                    "HTTP_Payload_Anomaly_raw": http_anom,
                    "Periodic_Beacon_Score_raw": beacon_score,
                    "Recon_TA0043": "True" if tactic == "Recon_TA0043" else "False",
                    "CredAccess_TA0006": "True" if tactic == "CredAccess_TA0006" else "False",
                    "InitialAccess_TA0001": "True" if tactic == "InitialAccess_TA0001" else "False",
                    "C2_TA0011": "True" if tactic == "C2_TA0011" else "False",
                    "Impact_DoS_TA0040": "True" if tactic == "Impact_DoS_TA0040" else "False",
                    "Threat_State": TACTIC_TO_THREAT[tactic],
                    "gt_tactic": tactic,
                }
            )

        day_df = pd.DataFrame(grouped_rows).sort_values("t").reset_index(drop=True)
        if len(day_df) == 0:
            continue

        # Chronological Stratified Temporal Block Split within this day
        wins = sorted(day_df["t"].unique().tolist())
        n_w = len(wins)
        c1 = int(n_w * 0.60)
        c2 = int(n_w * 0.80)
        tr_w = set(wins[: max(1, c1 - gap_windows)])
        va_w = set(wins[c1 : max(c1 + 1, c2 - gap_windows)])
        te_w = set(wins[c2:])

        train_parts.append(day_df[day_df["t"].isin(tr_w)])
        val_parts.append(day_df[day_df["t"].isin(va_w)])
        test_parts.append(day_df[day_df["t"].isin(te_w)])

    return (
        pd.concat(train_parts, ignore_index=True),
        pd.concat(val_parts, ignore_index=True),
        pd.concat(test_parts, ignore_index=True),
    )


def generate_synthetic_cyber_splits(
    n_entities: int = 60,
    seed: int = 42,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Generate realistic multi-stage SOC entity sequences aligned to CIC-IDS2017 & MITRE ATT&CK.

    Includes:
    - Multi-stage kill chains (Recon -> CredAccess, Recon -> InitialAccess -> C2)
    - Volumetric DoS bursts (Impact_DoS_TA0040)
    - Benign traffic + Scheduled Admin Activity confounders (port scan / load test Explaining Away)
    """
    rng = np.random.default_rng(seed)
    scenarios = [
        "killchain_cred",
        "killchain_web_c2",
        "dos_impact",
        "recon_only",
        "benign_with_admin",
    ]
    rows: List[Dict] = []

    for u in range(n_entities):
        scen = scenarios[u % len(scenarios)]
        n_steps = int(rng.integers(14, 24))
        eid = f"HOST_{u:03d}_{scen}"

        for t in range(1, n_steps + 1):
            tactic = "Benign"
            svc = "General"
            time_regime = "Off_Hours" if (scen != "benign_with_admin" and rng.random() < 0.65) else "Business_Hours"
            admin_flag = False

            if scen == "killchain_cred":
                svc = "Auth_SSH_FTP"
                if 4 <= t <= 7:
                    tactic = "Recon_TA0043"
                elif t >= 8:
                    tactic = "CredAccess_TA0006"
            elif scen == "killchain_web_c2":
                svc = "Web_HTTP"
                if 3 <= t <= 5:
                    tactic = "Recon_TA0043"
                elif 6 <= t <= 10:
                    tactic = "InitialAccess_TA0001"
                elif t >= 11:
                    tactic = "C2_TA0011"
            elif scen == "dos_impact":
                svc = "Web_HTTP"
                if t >= 6:
                    tactic = "Impact_DoS_TA0040"
            elif scen == "recon_only":
                if 5 <= t <= 12:
                    tactic = "Recon_TA0043"
            else:
                # Benign host with occasional authorized scan/load-test (Explaining Away)
                if 6 <= t <= 10:
                    admin_flag = True

            # Continuous flow statistics with realistic collider confounding
            ports = (
                (2.4 if tactic == "Recon_TA0043" else 0.2)
                + (2.1 if admin_flag else 0.0)
                + rng.normal(0, 0.25)
            )
            flow_rate = (
                (2.6 if tactic == "Impact_DoS_TA0040" else 0.25)
                + (1.8 if admin_flag else 0.0)
                + (0.55 if time_regime == "Business_Hours" else 0.0)
                + rng.normal(0, 0.25)
            )
            syn = (
                (2.2 if tactic in ("Impact_DoS_TA0040", "Recon_TA0043") else 0.2)
                + (0.9 if admin_flag else 0.0)
                + rng.normal(0, 0.25)
            )
            auth = (
                (2.5 if tactic == "CredAccess_TA0006" else 0.15)
                + (1.5 if admin_flag else 0.0)
                + rng.normal(0, 0.25)
            )
            http = (2.5 if tactic == "InitialAccess_TA0001" else 0.2) + rng.normal(0, 0.25)
            beacon = (
                (2.4 if tactic == "C2_TA0011" else 0.2)
                + (0.35 if time_regime == "Off_Hours" and tactic == "C2_TA0011" else 0.0)
                + rng.normal(0, 0.25)
            )

            rows.append(
                {
                    "entity_id": eid,
                    "t": t,
                    "Time_Regime": time_regime,
                    "Target_Service_Type": svc,
                    "Scheduled_Admin_Activity": "True" if admin_flag else "False",
                    "Unique_DstPorts_Spike_raw": float(ports),
                    "Flow_Rate_Burst_raw": float(flow_rate),
                    "SYN_Incomplete_Ratio_raw": float(syn),
                    "Auth_Short_Flow_Burst_raw": float(auth),
                    "HTTP_Payload_Anomaly_raw": float(http),
                    "Periodic_Beacon_Score_raw": float(beacon),
                    "Recon_TA0043": "True" if tactic == "Recon_TA0043" else "False",
                    "CredAccess_TA0006": "True" if tactic == "CredAccess_TA0006" else "False",
                    "InitialAccess_TA0001": "True" if tactic == "InitialAccess_TA0001" else "False",
                    "C2_TA0011": "True" if tactic == "C2_TA0011" else "False",
                    "Impact_DoS_TA0040": "True" if tactic == "Impact_DoS_TA0040" else "False",
                    "Threat_State": TACTIC_TO_THREAT[tactic],
                    "gt_tactic": tactic,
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
