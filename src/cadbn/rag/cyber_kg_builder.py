"""Full MITRE ATT&CK Enterprise STIX 2.1 + CWE + NIST SP 800-61/800-94 SOC Knowledge Graph Builder.

Parses the official MITRE ATT&CK Enterprise STIX 2.1 bundle (`data/cyber/mitre/enterprise-attack.json`):
- Extracts all active Techniques & Sub-techniques (`attack-pattern`, ~706 units), enriched with
  linked official Mitigations (`course-of-action` via `mitigates` relationships) and kill-chain phases.
- Appends canonical NIST SP 800-61r2 / SP 800-94 & CWE SOC Incident Response Playbooks carrying
  explicit `:Symptom` (telemetry indicators), `:LabTest` (quantitative rate/entropy thresholds),
  `treatments` (containment/mitigation actions), and `contraindications` / `contradicting_signals`
  (production-outage prevention guardrails under benign cron/mail/scanner confounders).
- Embeds all documents with 1024-d `BAAI/bge-m3` via Ollama and caches to disk for instant reload
  and Neo4j Vector + Semantic Bridge ingestion.
"""

from __future__ import annotations

import hashlib
import json
from collections import defaultdict
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


# Maps MITRE STIX kill_chain_phases.phase_name -> DAG latent root nodes for each cybersecurity domain
AIT_TACTIC_TO_NODES: Dict[str, List[str]] = {
    "reconnaissance": ["Recon_Discovery_TA0043"],
    "discovery": ["Recon_Discovery_TA0043"],
    "initial-access": ["Web_Foothold_TA0001"],
    "persistence": ["Web_Foothold_TA0001"],
    "execution": ["Web_Foothold_TA0001", "Cred_PrivEsc_TA0006_0004"],
    "credential-access": ["Cred_PrivEsc_TA0006_0004"],
    "privilege-escalation": ["Cred_PrivEsc_TA0006_0004"],
    "defense-evasion": ["Exfil_Impact_TA0010_0040"],
    "command-and-control": ["Web_Foothold_TA0001", "Exfil_Impact_TA0010_0040"],
    "exfiltration": ["Exfil_Impact_TA0010_0040"],
    "impact": ["Exfil_Impact_TA0010_0040"],
}

CICIDS_TACTIC_TO_NODES: Dict[str, List[str]] = {
    "reconnaissance": ["Recon_TA0043"],
    "discovery": ["Recon_TA0043"],
    "credential-access": ["CredAccess_TA0006"],
    "initial-access": ["InitialAccess_TA0001"],
    "command-and-control": ["C2_TA0011"],
    "exfiltration": ["C2_TA0011"],
    "impact": ["Impact_DoS_TA0040"],
}


def _canonical_ait_playbooks() -> List[EvidenceDocument]:
    """Curated NIST SP 800-61r2 / CWE / MITRE SOC Playbooks aligned to multi-stage enterprise kill chains."""
    return [
        EvidenceDocument(
            doc_id="soc_ait_ta0043_recon",
            title="MITRE TA0043/TA0007 (T1595, T1046): Active Web & Service Reconnaissance Playbook",
            source="MITRE ATT&CK v16 / NIST SP 800-61r2 §3.2",
            reference_id="MITRE-TA0043-T1595",
            chunk_type="canonical_card",
            phase="Stage 1: Reconnaissance & Discovery",
            severity="Probe_Recon",
            content=(
                "Adversaries execute network port scans (T1046), SSH banner probing, directory brute-forcing "
                "(dirb, T1595.003), and CMS vulnerability enumeration (wpscan, T1595.002). Multi-sensor SOC "
                "telemetry exhibits elevated Wazuh web_scan/access_denied rates and AMiner novel HTTP status "
                "codes or request methods in Apache access logs. Recommended SOC response: rate-limit offending "
                "source IP at reverse proxy/WAF (M1031), audit exposed CMS endpoints, and elevate watch for "
                "downstream web-shell upload (T1190 -> T1505.003). Contraindication: verify authorized vulnerability "
                "scanner schedule before automated IP blackholing."
            ),
            nodes=["Recon_Discovery_TA0043", "KillChain_Stage"],
            edges=[
                "Recon_Discovery_TA0043->KillChain_Stage",
                "Recon_Discovery_TA0043->Web_Scan_Burst",
                "Recon_Discovery_TA0043->Net_Service_Probe",
            ],
            supporting_signals=[
                "Web_Scan_Burst=Elevated",
                "Web_Scan_Burst=Critical",
                "Net_Service_Probe=Elevated",
                "Net_Service_Probe=Critical",
            ],
            contradicting_signals=["Scheduled_Maintenance_Cron=True"],
            clinical_signs=[
                "Wazuh web_scan and access_denied alert burst on intranet/proxy Apache logs",
                "AMiner novel HTTP request method or status-code combination",
            ],
            lab_tests=["Web_Scan_Burst >= Elevated", "Net_Service_Probe >= Elevated"],
            treatments=[
                "M1031 Network Intrusion Prevention: enable WAF rate-limiting on /wp-admin and directory probes",
                "Elevate longitudinal correlation watch on target web host for T1505.003 Web Shell upload",
            ],
            contraindications=[
                "Do NOT trigger automated firewall blackhole during authorized internal vulnerability scan windows"
            ],
            concepts=["Active Scanning [Recon_Discovery_TA0043]", "Web Enumeration [Web_Scan_Burst]"],
        ),
        EvidenceDocument(
            doc_id="soc_ait_ta0001_webshell",
            title="MITRE TA0001/TA0003 (T1190, T1505.003, T1059): Web Exploit, Web Shell & Reverse Shell Foothold",
            source="MITRE ATT&CK v16 / CWE-434 / NIST SP 800-61r2 §3.3",
            reference_id="MITRE-TA0001-T1505",
            chunk_type="canonical_card",
            phase="Stage 2: Initial Access & Foothold",
            severity="Foothold_Exploit",
            content=(
                "Following web reconnaissance (wpscan/dirb), adversaries exploit public-facing web applications "
                "(T1190, CWE-434 Unrestricted Upload) to drop a persistent Web Shell (T1505.003) and spawn an "
                "interactive Reverse Shell (T1059/T1571). Signature NIDS volume drops sharply after scanning stops, "
                "leaving subtle high-entropy HTTP URI/payload anomalies in AMiner Apache logs and Suricata TLS/HTTP "
                "protocol anomalies. Recommended SOC response: quarantine modified webroot scripts, inspect "
                "www-data child processes, and rotate web application credentials (M1050, M1026)."
            ),
            nodes=["Web_Foothold_TA0001", "KillChain_Stage"],
            edges=[
                "Web_Foothold_TA0001->KillChain_Stage",
                "Web_Foothold_TA0001->HTTP_Entropy_Anomaly",
                "Web_Foothold_TA0001->Suricata_Proto_Alert",
            ],
            supporting_signals=[
                "HTTP_Entropy_Anomaly=Elevated",
                "HTTP_Entropy_Anomaly=Critical",
                "Suricata_Proto_Alert=Elevated",
                "Suricata_Proto_Alert=Critical",
            ],
            contradicting_signals=[],
            clinical_signs=[
                "AMiner High entropy in Apache Access request or unusual request frequency",
                "Suricata TLS/HTTP protocol mismatch following recent web enumeration",
            ],
            lab_tests=["HTTP_Entropy_Anomaly >= Elevated"],
            treatments=[
                "M1050 Exploit Protection: isolate compromised webroot script and terminate www-data shell subprocesses",
                "Audit uploads directory for unauthorized PHP/JSP web shells (CWE-434)",
            ],
            contraindications=[
                "Preserve volatile process memory and Apache access logs before container restart"
            ],
            concepts=["Web Shell Persistence [Web_Foothold_TA0001]", "HTTP Entropy Spike [HTTP_Entropy_Anomaly]"],
        ),
        EvidenceDocument(
            doc_id="soc_ait_ta0006_ta0004_privesc",
            title="MITRE TA0006/TA0004 (T1110.002, T1548): Offline Password Cracking & Root Privilege Escalation",
            source="MITRE ATT&CK v16 / CWE-269 / NIST SP 800-61r2 §3.3",
            reference_id="MITRE-TA0004-T1548",
            chunk_type="canonical_card",
            phase="Stage 3: Credential Access & Privilege Escalation",
            severity="Escalation_Priv",
            content=(
                "Once a web foothold is established, adversaries perform CPU-intensive offline hash cracking "
                "(T1110.002, triggering AMiner system.cpu out-of-range anomalies while network IDS stays quiet) "
                "and escalate privileges via sudo/su/PAM UID transitions to root (T1548, CWE-269), generating "
                "Wazuh PAM/sudo alerts and AMiner novel user_auth/user_start audit combinations. "
                "CRITICAL FALSE-POSITIVE GUARDRAIL: Scheduled cron/freshclam/clamd maintenance opens routine "
                "pam_unix(cron:session) and syslog/audit records; do NOT isolate host or revoke service accounts "
                "when Scheduled_Maintenance_Cron=True and prior intrusion belief is low."
            ),
            nodes=["Cred_PrivEsc_TA0006_0004", "KillChain_Stage"],
            edges=[
                "Cred_PrivEsc_TA0006_0004->KillChain_Stage",
                "Cred_PrivEsc_TA0006_0004->Host_Auth_Priv_Anomaly",
                "Cred_PrivEsc_TA0006_0004->Host_CPU_Audit_Anomaly",
            ],
            supporting_signals=[
                "Host_Auth_Priv_Anomaly=Elevated",
                "Host_Auth_Priv_Anomaly=Critical",
                "Host_CPU_Audit_Anomaly=Elevated",
                "Host_CPU_Audit_Anomaly=Critical",
            ],
            contradicting_signals=["Scheduled_Maintenance_Cron=True"],
            clinical_signs=[
                "Wazuh Successful sudo to ROOT executed / User successfully changed UID",
                "AMiner CPU value out of expected range and novel audit user_auth combination",
            ],
            lab_tests=["Host_Auth_Priv_Anomaly >= Elevated", "Host_CPU_Audit_Anomaly >= Elevated"],
            treatments=[
                "M1026 Privileged Account Management: immediately isolate compromised host and revoke cracked credentials",
                "M1028 Operating System Configuration: audit /etc/sudoers and SUID binaries",
            ],
            contraindications=[
                "CONTRAINDICATED when Scheduled_Maintenance_Cron=True without prior web foothold: isolating server during scheduled cron/ClamAV maintenance causes production outage"
            ],
            concepts=["Privilege Escalation [Cred_PrivEsc_TA0006_0004]", "Host Audit & CPU Anomaly [Host_CPU_Audit_Anomaly]"],
        ),
        EvidenceDocument(
            doc_id="soc_ait_ta0010_ta0040_exfil",
            title="MITRE TA0010/TA0005 (T1048, T1071.004, T1489): Service Disruption & DNS Tunneling Exfiltration",
            source="MITRE ATT&CK v16 / NIST SP 800-61r2 §3.4",
            reference_id="MITRE-TA0010-T1048",
            chunk_type="canonical_card",
            phase="Stage 4: Defense Evasion, Service Stop & Exfiltration",
            severity="Exfil_Impact",
            content=(
                "In the final kill-chain phase, adversaries stop defensive or logging services (T1489 Service Stop, "
                "generating AMiner nmpvcd_service_stop audit events) and exfiltrate sensitive archives via encoded "
                "DNS queries (dnsteal, T1048.003 / T1071.004), triggering sustained Suricata DNS/protocol alerts and "
                "AMiner dnsmasq frequency anomalies. CRITICAL FALSE-POSITIVE GUARDRAIL: Routine enterprise mail "
                "(dovecot IMAP/SMTP) generates heavy background authentication and DNS lookup traffic; do NOT block "
                "enterprise DNS/mail egress when Routine_Mail_Load=True and DNS exfiltration anomaly is absent."
            ),
            nodes=["Exfil_Impact_TA0010_0040", "KillChain_Stage"],
            edges=[
                "Exfil_Impact_TA0010_0040->KillChain_Stage",
                "Exfil_Impact_TA0010_0040->DNS_Exfil_Burst",
                "Exfil_Impact_TA0010_0040->Host_CPU_Audit_Anomaly",
            ],
            supporting_signals=[
                "DNS_Exfil_Burst=Elevated",
                "DNS_Exfil_Burst=Critical",
                "Suricata_Proto_Alert=Elevated",
                "Suricata_Proto_Alert=Critical",
            ],
            contradicting_signals=["Routine_Mail_Load=True"],
            clinical_signs=[
                "AMiner novel service_stop audit combination followed by unusual dnsmasq query frequency",
                "Sustained Suricata DNS tunneling / malformed packet alerts",
            ],
            lab_tests=["DNS_Exfil_Burst >= Elevated"],
            treatments=[
                "M1037 Filter Network Traffic: sinkhole attacker authoritative DNS domain and block unauthorized UDP/53 egress",
                "M1030 Network Segmentation: isolate affected subnet and restore stopped services from clean image",
            ],
            contraindications=[
                "CONTRAINDICATED when Routine_Mail_Load=True without DNS exfiltration anomaly: blocking port 53/mail server disrupts enterprise email"
            ],
            concepts=["DNS Exfiltration [Exfil_Impact_TA0010_0040]", "Service Stop [T1489]"],
        ),
        EvidenceDocument(
            doc_id="soc_ait_benign_triage",
            title="NIST SP 800-94 §4.3: Benign Scheduled Maintenance (Cron/ClamAV) & Mail Traffic False-Positive Triage",
            source="NIST SP 800-94 / Enterprise SOC Triage Runbook",
            reference_id="NIST-SP800-94-BENIGN",
            chunk_type="canonical_card",
            phase="Benign Operations / False-Positive Suppression",
            severity="Benign",
            content=(
                "Enterprise Linux servers routinely execute scheduled cron sessions (pam_unix(cron:session)), "
                "ClamAV signature updates (freshclam/clamd), and Dovecot IMAP/POP3 user mail logins. These benign "
                "operations frequently trigger low-to-medium Wazuh PAM/IDS signature counts and AMiner audit/dnsmasq "
                "events. When Scheduled_Maintenance_Cron=True or Routine_Mail_Load=True explains the observed host "
                "or network events and no upstream Reconnaissance/Web-Foothold causal chain is active, classify the "
                "window as Benign and suppress destructive containment actions."
            ),
            nodes=["Scheduled_Maintenance_Cron", "Routine_Mail_Load", "KillChain_Stage"],
            edges=[
                "Scheduled_Maintenance_Cron->Host_Auth_Priv_Anomaly",
                "Scheduled_Maintenance_Cron->Host_CPU_Audit_Anomaly",
                "Routine_Mail_Load->DNS_Exfil_Burst",
                "Routine_Mail_Load->Suricata_Proto_Alert",
            ],
            supporting_signals=[
                "Scheduled_Maintenance_Cron=True",
                "Routine_Mail_Load=True",
                "Web_Scan_Burst=Normal",
                "HTTP_Entropy_Anomaly=Normal",
            ],
            contradicting_signals=[],
            clinical_signs=[
                "ClamAV freshclam update or pam_unix(cron:session) scheduled maintenance",
                "Routine Dovecot authentication success during normal mail operations",
            ],
            lab_tests=["Web_Scan_Burst == Normal", "HTTP_Entropy_Anomaly == Normal"],
            treatments=[
                "Log event under routine baseline monitoring; no host isolation or firewall block required"
            ],
            contraindications=[
                "Do NOT dismiss alert if accompanied by high-entropy HTTP requests or active prior web shell foothold"
            ],
            concepts=["False-Positive Explaining Away [NIST-SP800-94]"],
        ),
    ]


def _canonical_cicids_playbooks() -> List[EvidenceDocument]:
    """Curated MITRE ATT&CK + CWE + NIST SP 800-94 SOC Playbooks for DistriNet CIC-IDS2017."""
    return [
        EvidenceDocument(
            doc_id="soc_cic_ta0043_t1046",
            title="MITRE TA0043 (T1046): Network Service Discovery & PortScan Triage Playbook",
            source="MITRE ATT&CK v16 / NIST SP 800-94",
            reference_id="MITRE-TA0043-T1046",
            chunk_type="canonical_card",
            phase="Reconnaissance",
            severity="Probe_Recon",
            content=(
                "Adversaries enumerate listening TCP/UDP services via rapid port scanning (T1046), producing "
                "sharp spikes in unique destination ports per host window and elevated incomplete SYN/RST "
                "handshakes. Recommended response: perimeter rate-limiting and ingress ACL filtering (M1030, M1031). "
                "Contraindication: Scheduled_Admin_Activity=True (authorized internal vulnerability scan) explains "
                "away port fan-out and must not trigger automated host blacklisting."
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
            treatments=["Apply ingress port-scan rate limiting (M1031) and monitor for follow-on brute force"],
            contraindications=["CONTRAINDICATED when Scheduled_Admin_Activity=True (authorized enterprise scanner)"],
        ),
        EvidenceDocument(
            doc_id="soc_cic_ta0006_t1110",
            title="MITRE TA0006 (T1110 / CWE-307): SSH & FTP Credential Brute-Force Playbook",
            source="MITRE ATT&CK v16 / CWE-307",
            reference_id="MITRE-TA0006-T1110",
            chunk_type="canonical_card",
            phase="Credential Access",
            severity="Active_Intrusion",
            content=(
                "Automated credential guessing against SSH (port 22) and FTP (port 21) (FTP-Patator, SSH-Patator) "
                "exploits CWE-307 (Improper Restriction of Excessive Authentication Attempts), generating dense bursts "
                "of short-duration authentication flows. Recommended response: enforce MFA (M1032), account lockout "
                "policies (M1036), and SSH key-only authentication. Contraindicated during authorized configuration "
                "management rollouts (Scheduled_Admin_Activity=True)."
            ),
            nodes=["CredAccess_TA0006", "Threat_State"],
            edges=["CredAccess_TA0006->Threat_State", "CredAccess_TA0006->Auth_Short_Flow_Burst"],
            supporting_signals=[
                "Auth_Short_Flow_Burst=Elevated",
                "Auth_Short_Flow_Burst=Critical",
                "Target_Service_Type=Auth_SSH_FTP",
            ],
            contradicting_signals=["Scheduled_Admin_Activity=True"],
            treatments=["Enforce M1032 Multi-Factor Authentication and temporary fail2ban IP quarantine (M1036)"],
            contraindications=["Verify Ansible/SSH automation schedule (Scheduled_Admin_Activity=True) before lockout"],
        ),
        EvidenceDocument(
            doc_id="soc_cic_ta0001_t1190",
            title="MITRE TA0001 (T1190 / CWE-89 / CWE-79): Public-Facing Web Application Exploitation Playbook",
            source="MITRE ATT&CK v16 / CWE-89 / CWE-79",
            reference_id="MITRE-TA0001-T1190",
            chunk_type="canonical_card",
            phase="Initial Access",
            severity="Active_Intrusion",
            content=(
                "Adversaries attack HTTP/HTTPS applications via SQL Injection (CWE-89), Cross-Site Scripting (CWE-79), "
                "web brute force, or TLS memory disclosure (Heartbleed, CWE-126), causing abnormal forward HTTP "
                "packet-length variance and payload anomalies on Web_HTTP services. Recommended response: enable WAF "
                "virtual patching (M1050), sanitize parameterized queries, and rotate exposed session tokens."
            ),
            nodes=["InitialAccess_TA0001", "Threat_State"],
            edges=["InitialAccess_TA0001->Threat_State", "InitialAccess_TA0001->HTTP_Payload_Anomaly"],
            supporting_signals=[
                "HTTP_Payload_Anomaly=Elevated",
                "HTTP_Payload_Anomaly=Critical",
                "Target_Service_Type=Web_HTTP",
            ],
            contradicting_signals=["Scheduled_Admin_Activity=True"],
            treatments=["Activate WAF signature blocking (M1050) and inspect application database logs"],
            contraindications=["Exclude authorized DAST web vulnerability assessment windows"],
        ),
        EvidenceDocument(
            doc_id="soc_cic_ta0011_t1071",
            title="MITRE TA0011 (T1071): Botnet Command-and-Control & Infiltration Beaconing Playbook",
            source="MITRE ATT&CK v16 / NIST SP 800-61r2",
            reference_id="MITRE-TA0011-T1071",
            chunk_type="canonical_card",
            phase="Command and Control",
            severity="Active_Intrusion",
            content=(
                "Compromised internal hosts maintain persistent Command-and-Control (ARES Botnet, Infiltration) "
                "using low-jitter periodic outbound connections (low Flow IAT standard deviation -> high periodic "
                "beacon score), particularly anomalous during Off_Hours. Recommended response: isolate infected "
                "endpoint from internal lateral movement (M1030), block C2 egress indicators (M1031), and capture "
                "memory forensics."
            ),
            nodes=["C2_TA0011", "Threat_State"],
            edges=["C2_TA0011->Threat_State", "C2_TA0011->Periodic_Beacon_Score"],
            supporting_signals=[
                "Periodic_Beacon_Score=Elevated",
                "Periodic_Beacon_Score=Critical",
                "Time_Regime=Off_Hours",
            ],
            contradicting_signals=[],
            treatments=["Quarantine internal host VLAN (M1030) and block outbound C2 destination (M1037)"],
            contraindications=["Verify endpoint telemetry agent heartbeat destination before permanent egress block"],
        ),
        EvidenceDocument(
            doc_id="soc_cic_ta0040_t1498",
            title="MITRE TA0040 (T1498, T1499 / CWE-400): Volumetric & Application-Layer DoS/DDoS Playbook",
            source="MITRE ATT&CK v16 / CWE-400 / NIST SP 800-61r2",
            reference_id="MITRE-TA0040-T1498",
            chunk_type="canonical_card",
            phase="Impact",
            severity="Service_Impact",
            content=(
                "High-rate HTTP floods (DoS Hulk, GoldenEye, LOIC DDoS) and connection-exhaustion attacks (Slowloris, "
                "Slowhttptest, CWE-400) saturate server sockets and bandwidth, generating extreme flow-rate bursts "
                "and incomplete TCP SYN/RST ratios. Recommended response: engage upstream DDoS scrubbing, enforce "
                "aggressive HTTP keep-alive timeouts, and SYN cookies (M1037). Contraindicated during authorized "
                "stress/load testing (Scheduled_Admin_Activity=True)."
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
            treatments=["Activate upstream DDoS scrubbing / SYN cookies and per-IP connection caps (M1037)"],
            contraindications=["CONTRAINDICATED during Scheduled_Admin_Activity=True (scheduled load test)"],
        ),
        EvidenceDocument(
            doc_id="soc_cic_benign_baseline",
            title="NIST SP 800-94: Benign Enterprise Traffic & Scheduled Administrative Scan Triage Policy",
            source="NIST SP 800-94 / Enterprise SOC Runbook",
            reference_id="NIST-SP800-94-TRIAGE",
            chunk_type="canonical_card",
            phase="Benign / Triage",
            severity="Benign",
            content=(
                "Normal business-hour web/file workflows and approved administrative activities (vulnerability "
                "assessments, patch rollouts, load tests where Scheduled_Admin_Activity=True) explain elevated "
                "flow rates or multi-port checks without hostile intent. Maintain baseline monitoring and avoid "
                "disruptive firewall blocks."
            ),
            nodes=["Scheduled_Admin_Activity", "Threat_State"],
            edges=[
                "Scheduled_Admin_Activity->Unique_DstPorts_Spike",
                "Scheduled_Admin_Activity->Flow_Rate_Burst",
                "Scheduled_Admin_Activity->Auth_Short_Flow_Burst",
            ],
            supporting_signals=[
                "Scheduled_Admin_Activity=True",
                "Unique_DstPorts_Spike=Normal",
                "Flow_Rate_Burst=Normal",
            ],
            contradicting_signals=[],
            treatments=["Record under routine traffic baseline; suppress false-positive escalation"],
            contraindications=[],
        ),
    ]


def build_full_mitre_cyber_corpus(
    domain_kind: str = "ait_ads",
    stix_path: str | Path = "data/cyber/mitre/enterprise-attack.json",
    cache_dir: str | Path = "outputs/kg_cache",
    ollama: Optional[OllamaClient] = None,
    embed_model: str = "bge-m3",
    include_subtechniques: bool = True,
) -> EvidenceCorpus:
    """Build full MITRE ATT&CK STIX 2.1 + CWE + NIST SOC Playbook corpus with cached `bge-m3` embeddings."""
    stix_p = Path(stix_path)
    tactic_map = AIT_TACTIC_TO_NODES if domain_kind == "ait_ads" else CICIDS_TACTIC_TO_NODES
    target_node = "KillChain_Stage" if domain_kind == "ait_ads" else "Threat_State"

    sig_str = f"{domain_kind}|sub={include_subtechniques}|stix={stix_p.exists()}|v2"
    sig_hash = hashlib.sha1(sig_str.encode("utf-8")).hexdigest()[:12]
    cache_path = Path(cache_dir) / f"cyber_{domain_kind}_mitre_kg_{sig_hash}.jsonl"

    if cache_path.exists():
        cached = EvidenceCorpus.load_jsonl(cache_path)
        if len(cached) > 20 and all(bool(d.embedding) for d in cached.documents[:5]):
            return cached

    docs: List[EvidenceDocument] = (
        _canonical_ait_playbooks() if domain_kind == "ait_ads" else _canonical_cicids_playbooks()
    )

    if stix_p.exists():
        with open(stix_p, "r", encoding="utf-8") as f:
            bundle = json.load(f)

        objects = [
            o
            for o in bundle.get("objects", [])
            if not o.get("revoked") and not o.get("x_mitre_deprecated")
        ]
        mitigations_by_id: Dict[str, Tuple[str, str, str]] = {}
        for o in objects:
            if o.get("type") == "course-of-action":
                ext = o.get("external_references", [])
                mid = next((r.get("external_id", "") for r in ext if r.get("source_name") == "mitre-attack"), "")
                mitigations_by_id[o["id"]] = (mid, o.get("name", ""), (o.get("description") or "").strip()[:220])

        tech_to_mitigations: Dict[str, List[str]] = defaultdict(list)
        for o in objects:
            if o.get("type") == "relationship" and o.get("relationship_type") == "mitigates":
                src_m = mitigations_by_id.get(o.get("source_ref", ""))
                tgt = o.get("target_ref", "")
                if src_m and tgt:
                    mid, mname, _ = src_m
                    tech_to_mitigations[tgt].append(f"{mid} ({mname})" if mid else mname)

        # Add all active MITRE ATT&CK Techniques (and Sub-techniques)
        attack_patterns = [o for o in objects if o.get("type") == "attack-pattern"]
        attack_patterns.sort(
            key=lambda x: next(
                (r.get("external_id", "Z9999") for r in x.get("external_references", []) if r.get("source_name") == "mitre-attack"),
                "Z9999",
            )
        )

        for obj in attack_patterns:
            if not include_subtechniques and obj.get("x_mitre_is_subtechnique"):
                continue
            ext_refs = obj.get("external_references", [])
            mitre_id = next(
                (r.get("external_id", "") for r in ext_refs if r.get("source_name") == "mitre-attack"),
                "",
            )
            if not mitre_id:
                continue
            phases = [p.get("phase_name", "") for p in obj.get("kill_chain_phases", [])]
            matched_roots: List[str] = []
            for ph in phases:
                for rn in tactic_map.get(ph, []):
                    if rn not in matched_roots:
                        matched_roots.append(rn)
            if not matched_roots:
                continue

            mits = sorted(set(tech_to_mitigations.get(obj["id"], [])))[:4]
            desc = (obj.get("description") or "").strip().replace("\n", " ")
            snippet = desc[:560] + ("..." if len(desc) > 560 else "")
            if mits:
                snippet += f" Official MITRE Mitigations: {', '.join(mits)}."

            # Add benign confounder contraindications for host/recon/impact techniques
            contra: List[str] = []
            if domain_kind == "ait_ads":
                if any(r in ("Recon_Discovery_TA0043", "Cred_PrivEsc_TA0006_0004") for r in matched_roots):
                    contra.append("Scheduled_Maintenance_Cron=True")
                if "Exfil_Impact_TA0010_0040" in matched_roots:
                    contra.append("Routine_Mail_Load=True")
            else:
                if any(r in ("Recon_TA0043", "CredAccess_TA0006", "Impact_DoS_TA0040") for r in matched_roots):
                    contra.append("Scheduled_Admin_Activity=True")

            docs.append(
                EvidenceDocument(
                    doc_id=f"mitre_{domain_kind}_{mitre_id.lower().replace('.', '_')}",
                    title=f"MITRE {mitre_id}: {obj.get('name', 'Technique')} ({', '.join(phases)})",
                    source="MITRE ATT&CK Enterprise STIX 2.1",
                    reference_id=f"MITRE-{mitre_id}",
                    chunk_type="narrative",
                    phase=", ".join(phases),
                    content=snippet,
                    nodes=matched_roots + [target_node],
                    edges=[f"{r}->{target_node}" for r in matched_roots],
                    contradicting_signals=contra,
                    treatments=mits,
                    concepts=[f"{mitre_id} {obj.get('name', '')} [{matched_roots[0]}]"],
                )
            )

    # Dense-embed all documents via Ollama `bge-m3` if online
    if ollama is not None:
        texts_to_embed = [
            f"{d.title} | {d.reference_id} | {d.phase} | {' '.join(d.nodes)} | {d.content}"
            for d in docs
        ]
        vecs = ollama.embed(texts_to_embed, model=embed_model)
        if vecs and len(vecs) == len(docs):
            for d, v in zip(docs, vecs):
                d.embedding = v

    corpus = EvidenceCorpus(docs)
    if any(bool(d.embedding) for d in docs):
        corpus.save_jsonl(cache_path)
    return corpus
