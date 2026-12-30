CREATE CONSTRAINT cadbn_dag_uid IF NOT EXISTS FOR (n:DAGNode) REQUIRE n.uid IS UNIQUE;

CREATE CONSTRAINT cadbn_guide_uid IF NOT EXISTS FOR (g:Guideline) REQUIRE g.uid IS UNIQUE;

MERGE (n:DAGNode:Context {uid: 'cyber_ait_ads::Time_Regime'})
SET n.domain = 'cyber_ait_ads', n.name = 'Time_Regime', n.role = 'context', n.states = ['Business_Hours', 'Off_Hours'];

MERGE (n:DAGNode:Context {uid: 'cyber_ait_ads::Scheduled_Maintenance_Cron'})
SET n.domain = 'cyber_ait_ads', n.name = 'Scheduled_Maintenance_Cron', n.role = 'context', n.states = ['False', 'True'];

MERGE (n:DAGNode:Context {uid: 'cyber_ait_ads::Routine_Mail_Load'})
SET n.domain = 'cyber_ait_ads', n.name = 'Routine_Mail_Load', n.role = 'context', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
SET n.domain = 'cyber_ait_ads', n.name = 'Recon_Discovery_TA0043', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
SET n.domain = 'cyber_ait_ads', n.name = 'Web_Foothold_TA0001', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
SET n.domain = 'cyber_ait_ads', n.name = 'Cred_PrivEsc_TA0006_0004', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
SET n.domain = 'cyber_ait_ads', n.name = 'Exfil_Impact_TA0010_0040', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:TargetState {uid: 'cyber_ait_ads::KillChain_Stage'})
SET n.domain = 'cyber_ait_ads', n.name = 'KillChain_Stage', n.role = 'latent_target', n.states = ['Benign', 'Probe_Recon', 'Foothold_Exploit', 'Escalation_Priv', 'Exfil_Impact'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::Web_Scan_Burst'})
SET n.domain = 'cyber_ait_ads', n.name = 'Web_Scan_Burst', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::Net_Service_Probe'})
SET n.domain = 'cyber_ait_ads', n.name = 'Net_Service_Probe', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::HTTP_Entropy_Anomaly'})
SET n.domain = 'cyber_ait_ads', n.name = 'HTTP_Entropy_Anomaly', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::Suricata_Proto_Alert'})
SET n.domain = 'cyber_ait_ads', n.name = 'Suricata_Proto_Alert', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::Host_Auth_Priv_Anomaly'})
SET n.domain = 'cyber_ait_ads', n.name = 'Host_Auth_Priv_Anomaly', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::Host_CPU_Audit_Anomaly'})
SET n.domain = 'cyber_ait_ads', n.name = 'Host_CPU_Audit_Anomaly', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_ait_ads::DNS_Exfil_Burst'})
SET n.domain = 'cyber_ait_ads', n.name = 'DNS_Exfil_Burst', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'}), (v:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'}), (v:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'}), (v:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'}), (v:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Time_Regime'}), (v:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Time_Regime'}), (v:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'}), (v:DAGNode {uid: 'cyber_ait_ads::Web_Scan_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'}), (v:DAGNode {uid: 'cyber_ait_ads::Net_Service_Probe'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'}), (v:DAGNode {uid: 'cyber_ait_ads::HTTP_Entropy_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'}), (v:DAGNode {uid: 'cyber_ait_ads::HTTP_Entropy_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'}), (v:DAGNode {uid: 'cyber_ait_ads::Suricata_Proto_Alert'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'}), (v:DAGNode {uid: 'cyber_ait_ads::Suricata_Proto_Alert'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Routine_Mail_Load'}), (v:DAGNode {uid: 'cyber_ait_ads::Suricata_Proto_Alert'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'}), (v:DAGNode {uid: 'cyber_ait_ads::Host_Auth_Priv_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Scheduled_Maintenance_Cron'}), (v:DAGNode {uid: 'cyber_ait_ads::Host_Auth_Priv_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'}), (v:DAGNode {uid: 'cyber_ait_ads::Host_CPU_Audit_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'}), (v:DAGNode {uid: 'cyber_ait_ads::Host_CPU_Audit_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Scheduled_Maintenance_Cron'}), (v:DAGNode {uid: 'cyber_ait_ads::Host_CPU_Audit_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'}), (v:DAGNode {uid: 'cyber_ait_ads::DNS_Exfil_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Routine_Mail_Load'}), (v:DAGNode {uid: 'cyber_ait_ads::DNS_Exfil_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'}), (v:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'}), (v:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'}), (v:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'}), (v:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'}), (v:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'}), (v:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'}), (v:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MERGE (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0043_recon'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'soc_ait_ta0043_recon', g.title = 'MITRE TA0043/TA0007 (T1595, T1046): Active Web & Service Reconnaissance Playbook', g.reference_id = 'MITRE-TA0043-T1595', g.chunk_type = 'canonical_card', g.phase = 'Stage 1: Reconnaissance & Discovery', g.content = 'Adversaries execute network port scans (T1046), SSH banner probing, directory brute-forcing (dirb, T1595.003), and CMS vulnerability enumeration (wpscan, T1595.002). Multi-sensor SOC telemetry exhibits elevated Wazuh web_scan/access_denied rates and AMiner novel HTTP status codes or request methods in Apache access logs. Recommended SOC response: rate-limit offending source IP at reverse proxy/WAF (M1031), audit exposed CMS endpoints, and elevate watch for downstream web-shell upload (T1190 -> T1505.003). Contraindication: verify authorized vulnerability scanner schedule before automated IP blackholing.', g.supporting_signals = ['Web_Scan_Burst=Elevated', 'Web_Scan_Burst=Critical', 'Net_Service_Probe=Elevated', 'Net_Service_Probe=Critical'], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0043_recon'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0043_recon'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0001_webshell'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'soc_ait_ta0001_webshell', g.title = 'MITRE TA0001/TA0003 (T1190, T1505.003, T1059): Web Exploit, Web Shell & Reverse Shell Foothold', g.reference_id = 'MITRE-TA0001-T1505', g.chunk_type = 'canonical_card', g.phase = 'Stage 2: Initial Access & Foothold', g.content = 'Following web reconnaissance (wpscan/dirb), adversaries exploit public-facing web applications (T1190, CWE-434 Unrestricted Upload) to drop a persistent Web Shell (T1505.003) and spawn an interactive Reverse Shell (T1059/T1571). Signature NIDS volume drops sharply after scanning stops, leaving subtle high-entropy HTTP URI/payload anomalies in AMiner Apache logs and Suricata TLS/HTTP protocol anomalies. Recommended SOC response: quarantine modified webroot scripts, inspect www-data child processes, and rotate web application credentials (M1050, M1026).', g.supporting_signals = ['HTTP_Entropy_Anomaly=Elevated', 'HTTP_Entropy_Anomaly=Critical', 'Suricata_Proto_Alert=Elevated', 'Suricata_Proto_Alert=Critical'], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0001_webshell'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0001_webshell'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0006_ta0004_privesc'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'soc_ait_ta0006_ta0004_privesc', g.title = 'MITRE TA0006/TA0004 (T1110.002, T1548): Offline Password Cracking & Root Privilege Escalation', g.reference_id = 'MITRE-TA0004-T1548', g.chunk_type = 'canonical_card', g.phase = 'Stage 3: Credential Access & Privilege Escalation', g.content = 'Once a web foothold is established, adversaries perform CPU-intensive offline hash cracking (T1110.002, triggering AMiner system.cpu out-of-range anomalies while network IDS stays quiet) and escalate privileges via sudo/su/PAM UID transitions to root (T1548, CWE-269), generating Wazuh PAM/sudo alerts and AMiner novel user_auth/user_start audit combinations. CRITICAL FALSE-POSITIVE GUARDRAIL: Scheduled cron/freshclam/clamd maintenance opens routine pam_unix(cron:session) and syslog/audit records; do NOT isolate host or revoke service accounts when Scheduled_Maintenance_Cron=True and prior intrusion belief is low.', g.supporting_signals = ['Host_Auth_Priv_Anomaly=Elevated', 'Host_Auth_Priv_Anomaly=Critical', 'Host_CPU_Audit_Anomaly=Elevated', 'Host_CPU_Audit_Anomaly=Critical'], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0006_ta0004_privesc'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0006_ta0004_privesc'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0010_ta0040_exfil'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'soc_ait_ta0010_ta0040_exfil', g.title = 'MITRE TA0010/TA0005 (T1048, T1071.004, T1489): Service Disruption & DNS Tunneling Exfiltration', g.reference_id = 'MITRE-TA0010-T1048', g.chunk_type = 'canonical_card', g.phase = 'Stage 4: Defense Evasion, Service Stop & Exfiltration', g.content = 'In the final kill-chain phase, adversaries stop defensive or logging services (T1489 Service Stop, generating AMiner nmpvcd_service_stop audit events) and exfiltrate sensitive archives via encoded DNS queries (dnsteal, T1048.003 / T1071.004), triggering sustained Suricata DNS/protocol alerts and AMiner dnsmasq frequency anomalies. CRITICAL FALSE-POSITIVE GUARDRAIL: Routine enterprise mail (dovecot IMAP/SMTP) generates heavy background authentication and DNS lookup traffic; do NOT block enterprise DNS/mail egress when Routine_Mail_Load=True and DNS exfiltration anomaly is absent.', g.supporting_signals = ['DNS_Exfil_Burst=Elevated', 'DNS_Exfil_Burst=Critical', 'Suricata_Proto_Alert=Elevated', 'Suricata_Proto_Alert=Critical'], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0010_ta0040_exfil'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_ta0010_ta0040_exfil'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::soc_ait_benign_triage'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'soc_ait_benign_triage', g.title = 'NIST SP 800-94 §4.3: Benign Scheduled Maintenance (Cron/ClamAV) & Mail Traffic False-Positive Triage', g.reference_id = 'NIST-SP800-94-BENIGN', g.chunk_type = 'canonical_card', g.phase = 'Benign Operations / False-Positive Suppression', g.content = 'Enterprise Linux servers routinely execute scheduled cron sessions (pam_unix(cron:session)), ClamAV signature updates (freshclam/clamd), and Dovecot IMAP/POP3 user mail logins. These benign operations frequently trigger low-to-medium Wazuh PAM/IDS signature counts and AMiner audit/dnsmasq events. When Scheduled_Maintenance_Cron=True or Routine_Mail_Load=True explains the observed host or network events and no upstream Reconnaissance/Web-Foothold causal chain is active, classify the window as Benign and suppress destructive containment actions.', g.supporting_signals = ['Scheduled_Maintenance_Cron=True', 'Routine_Mail_Load=True', 'Web_Scan_Burst=Normal', 'HTTP_Entropy_Anomaly=Normal'], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_benign_triage'}), (n:DAGNode {uid: 'cyber_ait_ads::Scheduled_Maintenance_Cron'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_benign_triage'}), (n:DAGNode {uid: 'cyber_ait_ads::Routine_Mail_Load'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::soc_ait_benign_triage'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1001', g.title = 'MITRE T1001: Data Obfuscation (command-and-control)', g.reference_id = 'MITRE-T1001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may obfuscate command and control traffic to make it more difficult to detect.(Citation: Bitdefender FunnyDream Campaign November 2020) Command and control (C2) communications are hidden (but not necessarily encrypted) in an attempt to make the content more difficult to discover or decipher and to make the communication less conspicuous and hide commands from being seen. This encompasses many methods, such as adding junk data to protocol traffic, using steganography, or impersonating legitimate protocols. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1001_001', g.title = 'MITRE T1001.001: Junk Data (command-and-control)', g.reference_id = 'MITRE-T1001.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may add junk data to protocols used for command and control to make detection more difficult.(Citation: FireEye SUNBURST Backdoor December 2020) By adding random or meaningless data to the protocols used for command and control, adversaries can prevent trivial methods for decoding, deciphering, or otherwise analyzing the traffic. Examples may include appending/prepending data with junk characters or writing junk characters between significant characters. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1001_002', g.title = 'MITRE T1001.002: Steganography (command-and-control)', g.reference_id = 'MITRE-T1001.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use steganographic techniques to hide command and control traffic to make detection efforts more difficult. Steganographic techniques can be used to hide data in digital messages that are transferred between systems. This hidden information can be used for command and control of compromised systems. In some cases, the passing of files embedded using steganography, such as image or document files, can be used for command and control.(Citation: Kaspersky)(Citation: Sophos - Cover Their Tracks) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1001_003', g.title = 'MITRE T1001.003: Protocol or Service Impersonation (command-and-control)', g.reference_id = 'MITRE-T1001.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may impersonate legitimate protocols or web service traffic to disguise command and control activity and thwart analysis efforts. By impersonating legitimate protocols or web services, adversaries can make their command and control traffic blend in with legitimate network traffic.    Adversaries may impersonate a fake SSL/TLS handshake to make it look like subsequent traffic is SSL/TLS encrypted, potentially interfering with some security tooling, or to make the traffic look like it is related with a trusted entity.   Adversaries may also lev... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1001_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003', g.title = 'MITRE T1003: OS Credential Dumping (credential-access)', g.reference_id = 'MITRE-T1003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to dump credentials to obtain account login and credential material, normally in the form of a hash or a clear text password. Credentials can be obtained from OS caches, memory, or structures.(Citation: Brining MimiKatz to Unix) Credentials can then be used to perform [Lateral Movement](https://attack.mitre.org/tactics/TA0008) and access restricted information.  Several of the tools mentioned in associated sub-techniques may be used by both adversaries and professional security testers. Additional custom tools likely exist as well... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1025 (Privileged Process Integrity), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_001', g.title = 'MITRE T1003.001: LSASS Memory (credential-access)', g.reference_id = 'MITRE-T1003.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access credential material stored in the process memory of the Local Security Authority Subsystem Service (LSASS). After a user logs on, the system generates and stores a variety of credential materials in LSASS process memory. These credential materials can be harvested by an administrative user or SYSTEM and used to conduct [Lateral Movement](https://attack.mitre.org/tactics/TA0008) using [Use Alternate Authentication Material](https://attack.mitre.org/techniques/T1550).  As well as in-memory techniques, the LSASS process mem... Official MITRE Mitigations: M1017 (User Training), M1025 (Privileged Process Integrity), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_002', g.title = 'MITRE T1003.002: Security Account Manager (credential-access)', g.reference_id = 'MITRE-T1003.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to extract credential material from the Security Account Manager (SAM) database either through in-memory techniques or through the Windows Registry where the SAM database is stored. The SAM is a database file that contains local accounts for the host, typically those found with the <code>net user</code> command. Enumerating the SAM database requires SYSTEM level access.  A number of tools can be used to retrieve the SAM file through in-memory techniques:  * pwdumpx.exe * [gsecdump](https://attack.mitre.org/software/S0008) * [Mimik... Official MITRE Mitigations: M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_003', g.title = 'MITRE T1003.003: NTDS (credential-access)', g.reference_id = 'MITRE-T1003.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access or create a copy of the Active Directory domain database in order to steal credential information, as well as obtain other information about domain members such as devices, users, and access rights. By default, the NTDS file (NTDS.dit) is located in <code>%SystemRoot%\\NTDS\\Ntds.dit</code> of a domain controller.(Citation: Wikipedia Active Directory)  In addition to looking for NTDS files on active Domain Controllers, adversaries may search for backups that contain the same or similar information.(Citation: Metcalf 2015) ... Official MITRE Mitigations: M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_004', g.title = 'MITRE T1003.004: LSA Secrets (credential-access)', g.reference_id = 'MITRE-T1003.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries with SYSTEM access to a host may attempt to access Local Security Authority (LSA) secrets, which can contain a variety of different credential materials, such as credentials for service accounts.(Citation: Passcape LSA Secrets)(Citation: Microsoft AD Admin Tier Model)(Citation: Tilbury Windows Credentials) LSA secrets are stored in the registry at <code>HKEY_LOCAL_MACHINE\\SECURITY\\Policy\\Secrets</code>. LSA secrets can also be dumped from memory.(Citation: ired Dumping LSA Secrets)  [Reg](https://attack.mitre.org/software/S0075) can be used t... Official MITRE Mitigations: M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_005', g.title = 'MITRE T1003.005: Cached Domain Credentials (credential-access)', g.reference_id = 'MITRE-T1003.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access cached domain credentials used to allow authentication to occur in the event a domain controller is unavailable.(Citation: Microsoft - Cached Creds)  On Windows Vista and newer, the hash format is DCC2 (Domain Cached Credentials version 2) hash, also known as MS-Cache v2 hash.(Citation: PassLib mscache) The number of default cached credentials varies and can be altered per system. This hash does not allow pass-the-hash style attacks, and instead requires [Password Cracking](https://attack.mitre.org/techniques/T1110/002) ... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_006', g.title = 'MITRE T1003.006: DCSync (credential-access)', g.reference_id = 'MITRE-T1003.006', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access credentials and other sensitive information by abusing a Windows Domain Controller\'s application programming interface (API)(Citation: Microsoft DRSR Dec 2017)(Citation: Microsoft GetNCCChanges)(Citation: Samba DRSUAPI)(Citation: Wine API samlib.dll) to simulate the replication process from a remote domain controller using a technique called DCSync.  Members of the Administrators, Domain Admins, and Enterprise Admin groups or computer accounts on the domain controller are able to run DCSync to pull password data(Citation... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_007', g.title = 'MITRE T1003.007: Proc Filesystem (credential-access)', g.reference_id = 'MITRE-T1003.007', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may gather credentials from the proc filesystem or `/proc`. The proc filesystem is a pseudo-filesystem used as an interface to kernel data structures for Linux based systems managing virtual memory. For each process, the `/proc/<PID>/maps` file shows how memory is mapped within the process’s virtual address space. And `/proc/<PID>/mem`, exposed for debugging purposes, provides access to the process’s virtual address space.(Citation: Picus Labs Proc cump 2022)(Citation: baeldung Linux proc map 2022)  When executing with root privileges, advers... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1003_008', g.title = 'MITRE T1003.008: /etc/passwd and /etc/shadow (credential-access)', g.reference_id = 'MITRE-T1003.008', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to dump the contents of <code>/etc/passwd</code> and <code>/etc/shadow</code> to enable offline password cracking. Most modern Linux operating systems use a combination of <code>/etc/passwd</code> and <code>/etc/shadow</code> to store user account information, including password hashes in <code>/etc/shadow</code>. By default, <code>/etc/shadow</code> is only readable by the root user.(Citation: Linux Password and Shadow File Formats)  Linux stores user information such as user ID, group ID, home directory path, and login shell in ... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1003_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1007', g.title = 'MITRE T1007: System Service Discovery (discovery)', g.reference_id = 'MITRE-T1007', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may try to gather information about registered local system services. Adversaries may obtain information about services using tools as well as OS utility commands such as <code>sc query</code>, <code>tasklist /svc</code>, <code>systemctl --type=service</code>, and <code>net start</code>. Adversaries may also gather information about schedule tasks via commands such as `schtasks` on Windows or `crontab -l` on Linux and macOS.(Citation: Elastic Security Labs GOSAR 2024)(Citation: SentinelLabs macOS Malware 2021)(Citation: Splunk Linux Gormir 20...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1007'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1008', g.title = 'MITRE T1008: Fallback Channels (command-and-control)', g.reference_id = 'MITRE-T1008', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use fallback or alternate communication channels if the primary channel is compromised or inaccessible in order to maintain reliable command and control and to avoid data transfer thresholds. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1008'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1008'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1010'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1010', g.title = 'MITRE T1010: Application Window Discovery (discovery)', g.reference_id = 'MITRE-T1010', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of open application windows. Window listings could convey information about how the system is used.(Citation: Prevailion DarkWatchman 2021) For example, information about application windows could be used to identify potential data to collect as well as identifying security tooling ([Security Software Discovery](https://attack.mitre.org/techniques/T1518/001)) to evade.(Citation: ESET Grandoreiro April 2020)  Adversaries typically abuse system features for this type of enumeration. For example, they may gather info...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1010'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1010'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1011'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1011', g.title = 'MITRE T1011: Exfiltration Over Other Network Medium (exfiltration)', g.reference_id = 'MITRE-T1011', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data over a different network medium than the command and control channel. If the command and control network is a wired Internet connection, the exfiltration may occur, for example, over a WiFi connection, modem, cellular data connection, Bluetooth, or another radio frequency (RF) channel.  Adversaries may choose to do this if they have sufficient access or proximity, and the connection might not be secured or defended as well as the primary Internet-connected channel because it is not routed through the same enterp... Official MITRE Mitigations: M1028 (Operating System Configuration), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1011'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1011'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1011_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1011_001', g.title = 'MITRE T1011.001: Exfiltration Over Bluetooth (exfiltration)', g.reference_id = 'MITRE-T1011.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data over Bluetooth rather than the command and control channel. If the command and control network is a wired Internet connection, an adversary may opt to exfiltrate data using a Bluetooth communication channel.  Adversaries may choose to do this if they have sufficient access and proximity. Bluetooth connections might not be secured or defended as well as the primary Internet-connected channel because it is not routed through the same enterprise network. Official MITRE Mitigations: M1028 (Operating System Configuration), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1011_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1011_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1012'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1012', g.title = 'MITRE T1012: Query Registry (discovery)', g.reference_id = 'MITRE-T1012', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may interact with the Windows Registry to gather information about the system, configuration, and installed software.  The Registry contains a significant amount of information about the operating system, configuration, software, and security.(Citation: Wikipedia Windows Registry) Information can easily be queried using the [Reg](https://attack.mitre.org/software/S0075) utility, though other means to access the Registry exist. Some of the information may help adversaries to further their operation within a network. Adversaries may use the inf...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1012'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1012'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1016', g.title = 'MITRE T1016: System Network Configuration Discovery (discovery)', g.reference_id = 'MITRE-T1016', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may look for details about the network configuration and settings, such as IP and/or MAC addresses, of systems they access or through information discovery of remote systems. Several operating system administration utilities exist that can be used to gather this information. Examples include [Arp](https://attack.mitre.org/software/S0099), [ipconfig](https://attack.mitre.org/software/S0100)/[ifconfig](https://attack.mitre.org/software/S0101), [nbtstat](https://attack.mitre.org/software/S0102), and [route](https://attack.mitre.org/software/S010...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1016_001', g.title = 'MITRE T1016.001: Internet Connection Discovery (discovery)', g.reference_id = 'MITRE-T1016.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may check for Internet connectivity on compromised systems. This may be performed during automated discovery and can be accomplished in numerous ways such as using [Ping](https://attack.mitre.org/software/S0097), <code>tracert</code>, and GET requests to websites, or performing initial speed testing to confirm bandwidth.  Adversaries may use the results and responses from these requests to determine if the system is capable of communicating with their C2 servers before attempting to connect to them. The results may also be used to identify ro...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1016_002', g.title = 'MITRE T1016.002: Wi-Fi Discovery (discovery)', g.reference_id = 'MITRE-T1016.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may search for information about Wi-Fi networks, such as network names and passwords, on compromised systems. Adversaries may use Wi-Fi information as part of [Account Discovery](https://attack.mitre.org/techniques/T1087), [Remote System Discovery](https://attack.mitre.org/techniques/T1018), and other discovery or [Credential Access](https://attack.mitre.org/tactics/TA0006) activity to support both ongoing and future campaigns.  Adversaries may collect various types of information about Wi-Fi networks from hosts. For example, on Windows names...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1016_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1018'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1018', g.title = 'MITRE T1018: Remote System Discovery (discovery)', g.reference_id = 'MITRE-T1018', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of other systems by IP address, hostname, or other logical identifier on a network that may be used for Lateral Movement from the current system. Functionality could exist within remote access tools to enable this, but utilities available on the operating system could also be used such as  [Ping](https://attack.mitre.org/software/S0097), <code>net view</code> using [Net](https://attack.mitre.org/software/S0039), or, on ESXi servers, `esxcli network diag ping`.  Adversaries may also analyze data from local host fil...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1018'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1018'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1020'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1020', g.title = 'MITRE T1020: Automated Exfiltration (exfiltration)', g.reference_id = 'MITRE-T1020', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data, such as sensitive documents, through the use of automated processing after being gathered during Collection.(Citation: ESET Gamaredon June 2020)   When automated exfiltration is used, other exfiltration techniques likely apply as well to transfer the information out of the network, such as [Exfiltration Over C2 Channel](https://attack.mitre.org/techniques/T1041) and [Exfiltration Over Alternative Protocol](https://attack.mitre.org/techniques/T1048).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1020'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1020'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1020_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1020_001', g.title = 'MITRE T1020.001: Traffic Duplication (exfiltration)', g.reference_id = 'MITRE-T1020.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may leverage traffic mirroring in order to automate data exfiltration over compromised infrastructure. Traffic mirroring is a native feature for some devices, often used for network analysis. For example, devices may be configured to forward network traffic to one or more destinations for analysis by a network analyzer or other monitoring device.(Citation: Cisco Traffic Mirroring)(Citation: Juniper Traffic Mirroring)  Adversaries may abuse traffic mirroring to mirror or redirect network traffic through other infrastructure they control. Malic... Official MITRE Mitigations: M1018 (User Account Management), M1041 (Encrypt Sensitive Information), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1020_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1020_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1029'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1029', g.title = 'MITRE T1029: Scheduled Transfer (exfiltration)', g.reference_id = 'MITRE-T1029', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may schedule data exfiltration to be performed only at certain times of day or at certain intervals. This could be done to blend traffic patterns with normal activity or availability.(Citation: Delay Code Execution in Java)  When scheduled exfiltration is used, other exfiltration techniques likely apply as well to transfer the information out of the network, such as [Exfiltration Over C2 Channel](https://attack.mitre.org/techniques/T1041) or [Exfiltration Over Alternative Protocol](https://attack.mitre.org/techniques/T1048). Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1029'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1029'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1030'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1030', g.title = 'MITRE T1030: Data Transfer Size Limits (exfiltration)', g.reference_id = 'MITRE-T1030', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'An adversary may exfiltrate data in fixed size chunks instead of whole files or limit packet sizes below certain thresholds. This approach may be used to avoid triggering network data transfer threshold alerts.(Citation: Chunked Encoding) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1030'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1030'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1033'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1033', g.title = 'MITRE T1033: System Owner/User Discovery (discovery)', g.reference_id = 'MITRE-T1033', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to identify the primary user, currently logged in user, set of users that commonly uses a system, or whether a user is actively using the system. They may do this, for example, by retrieving account usernames or by using [OS Credential Dumping](https://attack.mitre.org/techniques/T1003). The information may be collected in a number of different ways using other Discovery techniques, because user and username details are prevalent throughout a system and include running process ownership, file/directory ownership, session informati...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1033'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1033'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1037', g.title = 'MITRE T1037: Boot or Logon Initialization Scripts (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1037', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may use scripts automatically executed at boot or logon initialization to establish persistence.(Citation: Mandiant APT29 Eye Spy Email Nov 22)(Citation: Anomali Rocke March 2019) Initialization scripts can be used to perform administrative functions, which may often execute other programs or send information to an internal logging server. These scripts can vary based on operating system and whether applied locally or remotely.    Adversaries may use these scripts to maintain persistence on a single system. Depending on the access configurati... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1037_001', g.title = 'MITRE T1037.001: Logon Script (Windows) (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1037.001', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may use Windows logon scripts automatically executed at logon initialization to establish persistence. Windows allows logon scripts to be run whenever a specific user or group of users log into a system.(Citation: TechNet Logon Scripts) This is done via adding a path to a script to the <code>HKCU\\Environment\\UserInitMprLogonScript</code> Registry key.(Citation: Hexacorn Logon Scripts)  Adversaries may use these scripts to maintain persistence on a single system. Depending on the access configuration of the logon scripts, either local credenti... Official MITRE Mitigations: M1024 (Restrict Registry Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1037_002', g.title = 'MITRE T1037.002: Login Hook (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1037.002', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may use a Login Hook to establish persistence executed upon user logon. A login hook is a plist file that points to a specific script to execute with root privileges upon user logon. The plist file is located in the <code>/Library/Preferences/com.apple.loginwindow.plist</code> file and can be modified using the <code>defaults</code> command-line utility. This behavior is the same for logout hooks where a script can be executed upon user logout. All hooks require administrator permissions to modify or create hooks.(Citation: Login Scripts Appl... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1037_003', g.title = 'MITRE T1037.003: Network Logon Script (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1037.003', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may use network logon scripts automatically executed at logon initialization to establish persistence. Network logon scripts can be assigned using Active Directory or Group Policy Objects.(Citation: Petri Logon Script AD) These logon scripts run with the privileges of the user they are assigned to. Depending on the systems within the network, initializing one of these scripts could apply to more than one or potentially all systems.     Adversaries may use these scripts to maintain persistence on a network. Depending on the access configuratio... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1037_004', g.title = 'MITRE T1037.004: RC Scripts (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1037.004', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may establish persistence by modifying RC scripts, which are executed during a Unix-like system’s startup. These files allow system administrators to map and start custom services at startup for different run levels. RC scripts require root privileges to modify.  Adversaries may establish persistence by adding a malicious binary path or shell commands to <code>rc.local</code>, <code>rc.common</code>, and other RC scripts specific to the Unix-like distribution.(Citation: IranThreats Kittens Dec 2017)(Citation: Intezer HiddenWasp Map 2019) Upon... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1037_005', g.title = 'MITRE T1037.005: Startup Items (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1037.005', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may use startup items automatically executed at boot initialization to establish persistence. Startup items execute during the final phase of the boot process and contain shell scripts or other executable files along with configuration information used by the system to determine the execution order for all startup items.(Citation: Startup Items)  This is technically a deprecated technology (superseded by [Launch Daemon](https://attack.mitre.org/techniques/T1543/004)), and thus the appropriate folder, <code>/Library/StartupItems</code> isn’t g... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1037_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1040'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1040', g.title = 'MITRE T1040: Network Sniffing (credential-access, discovery)', g.reference_id = 'MITRE-T1040', g.chunk_type = 'narrative', g.phase = 'credential-access, discovery', g.content = 'Adversaries may passively sniff network traffic to capture information about an environment, including authentication material passed over the network. Network sniffing refers to using the network interface on a system to monitor or capture information sent over a wired or wireless connection. An adversary may place a network interface into promiscuous mode to passively access data in transit over the network, or use span ports to capture a larger amount of data.  Data captured via this technique may include user credentials, especially those sent over a... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1032 (Multi-factor Authentication), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1040'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1040'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1040'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1041'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1041', g.title = 'MITRE T1041: Exfiltration Over C2 Channel (exfiltration)', g.reference_id = 'MITRE-T1041', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over an existing command and control channel. Stolen data is encoded into the normal communications channel using the same protocol as command and control communications.(Citation: C2 FRAMEWORKS) Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1041'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1041'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1046'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1046', g.title = 'MITRE T1046: Network Service Discovery (discovery)', g.reference_id = 'MITRE-T1046', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of services running on remote hosts and local network infrastructure devices, including those that may be vulnerable to remote software exploitation. Common methods to acquire this information include port, vulnerability, and/or wordlist scans using tools that are brought onto a system.(Citation: CISA AR21-126A FIVEHANDS May 2021)     Within cloud environments, adversaries may attempt to discover services running on other cloud hosts. Additionally, if the cloud environment is connected to an on-premises environmen... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1046'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1046'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1047'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1047', g.title = 'MITRE T1047: Windows Management Instrumentation (execution)', g.reference_id = 'MITRE-T1047', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse Windows Management Instrumentation (WMI) to execute malicious commands and payloads. WMI is designed for programmers and is the infrastructure for management data and operations on Windows systems.(Citation: WMI 1-3) WMI is an administration feature that provides a uniform environment to access Windows system components.  The WMI service enables both local and remote access, though the latter is facilitated by [Remote Services](https://attack.mitre.org/techniques/T1021) such as [Distributed Component Object Model](https://attack.mit... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1038 (Execution Prevention), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1047'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1047'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1047'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1048', g.title = 'MITRE T1048: Exfiltration Over Alternative Protocol (exfiltration)', g.reference_id = 'MITRE-T1048', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over a different protocol than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.    Alternate protocols include FTP, SMTP, HTTP/S, DNS, SMB, or any other network protocol not being used as the main command and control channel. Adversaries may also opt to encrypt and/or obfuscate these alternate channels.   [Exfiltration Over Alternative Protocol](https://attack.mitre.org/techniques/T1048) can be done using var... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1030 (Network Segmentation), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1048_001', g.title = 'MITRE T1048.001: Exfiltration Over Symmetric Encrypted Non-C2 Protocol (exfiltration)', g.reference_id = 'MITRE-T1048.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over a symmetrically encrypted network protocol other than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.   Symmetric encryption algorithms are those that use shared or the same keys/secrets on each end of the channel. This requires an exchange or pre-arranged agreement/possession of the value used to encrypt and decrypt data.(Citation: Exfiltration Over Symmetric Encrypted Non-C2 Protocol)  Network protoco... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1048_002', g.title = 'MITRE T1048.002: Exfiltration Over Asymmetric Encrypted Non-C2 Protocol (exfiltration)', g.reference_id = 'MITRE-T1048.002', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over an asymmetrically encrypted network protocol other than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.   Asymmetric encryption algorithms are those that use different keys on each end of the channel. Also known as public-key cryptography, this requires pairs of cryptographic keys that can encrypt/decrypt data from the corresponding key. Each end of the communication channels requires a private key (onl... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1048_003', g.title = 'MITRE T1048.003: Exfiltration Over Unencrypted Non-C2 Protocol (exfiltration)', g.reference_id = 'MITRE-T1048.003', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over an un-encrypted network protocol other than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.(Citation: copy_cmd_cisco)  Adversaries may opt to obfuscate this data, without the use of encryption, within network protocols that are natively unencrypted (such as HTTP, FTP, or DNS). This may include custom or publicly available encoding/compression algorithms (such as base64) as well as embedding data within ... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1048_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1049'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1049', g.title = 'MITRE T1049: System Network Connections Discovery (discovery)', g.reference_id = 'MITRE-T1049', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of network connections to or from the compromised system they are currently accessing or from remote systems by querying for information over the network.   An adversary who gains access to a system that is part of a cloud-based environment may map out Virtual Private Clouds or Virtual Networks in order to determine what systems and services are connected. The actions performed are likely the same types of discovery techniques depending on the operating system, but the resulting information may include details abo...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1049'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1049'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1052'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1052', g.title = 'MITRE T1052: Exfiltration Over Physical Medium (exfiltration)', g.reference_id = 'MITRE-T1052', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data via a physical medium, such as a removable drive. In certain circumstances, such as an air-gapped network compromise, exfiltration could occur via a physical medium or device introduced by a user. Such media could be an external hard drive, USB drive, cellular phone, MP3 player, or other removable storage and processing device. The physical medium or device could be used as the final exfiltration point or to hop between otherwise disconnected systems.(Citation: USB Drives Threaten Enterprise Security)(Citation: ... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1042 (Disable or Remove Feature or Program), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1052'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1052'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1052_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1052_001', g.title = 'MITRE T1052.001: Exfiltration over USB (exfiltration)', g.reference_id = 'MITRE-T1052.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data over a USB connected physical device. In certain circumstances, such as an air-gapped network compromise, exfiltration could occur via a USB device introduced by a user. The USB device could be used as the final exfiltration point or to hop between otherwise disconnected systems.(Citation: A USB data exfiltration case study) Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1042 (Disable or Remove Feature or Program), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1052_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1052_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1053', g.title = 'MITRE T1053: Scheduled Task/Job (execution, persistence, privilege-escalation)', g.reference_id = 'MITRE-T1053', g.chunk_type = 'narrative', g.phase = 'execution, persistence, privilege-escalation', g.content = 'Adversaries may abuse task scheduling functionality to facilitate initial or recurring execution of malicious code. Utilities exist within all major operating systems to schedule programs or scripts to be executed at a specified date and time. A task can also be scheduled on a remote system, provided the proper authentication is met (ex: RPC and file and printer sharing in Windows environments). Scheduling a task on a remote system typically may require being a member of an admin or otherwise privileged group on the remote system.(Citation: TechNet Task ... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1053_002', g.title = 'MITRE T1053.002: At (execution, persistence, privilege-escalation)', g.reference_id = 'MITRE-T1053.002', g.chunk_type = 'narrative', g.phase = 'execution, persistence, privilege-escalation', g.content = 'Adversaries may abuse the [at](https://attack.mitre.org/software/S0110) utility to perform task scheduling for initial or recurring execution of malicious code. The [at](https://attack.mitre.org/software/S0110) utility exists as an executable within Windows, Linux, and macOS for scheduling tasks at a specified time and date. Although deprecated in favor of [Scheduled Task](https://attack.mitre.org/techniques/T1053/005)\'s [schtasks](https://attack.mitre.org/software/S0111) in Windows environments, using [at](https://attack.mitre.org/software/S0110) requir... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1028 (Operating System Configuration), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1053_003', g.title = 'MITRE T1053.003: Cron (execution, persistence, privilege-escalation)', g.reference_id = 'MITRE-T1053.003', g.chunk_type = 'narrative', g.phase = 'execution, persistence, privilege-escalation', g.content = 'Adversaries may abuse the <code>cron</code> utility to perform task scheduling for initial or recurring execution of malicious code.(Citation: 20 macOS Common Tools and Techniques) The <code>cron</code> utility is a time-based job scheduler for Unix-like operating systems.  The <code> crontab</code> file contains the schedule of cron entries to be run and the specified times for execution. Any <code>crontab</code> files are stored in operating system-specific file paths.  An adversary may use <code>cron</code> in Linux or Unix environments to execute pro... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1053_005', g.title = 'MITRE T1053.005: Scheduled Task (execution, persistence, privilege-escalation)', g.reference_id = 'MITRE-T1053.005', g.chunk_type = 'narrative', g.phase = 'execution, persistence, privilege-escalation', g.content = 'Adversaries may abuse the Windows Task Scheduler to perform task scheduling for initial or recurring execution of malicious code. There are multiple ways to access the Task Scheduler in Windows. The [schtasks](https://attack.mitre.org/software/S0111) utility can be run directly on the command line, or the Task Scheduler can be opened through the GUI within the Administrator Tools section of the Control Panel.(Citation: Stack Overflow) In some cases, adversaries have used a .NET wrapper for the Windows Task Scheduler, and alternatively, adversaries have u... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1028 (Operating System Configuration), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1053_006', g.title = 'MITRE T1053.006: Systemd Timers (execution, persistence, privilege-escalation)', g.reference_id = 'MITRE-T1053.006', g.chunk_type = 'narrative', g.phase = 'execution, persistence, privilege-escalation', g.content = 'Adversaries may abuse systemd timers to perform task scheduling for initial or recurring execution of malicious code. Systemd timers are unit files with file extension <code>.timer</code> that control services. Timers can be set to run on a calendar event or after a time span relative to a starting point. They can be used as an alternative to [Cron](https://attack.mitre.org/techniques/T1053/003) in Linux environments.(Citation: archlinux Systemd Timers Aug 2020) Systemd timers may be activated remotely via the <code>systemctl</code> command line utility,... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1053_007', g.title = 'MITRE T1053.007: Container Orchestration Job (execution, persistence, privilege-escalation)', g.reference_id = 'MITRE-T1053.007', g.chunk_type = 'narrative', g.phase = 'execution, persistence, privilege-escalation', g.content = 'Adversaries may abuse task scheduling functionality provided by container orchestration tools such as Kubernetes to schedule deployment of containers configured to execute malicious code. Container orchestration jobs run these automated tasks at a specific date and time, similar to cron jobs on a Linux system. Deployments of this type can also be configured to maintain a quantity of containers over time, automating the process of maintaining persistence within a cluster.  In Kubernetes, a CronJob may be used to schedule a Job that runs one or more contai... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1053_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055', g.title = 'MITRE T1055: Process Injection (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject code into processes in order to evade process-based defenses as well as possibly elevate privileges. Process injection is a method of executing arbitrary code in the address space of a separate live process. Running code in the context of another process may allow access to the process\'s memory, system/network resources, and possibly elevated privileges. Execution via process injection may also evade detection from security products since the execution is masked under a legitimate process.   There are many different ways to inject ... Official MITRE Mitigations: M1026 (Privileged Account Management), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_001', g.title = 'MITRE T1055.001: Dynamic-link Library Injection (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.001', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject dynamic-link libraries (DLLs) into processes in order to evade process-based defenses as well as possibly elevate privileges. DLL injection is a method of executing arbitrary code in the address space of a separate live process.    DLL injection is commonly performed by writing the path to a DLL in the virtual address space of the target process before loading the DLL by invoking a new thread. The write can be performed with native Windows API calls such as <code>VirtualAllocEx</code> and <code>WriteProcessMemory</code>, then invok... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_002', g.title = 'MITRE T1055.002: Portable Executable Injection (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.002', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject portable executables (PE) into processes in order to evade process-based defenses as well as possibly elevate privileges. PE injection is a method of executing arbitrary code in the address space of a separate live process.   PE injection is commonly performed by copying code (perhaps without a file on disk) into the virtual address space of the target process before invoking it via a new thread. The write can be performed with native Windows API calls such as <code>VirtualAllocEx</code> and <code>WriteProcessMemory</code>, then in... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_003', g.title = 'MITRE T1055.003: Thread Execution Hijacking (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.003', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into hijacked processes in order to evade process-based defenses as well as possibly elevate privileges. Thread Execution Hijacking is a method of executing arbitrary code in the address space of a separate live process.   Thread Execution Hijacking is commonly performed by suspending an existing process then unmapping/hollowing its memory, which can then be replaced with malicious code or the path to a DLL. A handle to an existing victim process is first created with native Windows API calls such as <code>OpenThread... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_004', g.title = 'MITRE T1055.004: Asynchronous Procedure Call (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.004', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into processes via the asynchronous procedure call (APC) queue in order to evade process-based defenses as well as possibly elevate privileges. APC injection is a method of executing arbitrary code in the address space of a separate live process.   APC injection is commonly performed by attaching malicious code to the APC Queue(Citation: Microsoft APC) of a process\'s thread. Queued APC functions are executed when the thread enters an alterable state.(Citation: Microsoft APC) A handle to an existing victim process is ... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_005', g.title = 'MITRE T1055.005: Thread Local Storage (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.005', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into processes via thread local storage (TLS) callbacks in order to evade process-based defenses as well as possibly elevate privileges. TLS callback injection is a method of executing arbitrary code in the address space of a separate live process.   TLS callback injection involves manipulating pointers inside a portable executable (PE) to redirect a process to malicious code before reaching the code\'s legitimate entry point. TLS callbacks are normally used by the OS to set up and/or clean up data used by threads. Ma... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_008', g.title = 'MITRE T1055.008: Ptrace System Calls (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.008', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into processes via ptrace (process trace) system calls in order to evade process-based defenses as well as possibly elevate privileges. Ptrace system call injection is a method of executing arbitrary code in the address space of a separate live process.   Ptrace system call injection involves attaching to and modifying a running process. The ptrace system call enables a debugging process to observe and control another process (and each individual thread), including changing memory and register values.(Citation: PTRAC... Official MITRE Mitigations: M1026 (Privileged Account Management), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_009'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_009', g.title = 'MITRE T1055.009: Proc Memory (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.009', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into processes via the /proc filesystem in order to evade process-based defenses as well as possibly elevate privileges. Proc memory injection is a method of executing arbitrary code in the address space of a separate live process.   Proc memory injection involves enumerating the memory of a process via the /proc filesystem (<code>/proc/[pid]</code>) then crafting a return-oriented programming (ROP) payload with available gadgets/instructions. Each running process has its own directory, which includes memory mappings... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_009'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_011'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_011', g.title = 'MITRE T1055.011: Extra Window Memory Injection (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.011', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into a process via Extra Window Memory (EWM) in order to evade process-based defenses as well as possibly elevate privileges. EWM injection is a method of executing arbitrary code in the address space of a separate live process.   Before creating a window, graphical Windows-based processes must register a windows class, which stipulates appearance and behavior (via windows procedures, which are functions that handle input/output of data).(Citation: Microsoft Window Classes) Registration of new windows classes can inc... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_011'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_012'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_012', g.title = 'MITRE T1055.012: Process Hollowing (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.012', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into suspended and hollowed processes in order to evade process-based defenses. Process hollowing is a method of executing arbitrary code in the address space of a separate live process.    Process hollowing is commonly performed by creating a process in a suspended state then unmapping/hollowing its memory, which can then be replaced with malicious code. A victim process can be created with native Windows API calls such as <code>CreateProcess</code>, which includes a flag to suspend the processes primary thread. At ... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_012'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_013'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_013', g.title = 'MITRE T1055.013: Process Doppelgänging (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.013', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into a process via process doppelgänging in order to evade process-based defenses as well as possibly elevate privileges. Process doppelgänging is a method of executing arbitrary code in the address space of a separate live process.   Windows Transactional NTFS (TxF) was introduced in Vista as a method to perform safe file operations.(Citation: Microsoft TxF) To ensure data integrity, TxF enables only one transacted handle to write to a file at a given time. Until the write handle transaction is terminated, all other... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_013'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_014'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_014', g.title = 'MITRE T1055.014: VDSO Hijacking (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.014', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may inject malicious code into processes via VDSO hijacking in order to evade process-based defenses as well as possibly elevate privileges. Virtual dynamic shared object (vdso) hijacking is a method of executing arbitrary code in the address space of a separate live process.   VDSO hijacking involves redirecting calls to dynamically linked shared libraries. Memory protections may prevent writing executable code to a process via [Ptrace System Calls](https://attack.mitre.org/techniques/T1055/008). However, an adversary may hijack the syscall ... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_014'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_015'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1055_015', g.title = 'MITRE T1055.015: ListPlanting (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1055.015', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may abuse list-view controls to inject malicious code into hijacked processes in order to evade process-based defenses as well as possibly elevate privileges. ListPlanting is a method of executing arbitrary code in the address space of a separate live process.(Citation: Hexacorn Listplanting) Code executed via ListPlanting may also evade detection from security products since the execution is masked under a legitimate process.  List-view controls are user interface windows used to display collections of items.(Citation: Microsoft List View Co... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_015'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1055_015'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1056', g.title = 'MITRE T1056: Input Capture (collection, credential-access)', g.reference_id = 'MITRE-T1056', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may use methods of capturing user input to obtain credentials or collect information. During normal system usage, users often provide credentials to various different locations, such as login pages/portals or system dialog boxes. Input capture mechanisms may be transparent to the user (e.g. [Credential API Hooking](https://attack.mitre.org/techniques/T1056/004)) or rely on deceiving the user into providing input into what they believe to be a genuine service (e.g. [Web Portal Capture](https://attack.mitre.org/techniques/T1056/003)).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1056_001', g.title = 'MITRE T1056.001: Keylogging (collection, credential-access)', g.reference_id = 'MITRE-T1056.001', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may log user keystrokes to intercept credentials as the user types them. Keylogging is likely to be used to acquire credentials for new access opportunities when [OS Credential Dumping](https://attack.mitre.org/techniques/T1003) efforts are not effective, and may require an adversary to intercept keystrokes on a system for a substantial period of time before credentials can be successfully captured. In order to increase the likelihood of capturing credentials quickly, an adversary may also perform actions such as clearing browser cookies to f...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1056_002', g.title = 'MITRE T1056.002: GUI Input Capture (collection, credential-access)', g.reference_id = 'MITRE-T1056.002', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may mimic common operating system GUI components to prompt users for credentials with a seemingly legitimate prompt. When programs are executed that need additional privileges than are present in the current user context, it is common for the operating system to prompt the user for proper credentials to authorize the elevated privileges for the task (ex: [Bypass User Account Control](https://attack.mitre.org/techniques/T1548/002)).  Adversaries may mimic this functionality to prompt users for credentials with a seemingly legitimate prompt for... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1056_003', g.title = 'MITRE T1056.003: Web Portal Capture (collection, credential-access)', g.reference_id = 'MITRE-T1056.003', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may install code on externally facing portals, such as a VPN login page, to capture and transmit credentials of users who attempt to log into the service. For example, a compromised login page may log provided user credentials before logging the user in to the service.  This variation on input capture may be conducted post-compromise using legitimate administrative access as a backup measure to maintain network access through [External Remote Services](https://attack.mitre.org/techniques/T1133) and [Valid Accounts](https://attack.mitre.org/te... Official MITRE Mitigations: M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1056_004', g.title = 'MITRE T1056.004: Credential API Hooking (collection, credential-access)', g.reference_id = 'MITRE-T1056.004', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may hook into Windows application programming interface (API) functions and Linux system functions to collect user credentials. Malicious hooking mechanisms may capture API or function calls that include parameters that reveal user authentication credentials.(Citation: Microsoft TrojanSpy:Win32/Ursnif.gen!I Sept 2017) Unlike [Keylogging](https://attack.mitre.org/techniques/T1056/001), this technique focuses specifically on API functions that include parameters that reveal user credentials.   In Windows, hooking involves redirecting calls to t...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1056_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1057'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1057', g.title = 'MITRE T1057: Process Discovery (discovery)', g.reference_id = 'MITRE-T1057', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get information about running processes on a system. Information obtained could be used to gain an understanding of common software/applications running on systems within the network. Administrator or otherwise elevated access may provide better process details. Adversaries may use the information from [Process Discovery](https://attack.mitre.org/techniques/T1057) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  In Windows...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1057'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1057'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059', g.title = 'MITRE T1059: Command and Scripting Interpreter (execution)', g.reference_id = 'MITRE-T1059', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse command and script interpreters to execute commands, scripts, or binaries. These interfaces and languages provide ways of interacting with computer systems and are a common feature across many different platforms. Most systems come with some built-in command-line interface and scripting capabilities, for example, macOS and Linux distributions include some flavor of [Unix Shell](https://attack.mitre.org/techniques/T1059/004) while Windows installations include the [Windows Command Shell](https://attack.mitre.org/techniques/T1059/003)... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1026 (Privileged Account Management), M1033 (Limit Software Installation), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_001', g.title = 'MITRE T1059.001: PowerShell (execution)', g.reference_id = 'MITRE-T1059.001', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse PowerShell commands and scripts for execution. PowerShell is a powerful interactive command-line interface and scripting environment included in the Windows operating system.(Citation: TechNet PowerShell) PowerShell can also be installed on Linux and macOS.(Citation: Powershell installation) Adversaries can use PowerShell to perform a number of actions, including discovery of information and execution of code. Examples include the <code>Start-Process</code> cmdlet which can be used to run an executable and the <code>Invoke-Command</... Official MITRE Mitigations: M1026 (Privileged Account Management), M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program), M1045 (Code Signing).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_002', g.title = 'MITRE T1059.002: AppleScript (execution)', g.reference_id = 'MITRE-T1059.002', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse AppleScript for execution. AppleScript is a macOS scripting language designed to control applications and parts of the OS via inter-application messages called AppleEvents.(Citation: Apple AppleScript) These AppleEvent messages can be sent independently or easily scripted with AppleScript. These events can locate open windows, send keystrokes, and interact with almost any open application locally or remotely.  Scripts can be run from the command-line via <code>osascript /path/to/script</code> or <code>osascript -e "script here"</cod... Official MITRE Mitigations: M1038 (Execution Prevention), M1045 (Code Signing).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_003', g.title = 'MITRE T1059.003: Windows Command Shell (execution)', g.reference_id = 'MITRE-T1059.003', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse the Windows command shell for execution. The Windows command shell ([cmd](https://attack.mitre.org/software/S0106)) is the primary command prompt on Windows systems. The Windows command prompt can be used to control almost any aspect of a system, with various permission levels required for different subsets of commands. The command prompt can be invoked remotely via [Remote Services](https://attack.mitre.org/techniques/T1021) such as [SSH](https://attack.mitre.org/techniques/T1021/004).(Citation: SSH in Windows)  Batch files (ex: .b... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_004', g.title = 'MITRE T1059.004: Unix Shell (execution)', g.reference_id = 'MITRE-T1059.004', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse Unix shell commands and scripts for execution. Unix shells are the primary command prompt on Linux, macOS, and ESXi systems, though many variations of the Unix shell exist (e.g. sh, ash, bash, zsh, etc.) depending on the specific OS or distribution.(Citation: DieNet Bash)(Citation: Apple ZShell) Unix shells can control every aspect of a system, with certain commands requiring elevated privileges.  Unix shells also support scripts that enable sequential execution of commands as well as other typical programming operations such as con... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_005', g.title = 'MITRE T1059.005: Visual Basic (execution)', g.reference_id = 'MITRE-T1059.005', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse Visual Basic (VB) for execution. VB is a programming language created by Microsoft with interoperability with many Windows technologies such as [Component Object Model](https://attack.mitre.org/techniques/T1559/001) and the [Native API](https://attack.mitre.org/techniques/T1106) through the Windows API. Although tagged as legacy with no planned future evolutions, VB is integrated and supported in the .NET Framework and cross-platform .NET Core.(Citation: VB .NET Mar 2020)(Citation: VB Microsoft)  Derivative languages based on VB hav... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1038 (Execution Prevention), M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_006', g.title = 'MITRE T1059.006: Python (execution)', g.reference_id = 'MITRE-T1059.006', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse Python commands and scripts for execution. Python is a very popular scripting/programming language, with capabilities to perform many functions. Python can be executed interactively from the command-line (via the <code>python.exe</code> interpreter) or via scripts (.py) that can be written and distributed to different systems. Python code can also be compiled into binary executables.(Citation: Zscaler APT31 Covid-19 October 2020)  Python comes with many built-in packages to interact with the underlying system, such as file operation... Official MITRE Mitigations: M1033 (Limit Software Installation), M1038 (Execution Prevention), M1047 (Audit), M1049 (Antivirus/Antimalware).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_007', g.title = 'MITRE T1059.007: JavaScript (execution)', g.reference_id = 'MITRE-T1059.007', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse various implementations of JavaScript for execution. JavaScript (JS) is a platform-independent scripting language (compiled just-in-time at runtime) commonly associated with scripts in webpages, though JS can be executed in runtime environments outside the browser.(Citation: NodeJS)  JScript is the Microsoft implementation of the same scripting standard. JScript is interpreted via the Windows Script engine and thus integrated with many components of Windows such as the [Component Object Model](https://attack.mitre.org/techniques/T15... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1038 (Execution Prevention), M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_008', g.title = 'MITRE T1059.008: Network Device CLI (execution)', g.reference_id = 'MITRE-T1059.008', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse scripting or built-in command line interpreters (CLI) on network devices to execute malicious command and payloads. The CLI is the primary means through which users and administrators interact with the device in order to view system information, modify device operations, or perform diagnostic and administrative functions. CLIs typically contain various permission levels required for different commands.   Scripting interpreters automate tasks and extend functionality beyond the command set included in the network OS. The CLI and scri... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_009'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_009', g.title = 'MITRE T1059.009: Cloud API (execution)', g.reference_id = 'MITRE-T1059.009', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse cloud APIs to execute malicious commands. APIs available in cloud environments provide various functionalities and are a feature-rich method for programmatic access to nearly all aspects of a tenant. These APIs may be utilized through various methods such as command line interpreters (CLIs), in-browser Cloud Shells, [PowerShell](https://attack.mitre.org/techniques/T1059/001) modules like Azure for PowerShell(Citation: Microsoft - Azure PowerShell), or software developer kits (SDKs) available for languages such as [Python](https://at... Official MITRE Mitigations: M1026 (Privileged Account Management), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_009'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_010'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_010', g.title = 'MITRE T1059.010: AutoHotKey & AutoIT (execution)', g.reference_id = 'MITRE-T1059.010', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may execute commands and perform malicious tasks using AutoIT and AutoHotKey automation scripts. AutoIT and AutoHotkey (AHK) are scripting languages that enable users to automate Windows tasks. These automation scripts can be used to perform a wide variety of actions, such as clicking on buttons, entering text, and opening and closing programs.(Citation: AutoIT)(Citation: AutoHotKey)  Adversaries may use AHK (`.ahk`) and AutoIT (`.au3`) scripts to execute malicious code on a victim\'s system. For example, adversaries have used for AHK to execu... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_010'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_011'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_011', g.title = 'MITRE T1059.011: Lua (execution)', g.reference_id = 'MITRE-T1059.011', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse Lua commands and scripts for execution. Lua is a cross-platform scripting and programming language primarily designed for embedded use in applications. Lua can be executed on the command-line (through the stand-alone lua interpreter), via scripts (<code>.lua</code>), or from Lua-embedded programs (through the <code>struct lua_State</code>).(Citation: Lua main page)(Citation: Lua state)  Lua scripts may be executed by adversaries for malicious purposes. Adversaries may incorporate, abuse, or replace existing Lua interpreters to allow... Official MITRE Mitigations: M1033 (Limit Software Installation), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_011'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_012'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_012', g.title = 'MITRE T1059.012: Hypervisor CLI (execution)', g.reference_id = 'MITRE-T1059.012', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse hypervisor command line interpreters (CLIs) to execute malicious commands. Hypervisor CLIs typically enable a wide variety of functionality for managing both the hypervisor itself and the guest virtual machines it hosts.   For example, on ESXi systems, tools such as `esxcli` and `vim-cmd` allow administrators to configure firewall rules and log forwarding on the hypervisor, list virtual machines, start and stop virtual machines, and more.(Citation: Broadcom ESXCLI Reference)(Citation: Crowdstrike Hypervisor Jackpotting Pt 2 2021)(Ci...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_012'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_013'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1059_013', g.title = 'MITRE T1059.013: Container CLI/API (execution)', g.reference_id = 'MITRE-T1059.013', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse built-in CLI tools or API calls to execute malicious commands in containerized environments.  The Docker CLI is used for managing containers via an exposed API point from the `dockerd` daemon. Some common examples of Docker CLI include Docker Desktop CLI and Docker Compose, but users are also able to use SDKs to interact with the API. For example, Docker SDK for Python can be used to run commands within a Python application.(Citation: Docker Desktop CLI)  Adversaries may leverage the Docker CLI, API, or SDK to pull or build Docker i... Official MITRE Mitigations: M1026 (Privileged Account Management), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1059_013'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1068'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1068', g.title = 'MITRE T1068: Exploitation for Privilege Escalation (privilege-escalation)', g.reference_id = 'MITRE-T1068', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may exploit software vulnerabilities in an attempt to elevate privileges. Exploitation of a software vulnerability occurs when an adversary takes advantage of a programming error in a program, service, or within the operating system software or kernel itself to execute adversary-controlled code. Security constructs such as permission levels will often hinder access to information and use of certain techniques, so adversaries will likely need to perform privilege escalation to include use of software exploitation to circumvent those restrictio... Official MITRE Mitigations: M1019 (Threat Intelligence Program), M1038 (Execution Prevention), M1048 (Application Isolation and Sandboxing), M1050 (Exploit Protection).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1068'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1068'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1069', g.title = 'MITRE T1069: Permission Groups Discovery (discovery)', g.reference_id = 'MITRE-T1069', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to discover group and permission settings. This information can help adversaries determine which user accounts and groups are available, the membership of users in particular groups, and which users and groups have elevated permissions.  Adversaries may attempt to discover group permission settings in many different ways. This data may provide the adversary with information about the compromised environment that can be used in follow-on activity and targeting.(Citation: CrowdStrike BloodHound April 2018)', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1069_001', g.title = 'MITRE T1069.001: Local Groups (discovery)', g.reference_id = 'MITRE-T1069.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to find local system groups and permission settings. The knowledge of local system permission groups can help adversaries determine which groups exist and which users belong to a particular group. Adversaries may use this information to determine which users have elevated permissions, such as the users found within the local administrators group.  Commands such as <code>net localgroup</code> of the [Net](https://attack.mitre.org/software/S0039) utility, <code>dscl . -list /Groups</code> on macOS, and <code>groups</code> on Linux c...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1069_002', g.title = 'MITRE T1069.002: Domain Groups (discovery)', g.reference_id = 'MITRE-T1069.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to find domain-level groups and permission settings. The knowledge of domain-level permission groups can help adversaries determine which groups exist and which users belong to a particular group. Adversaries may use this information to determine which users have elevated permissions, such as domain administrators.  Commands such as <code>net group /domain</code> of the [Net](https://attack.mitre.org/software/S0039) utility,  <code>dscacheutil -q group</code> on macOS, and <code>ldapsearch</code> on Linux can list domain-level gro...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1069_003', g.title = 'MITRE T1069.003: Cloud Groups (discovery)', g.reference_id = 'MITRE-T1069.003', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to find cloud groups and permission settings. The knowledge of cloud permission groups can help adversaries determine the particular roles of users and groups within an environment, as well as which users are associated with a particular group.  With authenticated access there are several tools that can be used to find permissions groups. The <code>Get-MsolRole</code> PowerShell cmdlet can be used to obtain roles and permissions groups for Exchange and Office 365 accounts.(Citation: Microsoft Msolrole)(Citation: GitHub Raindance) ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1069_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1071', g.title = 'MITRE T1071: Application Layer Protocol (command-and-control)', g.reference_id = 'MITRE-T1071', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using OSI application layer protocols to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Adversaries may utilize many different protocols, including those used for web browsing, transferring files, electronic mail, DNS, or publishing/subscribing. For connections that occur internally within an enclave (such as those between a proxy or pivot node and other ... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1071_001', g.title = 'MITRE T1071.001: Web Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using application layer protocols associated with web traffic to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as HTTP/S(Citation: CrowdStrike Putter Panda) and WebSocket(Citation: Brazking-Websockets) that carry web traffic may be very common in environments. HTTP/S packets have many fields and headers in which data can be concealed. An a... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1071_002', g.title = 'MITRE T1071.002: File Transfer Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using application layer protocols associated with transferring files to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as SMB(Citation: US-CERT TA18-074A), FTP(Citation: ESET Machete July 2019), FTPS, and TFTP that transfer files may be very common in environments.  Packets produced from these protocols may have many fields and headers in w... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1071_003', g.title = 'MITRE T1071.003: Mail Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using application layer protocols associated with electronic mail delivery to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as SMTP/S, POP3/S, and IMAP that carry electronic mail may be very common in environments.  Packets produced from these protocols may have many fields and headers in which data can be concealed. Data could also be con... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1071_004', g.title = 'MITRE T1071.004: DNS (command-and-control)', g.reference_id = 'MITRE-T1071.004', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using the Domain Name System (DNS) application layer protocol to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   The DNS protocol serves an administrative function in computer networking and thus may be very common in environments. DNS traffic may also be allowed even before network authentication is completed. DNS packets contain many fields and headers i... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1071_005', g.title = 'MITRE T1071.005: Publish/Subscribe Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.005', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using publish/subscribe (pub/sub) application layer protocols to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as <code>MQTT</code>, <code>XMPP</code>, <code>AMQP</code>, and <code>STOMP</code> use a publish/subscribe design, with message distribution managed by a centralized broker.(Citation: wailing crab sub/pub)(Citation: Mandiant APT1 ... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1071_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1072'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1072', g.title = 'MITRE T1072: Software Deployment Tools (execution, lateral-movement)', g.reference_id = 'MITRE-T1072', g.chunk_type = 'narrative', g.phase = 'execution, lateral-movement', g.content = 'Adversaries may gain access to and use centralized software suites installed within an enterprise to execute commands and move laterally through the network. Configuration management and software deployment applications may be used in an enterprise network or cloud environment for routine administration purposes. These systems may also be integrated into CI/CD pipelines. Examples of such solutions include: SCCM, HBSS, Altiris, AWS Systems Manager, Microsoft Intune, Azure Arc, and GCP Deployment Manager.    Access to network-wide or enterprise-wide endpoi... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1072'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1072'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1072'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1078', g.title = 'MITRE T1078: Valid Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of existing accounts as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Compromised credentials may be used to bypass access controls placed on various resources on systems within the network and may even be used for persistent access to remote systems and externally available services, such as VPNs, Outlook Web Access, network devices, and remote desktop.(Citation: volexity_0day_sophos_FW) Compromised credentials may also grant an adversary increased privilege to spec... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1015 (Active Directory Configuration), M1017 (User Training), M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1078_001', g.title = 'MITRE T1078.001: Default Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.001', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of a default account as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Default accounts are those that are built-into an OS, such as the Guest or Administrator accounts on Windows systems. Default accounts also include default factory/provider set accounts on other types of systems, software, or devices, including the root user account in AWS, the root user account in ESXi, and the default service account in Kubernetes.(Citation: Microsoft Local Accounts Feb 2019)(Cit... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1078_002', g.title = 'MITRE T1078.002: Domain Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.002', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of a domain account as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion.(Citation: TechNet Credential Theft) Domain accounts are those managed by Active Directory Domain Services where access and permissions are configured across systems and services that are part of that domain. Domain accounts can cover users, administrators, and services.(Citation: Microsoft AD Accounts)  Adversaries may compromise domain accounts, some with a high level of privileges, through various... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1078_003', g.title = 'MITRE T1078.003: Local Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.003', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of a local account as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Local accounts are those configured by an organization for use by users, remote support, services, or for administration on a single system or service.  Local Accounts may also be abused to elevate privileges and harvest credentials through [OS Credential Dumping](https://attack.mitre.org/techniques/T1003). Password reuse may allow the abuse of local accounts across a set of machines on a network for... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1027 (Password Policies), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1078_004', g.title = 'MITRE T1078.004: Cloud Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.004', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Valid accounts in cloud environments may allow adversaries to perform actions to achieve Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Cloud accounts are those created and configured by an organization for use by users, remote support, services, or for administration of resources within a cloud service provider or SaaS application. Cloud Accounts can exist solely in the cloud; alternatively, they may be hybrid-joined between on-premises systems and the cloud through syncing or federation with other identity sources such as Window... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1078_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1082'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1082', g.title = 'MITRE T1082: System Information Discovery (discovery)', g.reference_id = 'MITRE-T1082', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to get detailed information about the operating system and hardware, including version, patches, hotfixes, service packs, and architecture. Adversaries may use this information to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions. This behavior is distinct from [Local Storage Discovery](https://attack.mitre.org/techniques/T1680) which is an adversary\'s discovery of local drive, disks and/or volumes.  Tools such as [Systeminfo](https://attack.mitre.org/softw...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1082'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1082'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1083'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1083', g.title = 'MITRE T1083: File and Directory Discovery (discovery)', g.reference_id = 'MITRE-T1083', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate files and directories or may search in specific locations of a host or network share for certain information within a file system. Adversaries may use the information from [File and Directory Discovery](https://attack.mitre.org/techniques/T1083) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Many command shell utilities can be used to obtain this information. Examples include <code>dir</code>, <code>tree</code>, <code>ls<...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1083'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1083'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1087', g.title = 'MITRE T1087: Account Discovery (discovery)', g.reference_id = 'MITRE-T1087', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of valid accounts, usernames, or email addresses on a system or within a compromised environment. This information can help adversaries determine which accounts exist, which can aid in follow-on behavior such as brute-forcing, spear-phishing attacks, or account takeovers (e.g., [Valid Accounts](https://attack.mitre.org/techniques/T1078)).  Adversaries may use several methods to enumerate accounts, including abuse of existing tools, built-in commands, and potential misconfigurations that leak account names and role... Official MITRE Mitigations: M1018 (User Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1087_001', g.title = 'MITRE T1087.001: Local Account (discovery)', g.reference_id = 'MITRE-T1087.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of local system accounts. This information can help adversaries determine which local accounts exist on a system to aid in follow-on behavior.  Commands such as <code>net user</code> and <code>net localgroup</code> of the [Net](https://attack.mitre.org/software/S0039) utility and <code>id</code> and <code>groups</code> on macOS and Linux can list local users and groups.(Citation: Mandiant APT1)(Citation: id man page)(Citation: groups man page) On Linux, local users can also be enumerated through the use of the <co... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1087_002', g.title = 'MITRE T1087.002: Domain Account (discovery)', g.reference_id = 'MITRE-T1087.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of domain accounts. This information can help adversaries determine which domain accounts exist to aid in follow-on behavior such as targeting specific accounts which possess particular privileges.  Commands such as <code>net user /domain</code> and <code>net group /domain</code> of the [Net](https://attack.mitre.org/software/S0039) utility, <code>dscacheutil -q group</code> on macOS, and <code>ldapsearch</code> on Linux can list domain users and groups. [PowerShell](https://attack.mitre.org/techniques/T1059/001) ... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1087_003', g.title = 'MITRE T1087.003: Email Account (discovery)', g.reference_id = 'MITRE-T1087.003', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of email addresses and accounts. Adversaries may try to dump Exchange address lists such as global address lists (GALs).(Citation: Microsoft Exchange Address Lists)  In on-premises Exchange and Exchange Online, the <code>Get-GlobalAddressList</code> PowerShell cmdlet can be used to obtain email addresses and accounts from a domain using an authenticated session.(Citation: Microsoft getglobaladdresslist)(Citation: Black Hills Attacking Exchange MailSniper, 2016)  In Google Workspace, the GAL is shared with Microsof...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1087_004', g.title = 'MITRE T1087.004: Cloud Account (discovery)', g.reference_id = 'MITRE-T1087.004', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of cloud accounts. Cloud accounts are those created and configured by an organization for use by users, remote support, services, or for administration of resources within a cloud service provider or SaaS application.  With authenticated access there are several tools that can be used to find accounts. The <code>Get-MsolRoleMember</code> PowerShell cmdlet can be used to obtain account names given a role or permissions group in Office 365.(Citation: Microsoft msolrolemember)(Citation: GitHub Raindance) The Azure CL... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1087_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1090', g.title = 'MITRE T1090: Proxy (command-and-control)', g.reference_id = 'MITRE-T1090', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use a connection proxy to direct network traffic between systems or act as an intermediary for network communications to a command and control server to avoid direct connections to their infrastructure. Many tools exist that enable traffic redirection through proxies or port redirection, including [HTRAN](https://attack.mitre.org/software/S0040), ZXProxy, and ZXPortMap.(Citation: Trend Micro APT Attack Tools) Adversaries use these types of proxies to manage command and control communications, reduce the number of simultaneous outbound net... Official MITRE Mitigations: M1020 (SSL/TLS Inspection), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1090_001', g.title = 'MITRE T1090.001: Internal Proxy (command-and-control)', g.reference_id = 'MITRE-T1090.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an internal proxy to direct command and control traffic between two or more systems in a compromised environment. Many tools exist that enable traffic redirection through proxies or port redirection, including [HTRAN](https://attack.mitre.org/software/S0040), ZXProxy, and ZXPortMap.(Citation: Trend Micro APT Attack Tools) Adversaries use internal proxies to manage command and control communications inside a compromised environment, to reduce the number of simultaneous outbound network connections, to provide resiliency in the face of ... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1090_002', g.title = 'MITRE T1090.002: External Proxy (command-and-control)', g.reference_id = 'MITRE-T1090.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an external proxy to act as an intermediary for network communications to a command and control server to avoid direct connections to their infrastructure. Many tools exist that enable traffic redirection through proxies or port redirection, including [HTRAN](https://attack.mitre.org/software/S0040), ZXProxy, and ZXPortMap.(Citation: Trend Micro APT Attack Tools) Adversaries use these types of proxies to manage command and control communications, to provide resiliency in the face of connection loss, or to ride over existing trusted co... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1090_003', g.title = 'MITRE T1090.003: Multi-hop Proxy (command-and-control)', g.reference_id = 'MITRE-T1090.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may chain together multiple proxies to disguise the source of malicious traffic. Typically, a defender will be able to identify the last proxy traffic traversed before it enters their network; the defender may or may not be able to identify any previous proxies before the last-hop proxy. This technique makes identifying the original source of the malicious traffic even more difficult by requiring the defender to trace malicious traffic through several proxies to identify its source.  For example, adversaries may construct or use onion routing... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1090_004', g.title = 'MITRE T1090.004: Domain Fronting (command-and-control)', g.reference_id = 'MITRE-T1090.004', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may take advantage of routing schemes in Content Delivery Networks (CDNs) and other services which host multiple domains to obfuscate the intended destination of HTTPS traffic or traffic tunneled through HTTPS.(Citation: Fifield Blocking Resistent Communication through domain fronting 2015) Domain fronting involves using different domain names in the SNI field of the TLS header and the Host field of the HTTP header. If both domains are served from the same CDN, then the CDN may route to the address specified in the HTTP header after unwrappin... Official MITRE Mitigations: M1020 (SSL/TLS Inspection).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1090_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1091'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1091', g.title = 'MITRE T1091: Replication Through Removable Media (lateral-movement, initial-access)', g.reference_id = 'MITRE-T1091', g.chunk_type = 'narrative', g.phase = 'lateral-movement, initial-access', g.content = 'Adversaries may move onto systems, possibly those on disconnected or air-gapped networks, by copying malware to removable media and taking advantage of Autorun features when the media is inserted into a system and executes. In the case of Lateral Movement, this may occur through modification of executable files stored on removable media or by copying malware and renaming it to look like a legitimate file to trick users into executing it on a separate system. In the case of Initial Access, this may occur through manual manipulation of the media, modificat... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1091'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1091'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1092'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1092', g.title = 'MITRE T1092: Communication Through Removable Media (command-and-control)', g.reference_id = 'MITRE-T1092', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries can perform command and control between compromised hosts on potentially disconnected networks using removable media to transfer commands from system to system.(Citation: ESET Sednit USBStealer 2014) Both systems would need to be compromised, with the likelihood that an Internet-connected system was compromised first and the second through lateral movement by [Replication Through Removable Media](https://attack.mitre.org/techniques/T1091). Commands and files would be relayed from the disconnected system to the Internet-connected system to whi... Official MITRE Mitigations: M1028 (Operating System Configuration), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1092'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1092'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1092'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1095'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1095', g.title = 'MITRE T1095: Non-Application Layer Protocol (command-and-control)', g.reference_id = 'MITRE-T1095', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an OSI non-application layer protocol for communication between host and C2 server or among infected hosts within a network. The list of possible protocols is extensive.(Citation: Wikipedia OSI) Specific examples include use of network layer protocols, such as the Internet Control Message Protocol (ICMP), transport layer protocols, such as the User Datagram Protocol (UDP), session layer protocols, such as Socket Secure (SOCKS), as well as redirected/tunneled protocols, such as Serial over LAN (SOL).  ICMP communication between hosts i... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1095'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1095'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1095'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098', g.title = 'MITRE T1098: Account Manipulation (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may manipulate accounts to maintain and/or elevate access to victim systems. Account manipulation may consist of any action that preserves or modifies adversary access to a compromised account, such as modifying credentials or permission groups.(Citation: FireEye SMOKEDHAM June 2021) These actions could also include account activity designed to subvert security policies, such as performing iterative password updates to bypass password duration policies and preserve the life of compromised credentials.   In order to create or manipulate accoun... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_001', g.title = 'MITRE T1098.001: Additional Cloud Credentials (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.001', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may add adversary-controlled credentials to a cloud account to maintain persistent access to victim accounts and instances within the environment.  For example, adversaries may add credentials for Service Principals and Applications in addition to existing legitimate credentials in Azure / Entra ID.(Citation: Microsoft SolarWinds Customer Guidance)(Citation: Blue Cloud of Death)(Citation: Blue Cloud of Death Video) These credentials include both x509 keys and passwords.(Citation: Microsoft SolarWinds Customer Guidance) With sufficient permiss... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1030 (Network Segmentation), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_002', g.title = 'MITRE T1098.002: Additional Email Delegate Permissions (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.002', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may grant additional permission levels to maintain persistent access to an adversary-controlled email account.   For example, the <code>Add-MailboxPermission</code> [PowerShell](https://attack.mitre.org/techniques/T1059/001) cmdlet, available in on-premises Exchange and in the cloud-based service Office 365, adds permissions to a mailbox.(Citation: Microsoft - Add-MailboxPermission)(Citation: FireEye APT35 2018)(Citation: Crowdstrike Hiding in Plain Sight 2018) In Google Workspace, delegation can be enabled via the Google Admin console and us... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_003', g.title = 'MITRE T1098.003: Additional Cloud Roles (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.003', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'An adversary may add additional roles or permissions to an adversary-controlled cloud account to maintain persistent access to a tenant. For example, adversaries may update IAM policies in cloud-based environments or add a new global administrator in Office 365 environments.(Citation: AWS IAM Policies and Permissions)(Citation: Google Cloud IAM Policies)(Citation: Microsoft Support O365 Add Another Admin, October 2019)(Citation: Microsoft O365 Admin Roles) With sufficient permissions, a compromised account can gain almost unlimited access to data and set... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_004', g.title = 'MITRE T1098.004: SSH Authorized Keys (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.004', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may modify the SSH <code>authorized_keys</code> file to maintain persistence on a victim host. Linux distributions, macOS, and ESXi hypervisors commonly use key-based authentication to secure the authentication process of SSH sessions for remote management. The <code>authorized_keys</code> file in SSH specifies the SSH keys that can be used for logging into the user account for which the file is configured. This file is usually found in the user\'s home directory under <code>&lt;user-home&gt;/.ssh/authorized_keys</code> (or, on ESXi, `/etc/ssh... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_005', g.title = 'MITRE T1098.005: Device Registration (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.005', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may register a device to an adversary-controlled account. Devices may be registered in a multifactor authentication (MFA) system, which handles authentication to the network, or in a device management system, which handles device access and compliance.  MFA systems, such as Duo or Okta, allow users to associate devices with their accounts in order to complete MFA requirements. An adversary that compromises a user’s credentials may enroll a new device in order to bypass initial MFA requirements and gain persistent access to a network.(Citation... Official MITRE Mitigations: M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_006', g.title = 'MITRE T1098.006: Additional Container Cluster Roles (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.006', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'An adversary may add additional roles or permissions to an adversary-controlled user or service account to maintain persistent access to a container orchestration system. For example, an adversary with sufficient permissions may create a RoleBinding or a ClusterRoleBinding to bind a Role or ClusterRole to a Kubernetes account.(Citation: Kubernetes RBAC)(Citation: Aquasec Kubernetes Attack 2023) Where attribute-based access control (ABAC) is in use, an adversary with sufficient permissions may modify a Kubernetes ABAC policy to give the target account add... Official MITRE Mitigations: M1018 (User Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1098_007', g.title = 'MITRE T1098.007: Additional Local or Domain Groups (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1098.007', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'An adversary may add additional local or domain groups to an adversary-controlled account to maintain persistent access to a system or domain.  On Windows, accounts may use the `net localgroup` and `net group` commands to add existing users to local and domain groups.(Citation: Microsoft Net Localgroup)(Citation: Microsoft Net Group) On Linux, adversaries may use the `usermod` command for the same purpose.(Citation: Linux Usermod)  For example, accounts may be added to the local administrators group on Windows devices to maintain elevated privileges. The...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1098_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1102', g.title = 'MITRE T1102: Web Service (command-and-control)', g.reference_id = 'MITRE-T1102', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service as a means for relaying data to/from a compromised system. Popular websites, cloud services, and social media acting as a mechanism for C2 may give a significant amount of cover due to the likelihood that hosts within a network are already communicating with them prior to a compromise. Using common services, such as those offered by Google, Microsoft, or Twitter, makes it easier for adversaries to hide in expected noise.(Citation: Broadcom BirdyClient Microsoft Graph API 2024) Web service p... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1102_001', g.title = 'MITRE T1102.001: Dead Drop Resolver (command-and-control)', g.reference_id = 'MITRE-T1102.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service to host information that points to additional command and control (C2) infrastructure. Adversaries may post content, known as a dead drop resolver, on Web services with embedded (and often obfuscated/encoded) domains or IP addresses. Once infected, victims will reach out to and be redirected by these resolvers.(Citation: Dead Drop Resolver)  Popular websites and social media acting as a mechanism for C2 may give a significant amount of cover due to the likelihood that hosts within a network... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1102_002', g.title = 'MITRE T1102.002: Bidirectional Communication (command-and-control)', g.reference_id = 'MITRE-T1102.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service as a means for sending commands to and receiving output from a compromised system over the Web service channel. Compromised systems may leverage popular websites and social media to host command and control (C2) instructions. Those infected systems can then send the output from those commands back over that Web service channel. The return traffic may occur in a variety of ways, depending on the Web service being utilized. For example, the return traffic may take the form of the compromised ... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1102_003', g.title = 'MITRE T1102.003: One-Way Communication (command-and-control)', g.reference_id = 'MITRE-T1102.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service as a means for sending commands to a compromised system without receiving return output over the Web service channel. Compromised systems may leverage popular websites and social media to host command and control (C2) instructions. Those infected systems may opt to send the output from those commands back over a different C2 channel, including to another distinct Web service. Alternatively, compromised systems may return no output at all in cases where adversaries want to send instructions ... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1102_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1104'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1104', g.title = 'MITRE T1104: Multi-Stage Channels (command-and-control)', g.reference_id = 'MITRE-T1104', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may create multiple stages for command and control that are employed under different conditions or for certain functions. Use of multiple stages may obfuscate the command and control channel to make detection more difficult.  Remote access tools will call back to the first-stage command and control server for instructions. The first stage may have automated capabilities to collect basic host information, update tools, and upload additional files. A second remote access tool (RAT) could be uploaded at that point to redirect the host to the sec... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1104'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1104'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1104'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1105'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1105', g.title = 'MITRE T1105: Ingress Tool Transfer (command-and-control)', g.reference_id = 'MITRE-T1105', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may transfer tools or other files from an external system into a compromised environment. Tools or files may be copied from an external adversary-controlled system to the victim network through the command and control channel or through alternate protocols such as [ftp](https://attack.mitre.org/software/S0095). Once present, adversaries may also transfer/spread tools between victim devices within a compromised environment (i.e. [Lateral Tool Transfer](https://attack.mitre.org/techniques/T1570)).   On Windows, adversaries may use various utili... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1105'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1105'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1105'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1106'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1106', g.title = 'MITRE T1106: Native API (execution)', g.reference_id = 'MITRE-T1106', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may interact with the native OS application programming interface (API) to execute behaviors. Native APIs provide a controlled means of calling low-level OS services within the kernel, such as those involving hardware/devices, memory, and processes.(Citation: NT API Windows)(Citation: Linux Kernel API) These native APIs are leveraged by the OS during system boot (when other system components are not yet initialized) as well as carrying out tasks and requests during routine operations.  Adversaries may abuse these OS API functions as a means o... Official MITRE Mitigations: M1038 (Execution Prevention), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1106'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1106'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1106'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1110', g.title = 'MITRE T1110: Brute Force (credential-access)', g.reference_id = 'MITRE-T1110', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use brute force techniques to gain access to accounts when passwords are unknown or when password hashes are obtained.(Citation: TrendMicro Pawn Storm Dec 2020) Without knowledge of the password for an account or set of accounts, an adversary may systematically guess the password using a repetitive or iterative mechanism.(Citation: Dragos Crashoverride 2018) Brute forcing passwords can take place via interaction with a service that will check the validity of those credentials or offline against previously acquired credential data, such as... Official MITRE Mitigations: M1018 (User Account Management), M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1110_001', g.title = 'MITRE T1110.001: Password Guessing (credential-access)', g.reference_id = 'MITRE-T1110.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries with no prior knowledge of legitimate credentials within the system or environment may guess passwords to attempt access to accounts. Without knowledge of the password for an account, an adversary may opt to systematically guess the password using a repetitive or iterative mechanism. An adversary may guess login credentials without prior knowledge of system or environment passwords during an operation by using a list of common passwords. Password guessing may or may not take into account the target\'s policies on password complexity or use pol... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1110_002', g.title = 'MITRE T1110.002: Password Cracking (credential-access)', g.reference_id = 'MITRE-T1110.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use password cracking to attempt to recover usable credentials, such as plaintext passwords, when credential material such as password hashes are obtained. [OS Credential Dumping](https://attack.mitre.org/techniques/T1003) can be used to obtain password hashes, this may only get an adversary so far when [Pass the Hash](https://attack.mitre.org/techniques/T1550/002) is not an option. Further,  adversaries may leverage [Data from Configuration Repository](https://attack.mitre.org/techniques/T1602) in order to obtain hashed credentials for n... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1110_003', g.title = 'MITRE T1110.003: Password Spraying (credential-access)', g.reference_id = 'MITRE-T1110.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use a single or small list of commonly used passwords against many different accounts to attempt to acquire valid account credentials. Password spraying uses one password (e.g. \'Password01\'), or a small list of commonly used passwords, that may match the complexity policy of the domain. Logins are attempted with that password against many different accounts on a network to avoid account lockouts that would normally occur when brute forcing a single account with many passwords.(Citation: BlackHillsInfosec Password Spraying)  Typically, man... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1110_004', g.title = 'MITRE T1110.004: Credential Stuffing (credential-access)', g.reference_id = 'MITRE-T1110.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use credentials obtained from breach dumps of unrelated accounts to gain access to target accounts through credential overlap. Occasionally, large numbers of username and password pairs are dumped online when a website or service is compromised and the user account credentials accessed. The information may be useful to an adversary attempting to compromise accounts by taking advantage of the tendency for users to use the same passwords across personal and business accounts.  Credential stuffing is a risky option because it could cause num... Official MITRE Mitigations: M1018 (User Account Management), M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1110_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1111'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1111', g.title = 'MITRE T1111: Multi-Factor Authentication Interception (credential-access)', g.reference_id = 'MITRE-T1111', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may target multi-factor authentication (MFA) mechanisms, (i.e., smart cards, token generators, etc.) to gain access to credentials that can be used to access systems, services, and network resources. Use of MFA is recommended and provides a higher level of security than usernames and passwords alone, but organizations should be aware of techniques that could be used to intercept and bypass these security mechanisms.   If a smart card is used for multi-factor authentication, then a keylogger will need to be used to obtain the password associat... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1111'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1111'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1112'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1112', g.title = 'MITRE T1112: Modify Registry (defense-impairment, persistence)', g.reference_id = 'MITRE-T1112', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence', g.content = 'Adversaries may interact with the Windows Registry as part of a variety of other techniques to aid in defense evasion, persistence, and execution.  Access to specific areas of the Registry depends on account permissions, with some keys requiring administrator-level access. The built-in Windows command-line utility [Reg](https://attack.mitre.org/software/S0075) may be used for local or remote Registry modification.(Citation: Microsoft Reg) Other tools, such as remote access tools, may also contain functionality to interact with the Registry through the Wi... Official MITRE Mitigations: M1024 (Restrict Registry Permissions).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1112'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1112'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1120'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1120', g.title = 'MITRE T1120: Peripheral Device Discovery (discovery)', g.reference_id = 'MITRE-T1120', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to gather information about attached peripheral devices and components connected to a computer system.(Citation: Peripheral Discovery Linux)(Citation: Peripheral Discovery macOS) Peripheral devices could include auxiliary resources that support a variety of functionalities such as keyboards, printers, cameras, smart card readers, or removable storage. The information may be used to enhance their awareness of the system and network environment or may be used for further actions.', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1120'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1120'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1124'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1124', g.title = 'MITRE T1124: System Time Discovery (discovery)', g.reference_id = 'MITRE-T1124', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may gather the system time and/or time zone settings from a local or remote system. The system time is set and stored by services, such as the Windows Time Service on Windows or <code>systemsetup</code> on macOS.(Citation: MSDN System Time)(Citation: Technet Windows Time Service)(Citation: systemsetup mac time) These time settings may also be synchronized between systems and services in an enterprise network, typically accomplished with a network time server within a domain.(Citation: Mac Time Sync)(Citation: linux system time)  System time ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1124'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1124'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1127', g.title = 'MITRE T1127: Trusted Developer Utilities Proxy Execution (stealth, execution)', g.reference_id = 'MITRE-T1127', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may take advantage of trusted developer utilities to proxy execution of malicious payloads. There are many utilities used for software development related tasks that can be used to execute code in various forms to assist in development, debugging, and reverse engineering.(Citation: engima0x3 DNX Bypass)(Citation: engima0x3 RCSI Bypass)(Citation: Exploit Monday WinDbg)(Citation: LOLBAS Tracker) These utilities may often be signed with legitimate certificates that allow them to execute on a system and proxy execution of malicious code through a... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1127_001', g.title = 'MITRE T1127.001: MSBuild (stealth, execution)', g.reference_id = 'MITRE-T1127.001', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may use MSBuild to proxy execution of code through a trusted Windows utility. MSBuild.exe (Microsoft Build Engine) is a software build platform used by Visual Studio. It handles XML formatted project files that define requirements for loading and building various platforms and configurations.(Citation: MSDN MSBuild)  Adversaries can abuse MSBuild to proxy execution of malicious code. The inline task capability of MSBuild that was introduced in .NET version 4 allows for C# or Visual Basic code to be inserted into an XML project file.(Citation:... Official MITRE Mitigations: M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1127_002', g.title = 'MITRE T1127.002: ClickOnce (stealth, execution)', g.reference_id = 'MITRE-T1127.002', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may use ClickOnce applications (.appref-ms and .application files) to proxy execution of code through a trusted Windows utility.(Citation: Burke/CISA ClickOnce BlackHat) ClickOnce is a deployment that enables a user to create self-updating Windows-based .NET applications (i.e., .XBAP, .EXE, or .DLL) that install and run from a file share or web page with minimal user interaction. The application launches as a child process of DFSVC.EXE, which is responsible for installing, launching, and updating the application.(Citation: SpectorOps Medium C... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1042 (Disable or Remove Feature or Program), M1045 (Code Signing).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1127_003', g.title = 'MITRE T1127.003: JamPlus (stealth, execution)', g.reference_id = 'MITRE-T1127.003', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may use `JamPlus` to proxy the execution of a malicious script. `JamPlus` is a build utility tool for code and data build systems. It works with several popular compilers and can be used for generating workspaces in code editors such as Visual Studio.(Citation: JamPlus manual)  Adversaries may abuse the `JamPlus` build utility to execute malicious scripts via a `.jam` file, which describes the build process and required dependencies. Because the malicious script is executed from a reputable developer tool, it may subvert application control s... Official MITRE Mitigations: M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1127_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1129'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1129', g.title = 'MITRE T1129: Shared Modules (execution)', g.reference_id = 'MITRE-T1129', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may execute malicious payloads via loading shared modules. Shared modules are executable files that are loaded into processes to provide access to reusable code, such as specific custom functions or invoking OS API functions (i.e., [Native API](https://attack.mitre.org/techniques/T1106)).  Adversaries may use this functionality as a way to execute arbitrary payloads on a victim system. For example, adversaries can modularize functionality of their malware into shared objects that perform various functions such as managing C2 network communica... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1129'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1129'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1129'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1132', g.title = 'MITRE T1132: Data Encoding (command-and-control)', g.reference_id = 'MITRE-T1132', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may encode data to make the content of command and control traffic more difficult to detect. Command and control (C2) information can be encoded using a standard data encoding system. Use of data encoding may adhere to existing protocol specifications and includes use of ASCII, Unicode, Base64, MIME, or other binary-to-text and character encoding systems.(Citation: Wikipedia Binary-to-text Encoding)(Citation: Wikipedia Character Encoding) Some data encoding systems may also result in data compression, such as gzip. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1132_001', g.title = 'MITRE T1132.001: Standard Encoding (command-and-control)', g.reference_id = 'MITRE-T1132.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may encode data with a standard data encoding system to make the content of command and control traffic more difficult to detect. Command and control (C2) information can be encoded using a standard data encoding system that adheres to existing protocol specifications. Common data encoding schemes include ASCII, Unicode, hexadecimal, Base64, and MIME.(Citation: Wikipedia Binary-to-text Encoding)(Citation: Wikipedia Character Encoding) Some data encoding systems may also result in data compression, such as gzip. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1132_002', g.title = 'MITRE T1132.002: Non-Standard Encoding (command-and-control)', g.reference_id = 'MITRE-T1132.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may encode data with a non-standard data encoding system to make the content of command and control traffic more difficult to detect. Command and control (C2) information can be encoded using a non-standard data encoding system that diverges from existing protocol specifications. Non-standard data encoding schemes may be based on or related to standard data encoding schemes, such as a modified Base64 encoding for the message body of an HTTP request.(Citation: Wikipedia Binary-to-text Encoding)(Citation: Wikipedia Character Encoding) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1132_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1133'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1133', g.title = 'MITRE T1133: External Remote Services (persistence, initial-access)', g.reference_id = 'MITRE-T1133', g.chunk_type = 'narrative', g.phase = 'persistence, initial-access', g.content = 'Adversaries may leverage external-facing remote services to initially access and/or persist within a network. Remote services such as VPNs, Citrix, and other access mechanisms allow users to connect to internal enterprise network resources from external locations. There are often remote service gateways that manage connections and credential authentication for these services. Services such as [Windows Remote Management](https://attack.mitre.org/techniques/T1021/006) and [VNC](https://attack.mitre.org/techniques/T1021/005) can also be used externally.(Cit... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1030 (Network Segmentation), M1032 (Multi-factor Authentication), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1133'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1133'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1134', g.title = 'MITRE T1134: Access Token Manipulation (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1134', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may modify access tokens to operate under a different user or system security context to perform actions and bypass access controls. Windows uses access tokens to determine the ownership of a running process. A user can manipulate access tokens to make a running process appear as though it is the child of a different process or belongs to someone other than the user that started the process. When this occurs, the process also takes on the security context associated with the new token.  An adversary can use built-in Windows API functions to c... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1134_001', g.title = 'MITRE T1134.001: Token Impersonation/Theft (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1134.001', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may duplicate then impersonate another user\'s existing token to escalate privileges and bypass access controls. For example, an adversary can duplicate an existing token using `DuplicateToken` or `DuplicateTokenEx`.(Citation: DuplicateToken function) The token can then be used with `ImpersonateLoggedOnUser` to allow the calling thread to impersonate a logged on user\'s security context, or with `SetThreadToken` to assign the impersonated token to a thread.  An adversary may perform [Token Impersonation/Theft](https://attack.mitre.org/technique... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1134_002', g.title = 'MITRE T1134.002: Create Process with Token (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1134.002', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may create a new process with an existing token to escalate privileges and bypass access controls. Processes can be created with the token and resulting security context of another user using features such as <code>CreateProcessWithTokenW</code> and <code>runas</code>.(Citation: Microsoft RunAs)  Creating processes with a token not associated with the current user may require the credentials of the target user, specific privileges to impersonate that user, or access to the token to be used. For example, the token could be duplicated via [Toke... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1134_003', g.title = 'MITRE T1134.003: Make and Impersonate Token (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1134.003', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may make new tokens and impersonate users to escalate privileges and bypass access controls. For example, if an adversary has a username and password but the user is not logged onto the system the adversary can then create a logon session for the user using the `LogonUser` function.(Citation: LogonUserW function) The function will return a copy of the new session\'s access token and the adversary can use `SetThreadToken` to assign the token to a thread.  This behavior is distinct from [Token Impersonation/Theft](https://attack.mitre.org/techni... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1134_004', g.title = 'MITRE T1134.004: Parent PID Spoofing (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1134.004', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may spoof the parent process identifier (PPID) of a new process to evade process-monitoring defenses or to elevate privileges. New processes are typically spawned directly from their parent, or calling, process unless explicitly specified. One way of explicitly assigning the PPID of a new process is via the <code>CreateProcess</code> API call, which supports a parameter that defines the PPID to use.(Citation: DidierStevens SelectMyParent Nov 2009) This functionality is used by Windows features such as User Account Control (UAC) to correctly s...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1134_005', g.title = 'MITRE T1134.005: SID-History Injection (stealth, privilege-escalation)', g.reference_id = 'MITRE-T1134.005', g.chunk_type = 'narrative', g.phase = 'stealth, privilege-escalation', g.content = 'Adversaries may use SID-History Injection to escalate privileges and bypass access controls. The Windows security identifier (SID) is a unique value that identifies a user or group account. SIDs are used by Windows security in both security descriptors and access tokens.(Citation: Microsoft SID) An account can hold additional SIDs in the SID-History Active Directory attribute, allowing inter-operable account migration between domains (e.g., all values in SID-History are included in access tokens).(Citation: Microsoft SID-History Attribute)   With Domain ... Official MITRE Mitigations: M1015 (Active Directory Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1134_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1135'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1135', g.title = 'MITRE T1135: Network Share Discovery (discovery)', g.reference_id = 'MITRE-T1135', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may look for folders and drives shared on remote systems as a means of identifying sources of information to gather as a precursor for Collection and to identify potential systems of interest for Lateral Movement. Networks often contain shared network drives and folders that enable users to access file directories on various systems across a network.   File sharing over a Windows network occurs over the SMB protocol.(Citation: Wikipedia Shared Resource)(Citation: TechNet Shared Folder) [Net](https://attack.mitre.org/software/S0039) can be use... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1135'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1135'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1136', g.title = 'MITRE T1136: Create Account (persistence)', g.reference_id = 'MITRE-T1136', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may create an account to maintain access to victim systems.(Citation: Symantec WastedLocker June 2020) With a sufficient level of access, creating such accounts may be used to establish secondary credentialed access that does not require persistent remote access tools to be deployed on the system.  Accounts may be created on the local system or within a domain or cloud tenant. In cloud environments, adversaries may create accounts that only have access to specific services, which can reduce the chance of detection. Official MITRE Mitigations: M1026 (Privileged Account Management), M1028 (Operating System Configuration), M1030 (Network Segmentation), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1136_001', g.title = 'MITRE T1136.001: Local Account (persistence)', g.reference_id = 'MITRE-T1136.001', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may create a local account to maintain access to victim systems. Local accounts are those configured by an organization for use by users, remote support, services, or for administration on a single system or service.   For example, with a sufficient level of access, the Windows <code>net user /add</code> command can be used to create a local account.  In Linux, the `useradd` command can be used, while on macOS systems, the <code>dscl -create</code> command can be used. Local accounts may also be added to network devices, often via common [Net... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1136_002', g.title = 'MITRE T1136.002: Domain Account (persistence)', g.reference_id = 'MITRE-T1136.002', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may create a domain account to maintain access to victim systems. Domain accounts are those managed by Active Directory Domain Services where access and permissions are configured across systems and services that are part of that domain. Domain accounts can cover user, administrator, and service accounts. With a sufficient level of access, the <code>net user /add /domain</code> command can be used to create a domain account.(Citation: Savill 1999)  Such accounts may be used to establish secondary credentialed access that does not require pers... Official MITRE Mitigations: M1026 (Privileged Account Management), M1028 (Operating System Configuration), M1030 (Network Segmentation), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1136_003', g.title = 'MITRE T1136.003: Cloud Account (persistence)', g.reference_id = 'MITRE-T1136.003', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may create a cloud account to maintain access to victim systems. With a sufficient level of access, such accounts may be used to establish secondary credentialed access that does not require persistent remote access tools to be deployed on the system.(Citation: Microsoft O365 Admin Roles)(Citation: Microsoft Support O365 Add Another Admin, October 2019)(Citation: AWS Create IAM User)(Citation: GCP Create Cloud Identity Users)(Citation: Microsoft Azure AD Users)  In addition to user accounts, cloud accounts may be associated with services. Clo... Official MITRE Mitigations: M1026 (Privileged Account Management), M1030 (Network Segmentation), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1136_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137', g.title = 'MITRE T1137: Office Application Startup (persistence)', g.reference_id = 'MITRE-T1137', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may leverage Microsoft Office-based applications for persistence between startups. Microsoft Office is a fairly common application suite on Windows-based operating systems within an enterprise network. There are multiple mechanisms that can be used with Office for persistence when an Office-based application is started; this can include the use of Office Template Macros and add-ins.  A variety of features have been discovered in Outlook that can be abused to obtain persistence, such as Outlook rules, forms, and Home Page.(Citation: SensePost ... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program), M1051 (Update Software), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137_001', g.title = 'MITRE T1137.001: Office Template Macros (persistence)', g.reference_id = 'MITRE-T1137.001', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse Microsoft Office templates to obtain persistence on a compromised system. Microsoft Office contains templates that are part of common Office applications and are used to customize styles. The base templates within the application are used each time an application starts.(Citation: Microsoft Change Normal Template)  Office Visual Basic for Applications (VBA) macros(Citation: MSDN VBA in Office) can be inserted into the base template and used to execute code when the respective Office application starts in order to obtain persistence.... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137_002', g.title = 'MITRE T1137.002: Office Test (persistence)', g.reference_id = 'MITRE-T1137.002', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse the Microsoft Office "Office Test" Registry key to obtain persistence on a compromised system. An Office Test Registry location exists that allows a user to specify an arbitrary DLL that will be executed every time an Office application is started. This Registry key is thought to be used by Microsoft to load DLLs for testing and debugging purposes while developing Office applications. This Registry key is not created by default during an Office installation.(Citation: Hexacorn Office Test)(Citation: Palo Alto Office Test Sofacy)  Th... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137_003', g.title = 'MITRE T1137.003: Outlook Forms (persistence)', g.reference_id = 'MITRE-T1137.003', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse Microsoft Outlook forms to obtain persistence on a compromised system. Outlook forms are used as templates for presentation and functionality in Outlook messages. Custom Outlook forms can be created that will execute code when a specifically crafted email is sent by an adversary utilizing the same custom Outlook form.(Citation: SensePost Outlook Forms)  Once malicious forms have been added to the user’s mailbox, they will be loaded when Outlook is started. Malicious forms will execute when an adversary sends a specifically crafted e... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137_004', g.title = 'MITRE T1137.004: Outlook Home Page (persistence)', g.reference_id = 'MITRE-T1137.004', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse Microsoft Outlook\'s Home Page feature to obtain persistence on a compromised system. Outlook Home Page is a legacy feature used to customize the presentation of Outlook folders. This feature allows for an internal or external URL to be loaded and presented whenever a folder is opened. A malicious HTML page can be crafted that will execute code when loaded by Outlook Home Page.(Citation: SensePost Outlook Home Page)  Once malicious home pages have been added to the user’s mailbox, they will be loaded when Outlook is started. Maliciou... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137_005', g.title = 'MITRE T1137.005: Outlook Rules (persistence)', g.reference_id = 'MITRE-T1137.005', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse Microsoft Outlook rules to obtain persistence on a compromised system. Outlook rules allow a user to define automated behavior to manage email messages. A benign rule might, for example, automatically move an email to a particular folder in Outlook if it contains specific words from a specific sender. Malicious Outlook rules can be created that can trigger code execution when an adversary sends a specifically crafted email to that user.(Citation: SilentBreak Outlook Rules)  Once malicious rules have been added to the user’s mailbox,... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1137_006', g.title = 'MITRE T1137.006: Add-ins (persistence)', g.reference_id = 'MITRE-T1137.006', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse Microsoft Office add-ins to obtain persistence on a compromised system. Office add-ins can be used to add functionality to Office programs.(Citation: Microsoft Office Add-ins) There are different types of add-ins that can be used by the various Office products; including Word/Excel add-in Libraries (WLL/XLL), VBA add-ins, Office Component Object Model (COM) add-ins, automation add-ins, VBA Editor (VBE), Visual Studio Tools for Office (VSTO) add-ins, and Outlook add-ins.(Citation: MRWLabs Office Persistence Add-ins)(Citation: FireEye... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1137_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1176', g.title = 'MITRE T1176: Software Extensions (persistence)', g.reference_id = 'MITRE-T1176', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse software extensions to establish persistent access to victim systems. Software extensions are modular components that enhance or customize the functionality of software applications, including web browsers, Integrated Development Environments (IDEs), and other platforms.(Citation: Chrome Extension C2 Malware)(Citation: Abramovsky VSCode Security) Extensions are typically installed via official marketplaces, app stores, or manually loaded by users, and they often inherit the permissions and access levels of the host application.     ... Official MITRE Mitigations: M1017 (User Training), M1033 (Limit Software Installation), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1176_001', g.title = 'MITRE T1176.001: Browser Extensions (persistence)', g.reference_id = 'MITRE-T1176.001', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse internet browser extensions to establish persistent access to victim systems. Browser extensions or plugins are small programs that can add functionality to and customize aspects of internet browsers. They can be installed directly via a local file or custom URL or through a browser\'s app store - an official online platform where users can browse, install, and manage extensions for a specific web browser. Extensions generally inherit the web browser\'s permissions previously granted.(Citation: Wikipedia Browser Extension)(Citation: C... Official MITRE Mitigations: M1017 (User Training), M1033 (Limit Software Installation), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1176_002', g.title = 'MITRE T1176.002: IDE Extensions (persistence)', g.reference_id = 'MITRE-T1176.002', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse an integrated development environment (IDE) extension to establish persistent access to victim systems.(Citation: Mnemonic misuse visual studio) IDEs such as Visual Studio Code, IntelliJ IDEA, and Eclipse support extensions - software components that add features like code linting, auto-completion, task automation, or integration with tools like Git and Docker. A malicious extension can be installed through an extension marketplace (i.e., [Compromise Software Dependencies and Development Tools](https://attack.mitre.org/techniques/T1... Official MITRE Mitigations: M1017 (User Training), M1033 (Limit Software Installation), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1176_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1187'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1187', g.title = 'MITRE T1187: Forced Authentication (credential-access)', g.reference_id = 'MITRE-T1187', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may gather credential material by invoking or forcing a user to automatically provide authentication information through a mechanism in which they can intercept that information.  The Server Message Block (SMB) protocol is commonly used in Windows networks for authentication and communication between systems for access to resources and file sharing. When a Windows system attempts to connect to an SMB resource it will automatically attempt to authenticate and send credential information for the current user to the remote system.(Citation: Wiki... Official MITRE Mitigations: M1027 (Password Policies), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1187'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1187'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1189'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1189', g.title = 'MITRE T1189: Drive-by Compromise (initial-access)', g.reference_id = 'MITRE-T1189', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may gain access to a system through a user visiting a website over the normal course of browsing. Multiple ways of delivering exploit code to a browser exist (i.e., [Drive-by Target](https://attack.mitre.org/techniques/T1608/004)), including:  * A legitimate website is compromised, allowing adversaries to inject malicious code * Script files served to a legitimate website from a publicly writeable cloud storage bucket are modified by an adversary * Malicious ads are paid for and served through legitimate ad providers (i.e., [Malvertising](htt... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1048 (Application Isolation and Sandboxing), M1050 (Exploit Protection).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1189'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1189'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1190'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1190', g.title = 'MITRE T1190: Exploit Public-Facing Application (initial-access)', g.reference_id = 'MITRE-T1190', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may attempt to exploit a weakness in an Internet-facing host or system to initially access a network. The weakness in the system can be a software bug, a temporary glitch, or a misconfiguration.  Exploited applications are often websites/web servers, but can also include databases (like SQL), standard services (like SMB or SSH), network device administration and management protocols (like SNMP and Smart Install), and any other system with Internet-accessible open sockets.(Citation: NVD CVE-2016-6662)(Citation: CIS Multiple SMB Vulnerabilities... Official MITRE Mitigations: M1016 (Vulnerability Scanning), M1026 (Privileged Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1190'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1190'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1195', g.title = 'MITRE T1195: Supply Chain Compromise (initial-access)', g.reference_id = 'MITRE-T1195', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate products or product delivery mechanisms prior to receipt by a final consumer for the purpose of data or system compromise.  Supply chain compromise can take place at any stage of the supply chain including:  * Manipulation of development tools * Manipulation of a development environment * Manipulation of source code repositories (public or private) * Manipulation of source code in open-source dependencies * Manipulation of software update/distribution mechanisms * Compromised/infected system images (removable media infected at ... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1016 (Vulnerability Scanning), M1018 (User Account Management), M1033 (Limit Software Installation).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1195_001', g.title = 'MITRE T1195.001: Compromise Software Dependencies and Development Tools (initial-access)', g.reference_id = 'MITRE-T1195.001', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate software dependencies and development tools prior to receipt by a final consumer for the purpose of data or system compromise. Applications often depend on external software to function properly. Popular open source projects that are used as dependencies in many applications, such as pip and NPM packages, may be targeted as a means to add malicious code to users of the dependency.(Citation: Trendmicro NPM Compromise)(Citation: Bitdefender NPM Repositories Compromised 2021)(Citation: MANDVI Malicious npm and PyPI Packages Disgui... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1016 (Vulnerability Scanning), M1033 (Limit Software Installation), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1195_002', g.title = 'MITRE T1195.002: Compromise Software Supply Chain (initial-access)', g.reference_id = 'MITRE-T1195.002', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate application software prior to receipt by a final consumer for the purpose of data or system compromise. Supply chain compromise of software can take place in a number of ways, including manipulation of the application source code, manipulation of the update/distribution mechanism for that software, or replacing compiled releases with a modified version.  Targeting may be specific to a desired victim set or may be distributed to a broad set of consumers but only move on to additional tactics on specific victims.(Citation: Avast ... Official MITRE Mitigations: M1016 (Vulnerability Scanning), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1195_003', g.title = 'MITRE T1195.003: Compromise Hardware Supply Chain (initial-access)', g.reference_id = 'MITRE-T1195.003', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate hardware components in products prior to receipt by a final consumer for the purpose of data or system compromise. By modifying hardware or firmware in the supply chain, adversaries can insert a backdoor into consumer networks that may be difficult to detect and give the adversary a high degree of control over the system. Hardware backdoors may be inserted into various devices, such as servers, workstations, network infrastructure, or peripherals. Official MITRE Mitigations: M1046 (Boot Integrity).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1195_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1197'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1197', g.title = 'MITRE T1197: BITS Jobs (stealth, persistence, execution)', g.reference_id = 'MITRE-T1197', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, execution', g.content = 'Adversaries may abuse BITS jobs to persistently execute code and perform various background tasks. Windows Background Intelligent Transfer Service (BITS) is a low-bandwidth, asynchronous file transfer mechanism exposed through [Component Object Model](https://attack.mitre.org/techniques/T1559/001) (COM).(Citation: Microsoft COM)(Citation: Microsoft BITS) BITS is commonly used by updaters, messengers, and other applications preferred to operate in the background (using available idle bandwidth) without interrupting other networked applications. File trans... Official MITRE Mitigations: M1018 (User Account Management), M1028 (Operating System Configuration), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1197'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1197'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1197'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1199'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1199', g.title = 'MITRE T1199: Trusted Relationship (initial-access)', g.reference_id = 'MITRE-T1199', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may breach or otherwise leverage organizations who have access to intended victims. Access through trusted third party relationship abuses an existing connection that may not be protected or receives less scrutiny than standard mechanisms of gaining access to a network.  Organizations often grant elevated access to second or third-party external providers in order to allow them to manage internal systems as well as cloud-based environments. Some examples of these relationships include IT services contractors, managed security providers, infra... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1199'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1199'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1200'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1200', g.title = 'MITRE T1200: Hardware Additions (initial-access)', g.reference_id = 'MITRE-T1200', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may physically introduce computer accessories, networking hardware, or other computing devices into a system or network that can be used as a vector to gain access. Rather than just connecting and distributing payloads via removable storage (i.e. [Replication Through Removable Media](https://attack.mitre.org/techniques/T1091)), more robust hardware additions can be used to introduce new functionalities and/or features into a system that can then be abused.  While public references of usage by threat actors are scarce, many red teams/penetrati... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1200'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1200'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1201'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1201', g.title = 'MITRE T1201: Password Policy Discovery (discovery)', g.reference_id = 'MITRE-T1201', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to access detailed information about the password policy used within an enterprise network or cloud environment. Password policies are a way to enforce complex passwords that are difficult to guess or crack through [Brute Force](https://attack.mitre.org/techniques/T1110). This information may help the adversary to create a list of common passwords and launch dictionary and/or brute force attacks which adhere to the policy (e.g. if the minimum password length should be 8, then not trying passwords such as \'pass123\'; not checking fo... Official MITRE Mitigations: M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1201'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1201'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1203'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1203', g.title = 'MITRE T1203: Exploitation for Client Execution (execution)', g.reference_id = 'MITRE-T1203', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may exploit software vulnerabilities in client applications to execute code. Vulnerabilities can exist in software due to unsecure coding practices that can lead to unanticipated behavior. Adversaries can take advantage of certain vulnerabilities through targeted exploitation for the purpose of arbitrary code execution. Oftentimes the most valuable exploits to an offensive toolkit are those that can be used to obtain code execution on a remote system because they can be used to gain access to that system. Users will expect to see files relate... Official MITRE Mitigations: M1048 (Application Isolation and Sandboxing), M1050 (Exploit Protection), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1203'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1203'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1203'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1204', g.title = 'MITRE T1204: User Execution (execution)', g.reference_id = 'MITRE-T1204', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'An adversary may rely upon specific actions by a user in order to gain execution. Users may be subjected to social engineering to get them to execute malicious code by, for example, opening a malicious document file or link. These user actions will typically be observed as follow-on behavior from forms of [Phishing](https://attack.mitre.org/techniques/T1566).  While [User Execution](https://attack.mitre.org/techniques/T1204) frequently occurs shortly after Initial Access it may occur at other phases of an intrusion, such as when an adversary places a fil... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention), M1033 (Limit Software Installation).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1204_001', g.title = 'MITRE T1204.001: Malicious Link (execution)', g.reference_id = 'MITRE-T1204.001', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'An adversary may rely upon a user clicking a malicious link in order to gain execution. Users may be subjected to social engineering to get them to click on a link that will lead to code execution. This user action will typically be observed as follow-on behavior from [Spearphishing Link](https://attack.mitre.org/techniques/T1566/002). Clicking on a link may also lead to other execution techniques such as exploitation of a browser or application vulnerability via [Exploitation for Client Execution](https://attack.mitre.org/techniques/T1203). Links may al... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1204_002', g.title = 'MITRE T1204.002: Malicious File (execution)', g.reference_id = 'MITRE-T1204.002', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'An adversary may rely upon a user opening a malicious file in order to gain execution. Users may be subjected to social engineering to get them to open a file that will lead to code execution. This user action will typically be observed as follow-on behavior from [Spearphishing Attachment](https://attack.mitre.org/techniques/T1566/001). Adversaries may use several types of files that require a user to execute them, including .doc, .pdf, .xls, .rtf, .scr, .exe, .lnk, .pif, .cpl, .reg, and .iso.(Citation: Mandiant Trojanized Windows 10)  Adversaries may em... Official MITRE Mitigations: M1017 (User Training), M1038 (Execution Prevention), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1204_003', g.title = 'MITRE T1204.003: Malicious Image (execution)', g.reference_id = 'MITRE-T1204.003', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may rely on a user running a malicious image to facilitate execution. Amazon Web Services (AWS) Amazon Machine Images (AMIs), Google Cloud Platform (GCP) Images, and Azure Images as well as popular container runtimes such as Docker can be backdoored. Backdoored images may be uploaded to a public repository via [Upload Malware](https://attack.mitre.org/techniques/T1608/001), and users may then download and deploy an instance or container from the image without realizing the image is malicious, thus bypassing techniques that specifically achiev... Official MITRE Mitigations: M1017 (User Training), M1031 (Network Intrusion Prevention), M1045 (Code Signing), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1204_004', g.title = 'MITRE T1204.004: Malicious Copy and Paste (execution)', g.reference_id = 'MITRE-T1204.004', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'An adversary may rely upon a user copying and pasting code in order to gain execution. Users may be subjected to social engineering to get them to copy and paste code directly into a [Command and Scripting Interpreter](https://attack.mitre.org/techniques/T1059). One such strategy is "ClickFix," in which adversaries present users with seemingly helpful solutions—such as prompts to fix errors or complete CAPTCHAs—that instead instruct the user to copy and paste malicious code.  Malicious websites, such as those used in [Drive-by Compromise](https://attack.... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1204_005', g.title = 'MITRE T1204.005: Malicious Library (execution)', g.reference_id = 'MITRE-T1204.005', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may rely on a user installing a malicious library to facilitate execution. Threat actors may [Upload Malware](https://attack.mitre.org/techniques/T1608/001) to package managers such as NPM and PyPi, as well as to public code repositories such as GitHub. Users may install libraries without realizing they are malicious, thus bypassing techniques that specifically achieve Initial Access. This can lead to the execution of malicious code, such as code that establishes persistence, steals data, or mines cryptocurrency.(Citation: Datadog Security La... Official MITRE Mitigations: M1017 (User Training), M1031 (Network Intrusion Prevention), M1033 (Limit Software Installation).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1204_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1205', g.title = 'MITRE T1205: Traffic Signaling (stealth, persistence, command-and-control)', g.reference_id = 'MITRE-T1205', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, command-and-control', g.content = 'Adversaries may use traffic signaling to hide open ports or other malicious functionality used for persistence or command and control. Traffic signaling involves the use of a magic value or sequence that must be sent to a system to trigger a special response, such as opening a closed port or executing a malicious task. This may take the form of sending a series of packets with certain characteristics before a port will be opened that the adversary can use for command and control. Usually this series of packets consists of attempted connections to a prede... Official MITRE Mitigations: M1037 (Filter Network Traffic), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1205_001', g.title = 'MITRE T1205.001: Port Knocking (stealth, persistence, command-and-control)', g.reference_id = 'MITRE-T1205.001', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, command-and-control', g.content = 'Adversaries may use port knocking to hide open ports used for persistence or command and control. To enable a port, an adversary sends a series of attempted connections to a predefined sequence of closed ports. After the sequence is completed, opening a port is often accomplished by the host based firewall, but could also be implemented by custom software.  This technique has been observed both for the dynamic opening of a listening port as well as the initiating of a connection to a listening server on a different system.  The observation of the signal ... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1205_002', g.title = 'MITRE T1205.002: Socket Filters (stealth, persistence, command-and-control)', g.reference_id = 'MITRE-T1205.002', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, command-and-control', g.content = 'Adversaries may attach filters to a network socket to monitor then activate backdoors used for persistence or command and control. With elevated permissions, adversaries can use features such as the `libpcap` library to open sockets and install filters to allow or disallow certain types of data to come through the socket. The filter may apply to all traffic passing through the specified network interface (or every interface if not specified). When the network interface receives a packet matching the filter criteria, additional actions can be triggered on... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1205_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1212'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1212', g.title = 'MITRE T1212: Exploitation for Credential Access (credential-access)', g.reference_id = 'MITRE-T1212', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may exploit software vulnerabilities in an attempt to collect credentials. Exploitation of a software vulnerability occurs when an adversary takes advantage of a programming error in a program, service, or within the operating system software or kernel itself to execute adversary-controlled code.   Credentialing and authentication mechanisms may be targeted for exploitation by adversaries as a means to gain access to useful credentials or circumvent the process to gain authenticated access to systems. One example of this is `MS14-068`, which ... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1019 (Threat Intelligence Program), M1048 (Application Isolation and Sandboxing), M1050 (Exploit Protection).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1212'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1212'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1217'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1217', g.title = 'MITRE T1217: Browser Information Discovery (discovery)', g.reference_id = 'MITRE-T1217', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate information about browsers to learn more about compromised environments. Data saved by browsers (such as bookmarks, accounts, and browsing history) may reveal a variety of personal information about users (e.g., banking sites, relationships/interests, social media, etc.) as well as details about internal network resources such as servers, tools/dashboards, or other related infrastructure.(Citation: Kaspersky Autofill)  Browser information may also highlight additional targets after an adversary has access to valid credentials, e...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1217'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1217'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1219', g.title = 'MITRE T1219: Remote Access Tools (command-and-control)', g.reference_id = 'MITRE-T1219', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'An adversary may use legitimate remote access tools to establish an interactive command and control channel within a network. Remote access tools create a session between two trusted hosts through a graphical interface, a command line interaction, a protocol tunnel via development or management software, or hardware-level access such as KVM (Keyboard, Video, Mouse) over IP solutions. Desktop support software (usually graphical interface) and remote management software (typically command line interface) allow a user to control a computer remotely as if th... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1034 (Limit Hardware Installation), M1037 (Filter Network Traffic), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1219_001', g.title = 'MITRE T1219.001: IDE Tunneling (command-and-control)', g.reference_id = 'MITRE-T1219.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may abuse Integrated Development Environment (IDE) software with remote development features to establish an interactive command and control channel on target systems within a network. IDE tunneling combines SSH, port forwarding, file sharing, and debugging into a single secure connection, letting developers work on remote systems as if they were local. Unlike SSH and port forwarding, IDE tunneling encapsulates an entire session and may use proprietary tunneling protocols alongside SSH, allowing adversaries to blend in with legitimate develop... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1219_002', g.title = 'MITRE T1219.002: Remote Desktop Software (command-and-control)', g.reference_id = 'MITRE-T1219.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'An adversary may use legitimate desktop support software to establish an interactive command and control channel to target systems within networks. Desktop support software provides a graphical interface for remotely controlling another computer, transmitting the display output, keyboard input, and mouse control between devices using various protocols. Desktop support software tools, such as `VNC`, `Team Viewer`, `AnyDesk`, `ScreenConnect`, `LogMein`, `AmmyyAdmin`, and other remote monitoring and management (RMM) tools, are commonly used as legitimate te... Official MITRE Mitigations: M1037 (Filter Network Traffic), M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1219_003', g.title = 'MITRE T1219.003: Remote Access Hardware (command-and-control)', g.reference_id = 'MITRE-T1219.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'An adversary may use legitimate remote access hardware to establish an interactive command and control channel to target systems within networks. These services, including IP-based keyboard, video, or mouse (KVM) devices such as TinyPilot and PiKVM, are commonly used as legitimate tools and may be allowed by peripheral device policies within a target environment.    Remote access hardware may be physically installed and used post-compromise as an alternate communications channel for redundant access or as a way to establish an interactive remote session ... Official MITRE Mitigations: M1034 (Limit Hardware Installation).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1219_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1482'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1482', g.title = 'MITRE T1482: Domain Trust Discovery (discovery)', g.reference_id = 'MITRE-T1482', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to gather information on domain trust relationships that may be used to identify lateral movement opportunities in Windows multi-domain/forest environments. Domain trusts provide a mechanism for a domain to allow access to resources based on the authentication procedures of another domain.(Citation: Microsoft Trusts) Domain trusts allow the users of the trusted domain to access resources in the trusting domain. The information discovered may help the adversary conduct [SID-History Injection](https://attack.mitre.org/techniques/T11... Official MITRE Mitigations: M1030 (Network Segmentation), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1482'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1482'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1484', g.title = 'MITRE T1484: Domain or Tenant Policy Modification (defense-impairment, privilege-escalation)', g.reference_id = 'MITRE-T1484', g.chunk_type = 'narrative', g.phase = 'defense-impairment, privilege-escalation', g.content = 'Adversaries may modify the configuration settings of a domain or identity tenant to evade defenses and/or escalate privileges in centrally managed environments. Such services provide a centralized means of managing identity resources such as devices and accounts, and often include configuration settings that may apply between domains or tenants such as trust relationships, identity syncing, or identity federation.  Modifications to domain or tenant settings may include altering domain Group Policy Objects (GPOs) in Microsoft Active Directory (AD) or chan... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1484_001', g.title = 'MITRE T1484.001: Group Policy Modification (defense-impairment, privilege-escalation)', g.reference_id = 'MITRE-T1484.001', g.chunk_type = 'narrative', g.phase = 'defense-impairment, privilege-escalation', g.content = 'Adversaries may modify Group Policy Objects (GPOs) to subvert the intended discretionary access controls for a domain, usually with the intention of escalating privileges on the domain. Group policy allows for centralized management of user and computer settings in Active Directory (AD). GPOs are containers for group policy settings made up of files stored within a predictable network path `\\<DOMAIN>\\SYSVOL\\<DOMAIN>\\Policies\\`.(Citation: TechNet Group Policy Basics)(Citation: ADSecurity GPO Persistence 2016)   Like other objects in AD, GPOs have access c... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1484_002', g.title = 'MITRE T1484.002: Trust Modification (defense-impairment, privilege-escalation)', g.reference_id = 'MITRE-T1484.002', g.chunk_type = 'narrative', g.phase = 'defense-impairment, privilege-escalation', g.content = 'Adversaries may add new domain trusts, modify the properties of existing domain trusts, or otherwise change the configuration of trust relationships between domains and tenants to evade defenses and/or elevate privileges.Trust details, such as whether or not user identities are federated, allow authentication and authorization properties to apply between domains or tenants for the purpose of accessing shared resources.(Citation: Microsoft - Azure AD Federation) These trust objects may include accounts, credentials, and other authentication material appli... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1484_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1485'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1485', g.title = 'MITRE T1485: Data Destruction (impact)', g.reference_id = 'MITRE-T1485', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may destroy data and files on specific systems or in large numbers on a network to interrupt availability to systems, services, and network resources. Data destruction is likely to render stored data irrecoverable by forensic techniques through overwriting files or data on local and remote drives.(Citation: Symantec Shamoon 2012)(Citation: FireEye Shamoon Nov 2016)(Citation: Palo Alto Shamoon Nov 2016)(Citation: Kaspersky StoneDrill 2017)(Citation: Unit 42 Shamoon3 2018)(Citation: Talos Olympic Destroyer 2018) Common operating system file del... Official MITRE Mitigations: M1018 (User Account Management), M1032 (Multi-factor Authentication), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1485'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1485'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1485_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1485_001', g.title = 'MITRE T1485.001: Lifecycle-Triggered Deletion (impact)', g.reference_id = 'MITRE-T1485.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may modify the lifecycle policies of a cloud storage bucket to destroy all objects stored within.    Cloud storage buckets often allow users to set lifecycle policies to automate the migration, archival, or deletion of objects after a set period of time.(Citation: AWS Storage Lifecycles)(Citation: GCP Storage Lifecycles)(Citation: Azure Storage Lifecycles) If a threat actor has sufficient permissions to modify these policies, they may be able to delete all objects at once.   For example, in AWS environments, an adversary with the `PutLifecycl... Official MITRE Mitigations: M1018 (User Account Management), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1485_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1485_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1486'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1486', g.title = 'MITRE T1486: Data Encrypted for Impact (impact)', g.reference_id = 'MITRE-T1486', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may encrypt data on target systems or on large numbers of systems in a network to interrupt availability to system and network resources. They can attempt to render stored data inaccessible by encrypting files or data on local and remote drives and withholding access to a decryption key. This may be done in order to extract monetary compensation from a victim in exchange for decryption or a decryption key (ransomware) or to render data permanently inaccessible in cases where the key is not saved or transmitted.(Citation: US-CERT Ransomware 20... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1486'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1486'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1489'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1489', g.title = 'MITRE T1489: Service Stop (impact)', g.reference_id = 'MITRE-T1489', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may stop or disable services on a system to render those services unavailable to legitimate users. Stopping critical services or processes can inhibit or stop response to an incident or aid in the adversary\'s overall objectives to cause damage to the environment.(Citation: Talos Olympic Destroyer 2018)(Citation: Novetta Blockbuster)   Adversaries may accomplish this by disabling individual services of high importance to an organization, such as <code>MSExchangeIS</code>, which will make Exchange content inaccessible.(Citation: Novetta Blockbu... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions), M1030 (Network Segmentation).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1489'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1489'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1490'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1490', g.title = 'MITRE T1490: Inhibit System Recovery (impact)', g.reference_id = 'MITRE-T1490', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may delete or remove built-in data and turn off services designed to aid in the recovery of a corrupted system to prevent recovery.(Citation: Talos Olympic Destroyer 2018)(Citation: FireEye WannaCry 2017) This may deny access to available backups and recovery options.  Operating systems may contain features that can help fix corrupted systems, such as a backup catalog, volume shadow copies, and automatic repair features. Adversaries may disable or delete system recovery features to augment the effects of [Data Destruction](https://attack.mitr... Official MITRE Mitigations: M1018 (User Account Management), M1028 (Operating System Configuration), M1038 (Execution Prevention), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1490'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1490'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1491', g.title = 'MITRE T1491: Defacement (impact)', g.reference_id = 'MITRE-T1491', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may modify visual content available internally or externally to an enterprise network, thus affecting the integrity of the original content. Reasons for [Defacement](https://attack.mitre.org/techniques/T1491) include delivering messaging, intimidation, or claiming (possibly false) credit for an intrusion. Disturbing or offensive images may be used as a part of [Defacement](https://attack.mitre.org/techniques/T1491) in order to cause user discomfort, or to pressure compliance with accompanying messages.(Citation: Defacement Attacks) Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1491_001', g.title = 'MITRE T1491.001: Internal Defacement (impact)', g.reference_id = 'MITRE-T1491.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'An adversary may deface systems internal to an organization in an attempt to intimidate or mislead users, thus discrediting the integrity of the systems. This may take the form of modifications to internal websites or server login messages, or directly to user systems with the replacement of the desktop wallpaper.(Citation: Novetta Blockbuster)(Citation: Varonis) Disturbing or offensive images may be used as a part of [Internal Defacement](https://attack.mitre.org/techniques/T1491/001) in order to cause user discomfort, or to pressure compliance with acc... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1491_002', g.title = 'MITRE T1491.002: External Defacement (impact)', g.reference_id = 'MITRE-T1491.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'An adversary may deface systems external to an organization in an attempt to deliver messaging, intimidate, or otherwise mislead an organization or users. [External Defacement](https://attack.mitre.org/techniques/T1491/002) may ultimately cause users to distrust the systems and to question/discredit the system’s integrity. Externally-facing websites are a common victim of defacement; often targeted by adversary and hacktivist groups in order to push a political message or spread propaganda.(Citation: FireEye Cyber Threats to Media Industries)(Citation: K... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1491_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1495'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1495', g.title = 'MITRE T1495: Firmware Corruption (impact)', g.reference_id = 'MITRE-T1495', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may overwrite or corrupt the flash memory contents of system BIOS or other firmware in devices attached to a system in order to render them inoperable or unable to boot, thus denying the availability to use the devices and/or the system.(Citation: Symantec Chernobyl W95.CIH) Firmware is software that is loaded and executed from non-volatile memory on hardware devices in order to initialize and manage device functionality. These devices may include the motherboard, hard drive, or video cards.  In general, adversaries may manipulate, overwrite,... Official MITRE Mitigations: M1026 (Privileged Account Management), M1046 (Boot Integrity), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1495'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1495'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1496', g.title = 'MITRE T1496: Resource Hijacking (impact)', g.reference_id = 'MITRE-T1496', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage the resources of co-opted systems to complete resource-intensive tasks, which may impact system and/or hosted service availability.   Resource hijacking may take a number of different forms. For example, adversaries may:  * Leverage compute resources in order to mine cryptocurrency * Sell network bandwidth to proxy networks * Generate SMS traffic for profit * Abuse cloud-based messaging services to send large quantities of spam messages  In some cases, adversaries may leverage multiple types of Resource Hijacking at once.(Citatio...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1496_001', g.title = 'MITRE T1496.001: Compute Hijacking (impact)', g.reference_id = 'MITRE-T1496.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage the compute resources of co-opted systems to complete resource-intensive tasks, which may impact system and/or hosted service availability.   One common purpose for [Compute Hijacking](https://attack.mitre.org/techniques/T1496/001) is to validate transactions of cryptocurrency networks and earn virtual currency. Adversaries may consume enough system resources to negatively impact and/or cause affected machines to become unresponsive.(Citation: Kaspersky Lazarus Under The Hood Blog 2017) Servers and cloud-based systems are common ...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1496_002', g.title = 'MITRE T1496.002: Bandwidth Hijacking (impact)', g.reference_id = 'MITRE-T1496.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage the network bandwidth resources of co-opted systems to complete resource-intensive tasks, which may impact system and/or hosted service availability.   Adversaries may also use malware that leverages a system\'s network bandwidth as part of a botnet in order to facilitate [Network Denial of Service](https://attack.mitre.org/techniques/T1498) campaigns and/or to seed malicious torrents.(Citation: GoBotKR) Alternatively, they may engage in proxyjacking by selling use of the victims\' network bandwidth and IP address to proxyware serv...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1496_003', g.title = 'MITRE T1496.003: SMS Pumping (impact)', g.reference_id = 'MITRE-T1496.003', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage messaging services for SMS pumping, which may impact system and/or hosted service availability.(Citation: Twilio SMS Pumping) SMS pumping is a type of telecommunications fraud whereby a threat actor first obtains a set of phone numbers from a telecommunications provider, then leverages a victim’s messaging infrastructure to send large amounts of SMS messages to numbers in that set. By generating SMS traffic to their phone number set, a threat actor may earn payments from the telecommunications provider.(Citation: Twilio SMS Pumpi... Official MITRE Mitigations: M1013 (Application Developer Guidance).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1496_004', g.title = 'MITRE T1496.004: Cloud Service Hijacking (impact)', g.reference_id = 'MITRE-T1496.004', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage compromised software-as-a-service (SaaS) applications to complete resource-intensive tasks, which may impact hosted service availability.   For example, adversaries may leverage email and messaging services, such as AWS Simple Email Service (SES), AWS Simple Notification Service (SNS), SendGrid, and Twilio, in order to send large quantities of spam / [Phishing](https://attack.mitre.org/techniques/T1566) emails and SMS messages.(Citation: Invictus IR DangerDev 2024)(Citation: Permiso SES Abuse 2023)(Citation: SentinelLabs SNS Send...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1496_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1497', g.title = 'MITRE T1497: Virtualization/Sandbox Evasion (stealth, discovery)', g.reference_id = 'MITRE-T1497', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various means to detect and avoid virtualization and analysis environments. This may include changing behaviors based on the results of checks for the presence of artifacts indicative of a virtual machine environment (VME) or sandbox. If the adversary detects a VME, they may alter their malware to disengage from the victim or conceal the core functions of the implant. They may also search for VME artifacts before dropping secondary or additional payloads. Adversaries may use the information learned from [Virtualization/Sandbox Evas...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1497_001', g.title = 'MITRE T1497.001: System Checks (stealth, discovery)', g.reference_id = 'MITRE-T1497.001', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various system checks to detect and avoid virtualization and analysis environments. This may include changing behaviors based on the results of checks for the presence of artifacts indicative of a virtual machine environment (VME) or sandbox. If the adversary detects a VME, they may alter their malware to disengage from the victim or conceal the core functions of the implant. They may also search for VME artifacts before dropping secondary or additional payloads. Adversaries may use the information learned from [Virtualization/Sand...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1497_002', g.title = 'MITRE T1497.002: User Activity Based Checks (stealth, discovery)', g.reference_id = 'MITRE-T1497.002', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various user activity checks to detect and avoid virtualization and analysis environments. This may include changing behaviors based on the results of checks for the presence of artifacts indicative of a virtual machine environment (VME) or sandbox. If the adversary detects a VME, they may alter their malware to disengage from the victim or conceal the core functions of the implant. They may also search for VME artifacts before dropping secondary or additional payloads. Adversaries may use the information learned from [Virtualizati...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1497_003', g.title = 'MITRE T1497.003: Time Based Checks (stealth, discovery)', g.reference_id = 'MITRE-T1497.003', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various time-based methods to detect virtualization and analysis environments, particularly those that attempt to manipulate time mechanisms to simulate longer elapses of time. This may include enumerating time-based properties, such as uptime or the system clock.   Adversaries may use calls like `GetTickCount` and `GetSystemTimeAsFileTime` to discover if they are operating within a virtual machine or sandbox, or may be able to identify a sandbox accelerating time by sampling and calculating the expected value for an environment\'s ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1497_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1498', g.title = 'MITRE T1498: Network Denial of Service (impact)', g.reference_id = 'MITRE-T1498', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may perform Network Denial of Service (DoS) attacks to degrade or block the availability of targeted resources to users. Network DoS can be performed by exhausting the network bandwidth services rely on. Example resources include specific websites, email services, DNS, and web-based applications. Adversaries have been observed conducting network DoS attacks for political purposes(Citation: FireEye OpPoisonedHandover February 2016) and to support other malicious activities, including distraction(Citation: FSISAC FraudNetDoS September 2012), ha... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1498_001', g.title = 'MITRE T1498.001: Direct Network Flood (impact)', g.reference_id = 'MITRE-T1498.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may attempt to cause a denial of service (DoS) by directly sending a high-volume of network traffic to a target. This DoS attack may also reduce the availability and functionality of the targeted system(s) and network. [Direct Network Flood](https://attack.mitre.org/techniques/T1498/001)s are when one or more systems are used to send a high-volume of network packets towards the targeted service\'s network. Almost any network protocol may be used for flooding. Stateless protocols such as UDP or ICMP are commonly used but stateful protocols such... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1498_002', g.title = 'MITRE T1498.002: Reflection Amplification (impact)', g.reference_id = 'MITRE-T1498.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may attempt to cause a denial of service (DoS) by reflecting a high-volume of network traffic to a target. This type of Network DoS takes advantage of a third-party server intermediary that hosts and will respond to a given spoofed source IP address. This third-party server is commonly termed a reflector. An adversary accomplishes a reflection attack by sending packets to reflectors with the spoofed address of the victim. Similar to Direct Network Floods, more than one system may be used to conduct the attack, or a botnet may be used. Likewis... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1498_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1499', g.title = 'MITRE T1499: Endpoint Denial of Service (impact)', g.reference_id = 'MITRE-T1499', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may perform Endpoint Denial of Service (DoS) attacks to degrade or block the availability of services to users. Endpoint DoS can be performed by exhausting the system resources those services are hosted on or exploiting the system to cause a persistent crash condition. Example services include websites, email services, DNS, and web-based applications. Adversaries have been observed conducting DoS attacks for political purposes(Citation: FireEye OpPoisonedHandover February 2016) and to support other malicious activities, including distraction(... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1499_001', g.title = 'MITRE T1499.001: OS Exhaustion Flood (impact)', g.reference_id = 'MITRE-T1499.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may launch a denial of service (DoS) attack targeting an endpoint\'s operating system (OS). A system\'s OS is responsible for managing the finite resources as well as preventing the entire system from being overwhelmed by excessive demands on its capacity. These attacks do not need to exhaust the actual resources on a system; the attacks may simply exhaust the limits and available resources that an OS self-imposes.  Different ways to achieve this exist, including TCP state-exhaustion attacks such as SYN floods and ACK floods.(Citation: Arbor An... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1499_002', g.title = 'MITRE T1499.002: Service Exhaustion Flood (impact)', g.reference_id = 'MITRE-T1499.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may target the different network services provided by systems to conduct a denial of service (DoS). Adversaries often target the availability of DNS and web services; however, others have been targeted as well.(Citation: Arbor AnnualDoSreport Jan 2018) Web server software can be attacked through a variety of means, some of which apply generally while others are specific to the software being used to provide the service.  One example of this type of attack is known as a simple HTTP flood, where an adversary sends a large number of HTTP request... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1499_003', g.title = 'MITRE T1499.003: Application Exhaustion Flood (impact)', g.reference_id = 'MITRE-T1499.003', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may target resource intensive features of applications to cause a denial of service (DoS), denying availability to those applications. For example, specific features in web applications may be highly resource intensive. Repeated requests to those features may be able to exhaust system resources and deny access to the application or the server itself.(Citation: Arbor AnnualDoSreport Jan 2018) Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1499_004', g.title = 'MITRE T1499.004: Application or System Exploitation (impact)', g.reference_id = 'MITRE-T1499.004', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may exploit software vulnerabilities that can cause an application or system to crash and deny availability to users.(Citation: Sucuri BIND9 August 2015) Some systems may automatically restart critical applications and services when crashes occur, but they can likely be re-exploited to cause a persistent denial of service (DoS) condition.  Adversaries may exploit known or zero-day vulnerabilities to crash applications and/or systems, which may also lead to dependent applications and/or systems to be in a DoS condition. Crashed or restarted ap... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1499_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505', g.title = 'MITRE T1505: Server Software Component (persistence)', g.reference_id = 'MITRE-T1505', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse legitimate extensible development features of servers to establish persistent access to systems. Enterprise server applications may include features that allow developers to write and install software or scripts to extend the functionality of the main application. Adversaries may install malicious components to extend and abuse server applications.(Citation: volexity_0day_sophos_FW) Official MITRE Mitigations: M1018 (User Account Management), M1024 (Restrict Registry Permissions), M1026 (Privileged Account Management), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505_001', g.title = 'MITRE T1505.001: SQL Stored Procedures (persistence)', g.reference_id = 'MITRE-T1505.001', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse SQL stored procedures to establish persistent access to systems. SQL Stored Procedures are code that can be saved and reused so that database users do not waste time rewriting frequently used SQL queries. Stored procedures can be invoked via SQL statements to the database using the procedure name or via defined events (e.g. when a SQL server application is started/restarted).  Adversaries may craft malicious stored procedures that can provide a persistence mechanism in SQL database servers.(Citation: NetSPI Startup Stored Procedures... Official MITRE Mitigations: M1026 (Privileged Account Management), M1045 (Code Signing), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505_002', g.title = 'MITRE T1505.002: Transport Agent (persistence)', g.reference_id = 'MITRE-T1505.002', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse Microsoft transport agents to establish persistent access to systems. Microsoft Exchange transport agents can operate on email messages passing through the transport pipeline to perform various tasks such as filtering spam, filtering malicious attachments, journaling, or adding a corporate signature to the end of all outgoing emails.(Citation: Microsoft TransportAgent Jun 2016)(Citation: ESET LightNeuron May 2019) Transport agents can be written by application developers and then compiled to .NET assemblies that are subsequently reg... Official MITRE Mitigations: M1026 (Privileged Account Management), M1045 (Code Signing), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505_003', g.title = 'MITRE T1505.003: Web Shell (persistence)', g.reference_id = 'MITRE-T1505.003', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may backdoor web servers with web shells to establish persistent access to systems. A Web shell is a Web script that is placed on an openly accessible Web server to allow an adversary to access the Web server as a gateway into a network. A Web shell may provide a set of functions to execute or a command-line interface on the system that hosts the Web server.(Citation: volexity_0day_sophos_FW)  In addition to a server-side script, a Web shell may have a client interface program that is used to talk to the Web server (e.g. [China Chopper](https... Official MITRE Mitigations: M1018 (User Account Management), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505_004', g.title = 'MITRE T1505.004: IIS Components (persistence)', g.reference_id = 'MITRE-T1505.004', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may install malicious components that run on Internet Information Services (IIS) web servers to establish persistence. IIS provides several mechanisms to extend the functionality of the web servers. For example, Internet Server Application Programming Interface (ISAPI) extensions and filters can be installed to examine and/or modify incoming and outgoing IIS web requests. Extensions and filters are deployed as DLL files that export three functions: <code>Get{Extension/Filter}Version</code>, <code>Http{Extension/Filter}Proc</code>, and (option... Official MITRE Mitigations: M1026 (Privileged Account Management), M1038 (Execution Prevention), M1045 (Code Signing), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505_005', g.title = 'MITRE T1505.005: Terminal Services DLL (persistence)', g.reference_id = 'MITRE-T1505.005', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse components of Terminal Services to enable persistent access to systems. Microsoft Terminal Services, renamed to Remote Desktop Services in some Windows Server OSs as of 2022, enable remote terminal connections to hosts. Terminal Services allows servers to transmit a full, interactive, graphical user interface to clients via RDP.(Citation: Microsoft Remote Desktop Services)  [Windows Service](https://attack.mitre.org/techniques/T1543/003)s that are run as a "generic" process (ex: <code>svchost.exe</code>) load the service\'s DLL file,... Official MITRE Mitigations: M1024 (Restrict Registry Permissions), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1505_006', g.title = 'MITRE T1505.006: vSphere Installation Bundles (persistence)', g.reference_id = 'MITRE-T1505.006', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may abuse vSphere Installation Bundles (VIBs) to establish persistent access to ESXi hypervisors. VIBs are collections of files used for software distribution and virtual system management in VMware environments. Since ESXi uses an in-memory filesystem where changes made to most files are stored in RAM rather than in persistent storage, these modifications are lost after a reboot. However, VIBs can be used to create startup tasks, apply custom firewall rules, or deploy binaries that persist across reboots. Typically, administrators use VIBs f... Official MITRE Mitigations: M1045 (Code Signing), M1046 (Boot Integrity), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1505_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1518', g.title = 'MITRE T1518: Software Discovery (discovery)', g.reference_id = 'MITRE-T1518', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of software and software versions that are installed on a system or in a cloud environment. Adversaries may use the information from [Software Discovery](https://attack.mitre.org/techniques/T1518) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Such software may be deployed widely across the environment for configuration management or security reasons, such as [Software Deployment Tools](https://attack.mitre...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1518_001', g.title = 'MITRE T1518.001: Security Software Discovery (discovery)', g.reference_id = 'MITRE-T1518.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of security software, configurations, defensive tools, and sensors that are installed on a system or in a cloud environment. This may include things such as cloud monitoring agents and anti-virus. Adversaries may use the information from [Security Software Discovery](https://attack.mitre.org/techniques/T1518/001) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Example commands that can be used to obtain secu...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1518_002', g.title = 'MITRE T1518.002: Backup Software Discovery (discovery)', g.reference_id = 'MITRE-T1518.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of backup software or configurations that are installed on a system. Adversaries may use this information to shape follow-on behaviors, such as [Data Destruction](https://attack.mitre.org/techniques/T1485), [Inhibit System Recovery](https://attack.mitre.org/techniques/T1490), or [Data Encrypted for Impact](https://attack.mitre.org/techniques/T1486).    Commands that can be used to obtain security software information are [netsh](https://attack.mitre.org/software/S0108), `reg query` with [Reg](https://attack.mitre....', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1518_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1525'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1525', g.title = 'MITRE T1525: Implant Internal Image (persistence)', g.reference_id = 'MITRE-T1525', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may implant cloud or container images with malicious code to establish persistence after gaining access to an environment. Amazon Web Services (AWS) Amazon Machine Images (AMIs), Google Cloud Platform (GCP) Images, and Azure Images as well as popular container runtimes such as Docker can be implanted or backdoored. Unlike [Upload Malware](https://attack.mitre.org/techniques/T1608/001), this technique focuses on adversaries implanting an image in a registry within a victim’s environment. Depending on how the infrastructure is provisioned, this... Official MITRE Mitigations: M1026 (Privileged Account Management), M1045 (Code Signing), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1525'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1525'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1526'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1526', g.title = 'MITRE T1526: Cloud Service Discovery (discovery)', g.reference_id = 'MITRE-T1526', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to enumerate the cloud services running on a system after gaining access. These methods can differ from platform-as-a-service (PaaS), to infrastructure-as-a-service (IaaS), or software-as-a-service (SaaS). Many services exist throughout the various cloud providers and can include Continuous Integration and Continuous Delivery (CI/CD), Lambda Functions, Entra ID, etc. They may also include security services, such as AWS GuardDuty and Microsoft Defender for Cloud, and logging services, such as AWS CloudTrail and Google Cloud Audit ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1526'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1526'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1528'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1528', g.title = 'MITRE T1528: Steal Application Access Token (credential-access)', g.reference_id = 'MITRE-T1528', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries can steal application access tokens as a means of acquiring credentials to access remote systems and resources.  Application access tokens are used to make authorized API requests on behalf of a user or service and are commonly used as a way to access resources in cloud and container-based applications and software-as-a-service (SaaS).(Citation: Auth0 - Why You Should Always Use Access Tokens to Secure APIs Sept 2019)  Adversaries who steal account API tokens in cloud and containerized environments may be able to access data and perform actio... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1528'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1528'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1529'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1529', g.title = 'MITRE T1529: System Shutdown/Reboot (impact)', g.reference_id = 'MITRE-T1529', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may shut down/reboot systems to interrupt access to, or aid in the destruction of, those systems. Operating systems may contain commands to initiate a shutdown/reboot of a machine or network device. In some cases, these commands may also be used to initiate a shutdown/reboot of a remote computer or network device via [Network Device CLI](https://attack.mitre.org/techniques/T1059/008) (e.g. <code>reload</code>).(Citation: Microsoft Shutdown Oct 2017)(Citation: alert_TA18_106A) They may also include shutdown/reboot of a virtual machine via hype...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1529'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1529'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1531'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1531', g.title = 'MITRE T1531: Account Access Removal (impact)', g.reference_id = 'MITRE-T1531', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may interrupt availability of system and network resources by inhibiting access to accounts utilized by legitimate users. Accounts may be deleted, locked, or manipulated (ex: changed credentials, revoked permissions for SaaS platforms such as Sharepoint) to remove access to accounts.(Citation: Obsidian Security SaaS Ransomware June 2023) Adversaries may also subsequently log off and/or perform a [System Shutdown/Reboot](https://attack.mitre.org/techniques/T1529) to set malicious changes into place.(Citation: CarbonBlack LockerGoga 2019)(Citat...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1531'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1531'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1537'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1537', g.title = 'MITRE T1537: Transfer Data to Cloud Account (exfiltration)', g.reference_id = 'MITRE-T1537', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data by transferring the data, including through sharing/syncing and creating backups of cloud environments, to another cloud account they control on the same service.  A defender who is monitoring for large transfers to outside the cloud environment through normal file transfers or over command and control channels may not be watching for data transfers to another account within the same cloud provider. Such transfers may utilize existing cloud provider APIs and the internal address space of the cloud provider to blend into no... Official MITRE Mitigations: M1018 (User Account Management), M1037 (Filter Network Traffic), M1054 (Software Configuration), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1537'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1537'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1538'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1538', g.title = 'MITRE T1538: Cloud Service Dashboard (discovery)', g.reference_id = 'MITRE-T1538', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may use a cloud service dashboard GUI with stolen credentials to gain useful information from an operational cloud environment, such as specific services, resources, and features. For example, the GCP Command Center can be used to view all assets, review findings of potential security risks, and run additional queries, such as finding public IP addresses and open ports.(Citation: Google Command Center Dashboard)  Depending on the configuration of the environment, an adversary may be able to enumerate more information via the graphical dashbo... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1538'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1538'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1539'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1539', g.title = 'MITRE T1539: Steal Web Session Cookie (credential-access)', g.reference_id = 'MITRE-T1539', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'An adversary may steal web application or service session cookies and use them to gain access to web applications or Internet services as an authenticated user without needing credentials. Web applications and services often use session cookies as an authentication token after a user has authenticated to a website.  Cookies are often valid for an extended period of time, even if the web application is not actively used. Cookies can be found on disk, in the process memory of the browser, and in network traffic to remote systems. Additionally, other applic... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1032 (Multi-factor Authentication), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1539'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1539'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1542', g.title = 'MITRE T1542: Pre-OS Boot (stealth, persistence)', g.reference_id = 'MITRE-T1542', g.chunk_type = 'narrative', g.phase = 'stealth, persistence', g.content = 'Adversaries may abuse Pre-OS Boot mechanisms as a way to establish persistence on a system. During the booting process of a computer, firmware and various startup services are loaded before the operating system. These programs control flow of execution before the operating system takes control.(Citation: Wikipedia Booting)  Adversaries may overwrite data in boot drivers or firmware such as BIOS (Basic Input/Output System) and The Unified Extensible Firmware Interface (UEFI) to persist on systems at a layer below the operating system. This can be particul... Official MITRE Mitigations: M1026 (Privileged Account Management), M1035 (Limit Access to Resource Over Network), M1046 (Boot Integrity), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1542_001', g.title = 'MITRE T1542.001: System Firmware (stealth, persistence)', g.reference_id = 'MITRE-T1542.001', g.chunk_type = 'narrative', g.phase = 'stealth, persistence', g.content = 'Adversaries may modify system firmware to persist on systems.The BIOS (Basic Input/Output System) and The Unified Extensible Firmware Interface (UEFI) or Extensible Firmware Interface (EFI) are examples of system firmware that operate as the software interface between the operating system and hardware of a computer.(Citation: Wikipedia BIOS)(Citation: Wikipedia UEFI)(Citation: About UEFI)  System firmware like BIOS and (U)EFI underly the functionality of a computer and may be modified by an adversary to perform or assist in malicious activity. Capabiliti... Official MITRE Mitigations: M1026 (Privileged Account Management), M1046 (Boot Integrity), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1542_002', g.title = 'MITRE T1542.002: Component Firmware (stealth, persistence)', g.reference_id = 'MITRE-T1542.002', g.chunk_type = 'narrative', g.phase = 'stealth, persistence', g.content = 'Adversaries may modify component firmware to persist on systems. Some adversaries may employ sophisticated means to compromise computer components and install malicious firmware that will execute adversary code outside of the operating system and main system firmware or BIOS. This technique may be similar to [System Firmware](https://attack.mitre.org/techniques/T1542/001) but conducted upon other system components/devices that may not have the same capability or level of integrity checking.  Malicious component firmware could provide both a persistent le... Official MITRE Mitigations: M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1542_003', g.title = 'MITRE T1542.003: Bootkit (stealth, persistence)', g.reference_id = 'MITRE-T1542.003', g.chunk_type = 'narrative', g.phase = 'stealth, persistence', g.content = 'Adversaries may use bootkits to persist on systems. A bootkit is a malware variant that modifies the boot sectors of a hard drive, allowing malicious code to execute before a computer\'s operating system has loaded. Bootkits reside at a layer below the operating system and may make it difficult to perform full remediation unless an organization suspects one was used and can act accordingly.  In BIOS systems, a bootkit may modify the Master Boot Record (MBR) and/or Volume Boot Record (VBR).(Citation: Mandiant M Trends 2016) The MBR is the section of disk t... Official MITRE Mitigations: M1026 (Privileged Account Management), M1046 (Boot Integrity).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1542_004', g.title = 'MITRE T1542.004: ROMMONkit (stealth, persistence)', g.reference_id = 'MITRE-T1542.004', g.chunk_type = 'narrative', g.phase = 'stealth, persistence', g.content = 'Adversaries may abuse the ROM Monitor (ROMMON) by loading an unauthorized firmware with adversary code to provide persistent access and manipulate device behavior that is difficult to detect.(Citation: Cisco Synful Knock Evolution)(Citation: Cisco Blog Legacy Device Attacks)   ROMMON is a Cisco network device firmware that functions as a boot loader, boot image, or boot helper to initialize hardware and software when the platform is powered on or reset. Similar to [TFTP Boot](https://attack.mitre.org/techniques/T1542/005), an adversary may upgrade the RO... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1046 (Boot Integrity), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1542_005', g.title = 'MITRE T1542.005: TFTP Boot (stealth, persistence)', g.reference_id = 'MITRE-T1542.005', g.chunk_type = 'narrative', g.phase = 'stealth, persistence', g.content = 'Adversaries may abuse netbooting to load an unauthorized network device operating system from a Trivial File Transfer Protocol (TFTP) server. TFTP boot (netbooting) is commonly used by network administrators to load configuration-controlled network device images from a centralized management server. Netbooting is one option in the boot sequence and can be used to centralize, manage, and control device images.  Adversaries may manipulate the configuration on the network device specifying use of a malicious TFTP server, which may be used in conjunction wit... Official MITRE Mitigations: M1026 (Privileged Account Management), M1028 (Operating System Configuration), M1031 (Network Intrusion Prevention), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1542_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1543', g.title = 'MITRE T1543: Create or Modify System Process (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1543', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify system-level processes to repeatedly execute malicious payloads as part of persistence. When operating systems boot up, they can start processes that perform background system functions. On Windows and Linux, these system processes are referred to as services.(Citation: TechNet Services) On macOS, launchd processes known as [Launch Daemon](https://attack.mitre.org/techniques/T1543/004) and [Launch Agent](https://attack.mitre.org/techniques/T1543/001) are run to finish system initialization and load user specific parameter... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1543_001', g.title = 'MITRE T1543.001: Launch Agent (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1543.001', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify launch agents to repeatedly execute malicious payloads as part of persistence. When a user logs in, a per-user launchd process is started which loads the parameters for each launch-on-demand user agent from the property list (.plist) file found in <code>/System/Library/LaunchAgents</code>, <code>/Library/LaunchAgents</code>, and <code>~/Library/LaunchAgents</code>.(Citation: AppleDocs Launch Agent Daemons)(Citation: OSX Keydnap malware)(Citation: Antiquated Mac Malware) Property list files use the <code>Label</code>, <cod... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1543_002', g.title = 'MITRE T1543.002: Systemd Service (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1543.002', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify systemd services to repeatedly execute malicious payloads as part of persistence. Systemd is a system and service manager commonly used for managing background daemon processes (also known as services) and other system resources.(Citation: Linux man-pages: systemd January 2014) Systemd is the default initialization (init) system on many Linux distributions replacing legacy init systems, including SysVinit and Upstart, while remaining backwards compatible.    Systemd utilizes unit configuration files with the `.service` fi... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1033 (Limit Software Installation).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1543_003', g.title = 'MITRE T1543.003: Windows Service (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1543.003', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify Windows services to repeatedly execute malicious payloads as part of persistence. When Windows boots up, it starts programs or applications called services that perform background system functions.(Citation: TechNet Services) Windows service configuration information, including the file path to the service\'s executable or recovery programs/commands, is stored in the Windows Registry.  Adversaries may install a new service or modify an existing service to execute at startup in order to persist on a system. Service configur... Official MITRE Mitigations: M1018 (User Account Management), M1028 (Operating System Configuration), M1040 (Behavior Prevention on Endpoint), M1045 (Code Signing).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1543_004', g.title = 'MITRE T1543.004: Launch Daemon (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1543.004', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify Launch Daemons to execute malicious payloads as part of persistence. Launch Daemons are plist files used to interact with Launchd, the service management framework used by macOS. Launch Daemons require elevated privileges to install, are executed for every user on a system prior to login, and run in the background without the need for user interaction. During the macOS initialization startup, the launchd process loads the parameters for launch-on-demand system-level daemons from plist files found in <code>/System/Library/... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1543_005', g.title = 'MITRE T1543.005: Container Service (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1543.005', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify container or container cluster management tools that run as daemons, agents, or services on individual hosts. These include software for creating and managing individual containers, such as Docker and Podman, as well as container cluster node-level agents such as kubelet. By modifying these services, an adversary may be able to achieve persistence or escalate their privileges on a host.  For example, by using the `docker run` or `podman run` command with the `restart=always` directive, a container can be configured to per... Official MITRE Mitigations: M1018 (User Account Management), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1543_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546', g.title = 'MITRE T1546: Event Triggered Execution (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and/or elevate privileges using system mechanisms that trigger execution based on specific events. Various operating systems have means to monitor and subscribe to events such as logons or other user activity such as running specific applications/binaries. Cloud environments may also support various functions and services that monitor and can be invoked in response to specific cloud events.(Citation: Backdooring an AWS account)(Citation: Varonis Power Automate Data Exfiltration)(Citation: Microsoft DART Case Report 0... Official MITRE Mitigations: M1026 (Privileged Account Management), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_001', g.title = 'MITRE T1546.001: Change Default File Association (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.001', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence by executing malicious content triggered by a file type association. When a file is opened, the default program used to open the file (also called the file association or handler) is checked. File association selections are stored in the Windows Registry and can be edited by users, administrators, or programs that have Registry access or by administrators using the built-in assoc utility.(Citation: Microsoft Change Default Programs)(Citation: Microsoft File Handlers)(Citation: Microsoft Assoc Oct 2017) Applications c...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_002', g.title = 'MITRE T1546.002: Screensaver (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.002', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence by executing malicious content triggered by user inactivity. Screensavers are programs that execute after a configurable time of user inactivity and consist of Portable Executable (PE) files with a .scr file extension.(Citation: Wikipedia Screensaver) The Windows screensaver application scrnsave.scr is located in <code>C:\\Windows\\System32\\</code>, and <code>C:\\Windows\\sysWOW64\\</code>  on 64-bit Windows systems, along with screensavers included with base Windows installations.  The following screensaver settings are ... Official MITRE Mitigations: M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_003', g.title = 'MITRE T1546.003: Windows Management Instrumentation Event Subscription (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.003', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and elevate privileges by executing malicious content triggered by a Windows Management Instrumentation (WMI) event subscription. WMI can be used to install event filters, providers, consumers, and bindings that execute code when a defined event occurs. Examples of events that may be subscribed to are the wall clock time, user login, or the computer\'s uptime.(Citation: Mandiant M-Trends 2015)  Adversaries may use the capabilities of WMI to subscribe to an event and execute arbitrary code when that event occurs, provi... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_004', g.title = 'MITRE T1546.004: Unix Shell Configuration Modification (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.004', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence through executing malicious commands triggered by a user’s shell. User [Unix Shell](https://attack.mitre.org/techniques/T1059/004)s execute several configuration scripts at different points throughout the session based on events. For example, when a user opens a command-line interface or remotely logs in (such as via SSH) a login shell is initiated. The login shell executes scripts from the system (<code>/etc</code>) and the user’s home directory (<code>~/</code>) to configure the environment. All login shells on a s... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_005', g.title = 'MITRE T1546.005: Trap (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.005', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence by executing malicious content triggered by an interrupt signal. The <code>trap</code> command allows programs and shells to specify commands that will be executed upon receiving interrupt signals. A common situation is a script allowing for graceful termination and handling of common keyboard interrupts like <code>ctrl+c</code> and <code>ctrl+d</code>.  Adversaries can use this to register code to be executed when the shell encounters specific interrupts as a persistence mechanism. Trap commands are of the following...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_006', g.title = 'MITRE T1546.006: LC_LOAD_DYLIB Addition (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.006', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence by executing malicious content triggered by the execution of tainted binaries. Mach-O binaries have a series of headers that are used to perform certain operations when a binary is loaded. The LC_LOAD_DYLIB header in a Mach-O binary tells macOS and OS X which dynamic libraries (dylibs) to load during execution time. These can be added ad-hoc to the compiled binary as long as adjustments are made to the rest of the fields and dependencies.(Citation: Writing Bad Malware for OSX) There are tools available to perform the... Official MITRE Mitigations: M1038 (Execution Prevention), M1045 (Code Signing), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_007', g.title = 'MITRE T1546.007: Netsh Helper DLL (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.007', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence by executing malicious content triggered by Netsh Helper DLLs. Netsh.exe (also referred to as Netshell) is a command-line scripting utility used to interact with the network configuration of a system. It contains functionality to add helper DLLs for extending functionality of the utility.(Citation: TechNet Netsh) The paths to registered netsh.exe helper DLLs are entered into the Windows Registry at <code>HKLM\\SOFTWARE\\Microsoft\\Netsh</code>.  Adversaries can use netsh.exe helper DLLs to trigger execution of arbitrary...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_008', g.title = 'MITRE T1546.008: Accessibility Features (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.008', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and/or elevate privileges by executing malicious content triggered by accessibility features. Windows contains accessibility features that may be launched with a key combination before a user has logged in (ex: when the user is on the Windows logon screen). An adversary can modify the way these programs are launched to get a command prompt or backdoor without logging in to the system.  Two common accessibility programs are <code>C:\\Windows\\System32\\sethc.exe</code>, launched when the shift key is pressed five times a... Official MITRE Mitigations: M1028 (Operating System Configuration), M1035 (Limit Access to Resource Over Network), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_009'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_009', g.title = 'MITRE T1546.009: AppCert DLLs (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.009', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and/or elevate privileges by executing malicious content triggered by AppCert DLLs loaded into processes. Dynamic-link libraries (DLLs) that are specified in the <code>AppCertDLLs</code> Registry key under <code>HKEY_LOCAL_MACHINE\\System\\CurrentControlSet\\Control\\Session Manager\\</code> are loaded into every process that calls the ubiquitously used application programming interface (API) functions <code>CreateProcess</code>, <code>CreateProcessAsUser</code>, <code>CreateProcessWithLoginW</code>, <code>CreateProcessWi... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_009'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_010'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_010', g.title = 'MITRE T1546.010: AppInit DLLs (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.010', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and/or elevate privileges by executing malicious content triggered by AppInit DLLs loaded into processes. Dynamic-link libraries (DLLs) that are specified in the <code>AppInit_DLLs</code> value in the Registry keys <code>HKEY_LOCAL_MACHINE\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Windows</code> or <code>HKEY_LOCAL_MACHINE\\Software\\Wow6432Node\\Microsoft\\Windows NT\\CurrentVersion\\Windows</code> are loaded by user32.dll into every process that loads user32.dll. In practice this is nearly every program, since user32.... Official MITRE Mitigations: M1038 (Execution Prevention), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_010'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_011'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_011', g.title = 'MITRE T1546.011: Application Shimming (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.011', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and/or elevate privileges by executing malicious content triggered by application shims. The Microsoft Windows Application Compatibility Infrastructure/Framework (Application Shim) was created to allow for backward compatibility of software as the operating system codebase changes over time. For example, the application shimming feature allows developers to apply fixes to applications (without rewriting code) that were created for Windows XP so that they will work with Windows 10.(Citation: Elastic Process Injection ... Official MITRE Mitigations: M1051 (Update Software), M1052 (User Account Control).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_011'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_012'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_012', g.title = 'MITRE T1546.012: Image File Execution Options Injection (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.012', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and/or elevate privileges by executing malicious content triggered by Image File Execution Options (IFEO) debuggers. IFEOs enable a developer to attach a debugger to an application. When a process is created, a debugger present in an application’s IFEO will be prepended to the application’s name, effectively launching the new process under the debugger (e.g., <code>C:\\dbg\\ntsd.exe -g  notepad.exe</code>).(Citation: Microsoft Dev Blog IFEO Mar 2010)  IFEOs can be set directly via the Registry or in Global Flags via th...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_012'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_013'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_013', g.title = 'MITRE T1546.013: PowerShell Profile (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.013', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may gain persistence and elevate privileges by executing malicious content triggered by PowerShell profiles. A PowerShell profile  (<code>profile.ps1</code>) is a script that runs when [PowerShell](https://attack.mitre.org/techniques/T1059/001) starts and can be used as a logon script to customize user environments.  [PowerShell](https://attack.mitre.org/techniques/T1059/001) supports several profiles depending on the user or host program. For example, there can be different profiles for [PowerShell](https://attack.mitre.org/techniques/T1059/... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1045 (Code Signing), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_013'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_014'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_014', g.title = 'MITRE T1546.014: Emond (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.014', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may gain persistence and elevate privileges by executing malicious content triggered by the Event Monitor Daemon (emond). Emond is a [Launch Daemon](https://attack.mitre.org/techniques/T1543/004) that accepts events from various services, runs them through a simple rules engine, and takes action. The emond binary at <code>/sbin/emond</code> will load any rules from the <code>/etc/emond.d/rules/</code> directory and take action once an explicitly defined event takes place.  The rule files are in the plist format and define the name, event type... Official MITRE Mitigations: M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_014'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_015'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_015', g.title = 'MITRE T1546.015: Component Object Model Hijacking (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.015', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence by executing malicious content triggered by hijacked references to Component Object Model (COM) objects. COM is a system within Windows to enable interaction between software components through the operating system.(Citation: Microsoft Component Object Model)  References to various COM objects are stored in the Registry.   Adversaries may use the COM system to insert malicious code that can be executed in place of legitimate software through hijacking the COM references and relationships as a means for persistence. H...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_015'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_015'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_015'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_016'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_016', g.title = 'MITRE T1546.016: Installer Packages (privilege-escalation, persistence)', g.reference_id = 'MITRE-T1546.016', g.chunk_type = 'narrative', g.phase = 'privilege-escalation, persistence', g.content = 'Adversaries may establish persistence and elevate privileges by using an installer to trigger the execution of malicious content. Installer packages are OS specific and contain the resources an operating system needs to install applications on a system. Installer packages can include scripts that run prior to installation as well as after installation is complete. Installer scripts may inherit elevated permissions when executed. Developers often use these scripts to prepare the environment for installation, check requirements, download dependencies, and ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_016'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_016'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_016'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_017'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_017', g.title = 'MITRE T1546.017: Udev Rules (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1546.017', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may maintain persistence through executing malicious content triggered using udev rules. Udev is the Linux kernel device manager that dynamically manages device nodes, handles access to pseudo-device files in the `/dev` directory, and responds to hardware events, such as when external devices like hard drives or keyboards are plugged in or removed. Udev uses rule files with `match keys` to specify the conditions a hardware event must meet and `action keys` to define the actions that should follow. Root permissions are required to create, modi...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_017'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_017'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_017'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_018'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1546_018', g.title = 'MITRE T1546.018: Python Startup Hooks (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1546.018', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may achieve persistence by leveraging Python’s startup mechanisms, including path configuration (`.pth`) files and the `sitecustomize.py` or `usercustomize.py` modules. These files are automatically processed during the initialization of the Python interpreter, allowing for the execution of arbitrary code whenever Python is invoked.(Citation: Volexity GlobalProtect CVE 2024)  Path configuration files are designed to extend Python’s module search paths through the use of import statements. If a `.pth` file is placed in Python\'s `site-packages`...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_018'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_018'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1546_018'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547', g.title = 'MITRE T1547: Boot or Logon Autostart Execution (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may configure system settings to automatically execute a program during system boot or logon to maintain persistence or gain higher-level privileges on compromised systems. Operating systems may have mechanisms for automatically running a program on system boot or account logon.(Citation: Microsoft Run Key)(Citation: MSDN Authentication Packages)(Citation: Microsoft TimeProvider)(Citation: Cylance Reg Persistence Sept 2013)(Citation: Linux Kernel Programming) These mechanisms may include automatically executing programs that are placed in spe...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_001', g.title = 'MITRE T1547.001: Registry Run Keys / Startup Folder (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.001', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may achieve persistence by adding a program to a startup folder or referencing it with a Registry run key. Adding an entry to the "run keys" in the Registry or startup folder will cause the program referenced to be executed when a user logs in.(Citation: Microsoft Run Key) These programs will be executed under the context of the user and will have the account\'s associated permissions level.  The following run keys are created by default on Windows systems:  * <code>HKEY_CURRENT_USER\\Software\\Microsoft\\Windows\\CurrentVersion\\Run</code> * <code...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_002', g.title = 'MITRE T1547.002: Authentication Package (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.002', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may abuse authentication packages to execute DLLs when the system boots. Windows authentication package DLLs are loaded by the Local Security Authority (LSA) process at system start. They provide support for multiple logon processes and multiple security protocols to the operating system.(Citation: MSDN Authentication Packages)  Adversaries can use the autostart mechanism provided by LSA authentication packages for persistence by placing a reference to a binary in the Windows Registry location <code>HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa\\<... Official MITRE Mitigations: M1025 (Privileged Process Integrity).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_003', g.title = 'MITRE T1547.003: Time Providers (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.003', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may abuse time providers to execute DLLs when the system boots. The Windows Time service (W32Time) enables time synchronization across and within domains.(Citation: Microsoft W32Time Feb 2018) W32Time time providers are responsible for retrieving time stamps from hardware/network resources and outputting these values to other network clients.(Citation: Microsoft TimeProvider)  Time providers are implemented as dynamic-link libraries (DLLs) that are registered in the subkeys of `HKEY_LOCAL_MACHINE\\System\\CurrentControlSet\\Services\\W32Time\\Time... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_004', g.title = 'MITRE T1547.004: Winlogon Helper DLL (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.004', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may abuse features of Winlogon to execute DLLs and/or executables when a user logs in. Winlogon.exe is a Windows component responsible for actions at logon/logoff as well as the secure attention sequence (SAS) triggered by Ctrl-Alt-Delete. Registry entries in <code>HKLM\\Software[\\\\Wow6432Node\\\\]\\Microsoft\\Windows NT\\CurrentVersion\\Winlogon\\</code> and <code>HKCU\\Software\\Microsoft\\Windows NT\\CurrentVersion\\Winlogon\\</code> are used to manage additional helper programs and functionalities that support Winlogon.(Citation: Cylance Reg Persistenc... Official MITRE Mitigations: M1018 (User Account Management), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_005', g.title = 'MITRE T1547.005: Security Support Provider (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.005', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may abuse security support providers (SSPs) to execute DLLs when the system boots. Windows SSP DLLs are loaded into the Local Security Authority (LSA) process at system start. Once loaded into the LSA, SSP DLLs have access to encrypted and plaintext passwords that are stored in Windows, such as any logged-on user\'s Domain password or smart card PINs.  The SSP configuration is stored in two Registry keys: <code>HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa\\Security Packages</code> and <code>HKLM\\SYSTEM\\CurrentControlSet\\Control\\Lsa\\OSConfig\\Securi... Official MITRE Mitigations: M1025 (Privileged Process Integrity).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_006', g.title = 'MITRE T1547.006: Kernel Modules and Extensions (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.006', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may modify the kernel to automatically execute programs on system boot. Loadable Kernel Modules (LKMs) are pieces of code that can be loaded and unloaded into the kernel upon demand. They extend the functionality of the kernel without the need to reboot the system. For example, one type of module is the device driver, which allows the kernel to access hardware connected to the system.(Citation: Linux Kernel Programming)   When used maliciously, LKMs can be a type of kernel-mode [Rootkit](https://attack.mitre.org/techniques/T1014) that run wit... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1038 (Execution Prevention), M1049 (Antivirus/Antimalware).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_007', g.title = 'MITRE T1547.007: Re-opened Applications (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.007', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may modify plist files to automatically run an application when a user logs in. When a user logs out or restarts via the macOS Graphical User Interface (GUI), a prompt is provided to the user with a checkbox to "Reopen windows when logging back in".(Citation: Re-Open windows on Mac) When selected, all applications currently open are added to a property list file named <code>com.apple.loginwindow.[UUID].plist</code> within the <code>~/Library/Preferences/ByHost</code> directory.(Citation: Methods of Mac Malware Persistence)(Citation: Wardle Pe... Official MITRE Mitigations: M1017 (User Training), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_008', g.title = 'MITRE T1547.008: LSASS Driver (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.008', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may modify or add LSASS drivers to obtain persistence on compromised systems. The Windows security subsystem is a set of components that manage and enforce the security policy for a computer or domain. The Local Security Authority (LSA) is the main component responsible for local security policy and user authentication. The LSA includes multiple dynamic link libraries (DLLs) associated with various other security functions, all of which run in the context of the LSA Subsystem Service (LSASS) lsass.exe process.(Citation: Microsoft Security Sub... Official MITRE Mitigations: M1025 (Privileged Process Integrity), M1043 (Credential Access Protection), M1044 (Restrict Library Loading).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_009'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_009', g.title = 'MITRE T1547.009: Shortcut Modification (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.009', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may create or modify shortcuts that can execute a program during system boot or user login. Shortcuts or symbolic links are used to reference other files or programs that will be opened or executed when the shortcut is clicked or executed by a system startup process.  Adversaries may abuse shortcuts in the startup folder to execute their tools and achieve persistence.(Citation: Shortcut for Persistence ) Although often used as payloads in an infection chain (e.g. [Spearphishing Attachment](https://attack.mitre.org/techniques/T1566/001)), adve... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_009'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_010'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_010', g.title = 'MITRE T1547.010: Port Monitors (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.010', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may use port monitors to run an adversary supplied DLL during system boot for persistence or privilege escalation. A port monitor can be set through the <code>AddMonitor</code> API call to set a DLL to be loaded at startup.(Citation: AddMonitor) This DLL can be located in <code>C:\\Windows\\System32</code> and will be loaded and run by the print spooler service, `spoolsv.exe`, under SYSTEM level permissions on boot.(Citation: Bloxham)   Alternatively, an arbitrary DLL can be loaded if permissions allow writing a fully-qualified pathname for tha...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_010'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_012'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_012', g.title = 'MITRE T1547.012: Print Processors (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.012', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may abuse print processors to run malicious DLLs during system boot for persistence and/or privilege escalation. Print processors are DLLs that are loaded by the print spooler service, `spoolsv.exe`, during boot.(Citation: Microsoft Intro Print Processors)  Adversaries may abuse the print spooler service by adding print processors that load malicious DLLs at startup. A print processor can be installed through the <code>AddPrintProcessor</code> API call with an account that has <code>SeLoadDriverPrivilege</code> enabled. Alternatively, a print... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_012'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_013'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_013', g.title = 'MITRE T1547.013: XDG Autostart Entries (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.013', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may add or modify XDG Autostart Entries to execute malicious programs or commands when a user’s desktop environment is loaded at login. XDG Autostart entries are available for any XDG-compliant Linux system. XDG Autostart entries use Desktop Entry files (`.desktop`) to configure the user’s desktop environment upon user login. These configuration files determine what applications launch upon user login, define associated applications to open specific file types, and define applications used to open removable media.(Citation: Free Desktop Appli... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1033 (Limit Software Installation).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_013'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_014'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_014', g.title = 'MITRE T1547.014: Active Setup (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.014', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may achieve persistence by adding a Registry key to the Active Setup of the local machine. Active Setup is a Windows mechanism that is used to execute programs when a user logs in. The value stored in the Registry key will be executed after a user logs into the computer.(Citation: Klein Active Setup 2010) These programs will be executed under the context of the user and will have the account\'s associated permissions level.  Adversaries may abuse Active Setup by creating a key under <code> HKLM\\SOFTWARE\\Microsoft\\Active Setup\\Installed Compone...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_014'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_015'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1547_015', g.title = 'MITRE T1547.015: Login Items (persistence, privilege-escalation)', g.reference_id = 'MITRE-T1547.015', g.chunk_type = 'narrative', g.phase = 'persistence, privilege-escalation', g.content = 'Adversaries may add login items to execute upon user login to gain persistence or escalate privileges. Login items are applications, documents, folders, or server connections that are automatically launched when a user logs in.(Citation: Open Login Items Apple) Login items can be added via a shared file list or Service Management Framework.(Citation: Adding Login Items) Shared file list login items can be set using scripting languages such as [AppleScript](https://attack.mitre.org/techniques/T1059/002), whereas the Service Management Framework uses the A...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_015'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_015'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1547_015'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548', g.title = 'MITRE T1548: Abuse Elevation Control Mechanism (privilege-escalation)', g.reference_id = 'MITRE-T1548', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may circumvent mechanisms designed to control privilege elevation to gain higher-level permissions. Most modern systems contain native elevation control mechanisms that are intended to limit privileges that a user can perform on a machine. Authorization has to be granted to specific users in order to perform tasks that can be considered of higher risk.(Citation: TechNet How UAC Works)(Citation: sudo man page 2018) An adversary can perform several methods to take advantage of built-in control mechanisms in order to escalate privileges on a sys... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548_001', g.title = 'MITRE T1548.001: Setuid and Setgid (privilege-escalation)', g.reference_id = 'MITRE-T1548.001', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'An adversary may abuse configurations where an application has the setuid or setgid bits set in order to get code running in a different (and possibly more privileged) user’s context. On Linux or macOS, when the setuid or setgid bits are set for an application binary, the application will run with the privileges of the owning user or group respectively.(Citation: setuid man page) Normally an application is run in the current user’s context, regardless of which user or group owns the application. However, there are instances where programs need to be exec... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548_002', g.title = 'MITRE T1548.002: Bypass User Account Control (privilege-escalation)', g.reference_id = 'MITRE-T1548.002', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may bypass UAC mechanisms to elevate process privileges on a system. Windows User Account Control (UAC) allows a program to elevate its privileges (tracked as integrity levels ranging from low to high) to perform a task under administrator-level permissions, possibly by prompting the user for confirmation. The impact to the user ranges from denying the operation under high enforcement to allowing the user to perform the action if they are in the local administrators group and click through the prompt or allowing them to enter an administrator... Official MITRE Mitigations: M1026 (Privileged Account Management), M1047 (Audit), M1051 (Update Software), M1052 (User Account Control).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548_003', g.title = 'MITRE T1548.003: Sudo and Sudo Caching (privilege-escalation)', g.reference_id = 'MITRE-T1548.003', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may perform sudo caching and/or use the sudoers file to elevate privileges. Adversaries may do this to execute commands as other users or spawn processes with higher privileges.  Within Linux and MacOS systems, sudo (sometimes referred to as "superuser do") allows users to perform commands from terminals with elevated privileges and to control who can perform these commands on the system. The <code>sudo</code> command "allows a system administrator to delegate authority to give certain users (or groups of users) the ability to run some (or al... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548_004', g.title = 'MITRE T1548.004: Elevated Execution with Prompt (privilege-escalation)', g.reference_id = 'MITRE-T1548.004', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may leverage the <code>AuthorizationExecuteWithPrivileges</code> API to escalate privileges by prompting the user for credentials.(Citation: AppleDocs AuthorizationExecuteWithPrivileges) The purpose of this API is to give application developers an easy way to perform operations with root privileges, such as for application installation or updating. This API does not validate that the program requesting root privileges comes from a reputable source or has been maliciously modified.   Although this API is deprecated, it still fully functions in... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548_005', g.title = 'MITRE T1548.005: Temporary Elevated Cloud Access (privilege-escalation)', g.reference_id = 'MITRE-T1548.005', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may abuse permission configurations that allow them to gain temporarily elevated access to cloud resources. Many cloud environments allow administrators to grant user or service accounts permission to request just-in-time access to roles, impersonate other accounts, pass roles onto resources and services, or otherwise gain short-term access to a set of privileges that may be distinct from their own.   Just-in-time access is a mechanism for granting additional roles to cloud accounts in a granular, temporary manner. This allows accounts to ope... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1548_006', g.title = 'MITRE T1548.006: TCC Manipulation (privilege-escalation)', g.reference_id = 'MITRE-T1548.006', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries can manipulate or abuse the Transparency, Consent, & Control (TCC) service or database to grant malicious executables elevated permissions. TCC is a Privacy & Security macOS control mechanism used to determine if the running process has permission to access the data or services protected by TCC, such as screen sharing, camera, microphone, or Full Disk Access (FDA).  When an application requests to access data or a service protected by TCC, the TCC daemon (`tccd`) checks the TCC database, located at `/Library/Application Support/com.apple.TCC/... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1548_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552', g.title = 'MITRE T1552: Unsecured Credentials (credential-access)', g.reference_id = 'MITRE-T1552', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search compromised systems to find and obtain insecurely stored credentials. These credentials can be stored and/or misplaced in many locations on a system, including plaintext files (e.g. [Shell History](https://attack.mitre.org/techniques/T1552/003)), operating system or application-specific repositories (e.g. [Credentials in Registry](https://attack.mitre.org/techniques/T1552/002)),  or other specialized files/artifacts (e.g. [Private Keys](https://attack.mitre.org/techniques/T1552/004)).(Citation: Brining MimiKatz to Unix) Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_001', g.title = 'MITRE T1552.001: Credentials In Files (credential-access)', g.reference_id = 'MITRE-T1552.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search local file systems and remote file shares for files containing insecurely stored credentials. These can be files created by users to store their own credentials, shared credential stores for a group of individuals, configuration files containing passwords for a system or service, or source code/binary files containing embedded passwords.  It is possible to extract passwords from backups or saved virtual machines through [OS Credential Dumping](https://attack.mitre.org/techniques/T1003).(Citation: CG 2014) Passwords may also be obta... Official MITRE Mitigations: M1017 (User Training), M1022 (Restrict File and Directory Permissions), M1027 (Password Policies), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_002', g.title = 'MITRE T1552.002: Credentials in Registry (credential-access)', g.reference_id = 'MITRE-T1552.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search the Registry on compromised systems for insecurely stored credentials. The Windows Registry stores configuration information that can be used by the system or other programs. Adversaries may query the Registry looking for credentials and passwords that have been stored for use by other programs or services. Sometimes these credentials are used for automatic logons.  Example commands to find Registry keys related to password information:(Citation: Pentestlab Stored Credentials)  * Local Machine Hive: <code>reg query HKLM /f password... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_003', g.title = 'MITRE T1552.003: Shell History (credential-access)', g.reference_id = 'MITRE-T1552.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search the command history on compromised systems for insecurely stored credentials.  On Linux and macOS systems, shells such as Bash and Zsh keep track of the commands users type on the command-line with the "history" utility. Once a user logs out, the history is flushed to the user\'s history file. For each user, this file resides at the same location: for example, `~/.bash_history` or `~/.zsh_history`. Typically, these files keep track of the user\'s last 1000 commands.  On Windows, PowerShell has both a command history that is wiped aft... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_004', g.title = 'MITRE T1552.004: Private Keys (credential-access)', g.reference_id = 'MITRE-T1552.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search for private key certificate files on compromised systems for insecurely stored credentials. Private cryptographic keys and certificates are used for authentication, encryption/decryption, and digital signatures.(Citation: Wikipedia Public Key Crypto) Common key and certificate file extensions include: .key, .pgp, .gpg, .ppk, .p12, .pem, .pfx, .cer, .p7b, .asc.   Adversaries may also look in common key directories, such as <code>~/.ssh</code> for SSH keys on * nix-based systems or <code>C:&#92;Users&#92;(username)&#92;.ssh&#92;</cod... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1027 (Password Policies), M1041 (Encrypt Sensitive Information), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_005', g.title = 'MITRE T1552.005: Cloud Instance Metadata API (credential-access)', g.reference_id = 'MITRE-T1552.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access the Cloud Instance Metadata API to collect credentials and other sensitive data.  Most cloud service providers support a Cloud Instance Metadata API which is a service provided to running virtual instances that allows applications to access information about the running virtual instance. Available information generally includes name, security group, and additional metadata including sensitive data such as credentials and UserData scripts that may contain additional secrets. The Instance Metadata API is provided as a conv... Official MITRE Mitigations: M1035 (Limit Access to Resource Over Network), M1037 (Filter Network Traffic), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_006', g.title = 'MITRE T1552.006: Group Policy Preferences (credential-access)', g.reference_id = 'MITRE-T1552.006', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to find unsecured credentials in Group Policy Preferences (GPP). GPP are tools that allow administrators to create domain policies with embedded credentials. These policies allow administrators to set local accounts.(Citation: Microsoft GPP 2016)  These group policies are stored in SYSVOL on a domain controller. This means that any domain user can view the SYSVOL share and decrypt the password (using the AES key that has been made public).(Citation: Microsoft GPP Key)  The following tools and scripts can be used to gather and decr... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1047 (Audit), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_007', g.title = 'MITRE T1552.007: Container API (credential-access)', g.reference_id = 'MITRE-T1552.007', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may gather credentials via APIs within a containers environment. APIs in these environments, such as the Docker API and Kubernetes APIs, allow a user to remotely manage their container resources and cluster components.(Citation: Docker API)(Citation: Kubernetes API)  An adversary may access the Docker API to collect logs that contain credentials to cloud, container, and various other resources in the environment.(Citation: Unit 42 Unsecured Docker Daemons) An adversary with sufficient permissions, such as via a pod\'s service account, may also... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1552_008', g.title = 'MITRE T1552.008: Chat Messages (credential-access)', g.reference_id = 'MITRE-T1552.008', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may directly collect unsecured credentials stored or passed through user communication services. Credentials may be sent and stored in user chat communication applications such as email, chat services like Slack or Teams, collaboration tools like Jira or Trello, and any other services that support user communication. Users may share various forms of credentials (such as usernames and passwords, API keys, or authentication tokens) on private or public corporate internal communications channels.  Rather than accessing the stored chat logs (i.e.... Official MITRE Mitigations: M1017 (User Training), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1552_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1554'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1554', g.title = 'MITRE T1554: Compromise Host Software Binary (persistence)', g.reference_id = 'MITRE-T1554', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may modify host software binaries to establish persistent access to systems. Software binaries/executables provide a wide range of system commands or services, programs, and libraries. Common software binaries are SSH clients, FTP clients, email clients, web browsers, and many other user or server applications.  Adversaries may establish persistence through modifications to host software binaries. For example, an adversary may replace or otherwise infect a legitimate application binary (or support files) with a backdoor. Since these binaries ... Official MITRE Mitigations: M1045 (Code Signing).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1554'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1554'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555', g.title = 'MITRE T1555: Credentials from Password Stores (credential-access)', g.reference_id = 'MITRE-T1555', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search for common password storage locations to obtain user credentials.(Citation: F-Secure The Dukes) Passwords are stored in several places on a system, depending on the operating system or application holding the credentials. There are also specific applications and services that store passwords to make them easier for users to manage and maintain, such as password managers and cloud secrets vaults. Once credentials are obtained, they can be used to perform lateral movement and access restricted information. Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555_001', g.title = 'MITRE T1555.001: Keychain (credential-access)', g.reference_id = 'MITRE-T1555.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from Keychain. Keychain (or Keychain Services) is the macOS credential management system that stores account names, passwords, private keys, certificates, sensitive application data, payment data, and secure notes. There are three types of Keychains: Login Keychain, System Keychain, and Local Items (iCloud) Keychain. The default Keychain is the Login Keychain, which stores user passwords and information. The System Keychain stores items accessed by the operating system, such as items shared among users on a host. The L... Official MITRE Mitigations: M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555_002', g.title = 'MITRE T1555.002: Securityd Memory (credential-access)', g.reference_id = 'MITRE-T1555.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'An adversary with root access may gather credentials by reading `securityd`’s memory. `securityd` is a service/daemon responsible for implementing security protocols such as encryption and authorization.(Citation: Apple Dev SecurityD) A privileged adversary may be able to scan through `securityd`\'s memory to find the correct sequence of keys to decrypt the user’s logon keychain. This may provide the adversary with various plaintext passwords, such as those for users, WiFi, mail, browsers, certificates, secure notes, etc.(Citation: OS X Keychain)(Citation...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555_003', g.title = 'MITRE T1555.003: Credentials from Web Browsers (credential-access)', g.reference_id = 'MITRE-T1555.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from web browsers by reading files specific to the target browser.(Citation: Talos Olympic Destroyer 2018) Web browsers commonly save credentials such as website usernames and passwords so that they do not need to be entered manually in the future. Web browsers typically store the credentials in an encrypted format within a credential store; however, methods exist to extract plaintext credentials from web browsers.  For example, on Windows systems, encrypted credentials may be obtained from Google Chrome by reading a d... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555_004', g.title = 'MITRE T1555.004: Windows Credential Manager (credential-access)', g.reference_id = 'MITRE-T1555.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from the Windows Credential Manager. The Credential Manager stores credentials for signing into websites, applications, and/or devices that request authentication through NTLM or Kerberos in Credential Lockers (previously known as Windows Vaults).(Citation: Microsoft Credential Manager store)(Citation: Microsoft Credential Locker)  The Windows Credential Manager separates website credentials from application or network credentials in two lockers. As part of [Credentials from Web Browsers](https://attack.mitre.org/techn... Official MITRE Mitigations: M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555_005', g.title = 'MITRE T1555.005: Password Managers (credential-access)', g.reference_id = 'MITRE-T1555.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire user credentials from third-party password managers.(Citation: ise Password Manager February 2019) Password managers are applications designed to store user credentials, normally in an encrypted database. Credentials are typically accessible after a user provides a master password that unlocks the database. After the database is unlocked, these credentials may be copied to memory. These databases can be stored as files on disk.(Citation: ise Password Manager February 2019)  Adversaries may acquire user credentials from password ma... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1027 (Password Policies), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1555_006', g.title = 'MITRE T1555.006: Cloud Secrets Management Stores (credential-access)', g.reference_id = 'MITRE-T1555.006', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from cloud-native secret management solutions such as AWS Secrets Manager, GCP Secret Manager, Azure Key Vault, and Terraform Vault.    Secrets managers support the secure centralized management of passwords, API keys, and other credential material. Where secrets managers are in use, cloud services can dynamically acquire credentials via API requests rather than accessing secrets insecurely stored in plain text files or environment variables.    If an adversary is able to gain sufficient privileges in a cloud environme... Official MITRE Mitigations: M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1555_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556', g.title = 'MITRE T1556: Modify Authentication Process (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may modify authentication mechanisms and processes to access user credentials or enable otherwise unwarranted access to accounts. The authentication process is handled by mechanisms, such as the Local Security Authentication Server (LSASS) process and the Security Accounts Manager (SAM) on Windows, pluggable authentication modules (PAM) on Unix-based systems, and authorization plugins on MacOS systems, responsible for gathering, storing, and validating credentials. By modifying an authentication process, an adversary may be able to authentica... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions), M1025 (Privileged Process Integrity).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_001', g.title = 'MITRE T1556.001: Domain Controller Authentication (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.001', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may patch the authentication process on a domain controller to bypass the typical authentication mechanisms and enable access to accounts.   Malware may be used to inject false credentials into the authentication process on a domain controller with the intent of creating a backdoor used to access any user’s account and/or credentials (ex: [Skeleton Key](https://attack.mitre.org/software/S0007)). Skeleton key works through a patch on an enterprise domain controller authentication process (LSASS) with credentials that adversaries may use to byp... Official MITRE Mitigations: M1017 (User Training), M1025 (Privileged Process Integrity), M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_002', g.title = 'MITRE T1556.002: Password Filter DLL (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.002', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may register malicious password filter dynamic link libraries (DLLs) into the authentication process to acquire user credentials as they are validated.   Windows password filters are password policy enforcement mechanisms for both domain and local accounts. Filters are implemented as DLLs containing a method to validate potential passwords against password policies. Filter DLLs can be positioned on local computers for local accounts and/or domain controllers for domain accounts. Before registering new passwords in the Security Accounts Manage... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_003', g.title = 'MITRE T1556.003: Pluggable Authentication Modules (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.003', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may modify pluggable authentication modules (PAM) to access user credentials or enable otherwise unwarranted access to accounts. PAM is a modular system of configuration files, libraries, and executable files which guide authentication for many services. The most common authentication module is <code>pam_unix.so</code>, which retrieves, sets, and verifies account authentication information in <code>/etc/passwd</code> and <code>/etc/shadow</code>.(Citation: Apple PAM)(Citation: Man Pam_Unix)(Citation: Red Hat PAM)  Adversaries may modify compo... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_004', g.title = 'MITRE T1556.004: Network Device Authentication (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.004', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may use [Patch System Image](https://attack.mitre.org/techniques/T1601/001) to hard code a password in the operating system, thus bypassing of native authentication mechanisms for local accounts on network devices.  [Modify System Image](https://attack.mitre.org/techniques/T1601) may include implanted code to the operating system for network devices to provide access for adversaries using a specific password.  The modification includes a specific password which is implanted in the operating system image via the patch.  Upon authentication att... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_005', g.title = 'MITRE T1556.005: Reversible Encryption (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.005', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'An adversary may abuse Active Directory authentication encryption properties to gain access to credentials on Windows systems. The <code>AllowReversiblePasswordEncryption</code> property specifies whether reversible password encryption for an account is enabled or disabled. By default this property is disabled (instead storing user credentials as the output of one-way hashing functions) and should not be enabled unless legacy or other software require it.(Citation: store_pwd_rev_enc)  If the property is enabled and/or a user changes their password after ... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_006', g.title = 'MITRE T1556.006: Multi-Factor Authentication (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.006', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may disable or modify multi-factor authentication (MFA) mechanisms to enable persistent access to compromised accounts.  Once adversaries have gained access to a network by either compromising an account lacking MFA or by employing an MFA bypass method such as [Multi-Factor Authentication Request Generation](https://attack.mitre.org/techniques/T1621), adversaries may leverage their access to modify or completely disable MFA defenses. This can be accomplished by abusing legitimate features, such as excluding users from Azure AD Conditional Acc... Official MITRE Mitigations: M1018 (User Account Management), M1032 (Multi-factor Authentication), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_007', g.title = 'MITRE T1556.007: Hybrid Identity (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.007', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may patch, modify, or otherwise backdoor cloud authentication processes that are tied to on-premises user identities in order to bypass typical authentication mechanisms, access credentials, and enable persistent access to accounts.    Many organizations maintain hybrid user and device identities that are shared between on-premises and cloud-based environments. These can be maintained in a number of ways. For example, Microsoft Entra ID includes three options for synchronizing identities between Active Directory and Entra ID(Citation: Azure A... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_008', g.title = 'MITRE T1556.008: Network Provider DLL (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.008', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may register malicious network provider dynamic link libraries (DLLs) to capture cleartext user credentials during the authentication process. Network provider DLLs allow Windows to interface with specific network protocols and can also support add-on credential management functions.(Citation: Network Provider API) During the logon process, Winlogon (the interactive logon module) sends credentials to the local `mpnotify.exe` process via RPC. The `mpnotify.exe` process then shares the credentials in cleartext with registered credential manager... Official MITRE Mitigations: M1024 (Restrict Registry Permissions), M1028 (Operating System Configuration), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_009'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1556_009', g.title = 'MITRE T1556.009: Conditional Access Policies (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.009', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may disable or modify conditional access policies to enable persistent access to compromised accounts. Conditional access policies are additional verifications used by identity providers and identity and access management systems to determine whether a user should be granted access to a resource.  For example, in Entra ID, Okta, and JumpCloud, users can be denied access to applications based on their IP address, device enrollment status, and use of multi-factor authentication.(Citation: Microsoft Conditional Access)(Citation: JumpCloud Condit... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1556_009'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1557', g.title = 'MITRE T1557: Adversary-in-the-Middle (credential-access, collection)', g.reference_id = 'MITRE-T1557', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may attempt to position themselves between two or more networked devices using an adversary-in-the-middle (AiTM) technique to support follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040), [Transmitted Data Manipulation](https://attack.mitre.org/techniques/T1565/002), or replay attacks ([Exploitation for Credential Access](https://attack.mitre.org/techniques/T1212)). By abusing features of common networking protocols that can determine the flow of network traffic (e.g. ARP, DNS, LLMNR, etc.), adversaries ma... Official MITRE Mitigations: M1017 (User Training), M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1557_001', g.title = 'MITRE T1557.001: Name Resolution Poisoning and SMB Relay (credential-access, collection)', g.reference_id = 'MITRE-T1557.001', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'By responding to LLMNR/NBT-NS/mDNS network traffic, adversaries may spoof an authoritative source for name resolution to force communication with an adversary controlled system.(Citation: BlackCat ransomware) This activity may be used to collect or relay authentication materials.   Link-Local Multicast Name Resolution (LLMNR) and NetBIOS Name Service (NBT-NS) are Microsoft Windows components that serve as alternate methods of host identification. LLMNR is based upon the Domain Name System (DNS) format and allows hosts on the same local link to perform na... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1557_002', g.title = 'MITRE T1557.002: ARP Cache Poisoning (credential-access, collection)', g.reference_id = 'MITRE-T1557.002', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may poison Address Resolution Protocol (ARP) caches to position themselves between the communication of two or more networked devices. This activity may be used to enable follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040) or [Transmitted Data Manipulation](https://attack.mitre.org/techniques/T1565/002).  The ARP protocol is used to resolve IPv4 addresses to link layer addresses, such as a media access control (MAC) address.(Citation: RFC826 ARP) Devices in a local network segment communicate with each ot... Official MITRE Mitigations: M1017 (User Training), M1031 (Network Intrusion Prevention), M1035 (Limit Access to Resource Over Network), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1557_003', g.title = 'MITRE T1557.003: DHCP Spoofing (credential-access, collection)', g.reference_id = 'MITRE-T1557.003', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may redirect network traffic to adversary-owned systems by spoofing Dynamic Host Configuration Protocol (DHCP) traffic and acting as a malicious DHCP server on the victim network. By achieving the adversary-in-the-middle (AiTM) position, adversaries may collect network communications, including passed credentials, especially those sent over insecure, unencrypted protocols. This may also enable follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040) or [Transmitted Data Manipulation](https://attack.mitre.org/t... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1557_004', g.title = 'MITRE T1557.004: Evil Twin (credential-access, collection)', g.reference_id = 'MITRE-T1557.004', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may host seemingly genuine Wi-Fi access points to deceive users into connecting to malicious networks as a way of supporting follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040), [Transmitted Data Manipulation](https://attack.mitre.org/techniques/T1565/002), or [Input Capture](https://attack.mitre.org/techniques/T1056).(Citation: Australia ‘Evil Twin’)  By using a Service Set Identifier (SSID) of a legitimate Wi-Fi network, fraudulent Wi-Fi access points may trick devices or users into connecting to malici... Official MITRE Mitigations: M1017 (User Training), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1557_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1558', g.title = 'MITRE T1558: Steal or Forge Kerberos Tickets (credential-access)', g.reference_id = 'MITRE-T1558', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to subvert Kerberos authentication by stealing or forging Kerberos tickets to enable [Pass the Ticket](https://attack.mitre.org/techniques/T1550/003). Kerberos is an authentication protocol widely used in modern Windows domain environments. In Kerberos environments, referred to as “realms”, there are three basic participants: client, service, and Key Distribution Center (KDC).(Citation: ADSecurity Kerberos Ring Decoder) Clients request access to a service and through the exchange of Kerberos tickets, originating from KDC, they are... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1558_001', g.title = 'MITRE T1558.001: Golden Ticket (credential-access)', g.reference_id = 'MITRE-T1558.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries who have the KRBTGT account password hash may forge Kerberos ticket-granting tickets (TGT), also known as a golden ticket.(Citation: AdSecurity Kerberos GT Aug 2015) Golden tickets enable adversaries to generate authentication material for any account in Active Directory.(Citation: CERT-EU Golden Ticket Protection)   Using a golden ticket, adversaries are then able to request ticket granting service (TGS) tickets, which enable access to specific resources. Golden tickets require adversaries to interact with the Key Distribution Center (KDC) i... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1558_002', g.title = 'MITRE T1558.002: Silver Ticket (credential-access)', g.reference_id = 'MITRE-T1558.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries who have the password hash of a target service account (e.g. SharePoint, MSSQL) may forge Kerberos ticket granting service (TGS) tickets, also known as silver tickets. Kerberos TGS tickets are also known as service tickets.(Citation: ADSecurity Silver Tickets)  Silver tickets are more limited in scope than golden tickets in that they only enable adversaries to access a particular resource (e.g. MSSQL) and the system that hosts the resource; however, unlike golden tickets, adversaries with the ability to forge silver tickets are able to create... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1558_003', g.title = 'MITRE T1558.003: Kerberoasting (credential-access)', g.reference_id = 'MITRE-T1558.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may abuse a valid Kerberos ticket-granting ticket (TGT) or sniff network traffic to obtain a ticket-granting service (TGS) ticket that may be vulnerable to [Brute Force](https://attack.mitre.org/techniques/T1110).(Citation: Empire InvokeKerberoast Oct 2016)(Citation: AdSecurity Cracking Kerberos Dec 2015)   Service principal names (SPNs) are used to uniquely identify each instance of a Windows service. To enable authentication, Kerberos requires that SPNs be associated with at least one service logon account (an account specifically tasked wi... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1558_004', g.title = 'MITRE T1558.004: AS-REP Roasting (credential-access)', g.reference_id = 'MITRE-T1558.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may reveal credentials of accounts that have disabled Kerberos preauthentication by [Password Cracking](https://attack.mitre.org/techniques/T1110/002) Kerberos messages.(Citation: Harmj0y Roasting AS-REPs Jan 2017)   Preauthentication offers protection against offline [Password Cracking](https://attack.mitre.org/techniques/T1110/002). When enabled, a user requesting access to a resource initiates communication with the Domain Controller (DC) by sending an Authentication Server Request (AS-REQ) message with a timestamp that is encrypted with t... Official MITRE Mitigations: M1027 (Password Policies), M1041 (Encrypt Sensitive Information), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1558_005', g.title = 'MITRE T1558.005: Ccache Files (credential-access)', g.reference_id = 'MITRE-T1558.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to steal Kerberos tickets stored in credential cache files (or ccache). These files are used for short term storage of a user\'s active session credentials. The ccache file is created upon user authentication and allows for access to multiple services without the user having to re-enter credentials.   The <code>/etc/krb5.conf</code> configuration file and the <code>KRB5CCNAME</code> environment variable are used to set the storage location for ccache entries. On Linux, credentials are typically stored in the `/tmp` directory with a... Official MITRE Mitigations: M1043 (Credential Access Protection), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1558_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1559', g.title = 'MITRE T1559: Inter-Process Communication (execution)', g.reference_id = 'MITRE-T1559', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse inter-process communication (IPC) mechanisms for local code or command execution. IPC is typically used by processes to share data, communicate with each other, or synchronize execution. IPC is also commonly used to avoid situations such as deadlocks, which occur when processes are stuck in a cyclic waiting pattern.   Adversaries may abuse IPC to execute arbitrary code or commands. IPC mechanisms may differ depending on OS, but typically exists in a form accessible through programming languages/libraries or native interfaces such as... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1026 (Privileged Account Management), M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1559_001', g.title = 'MITRE T1559.001: Component Object Model (execution)', g.reference_id = 'MITRE-T1559.001', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may use the Windows Component Object Model (COM) for local code execution. COM is an inter-process communication (IPC) component of the native Windows application programming interface (API) that enables interaction between software objects, or executable code that implements one or more interfaces.(Citation: Fireeye Hunting COM June 2019) Through COM, a client object can call methods of server objects, which are typically binary Dynamic Link Libraries (DLL) or executables (EXE).(Citation: Microsoft COM) Remote COM execution is facilitated by... Official MITRE Mitigations: M1026 (Privileged Account Management), M1048 (Application Isolation and Sandboxing).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1559_002', g.title = 'MITRE T1559.002: Dynamic Data Exchange (execution)', g.reference_id = 'MITRE-T1559.002', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may use Windows Dynamic Data Exchange (DDE) to execute arbitrary commands. DDE is a client-server protocol for one-time and/or continuous inter-process communication (IPC) between applications. Once a link is established, applications can autonomously exchange transactions consisting of strings, warm data links (notifications when a data item changes), hot data links (duplications of changes to a data item), and requests for command execution.  Object Linking and Embedding (OLE), or the ability to link data between documents, was originally i... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program), M1048 (Application Isolation and Sandboxing), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1559_003', g.title = 'MITRE T1559.003: XPC Services (execution)', g.reference_id = 'MITRE-T1559.003', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries can provide malicious content to an XPC service daemon for local code execution. macOS uses XPC services for basic inter-process communication between various processes, such as between the XPC Service daemon and third-party application privileged helper tools. Applications can send messages to the XPC Service daemon, which runs as root, using the low-level XPC Service <code>C API</code> or the high level <code>NSXPCConnection API</code> in order to handle tasks that require elevated privileges (such as network connections). Applications are ... Official MITRE Mitigations: M1013 (Application Developer Guidance).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1559_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1561', g.title = 'MITRE T1561: Disk Wipe (impact)', g.reference_id = 'MITRE-T1561', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may wipe or corrupt raw disk data on specific systems or in large numbers in a network to interrupt availability to system and network resources. With direct write access to a disk, adversaries may attempt to overwrite portions of disk data. Adversaries may opt to wipe arbitrary portions of disk data and/or wipe disk structures like the master boot record (MBR). A complete wipe of all disk sectors may be attempted.  To maximize impact on the target organization in operations where network-wide availability interruption is the goal, malware us... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1561_001', g.title = 'MITRE T1561.001: Disk Content Wipe (impact)', g.reference_id = 'MITRE-T1561.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may erase the contents of storage devices on specific systems or in large numbers in a network to interrupt availability to system and network resources.  Adversaries may partially or completely overwrite the contents of a storage device rendering the data irrecoverable through the storage interface.(Citation: Novetta Blockbuster)(Citation: Novetta Blockbuster Destructive Malware)(Citation: DOJ Lazarus Sony 2018) Instead of wiping specific disk structures or files, adversaries with destructive intent may wipe arbitrary portions of disk conten... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1561_002', g.title = 'MITRE T1561.002: Disk Structure Wipe (impact)', g.reference_id = 'MITRE-T1561.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may corrupt or wipe the disk data structures on a hard drive necessary to boot a system; targeting specific critical systems or in large numbers in a network to interrupt availability to system and network resources.   Adversaries may attempt to render the system unable to boot by overwriting critical data located in structures such as the master boot record (MBR) or partition table.(Citation: Symantec Shamoon 2012)(Citation: FireEye Shamoon Nov 2016)(Citation: Palo Alto Shamoon Nov 2016)(Citation: Kaspersky StoneDrill 2017)(Citation: Unit 42... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1561_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1565', g.title = 'MITRE T1565: Data Manipulation (impact)', g.reference_id = 'MITRE-T1565', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may insert, delete, or manipulate data in order to influence external outcomes or hide activity, thus threatening the integrity of the data.(Citation: Sygnia Elephant Beetle Jan 2022) By manipulating data, adversaries may attempt to affect a business process, organizational understanding, or decision making.  The type of modification and the impact it will have depends on the target application and process as well as the goals and objectives of the adversary. For complex systems, an adversary would likely need special expertise and possibly a... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1029 (Remote Data Storage), M1030 (Network Segmentation), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1565_001', g.title = 'MITRE T1565.001: Stored Data Manipulation (impact)', g.reference_id = 'MITRE-T1565.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may insert, delete, or manipulate data at rest in order to influence external outcomes or hide activity, thus threatening the integrity of the data.(Citation: FireEye APT38 Oct 2018)(Citation: DOJ Lazarus Sony 2018) By manipulating stored data, adversaries may attempt to affect a business process, organizational understanding, and decision making.  Stored data could include a variety of file formats, such as Office files, databases, stored emails, and custom file formats. The type of modification and the impact it will have depends on the typ... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1029 (Remote Data Storage), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1565_002', g.title = 'MITRE T1565.002: Transmitted Data Manipulation (impact)', g.reference_id = 'MITRE-T1565.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may alter data en route to storage or other systems in order to manipulate external outcomes or hide activity, thus threatening the integrity of the data.(Citation: FireEye APT38 Oct 2018)(Citation: DOJ Lazarus Sony 2018) By manipulating transmitted data, adversaries may attempt to affect a business process, organizational understanding, and decision making.  Manipulation may be possible over a network connection or between system processes where there is an opportunity deploy a tool that will intercept and change information. The type of mod... Official MITRE Mitigations: M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1565_003', g.title = 'MITRE T1565.003: Runtime Data Manipulation (impact)', g.reference_id = 'MITRE-T1565.003', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may modify systems in order to manipulate the data as it is accessed and displayed to an end user, thus threatening the integrity of the data.(Citation: FireEye APT38 Oct 2018)(Citation: DOJ Lazarus Sony 2018) By manipulating runtime data, adversaries may attempt to affect a business process, organizational understanding, and decision making.  Adversaries may alter application binaries used to display data in order to cause runtime manipulations. Adversaries may also conduct [Change Default File Association](https://attack.mitre.org/technique... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1030 (Network Segmentation).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1565_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1566', g.title = 'MITRE T1566: Phishing (initial-access)', g.reference_id = 'MITRE-T1566', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send phishing messages to gain access to victim systems. All forms of phishing are electronically delivered social engineering. Phishing can be targeted, known as spearphishing. In spearphishing, a specific individual, company, or industry will be targeted by the adversary. More generally, adversaries can conduct non-targeted phishing, such as in mass malware spam campaigns.  Adversaries may send victims emails containing malicious attachments or links, typically to execute malicious code on victim systems. Phishing may also be conducted ... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1566_001', g.title = 'MITRE T1566.001: Spearphishing Attachment (initial-access)', g.reference_id = 'MITRE-T1566.001', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send spearphishing emails with a malicious attachment in an attempt to gain access to victim systems. Spearphishing attachment is a specific variant of spearphishing. Spearphishing attachment is different from other forms of spearphishing in that it employs the use of malware attached to an email. All forms of spearphishing are electronically delivered social engineering targeted at a specific individual, company, or industry. In this scenario, adversaries attach a file to the spearphishing email and usually rely upon [User Execution](htt... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1566_002', g.title = 'MITRE T1566.002: Spearphishing Link (initial-access)', g.reference_id = 'MITRE-T1566.002', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send spearphishing emails with a malicious link in an attempt to gain access to victim systems. Spearphishing with a link is a specific variant of spearphishing. It is different from other forms of spearphishing in that it employs the use of links to download malware contained in email, instead of attaching malicious files to the email itself, to avoid defenses that may inspect email attachments. Spearphishing may also involve social engineering techniques, such as posing as a trusted source.  All forms of spearphishing are electronically... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1566_003', g.title = 'MITRE T1566.003: Spearphishing via Service (initial-access)', g.reference_id = 'MITRE-T1566.003', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send spearphishing messages via third-party services in an attempt to gain access to victim systems. Spearphishing via service is a specific variant of spearphishing. It is different from other forms of spearphishing in that it employs the use of third party services rather than directly via enterprise email channels.   All forms of spearphishing are electronically delivered social engineering targeted at a specific individual, company, or industry. In this scenario, adversaries send messages through various social media services, persona... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1566_004', g.title = 'MITRE T1566.004: Spearphishing Voice (initial-access)', g.reference_id = 'MITRE-T1566.004', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may use voice communications to ultimately gain access to victim systems. Spearphishing voice is a specific variant of spearphishing. It is different from other forms of spearphishing in that it employs the use of manipulating a user into providing access to systems through a phone call or other forms of voice communications. Spearphishing frequently involves social engineering techniques, such as posing as a trusted source (ex: [Impersonation](https://attack.mitre.org/techniques/T1684/001)) and/or creating a sense of urgency or alarm for the... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1566_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1567', g.title = 'MITRE T1567: Exfiltration Over Web Service (exfiltration)', g.reference_id = 'MITRE-T1567', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may use an existing, legitimate external Web service to exfiltrate data rather than their primary command and control channel. Popular Web services acting as an exfiltration mechanism may give a significant amount of cover due to the likelihood that hosts within a network are already communicating with them prior to compromise. Firewall rules may also already exist to permit traffic to these services.  Web service providers also commonly use SSL/TLS encryption, giving adversaries an added level of protection. Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1567_001', g.title = 'MITRE T1567.001: Exfiltration to Code Repository (exfiltration)', g.reference_id = 'MITRE-T1567.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to a code repository rather than over their primary command and control channel. Code repositories are often accessible via an API (ex: https://api.github.com). Access to these APIs is often over HTTPS, which gives the adversary an additional level of protection.  Exfiltration to a code repository can also provide a significant amount of cover to the adversary if it is a popular service already used by hosts within the network. Official MITRE Mitigations: M1021 (Restrict Web-Based Content).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1567_002', g.title = 'MITRE T1567.002: Exfiltration to Cloud Storage (exfiltration)', g.reference_id = 'MITRE-T1567.002', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to a cloud storage service rather than over their primary command and control channel. Cloud storage services allow for the storage, edit, and retrieval of data from a remote cloud storage server over the Internet.  Examples of cloud storage services include Dropbox and Google Docs. Exfiltration to these cloud storage services can provide a significant amount of cover to the adversary if hosts within the network are already communicating with the service. Official MITRE Mitigations: M1021 (Restrict Web-Based Content).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1567_003', g.title = 'MITRE T1567.003: Exfiltration to Text Storage Sites (exfiltration)', g.reference_id = 'MITRE-T1567.003', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to text storage sites instead of their primary command and control channel. Text storage sites, such as <code>pastebin[.]com</code>, are commonly used by developers to share code and other information.    Text storage sites are often used to host malicious code for C2 communication (e.g., [Stage Capabilities](https://attack.mitre.org/techniques/T1608)), but adversaries may also use these sites to exfiltrate collected data. Furthermore, paid features and encryption options may allow adversaries to conceal and store data mor... Official MITRE Mitigations: M1021 (Restrict Web-Based Content).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1567_004', g.title = 'MITRE T1567.004: Exfiltration Over Webhook (exfiltration)', g.reference_id = 'MITRE-T1567.004', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to a webhook endpoint rather than over their primary command and control channel. Webhooks are simple mechanisms for allowing a server to push data over HTTP/S to a client without the need for the client to continuously poll the server.(Citation: RedHat Webhooks) Many public and commercial services, such as Discord, Slack, and `webhook.site`, support the creation of webhook endpoints that can be used by other services, such as Github, Jira, or Trello.(Citation: Discord Intro to Webhooks) When changes happen in the linked s... Official MITRE Mitigations: M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1567_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1568', g.title = 'MITRE T1568: Dynamic Resolution (command-and-control)', g.reference_id = 'MITRE-T1568', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may dynamically establish connections to command and control infrastructure to evade common detections and remediations. This may be achieved by using malware that shares a common algorithm with the infrastructure the adversary uses to receive the malware\'s communications. These calculations can be used to dynamically adjust parameters such as the domain name, IP address, or port number the malware uses for command and control.  Adversaries may use dynamic resolution for the purpose of [Fallback Channels](https://attack.mitre.org/techniques/T... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1568_001', g.title = 'MITRE T1568.001: Fast Flux DNS (command-and-control)', g.reference_id = 'MITRE-T1568.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use Fast Flux DNS to hide a command and control channel behind an array of rapidly changing IP addresses linked to a single domain resolution. This technique uses a fully qualified domain name, with multiple IP addresses assigned to it which are swapped with high frequency, using a combination of round robin IP addressing and short Time-To-Live (TTL) for a DNS resource record.(Citation: MehtaFastFluxPt1)(Citation: MehtaFastFluxPt2)(Citation: Fast Flux - Welivesecurity)  The simplest, "single-flux" method, involves registering and de-regis...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1568_002', g.title = 'MITRE T1568.002: Domain Generation Algorithms (command-and-control)', g.reference_id = 'MITRE-T1568.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may make use of Domain Generation Algorithms (DGAs) to dynamically identify a destination domain for command and control traffic rather than relying on a list of static IP addresses or domains. This has the advantage of making it much harder for defenders to block, track, or take over the command and control channel, as there potentially could be thousands of domains that malware can check for instructions.(Citation: Cybereason Dissecting DGAs)(Citation: Cisco Umbrella DGA)(Citation: Unit 42 DGA Feb 2019)  DGAs can take the form of apparently... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1568_003', g.title = 'MITRE T1568.003: DNS Calculation (command-and-control)', g.reference_id = 'MITRE-T1568.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may perform calculations on addresses returned in DNS results to determine which port and IP address to use for command and control, rather than relying on a predetermined port number or the actual returned IP address. An IP and/or port number calculation can be used to bypass egress filtering on a C2 channel.(Citation: Meyers Numbered Panda)  One implementation of [DNS Calculation](https://attack.mitre.org/techniques/T1568/003) is to take the first three octets of an IP address in a DNS response and use those values to calculate the port for...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1568_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1569', g.title = 'MITRE T1569: System Services (execution)', g.reference_id = 'MITRE-T1569', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse system services or daemons to execute commands or programs. Adversaries can execute malicious content by interacting with or creating services either locally or remotely. Many services are set to run at boot, which can aid in achieving persistence ([Create or Modify System Process](https://attack.mitre.org/techniques/T1543)), but adversaries can also abuse services for one-time or temporary execution. Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1569_001', g.title = 'MITRE T1569.001: Launchctl (execution)', g.reference_id = 'MITRE-T1569.001', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse launchctl to execute commands or programs. Launchctl interfaces with launchd, the service management framework for macOS. Launchctl supports taking subcommands on the command-line, interactively, or even redirected from standard input.(Citation: Launchctl Man)  Adversaries use launchctl to execute commands and programs as [Launch Agent](https://attack.mitre.org/techniques/T1543/001)s or [Launch Daemon](https://attack.mitre.org/techniques/T1543/004)s. Common subcommands include: <code>launchctl load</code>,<code>launchctl unload</cod... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1569_002', g.title = 'MITRE T1569.002: Service Execution (execution)', g.reference_id = 'MITRE-T1569.002', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse the Windows service control manager to execute malicious commands or payloads. The Windows service control manager (<code>services.exe</code>) is an interface to manage and manipulate services.(Citation: Microsoft Service Control Manager) The service control manager is accessible to users via GUI components as well as system utilities such as <code>sc.exe</code> and [Net](https://attack.mitre.org/software/S0039).  [PsExec](https://attack.mitre.org/software/S0029) can also be used to execute commands or payloads via a temporary Windo... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management), M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1569_003', g.title = 'MITRE T1569.003: Systemctl (execution)', g.reference_id = 'MITRE-T1569.003', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse systemctl to execute commands or programs. Systemctl is the primary interface for systemd, the Linux init system and service manager. Typically invoked from a shell, Systemctl can also be integrated into scripts or applications.     Adversaries may use systemctl to execute commands or programs as [Systemd Service](https://attack.mitre.org/techniques/T1543/002)s. Common subcommands include: `systemctl start`, `systemctl stop`, `systemctl enable`, `systemctl disable`, and `systemctl status`.(Citation: Red Hat Systemctl 2022) Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1569_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1571'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1571', g.title = 'MITRE T1571: Non-Standard Port (command-and-control)', g.reference_id = 'MITRE-T1571', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using a protocol and port pairing that are typically not associated (for example, HTTPS over port 8088(Citation: Symantec Elfin Mar 2019) or port 587(Citation: Fortinet Agent Tesla April 2018) as opposed to the traditional port 443). Adversaries may make changes to the standard port used by a protocol to bypass filtering or muddle analysis/parsing of network data.  Adversaries may also make changes to victim systems to abuse non-standard ports. For example, Registry keys and other configuration settings can be used to modify p... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1571'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1571'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1571'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1572'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1572', g.title = 'MITRE T1572: Protocol Tunneling (command-and-control)', g.reference_id = 'MITRE-T1572', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may tunnel network communications to and from a victim system within a separate protocol to avoid detection/network filtering and/or enable access to otherwise unreachable systems. Tunneling involves explicitly encapsulating a protocol within another. This behavior may conceal malicious traffic by blending in with existing traffic and/or provide an outer layer of encryption (similar to a VPN). Tunneling could also enable routing of network packets that would otherwise not reach their intended destination, such as SMB, RDP, or other traffic th... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1572'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1572'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1572'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1573', g.title = 'MITRE T1573: Encrypted Channel (command-and-control)', g.reference_id = 'MITRE-T1573', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may employ an encryption algorithm to conceal command and control traffic rather than relying on any inherent protections provided by a communication protocol. Despite the use of a secure algorithm, these implementations may be vulnerable to reverse engineering if secret keys are encoded and/or generated within malware samples/configuration files. Official MITRE Mitigations: M1020 (SSL/TLS Inspection), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1573_001', g.title = 'MITRE T1573.001: Symmetric Cryptography (command-and-control)', g.reference_id = 'MITRE-T1573.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may employ a known symmetric encryption algorithm to conceal command and control traffic rather than relying on any inherent protections provided by a communication protocol. Symmetric encryption algorithms use the same key for plaintext encryption and ciphertext decryption. Common symmetric encryption algorithms include AES, DES, 3DES, Blowfish, and RC4.(Citation: Destination Certification)(Citation: Symmetric vs Asymmetric Cryptography) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1573_002', g.title = 'MITRE T1573.002: Asymmetric Cryptography (command-and-control)', g.reference_id = 'MITRE-T1573.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may employ a known asymmetric encryption algorithm to conceal command and control traffic rather than relying on any inherent protections provided by a communication protocol. Asymmetric cryptography, also known as public key cryptography, uses a keypair per party: one public that can be freely distributed, and one private. Due to how the keys are generated, the sender encrypts data with the receiver’s public key and the receiver decrypts the data with their private key. This ensures that only the intended recipient can read the encrypted dat... Official MITRE Mitigations: M1020 (SSL/TLS Inspection), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1573_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574', g.title = 'MITRE T1574: Hijack Execution Flow (stealth, execution)', g.reference_id = 'MITRE-T1574', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking the way operating systems run programs. Hijacking execution flow can be for the purposes of persistence, since this hijacked execution may reoccur over time. Adversaries may also use these mechanisms to elevate privileges or evade defenses, such as application control or other restrictions on execution.  There are many ways an adversary may hijack the flow of execution, including by manipulating how the operating system locates programs to be executed. How the operating system locates libr... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_001', g.title = 'MITRE T1574.001: DLL (stealth, execution)', g.reference_id = 'MITRE-T1574.001', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may abuse dynamic-link library files (DLLs) in order to achieve persistence, escalate privileges, and evade defenses. DLLs are libraries that contain code and data that can be simultaneously utilized by multiple programs. While DLLs are not malicious by nature, they can be abused through mechanisms such as side-loading, hijacking search order, and phantom DLL hijacking.(Citation: unit 42)  Specific ways DLLs are abused by adversaries include:  ### DLL Sideloading Adversaries may execute their own malicious payloads by side-loading DLLs. Side-... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1038 (Execution Prevention), M1044 (Restrict Library Loading), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_004', g.title = 'MITRE T1574.004: Dylib Hijacking (stealth, execution)', g.reference_id = 'MITRE-T1574.004', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own payloads by placing a malicious dynamic library (dylib) with an expected name in a path a victim application searches at runtime. The dynamic loader will try to find the dylibs based on the sequential order of the search paths. Paths to dylibs may be prefixed with <code>@rpath</code>, which allows developers to use relative paths to specify an array of search paths used at runtime based on the location of the executable.  Additionally, if weak linking is used, such as the <code>LC_LOAD_WEAK_DYLIB</code> function, an appl... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_005', g.title = 'MITRE T1574.005: Executable Installer File Permissions Weakness (stealth, execution)', g.reference_id = 'MITRE-T1574.005', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking the binaries used by an installer. These processes may automatically execute specific binaries as part of their functionality or to perform other actions. If the permissions on the file system directory containing a target binary, or permissions on the binary itself, are improperly set, then the target binary may be overwritten with another binary using user-level permissions and executed by the original process. If the original process and thread are running under a higher permissions lev... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit), M1052 (User Account Control).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_006', g.title = 'MITRE T1574.006: Dynamic Linker Hijacking (stealth, execution)', g.reference_id = 'MITRE-T1574.006', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking environment variables the dynamic linker uses to load shared libraries. During the execution preparation phase of a program, the dynamic linker loads specified absolute paths of shared libraries from various environment variables and files, such as <code>LD_PRELOAD</code> on Linux or <code>DYLD_INSERT_LIBRARIES</code> on macOS.(Citation: TheEvilBit DYLD_INSERT_LIBRARIES)(Citation: Timac DYLD_INSERT_LIBRARIES)(Citation: Gabilondo DYLD_INSERT_LIBRARIES Catalina Bypass) Libraries specified in... Official MITRE Mitigations: M1028 (Operating System Configuration), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_007'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_007', g.title = 'MITRE T1574.007: Path Interception by PATH Environment Variable (stealth, execution)', g.reference_id = 'MITRE-T1574.007', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking environment variables used to load libraries. The PATH environment variable contains a list of directories (User and System) that the OS searches sequentially through in search of the binary that was called from a script or the command line.   Adversaries can place a malicious program in an earlier entry in the list of directories stored in the PATH environment variable, resulting in the operating system executing the malicious binary rather than the legitimate binary when it searches sequ... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_007'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_007'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_008'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_008', g.title = 'MITRE T1574.008: Path Interception by Search Order Hijacking (stealth, execution)', g.reference_id = 'MITRE-T1574.008', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking the search order used to load other programs. Because some programs do not call other programs using the full path, adversaries may place their own file in the directory where the calling program is located, causing the operating system to launch their malicious software at the request of the calling program.  Search order hijacking occurs when an adversary abuses the order in which Windows searches for programs that are not given a path. Unlike [DLL](https://attack.mitre.org/techniques/T1... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_008'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_008'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_009'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_009', g.title = 'MITRE T1574.009: Path Interception by Unquoted Path (stealth, execution)', g.reference_id = 'MITRE-T1574.009', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking vulnerable file path references. Adversaries can take advantage of paths that lack surrounding quotations by placing an executable in a higher level directory within the path, so that Windows will choose the adversary\'s executable to launch.  Service paths(Citation: Microsoft CurrentControlSet Services) and shortcut paths may also be vulnerable to path interception if the path has one or more spaces and is not surrounded by quotation marks (e.g., <code>C:\\unsafe path with space\\program.exe... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1038 (Execution Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_009'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_009'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_010'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_010', g.title = 'MITRE T1574.010: Services File Permissions Weakness (stealth, execution)', g.reference_id = 'MITRE-T1574.010', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking the binaries used by services. Adversaries may use flaws in the permissions of Windows services to replace the binary that is executed upon service start. These service processes may automatically execute specific binaries as part of their functionality or to perform other actions. If the permissions on the file system directory containing a target binary, or permissions on the binary itself are improperly set, then the target binary may be overwritten with another binary using user-level ... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit), M1052 (User Account Control).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_010'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_010'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_011'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_011', g.title = 'MITRE T1574.011: Services Registry Permissions Weakness (stealth, execution)', g.reference_id = 'MITRE-T1574.011', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking the Registry entries used by services. Flaws in the permissions for Registry keys related to services can allow adversaries to redirect the originally specified executable to one they control, launching their own code when a service starts. Windows stores local service configuration information in the Registry under <code>HKLM\\SYSTEM\\CurrentControlSet\\Services</code>. The information stored under a service\'s Registry keys can be manipulated to modify a service\'s execution parameters throug... Official MITRE Mitigations: M1024 (Restrict Registry Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_011'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_011'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_012'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_012', g.title = 'MITRE T1574.012: COR_PROFILER (stealth, execution)', g.reference_id = 'MITRE-T1574.012', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may leverage the COR_PROFILER environment variable to hijack the execution flow of programs that load the .NET CLR. The COR_PROFILER is a .NET Framework feature which allows developers to specify an unmanaged (or external of .NET) profiling DLL to be loaded into each .NET process that loads the Common Language Runtime (CLR). These profilers are designed to monitor, troubleshoot, and debug managed code executed by the .NET CLR.(Citation: Microsoft Profiling Mar 2017)(Citation: Microsoft COR_PROFILER Feb 2013)  The COR_PROFILER environment vari... Official MITRE Mitigations: M1018 (User Account Management), M1024 (Restrict Registry Permissions), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_012'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_012'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_013'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_013', g.title = 'MITRE T1574.013: KernelCallbackTable (stealth, execution)', g.reference_id = 'MITRE-T1574.013', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may abuse the <code>KernelCallbackTable</code> of a process to hijack its execution flow in order to run their own payloads.(Citation: Lazarus APT January 2022)(Citation: FinFisher exposed ) The <code>KernelCallbackTable</code> can be found in the Process Environment Block (PEB) and is initialized to an array of graphic functions available to a GUI process once <code>user32.dll</code> is loaded.(Citation: Windows Process Injection KernelCallbackTable)  An adversary may hijack the execution flow of a process using the <code>KernelCallbackTable... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_013'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_013'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_014'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1574_014', g.title = 'MITRE T1574.014: AppDomainManager (stealth, execution)', g.reference_id = 'MITRE-T1574.014', g.chunk_type = 'narrative', g.phase = 'stealth, execution', g.content = 'Adversaries may execute their own malicious payloads by hijacking how the .NET `AppDomainManager` loads assemblies. The .NET framework uses the `AppDomainManager` class to create and manage one or more isolated runtime environments (called application domains) inside a process to host the execution of .NET applications. Assemblies (`.exe` or `.dll` binaries compiled to run as .NET code) may be loaded into an application domain as executable code.(Citation: Microsoft App Domains)   Known as "AppDomainManager injection," adversaries may execute arbitrary c... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_014'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1574_014'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1580'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1580', g.title = 'MITRE T1580: Cloud Infrastructure Discovery (discovery)', g.reference_id = 'MITRE-T1580', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to discover infrastructure and resources that are available within an infrastructure-as-a-service (IaaS) environment. This includes compute service resources such as instances, virtual machines, and snapshots as well as resources of other services including the storage and database services.  Cloud providers offer methods such as APIs and commands issued through CLIs to serve information about infrastructure. For example, AWS provides a <code>DescribeInstances</code> API within the Amazon EC2 API that can return information about... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1580'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1580'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1589', g.title = 'MITRE T1589: Gather Victim Identity Information (reconnaissance)', g.reference_id = 'MITRE-T1589', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s identity that can be used during targeting. Information about identities may include a variety of details, including personal data (ex: employee names, email addresses, security question responses, etc.) as well as sensitive details such as credentials or multi-factor authentication (MFA) configurations.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about users could also be en... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1589_001', g.title = 'MITRE T1589.001: Credentials (reconnaissance)', g.reference_id = 'MITRE-T1589.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather credentials that can be used during targeting. Account credentials gathered by adversaries may be those directly associated with the target victim organization or attempt to take advantage of the tendency for users to use the same passwords across personal and business accounts.  Adversaries may gather credentials from potential victims in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Adversaries may also compromise sites then add malicious content designed to co... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1589_002', g.title = 'MITRE T1589.002: Email Addresses (reconnaissance)', g.reference_id = 'MITRE-T1589.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather email addresses that can be used during targeting. Even if internal instances exist, organizations may have public-facing email infrastructure and addresses for employees.  Adversaries may easily gather email addresses, since they may be readily available and exposed via online or other accessible data sets (ex: [Social Media](https://attack.mitre.org/techniques/T1593/001) or [Search Victim-Owned Websites](https://attack.mitre.org/techniques/T1594)).(Citation: HackersArise Email)(Citation: CNET Leaks) Email addresses could also be ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1589_003', g.title = 'MITRE T1589.003: Employee Names (reconnaissance)', g.reference_id = 'MITRE-T1589.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather employee names that can be used during targeting. Employee names can be used to derive email addresses as well as to help guide other reconnaissance efforts and/or craft more-believable lures.  Adversaries may easily gather employee names, since they may be readily available and exposed via online or other accessible data sets (ex: [Social Media](https://attack.mitre.org/techniques/T1593/001) or [Search Victim-Owned Websites](https://attack.mitre.org/techniques/T1594)).(Citation: OPM Leak) Gathering this information may reveal oppo... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1589_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590', g.title = 'MITRE T1590: Gather Victim Network Information (reconnaissance)', g.reference_id = 'MITRE-T1590', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s networks that can be used during targeting. Information about networks may include a variety of details, including administrative data (ex: IP ranges, domain names, etc.) as well as specifics regarding its topology and operations.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) or [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about networks may also be expos... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590_001', g.title = 'MITRE T1590.001: Domain Properties (reconnaissance)', g.reference_id = 'MITRE-T1590.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network domain(s) that can be used during targeting. Information about domains and their properties may include a variety of details, including what domain(s) the victim owns as well as administrative data (ex: name, registrar, etc.) and more directly actionable information such as contacts (email addresses and phone numbers), business addresses, and name servers.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590_002', g.title = 'MITRE T1590.002: DNS (reconnaissance)', g.reference_id = 'MITRE-T1590.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s DNS that can be used during targeting. DNS information may include a variety of details, including registered name servers as well as records that outline addressing for a target’s subdomains, mail servers, and other hosts. DNS MX, TXT, and SPF records may also reveal the use of third party cloud and SaaS providers, such as Office 365, G Suite, Salesforce, or Zendesk.(Citation: Sean Metcalf Twitter DNS Records)  Adversaries may gather this information in various ways, such as querying or otherwise col... Official MITRE Mitigations: M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590_003', g.title = 'MITRE T1590.003: Network Trust Dependencies (reconnaissance)', g.reference_id = 'MITRE-T1590.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network trust dependencies that can be used during targeting. Information about network trusts may include a variety of details, including second or third-party organizations/domains (ex: managed service providers, contractors, etc.) that have connected (and potentially elevated) network access.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about network trusts may also be expo... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590_004', g.title = 'MITRE T1590.004: Network Topology (reconnaissance)', g.reference_id = 'MITRE-T1590.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network topology that can be used during targeting. Information about network topologies may include a variety of details, including the physical and/or logical arrangement of both external-facing and internal network environments. This information may also include specifics regarding network devices (gateways, routers, etc.) and other infrastructure.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590_005', g.title = 'MITRE T1590.005: IP Addresses (reconnaissance)', g.reference_id = 'MITRE-T1590.005', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather the victim\'s IP addresses that can be used during targeting. Public IP addresses may be allocated to organizations by block, or a range of sequential addresses. Information about assigned IP addresses may include a variety of details, such as which IP addresses are in use. IP addresses may also enable an adversary to derive other details about a victim, such as organizational size, physical location(s), Internet service provider, and where/how their publicly-facing infrastructure is hosted.  Adversaries may gather this information ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_006'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1590_006', g.title = 'MITRE T1590.006: Network Security Appliances (reconnaissance)', g.reference_id = 'MITRE-T1590.006', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network security appliances that can be used during targeting. Information about network security appliances may include a variety of details, such as the existence and specifics of deployed firewalls, content filters, and proxies/bastion hosts. Adversaries may also target information about victim network-based intrusion detection systems (NIDS) or other appliances related to defensive cybersecurity operations.  Adversaries may gather this information in various ways, such as direct collection actions... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_006'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1590_006'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1591', g.title = 'MITRE T1591: Gather Victim Org Information (reconnaissance)', g.reference_id = 'MITRE-T1591', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s organization that can be used during targeting. Information about an organization may include a variety of details, including the names of divisions/departments, specifics of business operations, as well as the roles and responsibilities of key employees.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about an organization may also be exposed to adversaries via online or other a... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1591_001', g.title = 'MITRE T1591.001: Determine Physical Locations (reconnaissance)', g.reference_id = 'MITRE-T1591.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather the victim\'s physical location(s) that can be used during targeting. Information about physical locations of a target organization may include a variety of details, including where key resources and infrastructure are housed. Physical locations may also indicate what legal jurisdiction and/or authorities the victim operates within.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Physical locations of a target organization... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1591_002', g.title = 'MITRE T1591.002: Business Relationships (reconnaissance)', g.reference_id = 'MITRE-T1591.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s business relationships that can be used during targeting. Information about an organization’s business relationships may include a variety of details, including second or third-party organizations/domains (ex: managed service providers, contractors, etc.) that have connected (and potentially elevated) network access. This information may also reveal supply chains and shipment paths for the victim’s hardware and software resources.  Adversaries may gather this information in various ways, such as direc... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1591_003', g.title = 'MITRE T1591.003: Identify Business Tempo (reconnaissance)', g.reference_id = 'MITRE-T1591.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s business tempo that can be used during targeting. Information about an organization’s business tempo may include a variety of details, including operational hours/days of the week. This information may also reveal times/dates of purchases and shipments of the victim’s hardware and software resources.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about business tempo may also be... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1591_004', g.title = 'MITRE T1591.004: Identify Roles (reconnaissance)', g.reference_id = 'MITRE-T1591.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about identities and roles within the victim organization that can be used during targeting. Information about business roles may reveal a variety of targetable details, including identifiable information for key personnel as well as what data/resources they have access to.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about business roles may also be exposed to adversaries via online or other ac... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1591_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1592', g.title = 'MITRE T1592: Gather Victim Host Information (reconnaissance)', g.reference_id = 'MITRE-T1592', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s hosts that can be used during targeting. Information about hosts may include a variety of details, including administrative data (ex: name, assigned IP, functionality, etc.) as well as specifics regarding its configuration (ex: operating system, language, etc.).  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) or [Phishing for Information](https://attack.mitre.org/techniques/T1598). Adversaries ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1592_001', g.title = 'MITRE T1592.001: Hardware (reconnaissance)', g.reference_id = 'MITRE-T1592.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s host hardware that can be used during targeting. Information about hardware infrastructure may include a variety of details such as types and versions on specific hosts, as well as the presence of additional components that might be indicative of added defensive protections (ex: card/biometric readers, dedicated encryption hardware, etc.).  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) (ex: ho... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1592_002', g.title = 'MITRE T1592.002: Software (reconnaissance)', g.reference_id = 'MITRE-T1592.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s host software that can be used during targeting. Information about installed software may include a variety of details such as types and versions on specific hosts, as well as the presence of additional components that might be indicative of added defensive protections (ex: antivirus, SIEMs, etc.).  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) (ex: listening ports, server banners, user agent ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1592_003', g.title = 'MITRE T1592.003: Firmware (reconnaissance)', g.reference_id = 'MITRE-T1592.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s host firmware that can be used during targeting. Information about host firmware may include a variety of details such as type and versions on specific hosts, which may be used to infer more information about hosts in the environment (ex: configuration, purpose, age/patch level, etc.).  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about host firmware may only be exposed to adve... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1592_004', g.title = 'MITRE T1592.004: Client Configurations (reconnaissance)', g.reference_id = 'MITRE-T1592.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s client configurations that can be used during targeting. Information about client configurations may include a variety of details and settings, including operating system/version, virtualization, architecture (ex: 32 or 64 bit), language, and/or time zone.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) (ex: listening ports, server banners, user agent strings) or [Phishing for Information](http... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1592_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1593', g.title = 'MITRE T1593: Search Open Websites/Domains (reconnaissance)', g.reference_id = 'MITRE-T1593', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search freely available websites and/or domains for information about victims that can be used during targeting. Information about victims may be available in various online sites, such as social media, news sites, or those hosting information about business operations such as hiring or requested/rewarded contracts.(Citation: Cyware Social Media)(Citation: SecurityTrails Google Hacking)(Citation: ExploitDB GoogleHacking)  Adversaries may search in different online sites depending on what information they seek to gather. Information from t... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1593_001', g.title = 'MITRE T1593.001: Social Media (reconnaissance)', g.reference_id = 'MITRE-T1593.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search social media for information about victims that can be used during targeting. Social media sites may contain various information about a victim organization, such as business announcements as well as information about the roles, locations, and interests of staff.  Adversaries may search in different social media sites depending on what information they seek to gather. Threat actors may passively harvest data from these sites, as well as use information gathered to create fake profiles/groups to entice victims into revealing specifi... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1593_002', g.title = 'MITRE T1593.002: Search Engines (reconnaissance)', g.reference_id = 'MITRE-T1593.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may use search engines to collect information about victims that can be used during targeting. Search engine services typically crawl online sites to index content and may provide users with specialized syntax to search for specific keywords or specific types of content (i.e. filetypes).(Citation: SecurityTrails Google Hacking)(Citation: ExploitDB GoogleHacking)  Adversaries may craft various search engine queries depending on what information they seek to gather. Threat actors may use search engines to harvest general information about victi... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1593_003', g.title = 'MITRE T1593.003: Code Repositories (reconnaissance)', g.reference_id = 'MITRE-T1593.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search public code repositories for information about victims that can be used during targeting. Victims may store code in repositories on various third-party websites such as GitHub, GitLab, SourceForge, and BitBucket. Users typically interact with code repositories through a web application or command-line utilities such as git.    Adversaries may search various public code repositories for various information about a victim. Public code repositories can often be a source of various general information about victims, such as commonly us... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1593_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1594'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1594', g.title = 'MITRE T1594: Search Victim-Owned Websites (reconnaissance)', g.reference_id = 'MITRE-T1594', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search websites owned by the victim for information that can be used during targeting. Victim-owned websites may contain a variety of details, including names of departments/divisions, physical locations, and data about key employees such as names, roles, and contact info (ex: [Email Addresses](https://attack.mitre.org/techniques/T1589/002)). These sites may also have details highlighting business operations and relationships.(Citation: Comparitech Leak)  Adversaries may search victim-owned websites to gather actionable information. Infor... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1594'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1594'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1595', g.title = 'MITRE T1595: Active Scanning (reconnaissance)', g.reference_id = 'MITRE-T1595', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may execute active reconnaissance scans to gather information that can be used during targeting. Active scans are those where the adversary probes victim infrastructure via network traffic, as opposed to other forms of reconnaissance that do not involve direct interaction.  Adversaries may perform different forms of active scanning depending on what information they seek to gather. These scans can also be performed in various ways, including using native features of network protocols such as ICMP.(Citation: Botnet Scan)(Citation: OWASP Finger... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1595_001', g.title = 'MITRE T1595.001: Scanning IP Blocks (reconnaissance)', g.reference_id = 'MITRE-T1595.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may scan victim IP blocks to gather information that can be used during targeting. Public IP addresses may be allocated to organizations by block, or a range of sequential addresses.  Adversaries may scan IP blocks in order to [Gather Victim Network Information](https://attack.mitre.org/techniques/T1590), such as which IP addresses are actively in use as well as more detailed information about hosts assigned these addresses. Scans may range from simple pings (ICMP requests and responses) to more nuanced scans that may reveal host software/ver... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1595_002', g.title = 'MITRE T1595.002: Vulnerability Scanning (reconnaissance)', g.reference_id = 'MITRE-T1595.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may scan victims for vulnerabilities that can be used during targeting. Vulnerability scans typically check if the configuration of a target host/application (ex: software and version) potentially aligns with the target of a specific exploit the adversary may seek to use.  These scans may also include more broad attempts to [Gather Victim Host Information](https://attack.mitre.org/techniques/T1592) that can be used to identify more commonly known, exploitable vulnerabilities. Vulnerability scans typically harvest running software and version ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1595_003', g.title = 'MITRE T1595.003: Wordlist Scanning (reconnaissance)', g.reference_id = 'MITRE-T1595.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may iteratively probe infrastructure using brute-forcing and crawling techniques. While this technique employs similar methods to [Brute Force](https://attack.mitre.org/techniques/T1110), its goal is the identification of content and infrastructure rather than the discovery of valid credentials. Wordlists used in these scans may contain generic, commonly used names and file extensions or terms specific to a particular software. Adversaries may also create custom, target-specific wordlists using data gathered from other Reconnaissance techniqu... Official MITRE Mitigations: M1042 (Disable or Remove Feature or Program), M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1595_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1596', g.title = 'MITRE T1596: Search Open Technical Databases (reconnaissance)', g.reference_id = 'MITRE-T1596', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search freely available technical databases for information about victims that can be used during targeting. Information about victims may be available in online databases and repositories, such as registrations of domains/certificates as well as public collections of network data/artifacts gathered from traffic and/or scans.(Citation: WHOIS)(Citation: DNS Dumpster)(Citation: Circl Passive DNS)(Citation: Medium SSL Cert)(Citation: SSLShopper Lookup)(Citation: DigitalShadows CDN)(Citation: Shodan)  Adversaries may search in different open ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1596_001', g.title = 'MITRE T1596.001: DNS/Passive DNS (reconnaissance)', g.reference_id = 'MITRE-T1596.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search DNS data for information about victims that can be used during targeting. DNS information may include a variety of details, including registered name servers as well as records that outline addressing for a target’s subdomains, mail servers, and other hosts.  Adversaries may search DNS data to gather actionable information. Threat actors can query nameservers for a target organization directly, or search through centralized repositories of logged DNS query responses (known as passive DNS).(Citation: DNS Dumpster)(Citation: Circl Pa... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1596_002', g.title = 'MITRE T1596.002: WHOIS (reconnaissance)', g.reference_id = 'MITRE-T1596.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search public WHOIS data for information about victims that can be used during targeting. WHOIS data is stored by regional Internet registries (RIR) responsible for allocating and assigning Internet resources such as domain names. Anyone can query WHOIS servers for information about a registered domain, such as assigned IP blocks, contact information, and DNS nameservers.(Citation: WHOIS)  Adversaries may search WHOIS data to gather actionable information. Threat actors can use online resources or command-line utilities to pillage through... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1596_003', g.title = 'MITRE T1596.003: Digital Certificates (reconnaissance)', g.reference_id = 'MITRE-T1596.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search public digital certificate data for information about victims that can be used during targeting. Digital certificates are issued by a certificate authority (CA) in order to cryptographically verify the origin of signed content. These certificates, such as those used for encrypted web traffic (HTTPS SSL/TLS communications), contain information about the registered organization such as name and location.  Adversaries may search digital certificate data to gather actionable information. Threat actors can use online resources and looku... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1596_004', g.title = 'MITRE T1596.004: CDNs (reconnaissance)', g.reference_id = 'MITRE-T1596.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search content delivery network (CDN) data about victims that can be used during targeting. CDNs allow an organization to host content from a distributed, load balanced array of servers. CDNs may also allow organizations to customize content delivery based on the requestor’s geographical region.  Adversaries may search CDN data to gather actionable information. Threat actors can use online resources and lookup tools to harvest information about content servers within a CDN. Adversaries may also seek and target CDN misconfigurations that l... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_005'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1596_005', g.title = 'MITRE T1596.005: Scan Databases (reconnaissance)', g.reference_id = 'MITRE-T1596.005', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search within public scan databases for information about victims that can be used during targeting. Various online services continuously publish the results of Internet scans/surveys, often harvesting information such as active IP addresses, hostnames, open ports, certificates, and even server banners.(Citation: Shodan)  Adversaries may search scan databases to gather actionable information. Threat actors can use online resources and lookup tools to harvest information from these services. Adversaries may seek information about their alr... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_005'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1596_005'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1597', g.title = 'MITRE T1597: Search Closed Sources (reconnaissance)', g.reference_id = 'MITRE-T1597', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search and gather information about victims from closed (e.g., paid, private, or otherwise not freely available) sources that can be used during targeting. Information about victims may be available for purchase from reputable private sources and databases, such as paid subscriptions to feeds of technical/threat intelligence data. Adversaries may also purchase information from less-reputable sources such as dark web or cybercrime blackmarkets.(Citation: ZDNET Selling Data)  Adversaries may search in different closed databases depending on... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1597_001', g.title = 'MITRE T1597.001: Threat Intel Vendors (reconnaissance)', g.reference_id = 'MITRE-T1597.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search private data from threat intelligence vendors for information that can be used during targeting. Threat intelligence vendors may offer paid feeds or portals that offer more data than what is publicly reported. Although sensitive details (such as customer names and other identifiers) may be redacted, this information may contain trends regarding breaches such as target industries, attribution claims, and successful TTPs/countermeasures.(Citation: D3Secutrity CTI Feeds)  Adversaries may search in private threat intelligence vendor da... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1597_002', g.title = 'MITRE T1597.002: Purchase Technical Data (reconnaissance)', g.reference_id = 'MITRE-T1597.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may purchase technical information about victims that can be used during targeting. Information about victims may be available for purchase within reputable private sources and databases, such as paid subscriptions to feeds of scan databases or other data aggregation services. Adversaries may also purchase information from less-reputable sources such as dark web or cybercrime blackmarkets.  Adversaries may purchase information about their already identified targets, or use purchased data to discover opportunities for successful breaches. Thre... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1597_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1598', g.title = 'MITRE T1598: Phishing for Information (reconnaissance)', g.reference_id = 'MITRE-T1598', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send phishing messages to elicit sensitive information that can be used during targeting. Phishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Phishing for information is different from [Phishing](https://attack.mitre.org/techniques/T1566) in that the objective is gathering data from the victim rather than executing malicious code.  All forms of phishing are electronically delivered social engineering. Phishing can be targeted, known as spearphishing. I... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1598_001', g.title = 'MITRE T1598.001: Spearphishing Service (reconnaissance)', g.reference_id = 'MITRE-T1598.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send spearphishing messages via third-party services to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Establish Accounts](https://attack.mitre.org/techniques/T1585) or [Compromise Accounts](https://attack.mitre.org/techniques/T158... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1598_002', g.title = 'MITRE T1598.002: Spearphishing Attachment (reconnaissance)', g.reference_id = 'MITRE-T1598.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send spearphishing messages with a malicious attachment to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Establish Accounts](https://attack.mitre.org/techniques/T1585) or [Compromise Accounts](https://attack.mitre.org/techniques/T... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_003'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1598_003', g.title = 'MITRE T1598.003: Spearphishing Link (reconnaissance)', g.reference_id = 'MITRE-T1598.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send spearphishing messages with a malicious link to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Establish Accounts](https://attack.mitre.org/techniques/T1585) or [Compromise Accounts](https://attack.mitre.org/techniques/T1586))... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_003'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_003'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_004'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1598_004', g.title = 'MITRE T1598.004: Spearphishing Voice (reconnaissance)', g.reference_id = 'MITRE-T1598.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may use voice communications to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Impersonation](https://attack.mitre.org/techniques/T1684/001)) and/or creating a sense of urgency or alarm for the recipient.  All forms of phishing are ele... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_004'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1598_004'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1606', g.title = 'MITRE T1606: Forge Web Credentials (credential-access)', g.reference_id = 'MITRE-T1606', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may forge credential materials that can be used to gain access to web applications or Internet services. Web applications and services (hosted in cloud SaaS environments or on-premise servers) often use session cookies, tokens, or other materials to authenticate and authorize user access.  Adversaries may generate these credential materials in order to gain access to web resources. This differs from [Steal Web Session Cookie](https://attack.mitre.org/techniques/T1539), [Steal Application Access Token](https://attack.mitre.org/techniques/T1528... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1047 (Audit), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1606_001', g.title = 'MITRE T1606.001: Web Cookies (credential-access)', g.reference_id = 'MITRE-T1606.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may forge web cookies that can be used to gain access to web applications or Internet services. Web applications and services (hosted in cloud SaaS environments or on-premise servers) often use session cookies to authenticate and authorize user access.  Adversaries may generate these cookies in order to gain access to web resources. This differs from [Steal Web Session Cookie](https://attack.mitre.org/techniques/T1539) and other similar behaviors in that the cookies are new and forged by the adversary, rather than stolen or intercepted from l... Official MITRE Mitigations: M1047 (Audit), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606_002'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1606_002', g.title = 'MITRE T1606.002: SAML Tokens (credential-access)', g.reference_id = 'MITRE-T1606.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'An adversary may forge SAML tokens with any permissions claims and lifetimes if they possess a valid SAML token-signing certificate.(Citation: Microsoft SolarWinds Steps) The default lifetime of a SAML token is one hour, but the validity period can be specified in the <code>NotOnOrAfter</code> value of the <code>conditions ...</code> element in a token. This value can be changed using the <code>AccessTokenLifetime</code> in a <code>LifetimeTokenPolicy</code>.(Citation: Microsoft SAML Token Lifetimes) Forged SAML tokens enable adversaries to authenticate ... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1018 (User Account Management), M1026 (Privileged Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606_002'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1606_002'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1609'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1609', g.title = 'MITRE T1609: Container Administration Command (execution)', g.reference_id = 'MITRE-T1609', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse a container administration service to execute commands within a container. A container administration service such as the Docker daemon, the Kubernetes API server, or the kubelet may allow remote management of containers within an environment.(Citation: Docker Daemon CLI)(Citation: Kubernetes API)(Citation: Kubernetes Kubelet)  In Docker, adversaries may specify an entrypoint during container deployment that executes a script or command, or they may use a command such as <code>docker exec</code> to execute a command within a running... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1035 (Limit Access to Resource Over Network), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1609'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1609'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1609'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1610'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1610', g.title = 'MITRE T1610: Deploy Container (execution)', g.reference_id = 'MITRE-T1610', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may deploy a container into an environment to facilitate execution or evade defenses. In some cases, adversaries may deploy a new container to execute processes associated with a particular image or deployment, such as processes that execute or download malware. In others, an adversary may deploy a new container configured without network rules, user limitations, etc. to bypass existing defenses within the environment. In Kubernetes environments, an adversary may attempt to deploy a privileged or vulnerable container into a specific node in o... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1610'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1610'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1610'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1611'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1611', g.title = 'MITRE T1611: Escape to Host (privilege-escalation)', g.reference_id = 'MITRE-T1611', g.chunk_type = 'narrative', g.phase = 'privilege-escalation', g.content = 'Adversaries may break out of a container or virtualized environment to gain access to the underlying host. This can allow an adversary access to other containerized or virtualized resources from the host level or to the host itself. In principle, containerized / virtualized resources should provide a clear separation of application functionality and be isolated from the host environment.(Citation: Docker Overview)  There are multiple ways an adversary may escape from a container to a host environment. Examples include creating a container configured to m... Official MITRE Mitigations: M1026 (Privileged Account Management), M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program), M1048 (Application Isolation and Sandboxing).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1611'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1611'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1613'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1613', g.title = 'MITRE T1613: Container and Resource Discovery (discovery)', g.reference_id = 'MITRE-T1613', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to discover containers and other resources that are available within a containers environment. Other resources may include images, deployments, pods, nodes, and other information such as the status of a cluster.  These resources can be viewed within web applications such as the Kubernetes dashboard or can be queried via the Docker and Kubernetes APIs.(Citation: Docker API)(Citation: Kubernetes API) In Docker, logs may leak information about the environment, such as the environment’s configuration, which services are available, and... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1613'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1613'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1614'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1614', g.title = 'MITRE T1614: System Location Discovery (discovery)', g.reference_id = 'MITRE-T1614', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may gather information in an attempt to calculate the geographical location of a victim host. Adversaries may use the information from [System Location Discovery](https://attack.mitre.org/techniques/T1614) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Adversaries may attempt to infer the location of a system using various system checks, such as time zone, keyboard layout, and/or language settings.(Citation: FBI Ragnar Locker 2020)(Cit...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1614'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1614'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1614_001'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1614_001', g.title = 'MITRE T1614.001: System Language Discovery (discovery)', g.reference_id = 'MITRE-T1614.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to gather information about the system language of a victim in order to infer the geographical location of that host. This information may be used to shape follow-on behaviors, including whether the adversary infects the target and/or attempts specific actions. This decision may be employed by malware developers and operators to reduce their risk of attracting the attention of specific law enforcement agencies or prosecution/scrutiny from other entities.(Citation: Malware System Language Check)  There are various sources of data a...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1614_001'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1614_001'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1615'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1615', g.title = 'MITRE T1615: Group Policy Discovery (discovery)', g.reference_id = 'MITRE-T1615', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may gather information on Group Policy settings to identify paths for privilege escalation, security measures applied within a domain, and to discover patterns in domain objects that can be manipulated or used to blend in the environment. Group Policy allows for centralized management of user and computer settings in Active Directory (AD). Group policy objects (GPOs) are containers for group policy settings made up of files stored within a predictable network path `\\<DOMAIN>\\SYSVOL\\<DOMAIN>\\Policies\\`.(Citation: TechNet Group Policy Basics)(C...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1615'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1615'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1619'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1619', g.title = 'MITRE T1619: Cloud Storage Object Discovery (discovery)', g.reference_id = 'MITRE-T1619', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate objects in cloud storage infrastructure. Adversaries may use this information during automated discovery to shape follow-on behaviors, including requesting all or specific objects from cloud storage.  Similar to [File and Directory Discovery](https://attack.mitre.org/techniques/T1083) on a local host, after identifying available storage services (i.e. [Cloud Infrastructure Discovery](https://attack.mitre.org/techniques/T1580)) adversaries may access the contents/objects stored in cloud infrastructure.  Cloud service providers of... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1619'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1619'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1621'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1621', g.title = 'MITRE T1621: Multi-Factor Authentication Request Generation (credential-access)', g.reference_id = 'MITRE-T1621', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to bypass multi-factor authentication (MFA) mechanisms and gain access to accounts by generating MFA requests sent to users.  Adversaries in possession of credentials to [Valid Accounts](https://attack.mitre.org/techniques/T1078) may be unable to complete the login process if they lack access to the 2FA or MFA mechanisms required as an additional credential and security control. To circumvent this, adversaries may abuse the automatic generation of push notifications to MFA services such as Duo Push, Microsoft Authenticator, Okta, ... Official MITRE Mitigations: M1017 (User Training), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1621'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1621'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1622'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1622', g.title = 'MITRE T1622: Debugger Evasion (stealth, discovery)', g.reference_id = 'MITRE-T1622', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various means to detect and avoid debuggers. Debuggers are typically used by defenders to trace and/or analyze the execution of potential malware payloads.(Citation: ProcessHacker Github)  Debugger evasion may include changing behaviors based on the results of the checks for the presence of artifacts indicative of a debugged environment. Similar to [Virtualization/Sandbox Evasion](https://attack.mitre.org/techniques/T1497), if the adversary detects a debugger, they may alter their malware to disengage from the victim or conceal the...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1622'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1622'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1648'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1648', g.title = 'MITRE T1648: Serverless Execution (execution)', g.reference_id = 'MITRE-T1648', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse serverless computing, integration, and automation services to execute arbitrary code in cloud environments. Many cloud providers offer a variety of serverless resources, including compute engines, application integration services, and web servers.   Adversaries may abuse these resources in various ways as a means of executing arbitrary commands. For example, adversaries may use serverless functions to execute malicious code, such as crypto-mining malware (i.e. [Resource Hijacking](https://attack.mitre.org/techniques/T1496)).(Citatio... Official MITRE Mitigations: M1018 (User Account Management), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1648'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1648'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1648'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1649'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1649', g.title = 'MITRE T1649: Steal or Forge Authentication Certificates (credential-access)', g.reference_id = 'MITRE-T1649', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may steal or forge certificates used for authentication to access remote systems or resources. Digital certificates are often used to sign and encrypt messages and/or files. Certificates are also used as authentication material. For example, Entra ID device certificates and Active Directory Certificate Services (AD CS) certificates bind to an identity and can be used as credentials for domain accounts.(Citation: O365 Blog Azure AD Device IDs)(Citation: Microsoft AD CS Overview)  Authentication certificates can be both stolen and forged. For e... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1041 (Encrypt Sensitive Information), M1042 (Disable or Remove Feature or Program), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1649'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1649'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1651'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1651', g.title = 'MITRE T1651: Cloud Administration Command (execution)', g.reference_id = 'MITRE-T1651', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse cloud management services to execute commands within virtual machines. Resources such as AWS Systems Manager, Azure RunCommand, and Runbooks allow users to remotely run scripts in virtual machines by leveraging installed virtual machine agents.(Citation: AWS Systems Manager Run Command)(Citation: Microsoft Run Command)  If an adversary gains administrative access to a cloud environment, they may be able to abuse cloud management services to execute commands in the environment’s virtual machines. Additionally, an adversary that compr... Official MITRE Mitigations: M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1651'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1651'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1651'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1652'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1652', g.title = 'MITRE T1652: Device Driver Discovery (discovery)', g.reference_id = 'MITRE-T1652', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to enumerate local device drivers on a victim host. Information about device drivers may highlight various insights that shape follow-on behaviors, such as the function/purpose of the host, present security tools (i.e. [Security Software Discovery](https://attack.mitre.org/techniques/T1518/001)) or other defenses (e.g., [Virtualization/Sandbox Evasion](https://attack.mitre.org/techniques/T1497)), as well as potential exploitable vulnerabilities (e.g., [Exploitation for Privilege Escalation](https://attack.mitre.org/techniques/T106...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1652'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1652'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1653'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1653', g.title = 'MITRE T1653: Power Settings (persistence)', g.reference_id = 'MITRE-T1653', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may impair a system\'s ability to hibernate, reboot, or shut down in order to extend access to infected machines. When a computer enters a dormant state, some or all software and hardware may cease to operate which can disrupt malicious activity.(Citation: Sleep, shut down, hibernate)  Adversaries may abuse system utilities and configuration settings to maintain access by preventing machines from entering a state, such as standby, that can terminate malicious activity.(Citation: Microsoft: Powercfg command-line options)(Citation: systemdsleep ... Official MITRE Mitigations: M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1653'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1653'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1654'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1654', g.title = 'MITRE T1654: Log Enumeration (discovery)', g.reference_id = 'MITRE-T1654', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate system and service logs to find useful data. These logs may highlight various types of valuable insights for an adversary, such as user authentication records ([Account Discovery](https://attack.mitre.org/techniques/T1087)), security or vulnerable software ([Software Discovery](https://attack.mitre.org/techniques/T1518)), or hosts within a compromised network ([Remote System Discovery](https://attack.mitre.org/techniques/T1018)).  Host binaries may be leveraged to collect system logs. Examples include using `wevtutil.exe` or [Po... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1654'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1654'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1657'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1657', g.title = 'MITRE T1657: Financial Theft (impact)', g.reference_id = 'MITRE-T1657', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may steal monetary resources from targets through extortion, social engineering, technical theft, or other methods aimed at their own financial gain at the expense of the availability of these resources for victims. Financial theft is the ultimate objective of several popular campaign types including extortion by ransomware,(Citation: FBI-ransomware) business email compromise (BEC) and fraud,(Citation: FBI-BEC) "pig butchering,"(Citation: wired-pig butchering) bank hacking,(Citation: DOJ-DPRK Heist) and exploiting cryptocurrency networks.(Cit... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1657'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1657'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1659'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1659', g.title = 'MITRE T1659: Content Injection (initial-access, command-and-control)', g.reference_id = 'MITRE-T1659', g.chunk_type = 'narrative', g.phase = 'initial-access, command-and-control', g.content = 'Adversaries may gain access and continuously communicate with victims by injecting malicious content into systems through online network traffic. Rather than luring victims to malicious payloads hosted on a compromised website (i.e., [Drive-by Target](https://attack.mitre.org/techniques/T1608/004) followed by [Drive-by Compromise](https://attack.mitre.org/techniques/T1189)), adversaries may initially access victims through compromised data-transfer channels where they can manipulate traffic and/or inject their own content. These compromised online networ... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1659'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1659'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1659'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1665'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1665', g.title = 'MITRE T1665: Hide Infrastructure (command-and-control)', g.reference_id = 'MITRE-T1665', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may manipulate network traffic in order to hide and evade detection of their C2 infrastructure. This can be accomplished by identifying and filtering traffic from defensive tools,(Citation: TA571) masking malicious domains to obfuscate the true destination from both automated scanning tools and security researchers,(Citation: Schema-abuse)(Citation: Facad1ng)(Citation: Browser-updates) and otherwise hiding malicious artifacts to delay discovery and prolong the effectiveness of adversary infrastructure that could otherwise be identified, block...', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1665'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1665'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1665'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1667'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1667', g.title = 'MITRE T1667: Email Bombing (impact)', g.reference_id = 'MITRE-T1667', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may flood targeted email addresses with an overwhelming volume of messages. This may bury legitimate emails in a flood of spam and disrupt business operations.(Citation: sophos-bombing)(Citation: krebs-email-bombing)  An adversary may accomplish email bombing by leveraging an automated bot to register a targeted address for e-mail lists that do not validate new signups, such as online newsletters. The result can be a wave of thousands of e-mails that effectively overloads the victim’s inbox.(Citation: krebs-email-bombing)(Citation: hhs-email-... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1667'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1667'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1668'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1668', g.title = 'MITRE T1668: Exclusive Control (persistence)', g.reference_id = 'MITRE-T1668', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries who successfully compromise a system may attempt to maintain persistence by “closing the door” behind them  – in other words, by preventing other threat actors from initially accessing or maintaining a foothold on the same system.   For example, adversaries may patch a vulnerable, compromised system(Citation: Mandiant-iab-control)(Citation: CERT AT Fortinent Ransomware 2025) to prevent other threat actors from leveraging that vulnerability in the future. They may “close the door” in other ways, such as disabling vulnerable services(Citation: ...', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1668'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1668'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1669'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1669', g.title = 'MITRE T1669: Wi-Fi Networks (initial-access)', g.reference_id = 'MITRE-T1669', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may gain initial access to target systems by connecting to wireless networks. They may accomplish this by exploiting open Wi-Fi networks used by target devices or by accessing secured Wi-Fi networks — requiring [Valid Accounts](https://attack.mitre.org/techniques/T1078) — belonging to a target organization.(Citation: DOJ GRU Charges 2018)(Citation: Nearest Neighbor Volexity) Establishing a connection to a Wi-Fi access point requires a certain level of proximity to both discover and maintain a stable network connection.   Adversaries may estab... Official MITRE Mitigations: M1030 (Network Segmentation), M1032 (Multi-factor Authentication), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1669'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1669'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1671'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1671', g.title = 'MITRE T1671: Cloud Application Integration (persistence)', g.reference_id = 'MITRE-T1671', g.chunk_type = 'narrative', g.phase = 'persistence', g.content = 'Adversaries may achieve persistence by leveraging OAuth application integrations in a software-as-a-service environment. Adversaries may create a custom application, add a legitimate application into the environment, or even co-opt an existing integration to achieve malicious ends.(Citation: Push Security SaaS Persistence 2022)(Citation: SaaS Attacks GitHub Evil Twin Integrations)  OAuth is an open standard that allows users to authorize applications to access their information on their behalf. In a SaaS environment such as Microsoft 365 or Google Worksp... Official MITRE Mitigations: M1042 (Disable or Remove Feature or Program), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1671'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1671'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1673'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1673', g.title = 'MITRE T1673: Virtual Machine Discovery (discovery)', g.reference_id = 'MITRE-T1673', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to enumerate running virtual machines (VMs) after gaining access to a host or hypervisor. For example, adversaries may enumerate a list of VMs on an ESXi hypervisor using a [Hypervisor CLI](https://attack.mitre.org/techniques/T1059/012) such as `esxcli` or `vim-cmd` (e.g. `esxcli vm process list or vim-cmd vmsvc/getallvms`).(Citation: Crowdstrike Hypervisor Jackpotting Pt 2 2021)(Citation: TrendMicro Play) Adversaries may also directly leverage a graphical user interface, such as VMware vCenter, in order to view virtual machines ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1673'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1673'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1674'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1674', g.title = 'MITRE T1674: Input Injection (execution)', g.reference_id = 'MITRE-T1674', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may simulate keystrokes on a victim’s computer by various means to perform any type of action on behalf of the user, such as launching the command interpreter using keyboard shortcuts,  typing an inline script to be executed, or interacting directly with a GUI-based application.  These actions can be preprogrammed into adversary tooling or executed through physical devices such as Human Interface Devices (HIDs).  For example, adversaries have used tooling that monitors the Windows message loop to detect when a user visits bank-specific URLs. ... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1674'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1674'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1674'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1675'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1675', g.title = 'MITRE T1675: ESXi Administration Command (execution)', g.reference_id = 'MITRE-T1675', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may abuse ESXi administration services to execute commands on guest machines hosted within an ESXi virtual environment. Persistent background services on ESXi-hosted VMs, such as the VMware Tools Daemon Service, allow for remote management from the ESXi server. The tools daemon service runs as `vmtoolsd.exe` on Windows guest operating systems, `vmware-tools-daemon` on macOS, and `vmtoolsd ` on Linux.(Citation: Broadcom VMware Tools Services)   Adversaries may leverage a variety of tools to execute commands on ESXi-hosted VMs – for example, by... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1675'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1675'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1675'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1677'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1677', g.title = 'MITRE T1677: Poisoned Pipeline Execution (execution)', g.reference_id = 'MITRE-T1677', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may manipulate continuous integration / continuous development (CI/CD) processes by injecting malicious code into the build process. There are several mechanisms for poisoning pipelines:   * In a <b>Direct Pipeline Execution</b> scenario, the threat actor directly modifies the CI configuration file (e.g., `gitlab-ci.yml` in GitLab). They may include a command to exfiltrate credentials leveraged in the build process to a remote server, or to export them as a workflow artifact.(Citation: Unit 42 Palo Alto GitHub Actions Supply Chain Attack 2025... Official MITRE Mitigations: M1018 (User Account Management), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1677'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1677'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1677'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1680'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1680', g.title = 'MITRE T1680: Local Storage Discovery (discovery)', g.reference_id = 'MITRE-T1680', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate local drives, disks, and/or volumes and their attributes like total or free space and volume serial number. This can be done to prepare for ransomware-related encryption, to perform [Lateral Movement](https://attack.mitre.org/tactics/TA0109), or as a precursor to [Direct Volume Access](https://attack.mitre.org/techniques/T1006).   On ESXi systems, adversaries may use [Hypervisor CLI](https://attack.mitre.org/techniques/T1059/012) commands such as `esxcli` to list storage connected to the host as well as `.vmdk` files.(Citation: ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1680'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1680'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1681'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1681', g.title = 'MITRE T1681: Search Threat Vendor Data (reconnaissance)', g.reference_id = 'MITRE-T1681', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Threat actors may seek information/indicators from closed or open threat intelligence sources gathered about their own campaigns, as well as those conducted by other adversaries that may align with their target industries, capabilities/objectives, or other operational concerns. These reports may include descriptions of behavior, detailed breakdowns of attacks, atomic indicators such as malware hashes or IP addresses, timelines of a group’s activity, and more. Adversaries may change their behavior when planning their future operations.   Adversaries have ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1681'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1681'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1682'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1682', g.title = 'MITRE T1682: Query Public AI Services (reconnaissance)', g.reference_id = 'MITRE-T1682', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may query publicly accessible artificial intelligence (AI) services, such as large language models (LLMs), to support targeting and operations. In addition to searching websites or databases directly (i.e., [Search Open Websites/Domains](https://attack.mitre.org/techniques/T1593)), adversaries may use AI services to synthesize, aggregate, and analyze publicly available information at scale. This may include identifying individuals or organizations to target, researching organizational structures and personnel, identifying technologies used by... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1682'}), (n:DAGNode {uid: 'cyber_ait_ads::Recon_Discovery_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1682'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1697'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1697', g.title = 'MITRE T1697: Steal Application Specific Passwords (credential-access)', g.reference_id = 'MITRE-T1697', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may steal Application Specific Passwords (ASPs) to gain access to [Valid Accounts](https://attack.mitre.org/techniques/T1078), bypassing multifactor authentication (MFA) methods. ASPs are passwords typically used to give third-party applications or legacy devices (which do not support MFA methods) account access.(Citation: Application Specific Passwords)(Citation: Application Specific Passwords Push Sec)    An adversary may socially engineer a user into providing an ASP(Citation: UNC6293 ASP Creative Phishing Attack)(Citation: Application Spe... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1036 (Account Use Policies), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1697'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1697'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1698'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1698', g.title = 'MITRE T1698: Indirect Prompt Injection (execution)', g.reference_id = 'MITRE-T1698', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may deliver malicious prompts to an LLM indirectly by embedding the prompts in content that the adversary expects may be processed by an LLM.(Citation: NIST indirect prompt injection) These prompts can be included in web pages,(Citation: Palo Alto Indirect Prompt Injection ITW) documents, emails, tickets,(Citation: Snyk Indirect Prompt Injection) code, or other sources that an agent, copilot, or other AI system may retrieve and process. When an LLM processes this content, the embedded instructions may cause the system to perform unintended be... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1698'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1698'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1698'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1699'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1699', g.title = 'MITRE T1699: Direct Prompt Injection (execution)', g.reference_id = 'MITRE-T1699', g.chunk_type = 'narrative', g.phase = 'execution', g.content = 'Adversaries may input malicious prompts directly into an LLM’s user interface.(Citation: NIST Direct Prompt Injection) The prompts can be designed to bypass safeguards, manipulate context, override previous instructions, or coerce the LLM into unauthorized behavior.(Citation: OWASP Prompt Injection)   Adversaries may use direct prompt injection to [Generate Content](https://attack.mitre.org/techniques/T1683) prohibited by the LLM\'s guardrails or to induce the system to utilize its capabilities in unintended or prohibited ways.(Citation: Gemini AI Misuse ... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1026 (Privileged Account Management), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Maintenance_Cron=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1699'}), (n:DAGNode {uid: 'cyber_ait_ads::Web_Foothold_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1699'}), (n:DAGNode {uid: 'cyber_ait_ads::Cred_PrivEsc_TA0006_0004'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1699'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1700'})
SET g.domain = 'cyber_ait_ads', g.doc_id = 'mitre_ait_ads_t1700', g.title = 'MITRE T1700: AI-Enabled Exfiltration (exfiltration)', g.reference_id = 'MITRE-T1700', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may utilize [Direct Prompt Injection](https://attack.mitre.org/techniques/T1699), [Indirect Prompt Injection](https://attack.mitre.org/techniques/T1698) or other methods to instruct enterprise AI agents to exfiltrate data.(Citation: Prompt-Injection Exfil)(Citation: Anthropic Report Sep 2026) When enterprise systems incorporate the use of AI assistants or other AI agents, adversaries may abuse these systems to weaponize sanctioned tools available to the agent.(Citation: Google Security State of Prompt Injections)   As an AI agent processes qu... Official MITRE Mitigations: M1017 (User Training), M1022 (Restrict File and Directory Permissions), M1048 (Application Isolation and Sandboxing).', g.supporting_signals = [], g.contradicting_signals = ['Routine_Mail_Load=True'];

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1700'}), (n:DAGNode {uid: 'cyber_ait_ads::Exfil_Impact_TA0010_0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_ait_ads::mitre_ait_ads_t1700'}), (n:DAGNode {uid: 'cyber_ait_ads::KillChain_Stage'})
MERGE (g)-[:GROUNDS_NODE]->(n);
