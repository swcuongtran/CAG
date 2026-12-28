"""Structured MITRE ATT&CK Enterprise + CWE Evidence Corpus for Domain 2."""

from __future__ import annotations

from pathlib import Path
from typing import Optional

from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


def build_cyber_corpus(mitre_stix_path: Optional[str | Path] = None) -> EvidenceCorpus:
    """Build curated MITRE ATT&CK + CWE corpus, optionally enriched with full STIX 2.1 JSON."""
    docs = [
        EvidenceDocument(
            doc_id="mitre_ta0043_t1046",
            title="TA0043 Reconnaissance / T1046 Network Service Discovery (PortScan)",
            source="MITRE ATT&CK Enterprise v15",
            reference_id="MITRE-TA0043-T1046",
            content=(
                "Adversaries attempt to get a listing of services running on remote hosts via port "
                "scanning. Telemetry exhibits a sharp spike in unique destination ports per host window "
                "and elevated incomplete SYN/RST handshakes. Scheduled vulnerability scans by authorized "
                "administrators can mimic this pattern and must be ruled out using maintenance metadata."
            ),
            nodes=["Recon_TA0043", "Threat_State"],
            edges=["Recon_TA0043->Threat_State", "Recon_TA0043->Unique_DstPorts_Spike"],
            supporting_signals=[
                "Unique_DstPorts_Spike=Elevated",
                "Unique_DstPorts_Spike=Critical",
                "SYN_Incomplete_Ratio=Elevated",
                "SYN_Incomplete_Ratio=Critical",
            ],
            contradicting_signals=["Scheduled_Admin_Activity=True"],
        ),
        EvidenceDocument(
            doc_id="mitre_ta0006_t1110",
            title="TA0006 Credential Access / T1110 Brute Force (FTP/SSH Patator)",
            source="MITRE ATT&CK Enterprise v15 & CWE-307",
            reference_id="MITRE-TA0006-T1110",
            content=(
                "Adversaries use automated credential stuffing or password guessing against exposed "
                "authentication services (SSH port 22, FTP port 21), creating high-frequency short flows "
                "with repetitive payload sizes (CWE-307: Improper Restriction of Excessive Authentication "
                "Attempts). Frequently follows an earlier reconnaissance stage."
            ),
            nodes=["CredAccess_TA0006", "Threat_State"],
            edges=["CredAccess_TA0006->Threat_State", "CredAccess_TA0006->Auth_Short_Flow_Burst"],
            supporting_signals=[
                "Auth_Short_Flow_Burst=Elevated",
                "Auth_Short_Flow_Burst=Critical",
                "Target_Service_Type=Auth_SSH_FTP",
            ],
            contradicting_signals=["Scheduled_Admin_Activity=True"],
        ),
        EvidenceDocument(
            doc_id="mitre_ta0001_t1190",
            title="TA0001 Initial Access / T1190 Exploit Public-Facing Application (Web Attack)",
            source="MITRE ATT&CK Enterprise v15 & CWE-89/CWE-79",
            reference_id="MITRE-TA0001-T1190",
            content=(
                "Adversaries exploit vulnerabilities in Internet-facing web applications via SQL injection "
                "(CWE-89), XSS (CWE-79), or HTTP credential attacks, generating anomalous HTTP request "
                "payload lengths and irregular response ratios targeting Web_HTTP services."
            ),
            nodes=["InitialAccess_TA0001", "Threat_State"],
            edges=["InitialAccess_TA0001->Threat_State", "InitialAccess_TA0001->HTTP_Payload_Anomaly"],
            supporting_signals=[
                "HTTP_Payload_Anomaly=Elevated",
                "HTTP_Payload_Anomaly=Critical",
                "Target_Service_Type=Web_HTTP",
            ],
            contradicting_signals=["Scheduled_Admin_Activity=True"],
        ),
        EvidenceDocument(
            doc_id="mitre_ta0011_t1071",
            title="TA0011 Command and Control / T1071 Application Layer Protocol (Botnet/Infiltration)",
            source="MITRE ATT&CK Enterprise v15",
            reference_id="MITRE-TA0011-T1071",
            content=(
                "Compromised hosts establish outbound Command-and-Control channels using periodic "
                "beaconing intervals over HTTP/HTTPS or DNS, especially anomalous during Off_Hours "
                "following Initial Access or Lateral Movement."
            ),
            nodes=["C2_TA0011", "Threat_State"],
            edges=["C2_TA0011->Threat_State", "C2_TA0011->Periodic_Beacon_Score"],
            supporting_signals=[
                "Periodic_Beacon_Score=Elevated",
                "Periodic_Beacon_Score=Critical",
                "Time_Regime=Off_Hours",
            ],
            contradicting_signals=[],
        ),
        EvidenceDocument(
            doc_id="mitre_ta0040_t1498",
            title="TA0040 Impact / T1498 & T1499 Network/Endpoint Denial of Service (DoS/DDoS)",
            source="MITRE ATT&CK Enterprise v15 & CWE-400",
            reference_id="MITRE-TA0040-T1498",
            content=(
                "Volumetric or application-layer DoS/DDoS attacks (Hulk, GoldenEye, Slowloris, LOIC) "
                "exhaust server sockets and bandwidth (CWE-400), producing abrupt flow-rate bursts and "
                "incomplete TCP handshakes. Legitimate peak business load tests or scheduled stress tests "
                "must be factored in to avoid false-positive service-impact escalations."
            ),
            nodes=["Impact_DoS_TA0040", "Threat_State"],
            edges=["Impact_DoS_TA0040->Threat_State", "Impact_DoS_TA0040->Flow_Rate_Burst"],
            supporting_signals=[
                "Flow_Rate_Burst=Elevated",
                "Flow_Rate_Burst=Critical",
                "SYN_Incomplete_Ratio=Elevated",
                "SYN_Incomplete_Ratio=Critical",
            ],
            contradicting_signals=["Scheduled_Admin_Activity=True"],
        ),
        EvidenceDocument(
            doc_id="soc_admin_baseline_01",
            title="Authorized Vulnerability Scanning & Load Testing Explaining-Away Policy",
            source="NIST SP 800-94 / Enterprise SOC Triage Runbook",
            reference_id="NIST-SP800-94-TRIAGE",
            content=(
                "When Scheduled_Admin_Activity is active (approved vulnerability scan, patch rollout, "
                "or stress test), bursts in destination port counts, authentication probes, or flow rates "
                "are partially or fully explained away by benign administrative operations rather than "
                "hostile adversary activity."
            ),
            nodes=["Scheduled_Admin_Activity", "Recon_TA0043", "Impact_DoS_TA0040", "CredAccess_TA0006"],
            edges=[
                "Scheduled_Admin_Activity->Unique_DstPorts_Spike",
                "Scheduled_Admin_Activity->Flow_Rate_Burst",
                "Scheduled_Admin_Activity->Auth_Short_Flow_Burst",
            ],
            supporting_signals=["Scheduled_Admin_Activity=True"],
            contradicting_signals=[],
        ),
    ]

    corpus = EvidenceCorpus(docs)
    if mitre_stix_path is not None and Path(mitre_stix_path).exists():
        stix_corpus = EvidenceCorpus.from_mitre_stix_json(mitre_stix_path)
        for d in stix_corpus.documents:
            corpus.add(d)
    return corpus
