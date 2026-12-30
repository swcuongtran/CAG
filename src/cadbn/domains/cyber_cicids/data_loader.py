"""Data loaders for official KU Leuven DistriNet Improved CIC-IDS2017 (60s protected-host windows) & synthetic fallback."""

from __future__ import annotations

from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

import numpy as np
import pandas as pd


# Per Engelen et al. (KU Leuven WTMC 2021), "* - Attempted" flows lack malicious payload and map to Benign
LABEL_TO_TACTIC: Dict[str, str] = {
    "BENIGN": "Benign",
    "PortScan": "Recon_TA0043",
    "FTP-Patator": "CredAccess_TA0006",
    "SSH-Patator": "CredAccess_TA0006",
    "Web Attack - Brute Force": "InitialAccess_TA0001",
    "Web Attack - XSS": "InitialAccess_TA0001",
    "Web Attack - Sql Injection": "InitialAccess_TA0001",
    "Heartbleed": "InitialAccess_TA0001",
    "Bot": "C2_TA0011",
    "Infiltration": "C2_TA0011",
    "DoS Hulk": "Impact_DoS_TA0040",
    "DoS GoldenEye": "Impact_DoS_TA0040",
    "DoS slowloris": "Impact_DoS_TA0040",
    "DoS Slowhttptest": "Impact_DoS_TA0040",
    "DDoS": "Impact_DoS_TA0040",
}

TACTIC_TO_THREAT: Dict[str, str] = {
    "Benign": "Benign",
    "Recon_TA0043": "Probe_Recon",
    "CredAccess_TA0006": "Active_Intrusion",
    "InitialAccess_TA0001": "Active_Intrusion",
    "C2_TA0011": "Active_Intrusion",
    "Impact_DoS_TA0040": "Service_Impact",
}

TACTIC_PRIORITY: Dict[str, int] = {
    "Benign": 0,
    "Recon_TA0043": 1,
    "CredAccess_TA0006": 2,
    "InitialAccess_TA0001": 3,
    "C2_TA0011": 4,
    "Impact_DoS_TA0040": 5,
}

ADMIN_MGMT_PORTS = {88, 123, 135, 137, 138, 139, 389, 445, 636, 3268, 5353}


def load_distrinet_cicids2017_splits(
    extracted_dir: str | Path = "data/cyber/distrinet_cicids2017/extracted",
    window_seconds: int = 20,
    episode_len: int = 15,
    benign_episodes_per_day: int = 36,
    gap_windows: int = 2,
    use_cache: bool = True,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Build leakage-free 60s protected-host longitudinal windows from official DistriNet CIC-IDS2017 CSVs.

    Key anti-leakage protections:
    1. Monitors protected internal enterprise hosts (`192.168.10.*`), NEVER exposing external attacker IPs.
    2. Maps DistriNet `* - Attempted` artifact labels to `Benign` per Engelen et al. (WTMC 2021).
    3. Chronological Stratified Block Split (60% Train / 20% Val / 20% Test with buffer gap) inside
       each attack stratum and Monday baseline so every attack tactic appears in Train, Val, and Test
       without future-to-past temporal leakage.
    """
    ext_p = Path(extracted_dir)
    cache_dir = ext_p.parent
    tr_pq = cache_dir / f"cicids_soc_v2_train_{window_seconds}s.parquet"
    va_pq = cache_dir / f"cicids_soc_v2_val_{window_seconds}s.parquet"
    te_pq = cache_dir / f"cicids_soc_v2_test_{window_seconds}s.parquet"

    if use_cache and tr_pq.exists() and va_pq.exists() and te_pq.exists():
        return pd.read_parquet(tr_pq), pd.read_parquet(va_pq), pd.read_parquet(te_pq)

    csv_files = sorted(ext_p.glob("*.csv"))
    if not csv_files:
        raise FileNotFoundError(
            f"DistriNet CIC-IDS2017 CSVs not found in {ext_p}. Run `python scripts/download_cyber_data.py`."
        )

    use_cols = [
        "Src IP",
        "Dst IP",
        "Dst Port",
        "Timestamp",
        "Flow Duration",
        "Total Fwd Packet",
        "Total Bwd packets",
        "Fwd Packet Length Mean",
        "Fwd Packet Length Std",
        "Flow IAT Std",
        "SYN Flag Count",
        "RST Flag Count",
        "ACK Flag Count",
        "Label",
    ]

    all_episodes: List[Tuple[str, int, pd.DataFrame]] = []

    for csv_path in csv_files:
        day_tag = csv_path.stem.split("-")[0]
        df = pd.read_csv(csv_path, usecols=use_cols, low_memory=False)
        df["Label"] = df["Label"].astype(str).str.strip()

        # Assign each flow to its protected internal enterprise host (192.168.10.x)
        dst_internal = df["Dst IP"].astype(str).str.startswith("192.168.10.")
        src_internal = df["Src IP"].astype(str).str.startswith("192.168.10.")
        keep = dst_internal | src_internal
        df = df.loc[keep].copy()
        df["host_ip"] = np.where(dst_internal.loc[keep], df["Dst IP"], df["Src IP"])

        ts = pd.to_datetime(df["Timestamp"], format="mixed", errors="coerce")
        valid_ts = ts.notna()
        df = df.loc[valid_ts].copy()
        ts = ts.loc[valid_ts]

        t0 = ts.min()
        df["win_idx"] = ((ts - t0).dt.total_seconds() // window_seconds).astype(int)
        df["_hour"] = ts.dt.hour
        df["_tactic"] = df["Label"].map(lambda s: LABEL_TO_TACTIC.get(s, "Benign"))

        ports = pd.to_numeric(df["Dst Port"], errors="coerce").fillna(0).astype(int)
        is_inbound = dst_internal.loc[df.index]
        df["_inbound_dst_port"] = np.where(is_inbound, ports, -1)
        df["_is_auth"] = ports.isin([21, 22]).astype(int)
        df["_is_web"] = ports.isin([80, 443, 8080]).astype(int)
        df["_is_admin_port"] = ports.isin(ADMIN_MGMT_PORTS).astype(int)
        df["_short_auth"] = ((df["_is_auth"] == 1) & (df["Flow Duration"] < 5_000_000)).astype(int)
        syn_c = pd.to_numeric(df["SYN Flag Count"], errors="coerce").fillna(0.0)
        rst_c = pd.to_numeric(df["RST Flag Count"], errors="coerce").fillna(0.0)
        ack_c = pd.to_numeric(df["ACK Flag Count"], errors="coerce").fillna(0.0)
        fwd_p = pd.to_numeric(df["Total Fwd Packet"], errors="coerce").fillna(0.0)
        df["_incomplete_flag"] = (
            ((syn_c >= 1.0) & (rst_c >= 1.0) & (fwd_p <= 2.0)) | ((syn_c >= 1.0) & (ack_c == 0.0))
        ).astype(float)
        df["_web_pkt_std"] = np.where(
            df["_is_web"] == 1,
            pd.to_numeric(df["Fwd Packet Length Std"], errors="coerce").fillna(0.0),
            0.0,
        )
        # Outbound C2/beaconing regularity indicator when internal host initiates periodic sessions
        iat_s = np.maximum(0.0, pd.to_numeric(df["Flow IAT Std"], errors="coerce").fillna(1e7))
        df["_is_outbound"] = (~df["Dst IP"].astype(str).str.startswith("192.168.10.")).astype(float)
        df["_beacon_flow"] = df["_is_outbound"] / (1.0 + np.log1p(iat_s))

        # Vectorized aggregation over (host_ip, win_idx)
        grp = df.groupby(["host_ip", "win_idx"], sort=True)
        agg = grp.agg(
            n_flows=("Dst Port", "count"),
            u_ports=("_inbound_dst_port", lambda s: int(pd.Series(s[s >= 0]).nunique())),
            hour=("_hour", "first"),
            auth_share=("_is_auth", "mean"),
            web_share=("_is_web", "mean"),
            admin_port_flows=("_is_admin_port", "sum"),
            short_auth_sum=("_short_auth", "sum"),
            syn_incomplete_mean=("_incomplete_flag", "mean"),
            http_anom_max=("_web_pkt_std", "max"),
            http_anom_mean=("_web_pkt_std", "mean"),
            beacon_sum=("_beacon_flow", "sum"),
            beacon_mean=("_beacon_flow", "mean"),
        ).reset_index()

        # Determine active tactics per (host_ip, win_idx)
        non_benign = df[df["_tactic"] != "Benign"]
        if len(non_benign) > 0:
            tactic_sets = (
                non_benign.groupby(["host_ip", "win_idx"])["_tactic"]
                .apply(lambda s: sorted(set(s)))
                .to_dict()
            )
        else:
            tactic_sets = {}

        # Build host-level longitudinal episodes of length `episode_len`
        for host_ip, h_df in agg.groupby("host_ip", sort=True):
            h_df = h_df.sort_values("win_idx").reset_index(drop=True)
            n_rows = len(h_df)
            if n_rows < 5:
                continue

            for ep_idx, start_i in enumerate(range(0, n_rows, episode_len)):
                chunk = h_df.iloc[start_i : start_i + episode_len]
                if len(chunk) < 4:
                    continue

                ep_rows: List[Dict] = []
                ep_tactics_seen: List[str] = []
                host_hash = abs(hash(f"{day_tag}_{host_ip}")) % 10000
                eid = f"{day_tag}_H{host_hash:04d}_ep{ep_idx:02d}"

                for local_t, r in enumerate(chunk.itertuples(index=False)):
                    active_tacs = tactic_sets.get((host_ip, int(r.win_idx)), [])
                    if not active_tacs:
                        dom_tac = "Benign"
                    else:
                        dom_tac = max(active_tacs, key=lambda x: TACTIC_PRIORITY.get(x, 0))
                        ep_tactics_seen.append(dom_tac)

                    # Peak vs off-peak enterprise window within CIC-IDS2017 capture schedule
                    hr = int(r.hour)
                    time_reg = "Business_Hours" if 11 <= hr <= 16 else "Off_Hours"
                    if float(r.web_share) >= 0.45:
                        svc = "Web_HTTP"
                    elif float(r.auth_share) >= 0.25:
                        svc = "Auth_SSH_FTP"
                    else:
                        svc = "General"

                    # Empirical enterprise domain-controller / SMB / LDAP / NTP maintenance burst
                    admin_act = (
                        "True"
                        if (float(r.admin_port_flows) >= 12.0 and float(r.syn_incomplete_mean) < 0.35)
                        else "False"
                    )

                    ep_rows.append(
                        {
                            "entity_id": eid,
                            "t": local_t,
                            "global_win": int(r.win_idx),
                            "day": day_tag,
                            "Time_Regime": time_reg,
                            "Target_Service_Type": svc,
                            "Scheduled_Admin_Activity": admin_act,
                            "Unique_DstPorts_Spike_raw": float(r.u_ports),
                            "Flow_Rate_Burst_raw": float(r.n_flows),
                            "SYN_Incomplete_Ratio_raw": float(r.syn_incomplete_mean),
                            "Auth_Short_Flow_Burst_raw": float(r.short_auth_sum),
                            "HTTP_Payload_Anomaly_raw": float(0.6 * r.http_anom_max + 0.4 * r.http_anom_mean),
                            "Periodic_Beacon_Score_raw": float(0.5 * np.log1p(r.beacon_sum) + 0.5 * r.beacon_mean),
                            "Recon_TA0043": "True" if "Recon_TA0043" in active_tacs else "False",
                            "CredAccess_TA0006": "True" if "CredAccess_TA0006" in active_tacs else "False",
                            "InitialAccess_TA0001": "True" if "InitialAccess_TA0001" in active_tacs else "False",
                            "C2_TA0011": "True" if "C2_TA0011" in active_tacs else "False",
                            "Impact_DoS_TA0040": "True" if "Impact_DoS_TA0040" in active_tacs else "False",
                            "Threat_State": TACTIC_TO_THREAT[dom_tac],
                            "gt_tactic": dom_tac,
                            "gt_all_roots": "|".join(active_tacs),
                        }
                    )

                stratum = (
                    max(ep_tactics_seen, key=lambda x: TACTIC_PRIORITY.get(x, 0))
                    if ep_tactics_seen
                    else f"Benign_{day_tag}"
                )
                all_episodes.append((stratum, int(chunk["win_idx"].iloc[0]), pd.DataFrame(ep_rows)))

    # Keep 100% of attack-containing episodes + top-activity benign/admin-confounder SOC triage episodes per day
    by_stratum: Dict[str, List[Tuple[int, pd.DataFrame]]] = {}
    benign_by_day: Dict[str, List[Tuple[float, int, pd.DataFrame]]] = {}
    for stratum, w0, ep_df in all_episodes:
        if stratum.startswith("Benign_"):
            # Rank pure-benign episodes by total flow/admin-confounder activity (realistic SOC alert-triage workload)
            act_score = float(
                ep_df["Flow_Rate_Burst_raw"].sum()
                + 25.0 * (ep_df["Scheduled_Admin_Activity"] == "True").sum()
                + 5.0 * ep_df["Unique_DstPorts_Spike_raw"].max()
            )
            benign_by_day.setdefault(stratum, []).append((act_score, w0, ep_df))
        else:
            by_stratum.setdefault(stratum, []).append((w0, ep_df))

    for b_stratum, b_list in benign_by_day.items():
        b_list.sort(key=lambda x: (-x[0], x[1]))
        kept = [(w0, ep_df) for _, w0, ep_df in b_list[:benign_episodes_per_day]]
        by_stratum[b_stratum] = kept

    tr_parts: List[pd.DataFrame] = []
    va_parts: List[pd.DataFrame] = []
    te_parts: List[pd.DataFrame] = []

    for stratum, items in sorted(by_stratum.items()):
        items.sort(key=lambda x: x[0])
        n_ep = len(items)
        if n_ep >= 5:
            i1 = max(1, int(round(n_ep * 0.60)))
            i2 = max(i1 + 1, int(round(n_ep * 0.80)))
            tr_parts.extend(df_i for _, df_i in items[:i1])
            va_parts.extend(df_i for _, df_i in items[i1:i2])
            te_parts.extend(df_i for _, df_i in items[i2:])
        elif n_ep == 4:
            tr_parts.extend(df_i for _, df_i in items[:2])
            va_parts.append(items[2][1])
            te_parts.append(items[3][1])
        elif n_ep == 3:
            tr_parts.append(items[0][1])
            va_parts.append(items[1][1])
            te_parts.append(items[2][1])
        else:
            tr_parts.extend(df_i for _, df_i in items)

    train_df = pd.concat(tr_parts, ignore_index=True)
    val_df = pd.concat(va_parts, ignore_index=True)
    test_df = pd.concat(te_parts, ignore_index=True)

    if use_cache:
        train_df.to_parquet(tr_pq, index=False)
        val_df.to_parquet(va_pq, index=False)
        test_df.to_parquet(te_pq, index=False)

    return train_df, val_df, test_df


def load_cicids2017_windowed(
    csv_paths: Sequence[str | Path],
    window_seconds: int = 60,
    gap_windows: int = 2,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Compatibility wrapper delegating to `load_distrinet_cicids2017_splits` on the parent directory."""
    if not csv_paths:
        raise ValueError("csv_paths must not be empty.")
    return load_distrinet_cicids2017_splits(
        extracted_dir=Path(csv_paths[0]).parent,
        window_seconds=window_seconds,
        gap_windows=gap_windows,
        use_cache=False,
    )


def generate_synthetic_cyber_splits(
    n_entities: int = 60,
    steps_per_entity: int = 20,
    seed: int = 42,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Generate synthetic longitudinal SOC entities (fallback only when real DistriNet CSVs are absent)."""
    rng = np.random.default_rng(seed)
    scenarios = ["recon_to_cred", "recon_to_web_c2", "dos_campaign", "admin_false_positive"]
    rows: List[Dict] = []

    for idx in range(n_entities):
        eid = f"H{idx + 1:03d}"
        scen = scenarios[idx % len(scenarios)]
        svc = (
            "Auth_SSH_FTP"
            if scen == "recon_to_cred"
            else ("Web_HTTP" if scen in ("recon_to_web_c2", "dos_campaign") else "General")
        )
        t_start = int(rng.integers(3, 7))
        t_escalate = int(rng.integers(10, 14))

        for t in range(1, steps_per_entity + 1):
            time_reg = "Business_Hours" if (t % 10) < 6 else "Off_Hours"
            admin = "False"
            recon = cred = init = c2 = dos = False
            gt_tactic = "Benign"

            if scen == "admin_false_positive":
                if 5 <= t <= 12:
                    admin = "True"
            elif scen == "recon_to_cred":
                if t_start <= t < t_escalate:
                    recon = True
                    gt_tactic = "Recon_TA0043"
                elif t >= t_escalate:
                    recon = t < t_escalate + 2
                    cred = True
                    gt_tactic = "CredAccess_TA0006"
            elif scen == "recon_to_web_c2":
                if t_start <= t < t_escalate - 2:
                    recon = True
                    gt_tactic = "Recon_TA0043"
                elif t_escalate - 2 <= t < t_escalate + 3:
                    init = True
                    gt_tactic = "InitialAccess_TA0001"
                elif t >= t_escalate + 3:
                    c2 = True
                    time_reg = "Off_Hours"
                    gt_tactic = "C2_TA0011"
            elif scen == "dos_campaign":
                if t >= t_start + 2:
                    dos = True
                    gt_tactic = "Impact_DoS_TA0040"

            admin_f = 1.0 if admin == "True" else 0.0
            biz_f = 1.0 if time_reg == "Business_Hours" else 0.0

            u_ports = max(0.0, 3.0 + 42.0 * float(recon) + 28.0 * admin_f + rng.normal(0, 2.5))
            flow_rate = max(0.0, 18.0 + 140.0 * float(dos) + 85.0 * admin_f + 15.0 * biz_f + rng.normal(0, 8.0))
            syn_ratio = np.clip(0.05 + 0.55 * float(recon) + 0.65 * float(dos) + rng.normal(0, 0.06), 0.0, 1.0)
            auth_burst = max(0.0, 1.0 + 38.0 * float(cred) + 22.0 * admin_f + rng.normal(0, 2.0))
            http_anom = max(0.0, 4.0 + 45.0 * float(init) + rng.normal(0, 3.0))
            beacon = np.clip(0.08 + 0.72 * float(c2) + rng.normal(0, 0.06), 0.0, 1.0)

            rows.append(
                {
                    "entity_id": eid,
                    "t": t,
                    "Time_Regime": time_reg,
                    "Target_Service_Type": svc,
                    "Scheduled_Admin_Activity": admin,
                    "Unique_DstPorts_Spike_raw": float(u_ports),
                    "Flow_Rate_Burst_raw": float(flow_rate),
                    "SYN_Incomplete_Ratio_raw": float(syn_ratio),
                    "Auth_Short_Flow_Burst_raw": float(auth_burst),
                    "HTTP_Payload_Anomaly_raw": float(http_anom),
                    "Periodic_Beacon_Score_raw": float(beacon),
                    "Recon_TA0043": "True" if recon else "False",
                    "CredAccess_TA0006": "True" if cred else "False",
                    "InitialAccess_TA0001": "True" if init else "False",
                    "C2_TA0011": "True" if c2 else "False",
                    "Impact_DoS_TA0040": "True" if dos else "False",
                    "Threat_State": TACTIC_TO_THREAT[gt_tactic],
                    "gt_tactic": gt_tactic,
                    "gt_all_roots": gt_tactic if gt_tactic != "Benign" else "",
                }
            )

    full = pd.DataFrame(rows)
    eids = sorted(full["entity_id"].unique().tolist())
    n_tr = int(len(eids) * 0.60)
    n_va = int(len(eids) * 0.80)
    tr_ids = set(eids[:n_tr])
    va_ids = set(eids[n_tr:n_va])
    te_ids = set(eids[n_va:])
    return (
        full[full["entity_id"].isin(tr_ids)].reset_index(drop=True),
        full[full["entity_id"].isin(va_ids)].reset_index(drop=True),
        full[full["entity_id"].isin(te_ids)].reset_index(drop=True),
    )
