"""Enterprise Multi-Stage Kill-Chain Domain Plugin: AIT Alert Data Set (AIT-ADS) + MITRE ATT&CK STIX 2.1.

15-Node Causal 2T-DBN modeling multi-sensor SOC intrusion progression across 8 enterprise networks:
- Context Confounders M_t (3):
    Time_Regime, Scheduled_Maintenance_Cron, Routine_Mail_Load
- Latent Kill-Chain Tactics S_t^root (4):
    Recon_Discovery_TA0043 -> Web_Foothold_TA0001 -> Cred_PrivEsc_TA0006_0004 -> Exfil_Impact_TA0010_0040
- Latent Target S_t^target (1):
    KillChain_Stage in {Benign, Probe_Recon, Foothold_Exploit, Escalation_Priv, Exfil_Impact}
- Observed Multi-Sensor Telemetry O_t (7, from Wazuh + Suricata + AMiner):
    Web_Scan_Burst, Net_Service_Probe, HTTP_Entropy_Anomaly, Suricata_Proto_Alert,
    Host_Auth_Priv_Anomaly, Host_CPU_Audit_Anomaly, DNS_Exfil_Burst
"""

from __future__ import annotations

from pathlib import Path
from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd

from cadbn.core.dbn import CPT, TwoSliceDBN
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.mc_cd_dbn import enrich_df_with_causal_trajectory_features
from cadbn.core.schema import NodeRole, NodeSpec, StructuredContext
from cadbn.domains.base import CounterfactualCase, DomainPlugin
from cadbn.domains.cyber_ait_ads.data_loader import load_ait_ads_splits
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.corpus import EvidenceCorpus
from cadbn.rag.cyber_kg_builder import build_full_mitre_cyber_corpus


def _norm(arr: list | np.ndarray) -> np.ndarray:
    a = np.asarray(arr, dtype=np.float64)
    return a / a.sum(axis=-1, keepdims=True)


class CyberAITADSPlugin(DomainPlugin):
    """15-Node Enterprise Multi-Stage Kill-Chain 2T-DBN for AIT-ADS (Wazuh + Suricata + AMiner)."""

    def __init__(
        self,
        ait_dir: str | Path = "data/cyber/ait_ads",
        stix_path: str | Path = "data/cyber/mitre/enterprise-attack.json",
        ollama: Optional[OllamaClient] = None,
    ) -> None:
        self.ait_dir = Path(ait_dir)
        self.stix_path = Path(stix_path)
        self.ollama = ollama

    @property
    def name(self) -> str:
        return "cyber_ait_ads"

    @property
    def target_node(self) -> str:
        return "KillChain_Stage"

    @property
    def continuous_feature_specs(self) -> Dict[str, Dict]:
        tri = ["Normal", "Elevated", "Critical"]
        return {
            "Web_Scan_Burst_raw": {"states": tri, "method": "fixed", "edges": [0.5, 10.0]},
            "Net_Service_Probe_raw": {"states": tri, "method": "fixed", "edges": [0.5, 5.0]},
            "HTTP_Entropy_Anomaly_raw": {"states": tri, "method": "fixed", "edges": [0.5, 3.5]},
            "Suricata_Proto_Alert_raw": {"states": tri, "method": "quantile", "quantiles": [0.75, 0.92]},
            "Host_Auth_Priv_Anomaly_raw": {"states": tri, "method": "fixed", "edges": [0.5, 2.5]},
            "Host_CPU_Audit_Anomaly_raw": {"states": tri, "method": "fixed", "edges": [0.5, 2.5]},
            "DNS_Exfil_Burst_raw": {"states": tri, "method": "fixed", "edges": [0.5, 3.0]},
        }

    def build_base_dbn(self) -> TwoSliceDBN:
        bool_s = ["False", "True"]
        tri_s = ["Normal", "Elevated", "Critical"]
        time_s = ["Business_Hours", "Off_Hours"]
        stage_s = ["Benign", "Probe_Recon", "Foothold_Exploit", "Escalation_Priv", "Exfil_Impact"]

        nodes = [
            # Context M_t (3)
            NodeSpec(name="Time_Regime", role=NodeRole.CONTEXT, states=time_s, active_states=["Off_Hours"]),
            NodeSpec(name="Scheduled_Maintenance_Cron", role=NodeRole.CONTEXT, states=bool_s, active_states=["True"]),
            NodeSpec(name="Routine_Mail_Load", role=NodeRole.CONTEXT, states=bool_s, active_states=["True"]),
            # Latent Kill-Chain Roots S_t^root (4)
            NodeSpec(name="Recon_Discovery_TA0043", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="Web_Foothold_TA0001", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="Cred_PrivEsc_TA0006_0004", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            NodeSpec(name="Exfil_Impact_TA0010_0040", role=NodeRole.LATENT_ROOT, states=bool_s, active_states=["True"]),
            # Latent Target S_t^target (1) -> Joint latent state space = 2^4 * 5 = 80 states (exact & ultra-fast!)
            NodeSpec(
                name="KillChain_Stage",
                role=NodeRole.LATENT_TARGET,
                states=stage_s,
                active_states=["Probe_Recon", "Foothold_Exploit", "Escalation_Priv", "Exfil_Impact"],
            ),
            # Observed Multi-Sensor Telemetry O_t (7) -> Total = 15 nodes
            NodeSpec(name="Web_Scan_Burst", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Net_Service_Probe", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="HTTP_Entropy_Anomaly", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Suricata_Proto_Alert", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Host_Auth_Priv_Anomaly", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Host_CPU_Audit_Anomaly", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
            NodeSpec(name="DNS_Exfil_Burst", role=NodeRole.OBSERVED, states=tri_s, active_states=["Elevated", "Critical"]),
        ]

        intra_edges = [
            # Roots -> KillChain_Stage
            ("Recon_Discovery_TA0043", "KillChain_Stage"),
            ("Web_Foothold_TA0001", "KillChain_Stage"),
            ("Cred_PrivEsc_TA0006_0004", "KillChain_Stage"),
            ("Exfil_Impact_TA0010_0040", "KillChain_Stage"),
            # Context -> Root priors
            ("Time_Regime", "Recon_Discovery_TA0043"),
            ("Time_Regime", "Exfil_Impact_TA0010_0040"),
            # Diagnostic emissions + Empirical Enterprise V-Colliders
            ("Recon_Discovery_TA0043", "Web_Scan_Burst"),
            ("Recon_Discovery_TA0043", "Net_Service_Probe"),
            ("Web_Foothold_TA0001", "HTTP_Entropy_Anomaly"),
            ("Cred_PrivEsc_TA0006_0004", "HTTP_Entropy_Anomaly"),
            ("Web_Foothold_TA0001", "Suricata_Proto_Alert"),
            ("Exfil_Impact_TA0010_0040", "Suricata_Proto_Alert"),
            ("Routine_Mail_Load", "Suricata_Proto_Alert"),                # V-Collider 1a
            ("Cred_PrivEsc_TA0006_0004", "Host_Auth_Priv_Anomaly"),
            ("Scheduled_Maintenance_Cron", "Host_Auth_Priv_Anomaly"),     # V-Collider 2a (Cron/PAM vs Sudo/UID)
            ("Cred_PrivEsc_TA0006_0004", "Host_CPU_Audit_Anomaly"),
            ("Exfil_Impact_TA0010_0040", "Host_CPU_Audit_Anomaly"),
            ("Scheduled_Maintenance_Cron", "Host_CPU_Audit_Anomaly"),     # V-Collider 2b (Cron/ClamAV vs Cracking/ServiceStop)
            ("Exfil_Impact_TA0010_0040", "DNS_Exfil_Burst"),
            ("Routine_Mail_Load", "DNS_Exfil_Burst"),                     # V-Collider 1b (Mail DNS vs DNSteal)
        ]

        # Inter-slice self-persistence + multi-stage kill-chain progression edges
        inter_edges = [
            ("Recon_Discovery_TA0043", "Recon_Discovery_TA0043"),
            ("Recon_Discovery_TA0043", "Web_Foothold_TA0001"),
            ("Web_Foothold_TA0001", "Web_Foothold_TA0001"),
            ("Web_Foothold_TA0001", "Cred_PrivEsc_TA0006_0004"),
            ("Cred_PrivEsc_TA0006_0004", "Cred_PrivEsc_TA0006_0004"),
            ("Cred_PrivEsc_TA0006_0004", "Exfil_Impact_TA0010_0040"),
            ("Exfil_Impact_TA0010_0040", "Exfil_Impact_TA0010_0040"),
        ]

        # Target CPT: (Recon, Foothold, PrivEsc, Exfil) -> [Benign, Probe_Recon, Foothold_Exploit, Escalation_Priv, Exfil_Impact]
        stage_tab = np.zeros((2, 2, 2, 2, 5), dtype=np.float64)
        for r in range(2):
            for f in range(2):
                for p in range(2):
                    for e in range(2):
                        if e == 1:
                            row = [0.01, 0.02, 0.03, 0.06, 0.88]
                        elif p == 1:
                            row = [0.02, 0.02, 0.06, 0.87, 0.03]
                        elif f == 1:
                            row = [0.02, 0.05, 0.86, 0.05, 0.02]
                        elif r == 1:
                            row = [0.04, 0.88, 0.05, 0.02, 0.01]
                        else:
                            row = [0.95, 0.02, 0.01, 0.01, 0.01]
                        stage_tab[r, f, p, e] = row
        stage_tab = _norm(stage_tab)

        initial_cpts: Dict[str, CPT] = {
            "Time_Regime": CPT("Time_Regime", (), tuple(time_s), (), _norm([0.55, 0.45])),
            "Scheduled_Maintenance_Cron": CPT("Scheduled_Maintenance_Cron", (), tuple(bool_s), (), _norm([0.85, 0.15])),
            "Routine_Mail_Load": CPT("Routine_Mail_Load", (), tuple(bool_s), (), _norm([0.70, 0.30])),
            "Recon_Discovery_TA0043": CPT(
                "Recon_Discovery_TA0043",
                ("Time_Regime",),
                tuple(bool_s),
                (tuple(time_s),),
                _norm([[0.90, 0.10], [0.84, 0.16]]),
            ),
            "Web_Foothold_TA0001": CPT("Web_Foothold_TA0001", (), tuple(bool_s), (), _norm([0.94, 0.06])),
            "Cred_PrivEsc_TA0006_0004": CPT("Cred_PrivEsc_TA0006_0004", (), tuple(bool_s), (), _norm([0.90, 0.10])),
            "Exfil_Impact_TA0010_0040": CPT(
                "Exfil_Impact_TA0010_0040",
                ("Time_Regime",),
                tuple(bool_s),
                (tuple(time_s),),
                _norm([[0.88, 0.12], [0.86, 0.14]]),
            ),
            "KillChain_Stage": CPT(
                "KillChain_Stage",
                ("Recon_Discovery_TA0043", "Web_Foothold_TA0001", "Cred_PrivEsc_TA0006_0004", "Exfil_Impact_TA0010_0040"),
                tuple(stage_s),
                (tuple(bool_s),) * 4,
                stage_tab,
            ),
            "Web_Scan_Burst": CPT(
                "Web_Scan_Burst",
                ("Recon_Discovery_TA0043",),
                tuple(tri_s),
                (tuple(bool_s),),
                _norm([[0.94, 0.05, 0.01], [0.22, 0.30, 0.48]]),
            ),
            "Net_Service_Probe": CPT(
                "Net_Service_Probe",
                ("Recon_Discovery_TA0043",),
                tuple(tri_s),
                (tuple(bool_s),),
                _norm([[0.93, 0.05, 0.02], [0.30, 0.35, 0.35]]),
            ),
            "HTTP_Entropy_Anomaly": CPT(
                "HTTP_Entropy_Anomaly",
                ("Web_Foothold_TA0001", "Cred_PrivEsc_TA0006_0004"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.96, 0.03, 0.01], [0.65, 0.22, 0.13]],
                    [[0.18, 0.32, 0.50], [0.12, 0.30, 0.58]],
                ]),
            ),
            "Suricata_Proto_Alert": CPT(
                "Suricata_Proto_Alert",
                ("Web_Foothold_TA0001", "Exfil_Impact_TA0010_0040", "Routine_Mail_Load"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s), tuple(bool_s)),
                _norm([
                    [
                        [[0.88, 0.09, 0.03], [0.42, 0.40, 0.18]],
                        [[0.22, 0.38, 0.40], [0.15, 0.38, 0.47]],
                    ],
                    [
                        [[0.30, 0.42, 0.28], [0.22, 0.44, 0.34]],
                        [[0.12, 0.35, 0.53], [0.10, 0.33, 0.57]],
                    ],
                ]),
            ),
            # V-Collider: Host_Auth_Priv_Anomaly | Cred_PrivEsc, Scheduled_Maintenance_Cron
            "Host_Auth_Priv_Anomaly": CPT(
                "Host_Auth_Priv_Anomaly",
                ("Cred_PrivEsc_TA0006_0004", "Scheduled_Maintenance_Cron"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.94, 0.05, 0.01], [0.35, 0.45, 0.20]],
                    [[0.28, 0.34, 0.38], [0.20, 0.35, 0.45]],
                ]),
            ),
            # V-Collider: Host_CPU_Audit_Anomaly | Cred_PrivEsc, Exfil_Impact, Scheduled_Maintenance_Cron
            "Host_CPU_Audit_Anomaly": CPT(
                "Host_CPU_Audit_Anomaly",
                ("Cred_PrivEsc_TA0006_0004", "Exfil_Impact_TA0010_0040", "Scheduled_Maintenance_Cron"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s), tuple(bool_s)),
                _norm([
                    [
                        [[0.95, 0.04, 0.01], [0.38, 0.44, 0.18]],
                        [[0.45, 0.32, 0.23], [0.30, 0.40, 0.30]],
                    ],
                    [
                        [[0.32, 0.33, 0.35], [0.25, 0.35, 0.40]],
                        [[0.18, 0.34, 0.48], [0.15, 0.35, 0.50]],
                    ],
                ]),
            ),
            # V-Collider: DNS_Exfil_Burst | Exfil_Impact, Routine_Mail_Load
            "DNS_Exfil_Burst": CPT(
                "DNS_Exfil_Burst",
                ("Exfil_Impact_TA0010_0040", "Routine_Mail_Load"),
                tuple(tri_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.95, 0.04, 0.01], [0.45, 0.40, 0.15]],
                    [[0.18, 0.34, 0.48], [0.14, 0.34, 0.52]],
                ]),
            ),
        }

        transition_cpts: Dict[str, CPT] = {
            "Recon_Discovery_TA0043": CPT(
                "Recon_Discovery_TA0043",
                ("Recon_Discovery_TA0043_prev",),
                tuple(bool_s),
                (tuple(bool_s),),
                _norm([[0.94, 0.06], [0.16, 0.84]]),
            ),
            "Web_Foothold_TA0001": CPT(
                "Web_Foothold_TA0001",
                ("Web_Foothold_TA0001_prev", "Recon_Discovery_TA0043_prev"),
                tuple(bool_s),
                (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.98, 0.02], [0.74, 0.26]],
                    [[0.25, 0.75], [0.18, 0.82]],
                ]),
            ),
            "Cred_PrivEsc_TA0006_0004": CPT(
                "Cred_PrivEsc_TA0006_0004",
                ("Cred_PrivEsc_TA0006_prev_placeholder",),  # replaced cleanly below
                tuple(bool_s),
                (tuple(bool_s),),
                _norm([[0.96, 0.04], [0.15, 0.85]]),
            ),
        }
        # Exact parent names matching `<node>_prev` convention in TwoSliceDBN
        transition_cpts["Cred_PrivEsc_TA0006_0004"] = CPT(
            "Cred_PrivEsc_TA0006_0004",
            ("Cred_PrivEsc_TA0006_0004_prev", "Web_Foothold_TA0001_prev"),
            tuple(bool_s),
            (tuple(bool_s), tuple(bool_s)),
            _norm([
                [[0.98, 0.02], [0.62, 0.38]],
                [[0.12, 0.88], [0.10, 0.90]],
            ]),
        )
        transition_cpts["Exfil_Impact_TA0010_0040"] = CPT(
            "Exfil_Impact_TA0010_0040",
            ("Exfil_Impact_TA0010_0040_prev", "Cred_PrivEsc_TA0006_0004_prev"),
            tuple(bool_s),
            (tuple(bool_s), tuple(bool_s)),
            _norm([
                [[0.97, 0.03], [0.80, 0.20]],
                [[0.10, 0.90], [0.08, 0.92]],
            ]),
        )

        return TwoSliceDBN(
            nodes=nodes,
            intra_edges=intra_edges,
            inter_edges=inter_edges,
            initial_cpts=initial_cpts,
            transition_cpts=transition_cpts,
        )

    def build_evidence_corpus(self) -> EvidenceCorpus:
        return build_full_mitre_cyber_corpus(
            domain_kind="ait_ads",
            stix_path=self.stix_path,
            ollama=self.ollama,
        )

    def counterfactual_suite(self) -> List[CounterfactualCase]:
        """Controlled counterfactual & Explaining Away benchmark cases for enterprise SOC."""
        return [
            CounterfactualCase(
                case_id="ait_cf_01_ea_cron_privesc",
                description="Scheduled_Maintenance_Cron=True explains away Elevated Host_Auth_Priv_Anomaly & Host_CPU_Audit_Anomaly, suppressing Cred_PrivEsc_TA0006_0004.",
                base_context=StructuredContext(
                    entity_id="CF_AIT_1",
                    t=1,
                    observations={
                        "Web_Scan_Burst": "Normal",
                        "Net_Service_Probe": "Normal",
                        "HTTP_Entropy_Anomaly": "Normal",
                        "Suricata_Proto_Alert": "Normal",
                        "Host_Auth_Priv_Anomaly": "Elevated",
                        "Host_CPU_Audit_Anomaly": "Elevated",
                        "DNS_Exfil_Burst": "Normal",
                    },
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={
                        "Host_Auth_Priv_Anomaly_raw": 2.0,
                        "Host_CPU_Audit_Anomaly_raw": 2.0,
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_AIT_1",
                    t=1,
                    observations={
                        "Web_Scan_Burst": "Normal",
                        "Net_Service_Probe": "Normal",
                        "HTTP_Entropy_Anomaly": "Normal",
                        "Suricata_Proto_Alert": "Normal",
                        "Host_Auth_Priv_Anomaly": "Elevated",
                        "Host_CPU_Audit_Anomaly": "Elevated",
                        "DNS_Exfil_Burst": "Normal",
                    },
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Scheduled_Maintenance_Cron": "True",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={
                        "Host_Auth_Priv_Anomaly_raw": 2.0,
                        "Host_CPU_Audit_Anomaly_raw": 2.0,
                    },
                ),
                target_cause="Cred_PrivEsc_TA0006_0004",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="ait_cf_02_ea_mail_dns",
                description="Routine_Mail_Load=True explains away Elevated Suricata_Proto_Alert & DNS_Exfil_Burst, suppressing Exfil_Impact_TA0010_0040.",
                base_context=StructuredContext(
                    entity_id="CF_AIT_2",
                    t=1,
                    observations={
                        "Web_Scan_Burst": "Normal",
                        "HTTP_Entropy_Anomaly": "Normal",
                        "Suricata_Proto_Alert": "Elevated",
                        "DNS_Exfil_Burst": "Elevated",
                    },
                    context_meta={
                        "Time_Regime": "Business_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={
                        "Suricata_Proto_Alert_raw": 4.0,
                        "DNS_Exfil_Burst_raw": 1.5,
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_AIT_2",
                    t=1,
                    observations={
                        "Web_Scan_Burst": "Normal",
                        "HTTP_Entropy_Anomaly": "Normal",
                        "Suricata_Proto_Alert": "Elevated",
                        "DNS_Exfil_Burst": "Elevated",
                    },
                    context_meta={
                        "Time_Regime": "Business_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "True",
                    },
                    raw_features={
                        "Suricata_Proto_Alert_raw": 4.0,
                        "DNS_Exfil_Burst_raw": 1.5,
                    },
                ),
                target_cause="Exfil_Impact_TA0010_0040",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="ait_cf_03_resp_webshell_entropy",
                description="Critical HTTP_Entropy_Anomaly increases Web_Foothold_TA0001 posterior.",
                base_context=StructuredContext(
                    entity_id="CF_AIT_3",
                    t=1,
                    observations={"HTTP_Entropy_Anomaly": "Normal", "Suricata_Proto_Alert": "Normal"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={"HTTP_Entropy_Anomaly_raw": 0.0},
                ),
                modified_context=StructuredContext(
                    entity_id="CF_AIT_3",
                    t=1,
                    observations={"HTTP_Entropy_Anomaly": "Critical", "Suricata_Proto_Alert": "Elevated"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={"HTTP_Entropy_Anomaly_raw": 8.0, "Suricata_Proto_Alert_raw": 3.0},
                ),
                target_cause="Web_Foothold_TA0001",
                expected_direction="increase",
                is_explaining_away=False,
            ),
            CounterfactualCase(
                case_id="ait_cf_04_resp_web_recon",
                description="Critical Web_Scan_Burst & Net_Service_Probe increase Recon_Discovery_TA0043 posterior.",
                base_context=StructuredContext(
                    entity_id="CF_AIT_4",
                    t=1,
                    observations={"Web_Scan_Burst": "Normal", "Net_Service_Probe": "Normal"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={"Web_Scan_Burst_raw": 0.0, "Net_Service_Probe_raw": 0.0},
                ),
                modified_context=StructuredContext(
                    entity_id="CF_AIT_4",
                    t=1,
                    observations={"Web_Scan_Burst": "Critical", "Net_Service_Probe": "Critical"},
                    context_meta={
                        "Time_Regime": "Off_Hours",
                        "Scheduled_Maintenance_Cron": "False",
                        "Routine_Mail_Load": "False",
                    },
                    raw_features={"Web_Scan_Burst_raw": 45.0, "Net_Service_Probe_raw": 12.0},
                ),
                target_cause="Recon_Discovery_TA0043",
                expected_direction="increase",
                is_explaining_away=False,
            ),
        ]

    def load_real_splits(self) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        return load_ait_ads_splits(ait_dir=self.ait_dir)

    def generate_synthetic_splits(
        self, n_entities: int = 60, seed: int = 42
    ) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        if (self.ait_dir / "labels.csv").exists():
            return self.load_real_splits()
        raise FileNotFoundError(
            f"Real AIT-ADS dataset not found in {self.ait_dir}. Run `python scripts/download_cyber_data.py`."
        )

    def df_to_sequences(
        self,
        df: pd.DataFrame,
        discretizer: LeakageFreeDiscretizer,
    ) -> Dict[str, Dict]:
        raw_to_obs = {
            "Web_Scan_Burst_raw": "Web_Scan_Burst",
            "Net_Service_Probe_raw": "Net_Service_Probe",
            "HTTP_Entropy_Anomaly_raw": "HTTP_Entropy_Anomaly",
            "Suricata_Proto_Alert_raw": "Suricata_Proto_Alert",
            "Host_Auth_Priv_Anomaly_raw": "Host_Auth_Priv_Anomaly",
            "Host_CPU_Audit_Anomaly_raw": "Host_CPU_Audit_Anomaly",
            "DNS_Exfil_Burst_raw": "DNS_Exfil_Burst",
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
                    "Scheduled_Maintenance_Cron": str(row_d["Scheduled_Maintenance_Cron"]),
                    "Routine_Mail_Load": str(row_d["Routine_Mail_Load"]),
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
                targets.append(str(row_d["KillChain_Stage"]))
                dom_root = str(row_d.get("gt_root", "Benign"))
                gt_paths.append([dom_root, "KillChain_Stage"] if dom_root != "Benign" else [])
                all_r_str = str(row_d.get("gt_all_roots", ""))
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
