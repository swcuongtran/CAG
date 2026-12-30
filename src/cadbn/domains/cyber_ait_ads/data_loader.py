"""Real longitudinal SOC window loader for the AIT Alert Data Set (AIT-ADS, Zenodo 8263181).

Aggregates heterogeneous multi-sensor enterprise alerts (Wazuh HIDS, Suricata NIDS, AMiner Log Anomaly)
across all 8 independent enterprise cyber-range networks:
  - Train Organizations (5): fox, harrison, russellmitchell, santos, shaw
  - Validation Organization (1): wardbeck (strictly used for hyperparameter/model selection)
  - Held-Out Test Organizations (2): wheeler, wilson (completely unseen enterprise networks)

Slices each network's timeline into 30-second longitudinal SOC triage windows grouped into contiguous
incident/operations episodes (`entity_id`, `t`), preserving real multi-step kill-chain progression:
  Reconnaissance (scans/dirb/wpscan) -> Web Foothold (webshell/reverse_shell)
  -> Credential/Privilege Escalation (cracking/privilege_escalation) -> Exfiltration/Impact (service_stop/dnsteal)
alongside genuine benign background episodes with scheduled cron/ClamAV maintenance and Dovecot mail traffic.
"""

from __future__ import annotations

import json
from collections import defaultdict
from concurrent.futures import ProcessPoolExecutor
from datetime import datetime
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

import numpy as np
import pandas as pd

ALL_SCENARIOS: Tuple[str, ...] = (
    "fox",
    "harrison",
    "russellmitchell",
    "santos",
    "shaw",
    "wardbeck",
    "wheeler",
    "wilson",
)
DEFAULT_TRAIN_SCENARIOS: Tuple[str, ...] = ("fox", "harrison", "russellmitchell", "santos", "shaw")
DEFAULT_VAL_SCENARIOS: Tuple[str, ...] = ("wardbeck",)
DEFAULT_TEST_SCENARIOS: Tuple[str, ...] = ("wheeler", "wilson")

ATTACK_TO_ROOT: Dict[str, str] = {
    "network_scans": "Recon_Discovery_TA0043",
    "service_scans": "Recon_Discovery_TA0043",
    "dirb": "Recon_Discovery_TA0043",
    "wpscan": "Recon_Discovery_TA0043",
    "webshell": "Web_Foothold_TA0001",
    "reverse_shell": "Web_Foothold_TA0001",
    "cracking": "Cred_PrivEsc_TA0006_0004",
    "privilege_escalation": "Cred_PrivEsc_TA0006_0004",
    "service_stop": "Exfil_Impact_TA0010_0040",
    "dnsteal": "Exfil_Impact_TA0010_0040",
}

ROOT_TO_STAGE: Dict[str, str] = {
    "Benign": "Benign",
    "Recon_Discovery_TA0043": "Probe_Recon",
    "Web_Foothold_TA0001": "Foothold_Exploit",
    "Cred_PrivEsc_TA0006_0004": "Escalation_Priv",
    "Exfil_Impact_TA0010_0040": "Exfil_Impact",
}

STAGE_SEVERITY_RANK: Dict[str, int] = {
    "Benign": 0,
    "Probe_Recon": 1,
    "Foothold_Exploit": 2,
    "Escalation_Priv": 3,
    "Exfil_Impact": 4,
}


def _fast_iso_to_epoch(ts_str: str) -> float:
    if ts_str.endswith("Z"):
        ts_str = ts_str[:-1] + "+00:00"
    return datetime.fromisoformat(ts_str).timestamp()


def _aggregate_alerts(
    scenario: str, extracted_dir: Path, window_seconds: int
) -> Tuple[Dict[int, Dict[str, float]], int, int]:
    """Count Wazuh + Suricata + AMiner alerts per window; also return the first and last Wazuh window."""
    wazuh_path = extracted_dir / f"{scenario}_wazuh.json"
    aminer_path = extracted_dir / f"{scenario}_aminer.json"
    if not wazuh_path.exists() or not aminer_path.exists():
        raise FileNotFoundError(f"Missing AIT-ADS extracted files for scenario '{scenario}' in {extracted_dir}")

    # Per-window raw counters keyed by integer window index w = int(epoch // window_seconds)
    win_stats: Dict[int, Dict[str, float]] = defaultdict(
        lambda: {
            "web_scan": 0.0,
            "net_probe": 0.0,
            "http_entropy": 0.0,
            "suricata_proto": 0.0,
            "host_auth_priv": 0.0,
            "host_cpu_audit": 0.0,
            "dns_exfil": 0.0,
            "cron_maint": 0.0,
            "mail_dovecot": 0.0,
            "max_rule_level": 0.0,
            "total_alerts": 0.0,
        }
    )

    min_w: Optional[int] = None
    max_w: Optional[int] = None

    # 1. Stream Wazuh (+ embedded Suricata NIDS) alerts
    with open(wazuh_path, "r", encoding="utf-8") as fw:
        for line in fw:
            d = json.loads(line)
            ts = _fast_iso_to_epoch(d["@timestamp"])
            w = int(ts // window_seconds)
            if min_w is None or w < min_w:
                min_w = w
            if max_w is None or w > max_w:
                max_w = w

            st = win_stats[w]
            st["total_alerts"] += 1.0
            rule = d.get("rule", {})
            lvl = float(rule.get("level", 0) or 0)
            if lvl > st["max_rule_level"]:
                st["max_rule_level"] = lvl
            groups = set(rule.get("groups", []))
            desc = str(rule.get("description", "")).lower()
            prog = str(d.get("predecoder", {}).get("program_name", "")).lower()

            # Benign operational confounders observed directly in telemetry metadata
            if ("clamd" in groups or "freshclam" in groups or prog in ("cron", "freshclam", "clamd")):
                st["cron_maint"] += 1.0
            if "dovecot" in groups or prog == "dovecot":
                st["mail_dovecot"] += 1.0

            # Diagnostic threat channels
            if "web_scan" in groups or "recon" in groups or "access_denied" in groups:
                st["web_scan"] += 1.0
            elif "web" in groups and "attack" in groups:
                st["web_scan"] += 0.5

            if "sshd" in groups or "insecure connection attempt" in desc or "scan" in desc:
                st["net_probe"] += 1.0

            if "suricata" in groups or "ids" in groups:
                st["suricata_proto"] += 1.0
                if "dns" in desc or "malformed" in desc or " exfil" in desc:
                    st["dns_exfil"] += 1.5
                if "http unable to match" in desc or "web" in desc:
                    st["http_entropy"] += 1.0

            if ("sudo" in groups or "su" in groups or "changed uid" in desc or "sudo to root" in desc):
                st["host_auth_priv"] += 3.0
            elif "pam" in groups and prog not in ("cron", "dovecot"):
                st["host_auth_priv"] += 1.0

    # 2. Stream AMiner host & application log anomaly alerts
    with open(aminer_path, "r", encoding="utf-8") as fa:
        for line in fa:
            d = json.loads(line)
            ts_list = d.get("LogData", {}).get("Timestamps") or []
            if not ts_list:
                continue
            ts = float(ts_list[0])
            w = int(ts // window_seconds)
            st = win_stats[w]
            st["total_alerts"] += 1.0

            comp = str(d.get("AnalysisComponent", {}).get("AnalysisComponentName", "")).lower()
            resources = " ".join(d.get("LogData", {}).get("LogResources", [])).lower()
            raw_logs = " ".join(str(x) for x in (d.get("LogData", {}).get("RawLogData") or [])).lower()

            if "cron" in raw_logs or "/model/service/cron" in str(d.get("AnalysisComponent", {}).get("AffectedLogAtomPaths", "")).lower():
                st["cron_maint"] += 1.0

            if "apache" in resources or "apache" in comp or "horde" in resources:
                if "high entropy" in comp or "unusual occurrence" in comp:
                    st["http_entropy"] += 4.0
                else:
                    st["web_scan"] += 1.0

            if "exim4" in resources or "proxy-error" in resources:
                st["net_probe"] += 1.0

            if "system.cpu" in resources or "cpu value" in comp:
                st["host_cpu_audit"] += 5.0

            if "audit.log" in resources or "audit logs" in comp:
                if "service_stop" in comp or "service_start" in comp:
                    st["dns_exfil"] += 4.0
                    st["host_cpu_audit"] += 2.0
                elif "user_auth" in comp or "user_start" in comp or "cred_acq" in comp or "user_acct" in comp:
                    st["host_auth_priv"] += 2.5
                    st["host_cpu_audit"] += 2.0
                else:
                    st["host_cpu_audit"] += 1.0

            if "auth.log" in resources and "cron" not in raw_logs:
                st["host_auth_priv"] += 2.0

            if "dnsmasq" in resources or "dns domain" in comp or "openvpn" in resources:
                if "high entropy" in comp:
                    st["dns_exfil"] += 5.0
                else:
                    st["dns_exfil"] += 2.0

    assert min_w is not None and max_w is not None
    return win_stats, min_w, max_w


def _attack_windows(
    scen_labels: List[Dict], window_seconds: int
) -> Tuple[Dict[int, Dict[str, float]], List[Tuple[int, int]], Optional[Tuple[int, int]]]:
    """Map ground-truth attack intervals to window indices with overlap duration & persistence."""
    win_attack_durs: Dict[int, Dict[str, float]] = defaultdict(lambda: defaultdict(float))
    attack_win_ranges: List[Tuple[int, int]] = []
    webshell_span: Optional[Tuple[int, int]] = None
    ws_start_list = [int(float(r["start"]) // window_seconds) for r in scen_labels if r["attack"] == "webshell"]
    rs_end_list = [int(float(r["end"]) // window_seconds) for r in scen_labels if r["attack"] in ("reverse_shell", "privilege_escalation")]
    if ws_start_list and rs_end_list:
        webshell_span = (min(ws_start_list), max(rs_end_list))

    for r in scen_labels:
        s_sec, e_sec = float(r["start"]), float(r["end"])
        w_start = int(s_sec // window_seconds)
        w_end = int(e_sec // window_seconds)
        attack_win_ranges.append((w_start, w_end))
        att_name = str(r["attack"])
        for w in range(w_start, w_end + 1):
            ov = max(0.0, min(e_sec, (w + 1) * window_seconds) - max(s_sec, w * window_seconds))
            # Acute short-burst stages (service_stop ~2s, webshell, reverse_shell) get positive presence weight
            win_attack_durs[w][att_name] += max(ov, 2.0)
    return win_attack_durs, attack_win_ranges, webshell_span


def _scenario_labels(labels_df: pd.DataFrame, scenario: str) -> List[Dict]:
    return labels_df[labels_df["scenario"] == scenario].sort_values("start").to_dict("records")


def _window_row(
    scenario: str,
    entity_id: str,
    t: int,
    w: int,
    window_seconds: int,
    win_stats: Dict[int, Dict[str, float]],
    win_attack_durs: Dict[int, Dict[str, float]],
    webshell_span: Optional[Tuple[int, int]],
) -> Dict:
    """One window: context flags, telemetry channels and labels."""
    st = win_stats.get(w, {})
    hour_utc = int(((w * window_seconds) // 3600) % 24)
    time_regime = "Business_Hours" if 7 <= hour_utc <= 18 else "Off_Hours"

    cron_flag = "True" if float(st.get("cron_maint", 0.0)) >= 1.0 else "False"
    mail_flag = "True" if float(st.get("mail_dovecot", 0.0)) >= 3.0 else "False"

    att_durs = win_attack_durs.get(w, {})
    active_attacks = sorted(att_durs.keys())
    active_roots_set = {ATTACK_TO_ROOT[a] for a in active_attacks if a in ATTACK_TO_ROOT}
    # Persistent web-shell foothold remains active on the compromised web host until reverse_shell/privesc completes
    if webshell_span is not None and webshell_span[0] <= w <= webshell_span[1] and active_roots_set:
        active_roots_set.add("Web_Foothold_TA0001")
    active_roots = sorted(active_roots_set)

    if not att_durs:
        dom_root = "Benign"
        stage = "Benign"
    elif "webshell" in att_durs or "reverse_shell" in att_durs:
        # Acute web-shell upload & reverse-shell execution windows represent Foothold_Exploit transitions
        dom_root = "Web_Foothold_TA0001"
        stage = "Foothold_Exploit"
    else:
        # Dominant stage by overlap duration within the 30s window (tie-broken by stage severity)
        best_att = max(
            att_durs.items(),
            key=lambda kv: (kv[1], STAGE_SEVERITY_RANK[ROOT_TO_STAGE[ATTACK_TO_ROOT[kv[0]]]]),
        )[0]
        dom_root = ATTACK_TO_ROOT[best_att]
        stage = ROOT_TO_STAGE[dom_root]

    return {
        "scenario": scenario,
        "entity_id": entity_id,
        "t": t,
        "epoch_min": w,
        "Time_Regime": time_regime,
        "Scheduled_Maintenance_Cron": cron_flag,
        "Routine_Mail_Load": mail_flag,
        "Web_Scan_Burst_raw": float(st.get("web_scan", 0.0)),
        "Net_Service_Probe_raw": float(st.get("net_probe", 0.0)),
        "HTTP_Entropy_Anomaly_raw": float(st.get("http_entropy", 0.0)),
        "Suricata_Proto_Alert_raw": float(st.get("suricata_proto", 0.0)),
        "Host_Auth_Priv_Anomaly_raw": float(st.get("host_auth_priv", 0.0)),
        "Host_CPU_Audit_Anomaly_raw": float(st.get("host_cpu_audit", 0.0)),
        "DNS_Exfil_Burst_raw": float(st.get("dns_exfil", 0.0)),
        "Recon_Discovery_TA0043": "True" if "Recon_Discovery_TA0043" in active_roots else "False",
        "Web_Foothold_TA0001": "True" if "Web_Foothold_TA0001" in active_roots else "False",
        "Cred_PrivEsc_TA0006_0004": "True" if "Cred_PrivEsc_TA0006_0004" in active_roots else "False",
        "Exfil_Impact_TA0010_0040": "True" if "Exfil_Impact_TA0010_0040" in active_roots else "False",
        "KillChain_Stage": stage,
        "gt_root": dom_root,
        "gt_all_roots": "|".join(active_roots),
        "gt_attacks": "|".join(active_attacks) if active_attacks else "benign",
    }


def _parse_single_scenario_windows(
    scenario: str,
    extracted_dir: Path,
    labels_df: pd.DataFrame,
    window_seconds: int = 30,
    pre_post_pad_windows: int = 8,
    benign_episodes_per_org: int = 5,
    benign_episode_len: int = 30,
) -> pd.DataFrame:
    """Episodes cut around the attacks plus five benign episodes per organization.

    The cut leaks the label: every benign episode has `benign_episode_len` windows and attack episodes are
    longer. Use `parse_scenario_stream` for results that must not depend on the window position.
    """
    win_stats, min_w, max_w = _aggregate_alerts(scenario, extracted_dir, window_seconds)
    win_attack_durs, attack_win_ranges, webshell_span = _attack_windows(_scenario_labels(labels_df, scenario), window_seconds)

    # Merge contiguous/nearby attack stages (within 15 minutes) into coherent multi-stage kill-chain episodes
    gap_merge = max(15, int(900 // window_seconds))
    attack_win_ranges.sort()
    merged_campaigns: List[Tuple[int, int]] = []
    for ws, we in attack_win_ranges:
        if not merged_campaigns or ws > merged_campaigns[-1][1] + gap_merge:
            merged_campaigns.append((ws - pre_post_pad_windows, we + pre_post_pad_windows))
        else:
            merged_campaigns[-1] = (merged_campaigns[-1][0], max(merged_campaigns[-1][1], we + pre_post_pad_windows))

    occupied_wins = set()
    for cs, ce in merged_campaigns:
        occupied_wins.update(range(cs - 10, ce + 11))

    # Select 2 high-confounder (Cron/ClamAV/Mail) episodes + 3 evenly spaced routine operational episodes
    confounder_candidates: List[Tuple[float, int]] = []
    routine_candidates: List[int] = []
    step_stride = benign_episode_len
    for w0 in range(min_w + 5, max_w - benign_episode_len - 5, step_stride):
        span = range(w0, w0 + benign_episode_len)
        if any(w in occupied_wins for w in span):
            continue
        conf_score = sum(
            win_stats[w]["cron_maint"] * 4.0 + win_stats[w]["mail_dovecot"] * 0.25
            for w in span
        )
        routine_candidates.append(w0)
        if conf_score > 0:
            confounder_candidates.append((conf_score, w0))

    confounder_candidates.sort(reverse=True)
    chosen_starts: List[int] = [w0 for _, w0 in confounder_candidates[:2]]
    rem_pool = [w0 for w0 in routine_candidates if all(abs(w0 - c) >= benign_episode_len for c in chosen_starts)]
    n_rem = max(0, benign_episodes_per_org - len(chosen_starts))
    if rem_pool and n_rem > 0:
        idxs = np.linspace(0, len(rem_pool) - 1, num=min(n_rem, len(rem_pool)), dtype=int)
        for ix in idxs:
            chosen_starts.append(rem_pool[int(ix)])
    chosen_benign = [(w0, w0 + benign_episode_len - 1) for w0 in sorted(chosen_starts)]

    all_episodes = [("attack", idx, s, e) for idx, (s, e) in enumerate(merged_campaigns)] + [
        ("benign", idx, s, e) for idx, (s, e) in enumerate(chosen_benign)
    ]

    rows = [
        _window_row(
            scenario, f"{scenario}_{ep_kind}_{ep_idx}", local_t, w, window_seconds, win_stats, win_attack_durs, webshell_span
        )
        for ep_kind, ep_idx, w_s, w_e in all_episodes
        for local_t, w in enumerate(range(w_s, w_e + 1))
    ]
    return pd.DataFrame(rows)


def parse_scenario_stream(
    scenario: str, extracted_dir: Path, labels_df: pd.DataFrame, window_seconds: int = 30
) -> pd.DataFrame:
    """Every window of one organization from its first to its last alert, as one sequence."""
    win_stats, min_w, max_w = _aggregate_alerts(scenario, extracted_dir, window_seconds)
    win_attack_durs, _, webshell_span = _attack_windows(_scenario_labels(labels_df, scenario), window_seconds)
    first, last = min([min_w, *win_stats, *win_attack_durs]), max([max_w, *win_stats, *win_attack_durs])
    return pd.DataFrame(
        [
            _window_row(scenario, scenario, w - first, w, window_seconds, win_stats, win_attack_durs, webshell_span)
            for w in range(first, last + 1)
        ]
    )


def load_ait_ads_all_windows(
    ait_dir: str | Path = "data/cyber/ait_ads",
    window_seconds: int = 30,
    use_cache: bool = True,
) -> pd.DataFrame:
    """Load or build the cached 30s window DataFrame across all 8 AIT-ADS enterprise organizations."""
    root = Path(ait_dir)
    cache_pq = root / f"ait_ads_windows_v2_{window_seconds}s.parquet"
    if use_cache and cache_pq.exists():
        return pd.read_parquet(cache_pq)

    labels_csv = root / "labels.csv"
    extracted = root / "extracted"
    if not labels_csv.exists() or not extracted.exists():
        raise FileNotFoundError(
            f"AIT-ADS not found at {root}. Run `python scripts/download_cyber_data.py` first."
        )

    labels_df = pd.read_csv(labels_csv)
    parts: List[pd.DataFrame] = []
    for scen in ALL_SCENARIOS:
        parts.append(_parse_single_scenario_windows(scen, extracted, labels_df, window_seconds=window_seconds))

    full_df = pd.concat(parts, ignore_index=True)
    if use_cache:
        full_df.to_parquet(cache_pq, index=False)
    return full_df


def load_ait_ads_splits(
    ait_dir: str | Path = "data/cyber/ait_ads",
    train_scenarios: Sequence[str] = DEFAULT_TRAIN_SCENARIOS,
    val_scenarios: Sequence[str] = DEFAULT_VAL_SCENARIOS,
    test_scenarios: Sequence[str] = DEFAULT_TEST_SCENARIOS,
    window_seconds: int = 30,
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Return strictly disjoint Cross-Organization (Train / Val / Held-Out Test) splits."""
    overlap = (set(train_scenarios) & set(val_scenarios)) | (set(train_scenarios) & set(test_scenarios)) | (set(val_scenarios) & set(test_scenarios))
    if overlap:
        raise ValueError(f"Scenario overlap across splits is forbidden: {overlap}")

    full_df = load_ait_ads_all_windows(ait_dir=ait_dir, window_seconds=window_seconds)
    tr = full_df[full_df["scenario"].isin(train_scenarios)].reset_index(drop=True)
    va = full_df[full_df["scenario"].isin(val_scenarios)].reset_index(drop=True)
    te = full_df[full_df["scenario"].isin(test_scenarios)].reset_index(drop=True)
    return tr, va, te


def load_ait_ads_stream(
    ait_dir: str | Path = "data/cyber/ait_ads", window_seconds: int = 30, use_cache: bool = True
) -> pd.DataFrame:
    """Continuous timelines of all 8 organizations, one entity per organization."""
    root = Path(ait_dir)
    cache_pq = root / f"ait_ads_stream_v1_{window_seconds}s.parquet"
    if use_cache and cache_pq.exists():
        return pd.read_parquet(cache_pq)
    labels_csv, extracted = root / "labels.csv", root / "extracted"
    if not labels_csv.exists() or not extracted.exists():
        raise FileNotFoundError(f"AIT-ADS not found at {root}. Run `python scripts/download_cyber_data.py` first.")
    labels_df = pd.read_csv(labels_csv)
    with ProcessPoolExecutor(max_workers=4) as pool:
        parts = list(
            pool.map(
                parse_scenario_stream,
                ALL_SCENARIOS,
                [extracted] * len(ALL_SCENARIOS),
                [labels_df] * len(ALL_SCENARIOS),
                [window_seconds] * len(ALL_SCENARIOS),
            )
        )
    full_df = pd.concat(parts, ignore_index=True)
    if use_cache:
        full_df.to_parquet(cache_pq, index=False)
    return full_df


def load_ait_ads_stream_splits(
    train_scenarios: Sequence[str] = DEFAULT_TRAIN_SCENARIOS,
    val_scenarios: Sequence[str] = DEFAULT_VAL_SCENARIOS,
    test_scenarios: Sequence[str] = DEFAULT_TEST_SCENARIOS,
    ait_dir: str | Path = "data/cyber/ait_ads",
) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
    """Organization-disjoint continuous timelines with a `scored` flag.

    The exfiltration case runs from the start of the recording until `service_stop`, and the `dnsteal` label
    covers the hour after it ended (Landauer et al., arXiv 2308.12627, Sect. 3). Those windows show neither an
    attack in progress nor normal operation, so `scored` is False there: do not train on them or score them.
    """
    groups = [set(train_scenarios), set(val_scenarios), set(test_scenarios)]
    if groups[0] & groups[1] or groups[0] & groups[2] or groups[1] & groups[2]:
        raise ValueError("An organization may be in only one of train, validation and test.")
    df = load_ait_ads_stream(ait_dir)
    df["scored"] = ~df["gt_attacks"].str.contains("dnsteal|service_stop")
    return tuple(df[df["scenario"].isin(g)].reset_index(drop=True) for g in groups)  # type: ignore[return-value]


def stream_training_chunks(df: pd.DataFrame, length: int = 240) -> pd.DataFrame:
    """Cut the scored windows into sequences of at most `length` windows, without looking at the labels."""
    d = df[df["scored"]].sort_values(["entity_id", "t"]).reset_index(drop=True)
    new_run = (d["entity_id"] != d["entity_id"].shift()) | (d["t"] != d["t"].shift() + 1)
    run = new_run.cumsum()
    pos = d.groupby(run).cumcount()
    part = pos // length
    d["stream_t"] = d["t"]
    d["entity_id"] = d["entity_id"] + "_r" + run.map("{:03d}".format) + "_c" + part.map("{:04d}".format)
    d["t"] = pos % length
    return d
