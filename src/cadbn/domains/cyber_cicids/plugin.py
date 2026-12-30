"""Domain 2 Plugin: 15-Node Cybersecurity / MITRE ATT&CK 2T-DBN (CIC-IDS2017)."""

from __future__ import annotations

import warnings
from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd

from cadbn.core.dbn import CPT, TwoSliceDBN
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.mc_cd_dbn import enrich_df_with_causal_trajectory_features
from cadbn.core.schema import NodeRole, NodeSpec, StructuredContext
from cadbn.domains.base import CounterfactualCase, DomainPlugin
from cadbn.domains.cyber_cicids.corpus import build_cyber_corpus
from cadbn.domains.cyber_cicids.data_loader import (
    generate_synthetic_cyber_splits,
    load_distrinet_cicids2017_splits,
)
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.corpus import EvidenceCorpus
from cadbn.rag.cyber_kg_builder import build_full_mitre_cyber_corpus


def _norm(arr: list | np.ndarray) -> np.ndarray:
    a = np.asarray(arr, dtype=np.float64)
    return a / a.sum(axis=-1, keepdims=True)


class CyberCICIDSPlugin(DomainPlugin):
    """15-Node Causal 2T-DBN for SOC Attack Progression & MITRE ATT&CK Grounding."""

    def __init__(
        self,
        extracted_dir: str | Path = "data/cyber/distrinet_cicids2017/extracted",
        stix_path: str | Path = "data/cyber/mitre/enterprise-attack.json",
        ollama: Optional[OllamaClient] = None,
        use_real_if_available: bool = True,
    ) -> None:
        self.extracted_dir = Path(extracted_dir)
        self.stix_path = Path(stix_path)
        self.ollama = ollama
        self.use_real_if_available = use_real_if_available

    @property
    def name(self) -> str:
        return "cyber_cicids"

    @property
    def target_node(self) -> str:
        return "Threat_State"

    @property
    def continuous_feature_specs(self) -> Dict[str, Dict]:
        tri = ["Normal", "Elevated", "Critical"]
        return {
            "Unique_DstPorts_Spike_raw": {"states": tri, "method": "quantile", "quantiles": [0.72, 0.88]},
            "Flow_Rate_Burst_raw": {"states": tri, "method": "quantile", "quantiles": [0.72, 0.88]},
            "SYN_Incomplete_Ratio_raw": {"states": tri, "method": "quantile", "quantiles": [0.72, 0.88]},
            "Auth_Short_Flow_Burst_raw": {"states": tri, "method": "quantile", "quantiles": [0.75, 0.90]},
            "HTTP_Payload_Anomaly_raw": {"states": tri, "method": "quantile", "quantiles": [0.78, 0.92]},
            "Periodic_Beacon_Score_raw": {"states": tri, "method": "quantile", "quantiles": [0.78, 0.92]},
        }

    def build_base_dbn(self) -> TwoSliceDBN:
        bool_s = ["False", "True"]
        tri_s = ["Normal", "Elevated", "Critical"]
        time_s = ["Business_Hours", "Off_Hours"]
        svc_s = ["General", "Web_HTTP", "Auth_SSH_FTP"]
        threat_s = ["Benign", "Probe_Recon", "Active_Intrusion", "Service_Impact"]

        nodes = [
            # Context M_t (3)
            NodeSpec(name="Time_Regime", role=NodeRole.CONTEXT, states=time_s, active_states=["Off_Hours"]),
            NodeSpec(name="Target_Service_Type", role=NodeRole.CONTEXT, states=svc_s, active_states=["Web_HTTP", "Auth_SSH_FTP"]),
            NodeSpec(name="Scheduled_Admin_Activity", role=NodeRole.CONTEXT, states=bool_s, active_states=["True"]),
            # Latent Attack Tactics S_root (5)
            NodeSpec(name="Recon_TA0043", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="CredAccess_TA0006", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="InitialAccess_TA0001", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="C2_TA0011", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="Impact_DoS_TA0040", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            # Latent Target S_target (1)
            NodeSpec(
                name="Threat_State",
                role=NodeRole.LATENT_TARGET,
                states=threat_s,
                active_states=["Probe_Recon", "Active_Intrusion", "Service_Impact"],
            ),
            # Observed Telemetry O_t (6)
            NodeSpec(name="Unique_DstPorts_Spike", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Flow_Rate_Burst", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="SYN_Incomplete_Ratio", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Auth_Short_Flow_Burst", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="HTTP_Payload_Anomaly", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Periodic_Beacon_Score", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
        ]

        intra_edges = [
            # Tactics -> Threat_State
            ("Recon_TA0043", "Threat_State"),
            ("CredAccess_TA0006", "Threat_State"),
            ("InitialAccess_TA0001", "Threat_State"),
            ("C2_TA0011", "Threat_State"),
            ("Impact_DoS_TA0040", "Threat_State"),
            # Context -> Tactic priors
            ("Target_Service_Type", "CredAccess_TA0006"),
            ("Target_Service_Type", "InitialAccess_TA0001"),
            ("Target_Service_Type", "C2_TA0011"),
            ("Target_Service_Type", "Impact_DoS_TA0040"),
            ("Time_Regime", "C2_TA0011"),
            # Diagnostic evidence + Colliders (Explaining Away)
            ("Recon_TA0043", "Unique_DstPorts_Spike"),
            ("Scheduled_Admin_Activity", "Unique_DstPorts_Spike"),     # Collider 1
            ("Impact_DoS_TA0040", "Flow_Rate_Burst"),
            ("Scheduled_Admin_Activity", "Flow_Rate_Burst"),           # Collider 2
            ("Time_Regime", "Flow_Rate_Burst"),                        # Collider 2b
            ("Recon_TA0043", "SYN_Incomplete_Ratio"),
            ("Impact_DoS_TA0040", "SYN_Incomplete_Ratio"),
            ("CredAccess_TA0006", "Auth_Short_Flow_Burst"),
            ("Scheduled_Admin_Activity", "Auth_Short_Flow_Burst"),     # Collider 3
            ("InitialAccess_TA0001", "HTTP_Payload_Anomaly"),
            ("C2_TA0011", "HTTP_Payload_Anomaly"),
            ("C2_TA0011", "Periodic_Beacon_Score"),
        ]

        # Inter-slice persistence + kill-chain progression
        inter_edges = [
            ("Recon_TA0043", "Recon_TA0043"),
            ("CredAccess_TA0006", "CredAccess_TA0006"),
            ("Recon_TA0043", "CredAccess_TA0006"),
            ("InitialAccess_TA0001", "InitialAccess_TA0001"),
            ("Recon_TA0043", "InitialAccess_TA0001"),
            ("C2_TA0011", "C2_TA0011"),
            ("InitialAccess_TA0001", "C2_TA0011"),
            ("Impact_DoS_TA0040", "Impact_DoS_TA0040"),
        ]

        # Build Threat_State CPT: (Recon, Cred, Init, C2, DoS) -> [Benign, Probe_Recon, Active_Intrusion, Service_Impact]
        threat_tab = np.zeros((2, 2, 2, 2, 2, 4), dtype=np.float64)
        for r in range(2):
            for cr in range(2):
                for ia in range(2):
                    for c2 in range(2):
                        for dos in range(2):
                            if dos == 1:
                                row = [0.02, 0.03, 0.10, 0.85]
                            elif (cr == 1) or (ia == 1) or (c2 == 1):
                                row = [0.03, 0.07, 0.86, 0.04]
                            elif r == 1:
                                row = [0.06, 0.84, 0.08, 0.02]
                            else:
                                row = [0.94, 0.03, 0.02, 0.01]
                            threat_tab[r, cr, ia, c2, dos] = row
        threat_tab = _norm(threat_tab)

        initial_cpts: Dict[str, CPT] = {
            "Time_Regime": CPT("Time_Regime", (), tuple(time_s), (), _norm([0.55, 0.45])),
            "Target_Service_Type": CPT("Target_Service_Type", (), tuple(svc_s), (), _norm([0.40, 0.35, 0.25])),
            "Scheduled_Admin_Activity": CPT("Scheduled_Admin_Activity", (), tuple(bool_s), (), _norm([0.90, 0.10])),
            "Recon_TA0043": CPT("Recon_TA0043", (), tuple(bool_s), (), _norm([0.88, 0.12])),
            "CredAccess_TA0006": CPT(
                "CredAccess_TA0006",
                ("Target_Service_Type",),
                tuple(bool_s),
                (tuple(svc_s),),
                _norm([[0.94, 0.06], [0.92, 0.08], [0.80, 0.20]]),
            ),
            "InitialAccess_TA0001": CPT(
                "InitialAccess_TA0001",
                ("Target_Service_Type",),
                tuple(bool_s),
                (tuple(svc_s),),
                _norm([[0.95, 0.05], [0.82, 0.18], [0.93, 0.07]]),
            ),
            "C2_TA0011": CPT(
                "C2_TA0011",
                ("Time_Regime", "Target_Service_Type"),
                tuple(bool_s),
                (tuple(time_s), tuple(svc_s)),
                _norm([
                    [[0.96, 0.04], [0.88, 0.12], [0.97, 0.03]],
                    [[0.90, 0.10], [0.80, 0.20], [0.95, 0.05]],
                ]),
            ),
            "Impact_DoS_TA0040": CPT(
                "Impact_DoS_TA0040",
                ("Target_Service_Type",),
                tuple(bool_s),
                (tuple(svc_s),),
                _norm([[0.95, 0.05], [0.82, 0.18], [0.96, 0.04]]),
            ),
            "Threat_State": CPT(
                "Threat_State",
                ("Recon_TA0043", "CredAccess_TA0006", "InitialAccess_TA0001", "C2_TA0011", "Impact_DoS_TA0040"),
                tuple(threat_s),
                (tuple(bool_s),) * 5,
                threat_tab,
            ),
            # Collider 1: Unique_DstPorts_Spike | Recon_TA0043, Scheduled_Admin_Activity
            "Unique_DstPorts_Spike": CPT(
                "Unique_DstPorts_Spike",
                ("Recon_TA0043", "Scheduled_Admin_Activity"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.92, 0.06, 0.02], [0.15, 0.45, 0.40]],  # Recon=F, Admin=F/T
                    [[0.08, 0.34, 0.58], [0.05, 0.25, 0.70]],  # Recon=T, Admin=F/T
                ]),
            ),
            # Collider 2: Flow_Rate_Burst | Impact_DoS_TA0040, Scheduled_Admin_Activity, Time_Regime
            "Flow_Rate_Burst": CPT(
                "Flow_Rate_Burst",
                ("Impact_DoS_TA0040", "Scheduled_Admin_Activity", "Time_Regime"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s), tuple(time_s)),
                _norm([
                    [  # DoS=F
                        [[0.78, 0.18, 0.04], [0.92, 0.06, 0.02]],  # Admin=F, Biz/Off
                        [[0.15, 0.45, 0.40], [0.22, 0.48, 0.30]],  # Admin=T, Biz/Off
                    ],
                    [  # DoS=T
                        [[0.06, 0.28, 0.66], [0.05, 0.25, 0.70]],  # Admin=F
                        [[0.04, 0.20, 0.76], [0.04, 0.20, 0.76]],  # Admin=T
                    ],
                ]),
            ),
            # SYN_Incomplete_Ratio | Recon_TA0043, Impact_DoS_TA0040
            "SYN_Incomplete_Ratio": CPT(
                "SYN_Incomplete_Ratio",
                ("Recon_TA0043", "Impact_DoS_TA0040"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.90, 0.08, 0.02], [0.10, 0.35, 0.55]],
                    [[0.14, 0.42, 0.44], [0.05, 0.25, 0.70]],
                ]),
            ),
            # Collider 3: Auth_Short_Flow_Burst | CredAccess_TA0006, Scheduled_Admin_Activity
            "Auth_Short_Flow_Burst": CPT(
                "Auth_Short_Flow_Burst",
                ("CredAccess_TA0006", "Scheduled_Admin_Activity"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.93, 0.05, 0.02], [0.22, 0.48, 0.30]],
                    [[0.08, 0.32, 0.60], [0.05, 0.25, 0.70]],
                ]),
            ),
            "HTTP_Payload_Anomaly": CPT(
                "HTTP_Payload_Anomaly",
                ("InitialAccess_TA0001", "C2_TA0011"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.93, 0.05, 0.02], [0.10, 0.30, 0.60]],
                    [[0.12, 0.34, 0.54], [0.06, 0.24, 0.70]],
                ]),
            ),
            "Periodic_Beacon_Score": CPT(
                "Periodic_Beacon_Score",
                ("C2_TA0011",),
                tuple(tri_s),
                (tuple(bool_s),),
                _norm([[0.92, 0.06, 0.02], [0.08, 0.34, 0.58]]),
            ),
        }

        # Inter-slice transition CPTs capturing persistence & kill-chain escalation
        t_recon = _norm([[0.90, 0.10], [0.18, 0.82]])
        t_dos = _norm([[0.92, 0.08], [0.15, 0.85]])
        # CredAccess | CredAccess_prev, Recon_prev
        t_cred = _norm([
            [[0.94, 0.06], [0.68, 0.32]],  # Cred_prev=F, Recon_prev=F/T (kill-chain!)
            [[0.15, 0.85], [0.10, 0.90]],  # Cred_prev=T
        ])
        # InitialAccess | InitialAccess_prev, Recon_prev
        t_init = _norm([
            [[0.95, 0.05], [0.70, 0.30]],
            [[0.15, 0.85], [0.10, 0.90]],
        ])
        # C2 | C2_prev, InitialAccess_prev
        t_c2 = _norm([
            [[0.96, 0.04], [0.65, 0.35]],  # InitialAccess -> C2 escalation
            [[0.12, 0.88], [0.08, 0.92]],
        ])

        transition_cpts: Dict[str, CPT] = {
            "Recon_TA0043": CPT("Recon_TA0043", ("Recon_TA0043_prev",), tuple(bool_s), (tuple(bool_s),), t_recon),
            "CredAccess_TA0006": CPT(
                "CredAccess_TA0006",
                ("CredAccess_TA0006_prev", "Recon_TA0043_prev"),
                tuple(bool_s),
                (tuple(bool_s), tuple(bool_s)),
                t_cred,
            ),
            "InitialAccess_TA0001": CPT(
                "InitialAccess_TA0001",
                ("InitialAccess_TA0001_prev", "Recon_TA0043_prev"),
                tuple(bool_s),
                (tuple(bool_s), tuple(bool_s)),
                t_init,
            ),
            "C2_TA0011": CPT(
                "C2_TA0011",
                ("C2_TA0011_prev", "InitialAccess_TA0001_prev"),
                tuple(bool_s),
                (tuple(bool_s), tuple(bool_s)),
                t_c2,
            ),
            "Impact_DoS_TA0040": CPT("Impact_DoS_TA0040", ("Impact_DoS_TA0040_prev",), tuple(bool_s), (tuple(bool_s),), t_dos),
        }

        return TwoSliceDBN(
            nodes=nodes,
            intra_edges=intra_edges,
            inter_edges=inter_edges,
            initial_cpts=initial_cpts,
            transition_cpts=transition_cpts,
        )

    def build_evidence_corpus(self) -> EvidenceCorpus:
        if self.stix_path.exists():
            return build_full_mitre_cyber_corpus(
                domain_kind="cicids",
                stix_path=self.stix_path,
                ollama=self.ollama,
            )
        return build_cyber_corpus()

    def counterfactual_suite(self) -> List[CounterfactualCase]:
        """Controlled counterfactual & Explaining Away test suite for SOC Domain."""
        return [
            CounterfactualCase(
                case_id="cyber_cf_01_ea_admin_portscan",
                description="Scheduled_Admin_Activity=True explains away Critical Unique_DstPorts_Spike, suppressing Recon_TA0043.",
                base_context=StructuredContext(
                    entity_id="CF_CYB_1",
                    t=1,
                    observations={
                        "Unique_DstPorts_Spike": "Critical",
                        "Flow_Rate_Burst": "Normal",
                        "SYN_Incomplete_Ratio": "Normal",
                        "Auth_Short_Flow_Burst": "Normal",
                        "HTTP_Payload_Anomaly": "Normal",
                        "Periodic_Beacon_Score": "Normal",
                    },
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Target_Service_Type": "General",
                        "Scheduled_Admin_Activity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_CYB_1",
                    t=1,
                    observations={
                        "Unique_DstPorts_Spike": "Critical",
                        "Flow_Rate_Burst": "Normal",
                        "SYN_Incomplete_Ratio": "Normal",
                        "Auth_Short_Flow_Burst": "Normal",
                        "HTTP_Payload_Anomaly": "Normal",
                        "Periodic_Beacon_Score": "Normal",
                    },
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Target_Service_Type": "General",
                        "Scheduled_Admin_Activity": "True",
                    },
                ),
                target_cause="Recon_TA0043",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="cyber_cf_02_ea_admin_dos",
                description="Scheduled_Admin_Activity=True explains away Critical Flow_Rate_Burst, suppressing Impact_DoS_TA0040.",
                base_context=StructuredContext(
                    entity_id="CF_CYB_2",
                    t=1,
                    observations={
                        "Flow_Rate_Burst": "Critical",
                        "SYN_Incomplete_Ratio": "Normal",
                        "Unique_DstPorts_Spike": "Normal",
                    },
                    context_meta={
                        "Time_Regime": "Business_Hours",
                        "Target_Service_Type": "Web_HTTP",
                        "Scheduled_Admin_Activity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_CYB_2",
                    t=1,
                    observations={
                        "Flow_Rate_Burst": "Critical",
                        "SYN_Incomplete_Ratio": "Normal",
                        "Unique_DstPorts_Spike": "Normal",
                    },
                    context_meta={
                        "Time_Regime": "Business_Hours",
                        "Target_Service_Type": "Web_HTTP",
                        "Scheduled_Admin_Activity": "True",
                    },
                ),
                target_cause="Impact_DoS_TA0040",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="cyber_cf_03_resp_cred_brute",
                description="Critical Auth_Short_Flow_Burst on Auth_SSH_FTP increases CredAccess_TA0006.",
                base_context=StructuredContext(
                    entity_id="CF_CYB_3",
                    t=1,
                    observations={"Auth_Short_Flow_Burst": "Normal"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Target_Service_Type": "Auth_SSH_FTP",
                        "Scheduled_Admin_Activity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_CYB_3",
                    t=1,
                    observations={"Auth_Short_Flow_Burst": "Critical"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Target_Service_Type": "Auth_SSH_FTP",
                        "Scheduled_Admin_Activity": "False",
                    },
                ),
                target_cause="CredAccess_TA0006",
                expected_direction="increase",
                is_explaining_away=False,
            ),
            CounterfactualCase(
                case_id="cyber_cf_04_resp_c2_beacon",
                description="Critical Periodic_Beacon_Score during Off_Hours increases C2_TA0011.",
                base_context=StructuredContext(
                    entity_id="CF_CYB_4",
                    t=1,
                    observations={"Periodic_Beacon_Score": "Normal"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Target_Service_Type": "General",
                        "Scheduled_Admin_Activity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_CYB_4",
                    t=1,
                    observations={"Periodic_Beacon_Score": "Critical"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Target_Service_Type": "General",
                        "Scheduled_Admin_Activity": "False",
                    },
                ),
                target_cause="C2_TA0011",
                expected_direction="increase",
                is_explaining_away=False,
            ),
        ]

    def load_real_splits(self) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        return load_distrinet_cicids2017_splits(extracted_dir=self.extracted_dir)

    def generate_synthetic_splits(
        self, n_entities: int = 60, seed: int = 42
    ) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        if self.use_real_if_available and self.extracted_dir.exists() and list(self.extracted_dir.glob("*.csv")):
            return self.load_real_splits()
        if self.use_real_if_available:
            warnings.warn(
                f"No CIC-IDS2017 CSVs in {self.extracted_dir}: using SYNTHETIC data. "
                "Run `python scripts/download_cyber_data.py` for the real dataset.",
                RuntimeWarning,
                stacklevel=2,
            )
        return generate_synthetic_cyber_splits(n_entities=n_entities, seed=seed)

    def df_to_sequences(
        self,
        df: pd.DataFrame,
        discretizer: LeakageFreeDiscretizer,
    ) -> Dict[str, Dict]:
        raw_to_obs = {
            "Unique_DstPorts_Spike_raw": "Unique_DstPorts_Spike",
            "Flow_Rate_Burst_raw": "Flow_Rate_Burst",
            "SYN_Incomplete_Ratio_raw": "SYN_Incomplete_Ratio",
            "Auth_Short_Flow_Burst_raw": "Auth_Short_Flow_Burst",
            "HTTP_Payload_Anomaly_raw": "HTTP_Payload_Anomaly",
            "Periodic_Beacon_Score_raw": "Periodic_Beacon_Score",
        }
        enriched_raw = enrich_df_with_causal_trajectory_features(
            df, list(raw_to_obs.keys()), entity_col="entity_id", time_col="t"
        )
        disc_df = discretizer.transform_df(df)

        sequences: Dict[str, Dict] = {}
        for eid, grp in disc_df.sort_values(["entity_id", "t"]).groupby("entity_id"):
            raw_grp = enriched_raw.loc[grp.index]
            contexts: List[StructuredContext] = []
            targets: List[str] = []
            gt_paths: List[List[str]] = []
            gt_all_roots_list: List[List[str]] = []
            raw_matrix: List[Dict[str, float]] = []

            for (_, row_d), (_, row_r) in zip(grp.iterrows(), raw_grp.iterrows()):
                obs = {obs_name: str(row_d[raw_col]) for raw_col, obs_name in raw_to_obs.items()}
                meta = {
                    "Time_Regime": str(row_d["Time_Regime"]),
                    "Target_Service_Type": str(row_d["Target_Service_Type"]),
                    "Scheduled_Admin_Activity": str(row_d["Scheduled_Admin_Activity"]),
                }
                raw_feats: Dict[str, float] = {}
                for obs_name in raw_to_obs.values():
                    for suffix in ("_raw", "_delta", "_ewma", "_ewma_med", "_ewma_slow", "_roll5max", "_cummax"):
                        col_k = f"{obs_name}{suffix}"
                        if col_k in row_r and pd.notna(row_r[col_k]):
                            raw_feats[col_k] = float(row_r[col_k])

                contexts.append(
                    StructuredContext(
                        entity_id=str(eid),
                        t=int(row_d["t"]),
                        observations=obs,
                        context_meta=meta,
                        raw_features=raw_feats,
                    )
                )
                targets.append(str(row_d["Threat_State"]))
                tactic = str(row_d.get("gt_tactic", "Benign"))
                gt_paths.append([tactic, "Threat_State"] if tactic != "Benign" else [])
                all_r_str = str(row_d.get("gt_all_roots", tactic if tactic != "Benign" else ""))
                gt_all_roots_list.append([x for x in all_r_str.split("|") if x] if all_r_str else [])
                raw_matrix.append(raw_feats)

            sequences[str(eid)] = {
                "contexts": contexts,
                "targets": targets,
                "gt_paths": gt_paths,
                "gt_all_roots": gt_all_roots_list,
                "raw_features": raw_matrix,
            }
        return sequences
