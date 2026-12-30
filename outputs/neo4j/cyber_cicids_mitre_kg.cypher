CREATE CONSTRAINT cadbn_dag_uid IF NOT EXISTS FOR (n:DAGNode) REQUIRE n.uid IS UNIQUE;

CREATE CONSTRAINT cadbn_guide_uid IF NOT EXISTS FOR (g:Guideline) REQUIRE g.uid IS UNIQUE;

MERGE (n:DAGNode:Context {uid: 'cyber_cicids::Time_Regime'})
SET n.domain = 'cyber_cicids', n.name = 'Time_Regime', n.role = 'context', n.states = ['Business_Hours', 'Off_Hours'];

MERGE (n:DAGNode:Context {uid: 'cyber_cicids::Target_Service_Type'})
SET n.domain = 'cyber_cicids', n.name = 'Target_Service_Type', n.role = 'context', n.states = ['General', 'Web_HTTP', 'Auth_SSH_FTP'];

MERGE (n:DAGNode:Context {uid: 'cyber_cicids::Scheduled_Admin_Activity'})
SET n.domain = 'cyber_cicids', n.name = 'Scheduled_Admin_Activity', n.role = 'context', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_cicids::Recon_TA0043'})
SET n.domain = 'cyber_cicids', n.name = 'Recon_TA0043', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_cicids::CredAccess_TA0006'})
SET n.domain = 'cyber_cicids', n.name = 'CredAccess_TA0006', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_cicids::InitialAccess_TA0001'})
SET n.domain = 'cyber_cicids', n.name = 'InitialAccess_TA0001', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_cicids::C2_TA0011'})
SET n.domain = 'cyber_cicids', n.name = 'C2_TA0011', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:CausalRoot {uid: 'cyber_cicids::Impact_DoS_TA0040'})
SET n.domain = 'cyber_cicids', n.name = 'Impact_DoS_TA0040', n.role = 'latent_root', n.states = ['False', 'True'];

MERGE (n:DAGNode:TargetState {uid: 'cyber_cicids::Threat_State'})
SET n.domain = 'cyber_cicids', n.name = 'Threat_State', n.role = 'latent_target', n.states = ['Benign', 'Probe_Recon', 'Active_Intrusion', 'Service_Impact'];

MERGE (n:DAGNode:Observation {uid: 'cyber_cicids::Unique_DstPorts_Spike'})
SET n.domain = 'cyber_cicids', n.name = 'Unique_DstPorts_Spike', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_cicids::Flow_Rate_Burst'})
SET n.domain = 'cyber_cicids', n.name = 'Flow_Rate_Burst', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_cicids::SYN_Incomplete_Ratio'})
SET n.domain = 'cyber_cicids', n.name = 'SYN_Incomplete_Ratio', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_cicids::Auth_Short_Flow_Burst'})
SET n.domain = 'cyber_cicids', n.name = 'Auth_Short_Flow_Burst', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_cicids::HTTP_Payload_Anomaly'})
SET n.domain = 'cyber_cicids', n.name = 'HTTP_Payload_Anomaly', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MERGE (n:DAGNode:Observation {uid: 'cyber_cicids::Periodic_Beacon_Score'})
SET n.domain = 'cyber_cicids', n.name = 'Periodic_Beacon_Score', n.role = 'observed', n.states = ['Normal', 'Elevated', 'Critical'];

MATCH (u:DAGNode {uid: 'cyber_cicids::Recon_TA0043'}), (v:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'}), (v:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'}), (v:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::C2_TA0011'}), (v:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'}), (v:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Target_Service_Type'}), (v:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Target_Service_Type'}), (v:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Time_Regime'}), (v:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Recon_TA0043'}), (v:DAGNode {uid: 'cyber_cicids::Unique_DstPorts_Spike'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Scheduled_Admin_Activity'}), (v:DAGNode {uid: 'cyber_cicids::Unique_DstPorts_Spike'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'}), (v:DAGNode {uid: 'cyber_cicids::Flow_Rate_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Scheduled_Admin_Activity'}), (v:DAGNode {uid: 'cyber_cicids::Flow_Rate_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Time_Regime'}), (v:DAGNode {uid: 'cyber_cicids::Flow_Rate_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Recon_TA0043'}), (v:DAGNode {uid: 'cyber_cicids::SYN_Incomplete_Ratio'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'}), (v:DAGNode {uid: 'cyber_cicids::SYN_Incomplete_Ratio'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'}), (v:DAGNode {uid: 'cyber_cicids::Auth_Short_Flow_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Scheduled_Admin_Activity'}), (v:DAGNode {uid: 'cyber_cicids::Auth_Short_Flow_Burst'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'}), (v:DAGNode {uid: 'cyber_cicids::HTTP_Payload_Anomaly'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::C2_TA0011'}), (v:DAGNode {uid: 'cyber_cicids::Periodic_Beacon_Score'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Recon_TA0043'}), (v:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'}), (v:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Recon_TA0043'}), (v:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'}), (v:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Recon_TA0043'}), (v:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::C2_TA0011'}), (v:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'}), (v:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MATCH (u:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'}), (v:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (u)-[:TRANSITIONS_TO {slice: 'inter'}]->(v);

MERGE (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0043_t1046'})
SET g.domain = 'cyber_cicids', g.doc_id = 'soc_cic_ta0043_t1046', g.title = 'MITRE TA0043 (T1046): Network Service Discovery & PortScan Triage Playbook', g.reference_id = 'MITRE-TA0043-T1046', g.chunk_type = 'canonical_card', g.phase = 'Reconnaissance', g.content = 'Adversaries enumerate listening TCP/UDP services via rapid port scanning (T1046), producing sharp spikes in unique destination ports per host window and elevated incomplete SYN/RST handshakes. Recommended response: perimeter rate-limiting and ingress ACL filtering (M1030, M1031). Contraindication: Scheduled_Admin_Activity=True (authorized internal vulnerability scan) explains away port fan-out and must not trigger automated host blacklisting.', g.supporting_signals = ['Unique_DstPorts_Spike=Elevated', 'Unique_DstPorts_Spike=Critical', 'SYN_Incomplete_Ratio=Elevated', 'SYN_Incomplete_Ratio=Critical'], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0043_t1046'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0043_t1046'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0006_t1110'})
SET g.domain = 'cyber_cicids', g.doc_id = 'soc_cic_ta0006_t1110', g.title = 'MITRE TA0006 (T1110 / CWE-307): SSH & FTP Credential Brute-Force Playbook', g.reference_id = 'MITRE-TA0006-T1110', g.chunk_type = 'canonical_card', g.phase = 'Credential Access', g.content = 'Automated credential guessing against SSH (port 22) and FTP (port 21) (FTP-Patator, SSH-Patator) exploits CWE-307 (Improper Restriction of Excessive Authentication Attempts), generating dense bursts of short-duration authentication flows. Recommended response: enforce MFA (M1032), account lockout policies (M1036), and SSH key-only authentication. Contraindicated during authorized configuration management rollouts (Scheduled_Admin_Activity=True).', g.supporting_signals = ['Auth_Short_Flow_Burst=Elevated', 'Auth_Short_Flow_Burst=Critical', 'Target_Service_Type=Auth_SSH_FTP'], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0006_t1110'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0006_t1110'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0001_t1190'})
SET g.domain = 'cyber_cicids', g.doc_id = 'soc_cic_ta0001_t1190', g.title = 'MITRE TA0001 (T1190 / CWE-89 / CWE-79): Public-Facing Web Application Exploitation Playbook', g.reference_id = 'MITRE-TA0001-T1190', g.chunk_type = 'canonical_card', g.phase = 'Initial Access', g.content = 'Adversaries attack HTTP/HTTPS applications via SQL Injection (CWE-89), Cross-Site Scripting (CWE-79), web brute force, or TLS memory disclosure (Heartbleed, CWE-126), causing abnormal forward HTTP packet-length variance and payload anomalies on Web_HTTP services. Recommended response: enable WAF virtual patching (M1050), sanitize parameterized queries, and rotate exposed session tokens.', g.supporting_signals = ['HTTP_Payload_Anomaly=Elevated', 'HTTP_Payload_Anomaly=Critical', 'Target_Service_Type=Web_HTTP'], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0001_t1190'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0001_t1190'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0011_t1071'})
SET g.domain = 'cyber_cicids', g.doc_id = 'soc_cic_ta0011_t1071', g.title = 'MITRE TA0011 (T1071): Botnet Command-and-Control & Infiltration Beaconing Playbook', g.reference_id = 'MITRE-TA0011-T1071', g.chunk_type = 'canonical_card', g.phase = 'Command and Control', g.content = 'Compromised internal hosts maintain persistent Command-and-Control (ARES Botnet, Infiltration) using low-jitter periodic outbound connections (low Flow IAT standard deviation -> high periodic beacon score), particularly anomalous during Off_Hours. Recommended response: isolate infected endpoint from internal lateral movement (M1030), block C2 egress indicators (M1031), and capture memory forensics.', g.supporting_signals = ['Periodic_Beacon_Score=Elevated', 'Periodic_Beacon_Score=Critical', 'Time_Regime=Off_Hours'], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0011_t1071'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0011_t1071'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0040_t1498'})
SET g.domain = 'cyber_cicids', g.doc_id = 'soc_cic_ta0040_t1498', g.title = 'MITRE TA0040 (T1498, T1499 / CWE-400): Volumetric & Application-Layer DoS/DDoS Playbook', g.reference_id = 'MITRE-TA0040-T1498', g.chunk_type = 'canonical_card', g.phase = 'Impact', g.content = 'High-rate HTTP floods (DoS Hulk, GoldenEye, LOIC DDoS) and connection-exhaustion attacks (Slowloris, Slowhttptest, CWE-400) saturate server sockets and bandwidth, generating extreme flow-rate bursts and incomplete TCP SYN/RST ratios. Recommended response: engage upstream DDoS scrubbing, enforce aggressive HTTP keep-alive timeouts, and SYN cookies (M1037). Contraindicated during authorized stress/load testing (Scheduled_Admin_Activity=True).', g.supporting_signals = ['Flow_Rate_Burst=Elevated', 'Flow_Rate_Burst=Critical', 'SYN_Incomplete_Ratio=Elevated', 'SYN_Incomplete_Ratio=Critical'], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0040_t1498'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_ta0040_t1498'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::soc_cic_benign_baseline'})
SET g.domain = 'cyber_cicids', g.doc_id = 'soc_cic_benign_baseline', g.title = 'NIST SP 800-94: Benign Enterprise Traffic & Scheduled Administrative Scan Triage Policy', g.reference_id = 'NIST-SP800-94-TRIAGE', g.chunk_type = 'canonical_card', g.phase = 'Benign / Triage', g.content = 'Normal business-hour web/file workflows and approved administrative activities (vulnerability assessments, patch rollouts, load tests where Scheduled_Admin_Activity=True) explain elevated flow rates or multi-port checks without hostile intent. Maintain baseline monitoring and avoid disruptive firewall blocks.', g.supporting_signals = ['Scheduled_Admin_Activity=True', 'Unique_DstPorts_Spike=Normal', 'Flow_Rate_Burst=Normal'], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_benign_baseline'}), (n:DAGNode {uid: 'cyber_cicids::Scheduled_Admin_Activity'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::soc_cic_benign_baseline'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1001', g.title = 'MITRE T1001: Data Obfuscation (command-and-control)', g.reference_id = 'MITRE-T1001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may obfuscate command and control traffic to make it more difficult to detect.(Citation: Bitdefender FunnyDream Campaign November 2020) Command and control (C2) communications are hidden (but not necessarily encrypted) in an attempt to make the content more difficult to discover or decipher and to make the communication less conspicuous and hide commands from being seen. This encompasses many methods, such as adding junk data to protocol traffic, using steganography, or impersonating legitimate protocols. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1001_001', g.title = 'MITRE T1001.001: Junk Data (command-and-control)', g.reference_id = 'MITRE-T1001.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may add junk data to protocols used for command and control to make detection more difficult.(Citation: FireEye SUNBURST Backdoor December 2020) By adding random or meaningless data to the protocols used for command and control, adversaries can prevent trivial methods for decoding, deciphering, or otherwise analyzing the traffic. Examples may include appending/prepending data with junk characters or writing junk characters between significant characters. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1001_002', g.title = 'MITRE T1001.002: Steganography (command-and-control)', g.reference_id = 'MITRE-T1001.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use steganographic techniques to hide command and control traffic to make detection efforts more difficult. Steganographic techniques can be used to hide data in digital messages that are transferred between systems. This hidden information can be used for command and control of compromised systems. In some cases, the passing of files embedded using steganography, such as image or document files, can be used for command and control.(Citation: Kaspersky)(Citation: Sophos - Cover Their Tracks) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1001_003', g.title = 'MITRE T1001.003: Protocol or Service Impersonation (command-and-control)', g.reference_id = 'MITRE-T1001.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may impersonate legitimate protocols or web service traffic to disguise command and control activity and thwart analysis efforts. By impersonating legitimate protocols or web services, adversaries can make their command and control traffic blend in with legitimate network traffic.    Adversaries may impersonate a fake SSL/TLS handshake to make it look like subsequent traffic is SSL/TLS encrypted, potentially interfering with some security tooling, or to make the traffic look like it is related with a trusted entity.   Adversaries may also lev... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1001_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003', g.title = 'MITRE T1003: OS Credential Dumping (credential-access)', g.reference_id = 'MITRE-T1003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to dump credentials to obtain account login and credential material, normally in the form of a hash or a clear text password. Credentials can be obtained from OS caches, memory, or structures.(Citation: Brining MimiKatz to Unix) Credentials can then be used to perform [Lateral Movement](https://attack.mitre.org/tactics/TA0008) and access restricted information.  Several of the tools mentioned in associated sub-techniques may be used by both adversaries and professional security testers. Additional custom tools likely exist as well... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1025 (Privileged Process Integrity), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_001', g.title = 'MITRE T1003.001: LSASS Memory (credential-access)', g.reference_id = 'MITRE-T1003.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access credential material stored in the process memory of the Local Security Authority Subsystem Service (LSASS). After a user logs on, the system generates and stores a variety of credential materials in LSASS process memory. These credential materials can be harvested by an administrative user or SYSTEM and used to conduct [Lateral Movement](https://attack.mitre.org/tactics/TA0008) using [Use Alternate Authentication Material](https://attack.mitre.org/techniques/T1550).  As well as in-memory techniques, the LSASS process mem... Official MITRE Mitigations: M1017 (User Training), M1025 (Privileged Process Integrity), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_002', g.title = 'MITRE T1003.002: Security Account Manager (credential-access)', g.reference_id = 'MITRE-T1003.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to extract credential material from the Security Account Manager (SAM) database either through in-memory techniques or through the Windows Registry where the SAM database is stored. The SAM is a database file that contains local accounts for the host, typically those found with the <code>net user</code> command. Enumerating the SAM database requires SYSTEM level access.  A number of tools can be used to retrieve the SAM file through in-memory techniques:  * pwdumpx.exe * [gsecdump](https://attack.mitre.org/software/S0008) * [Mimik... Official MITRE Mitigations: M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_003', g.title = 'MITRE T1003.003: NTDS (credential-access)', g.reference_id = 'MITRE-T1003.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access or create a copy of the Active Directory domain database in order to steal credential information, as well as obtain other information about domain members such as devices, users, and access rights. By default, the NTDS file (NTDS.dit) is located in <code>%SystemRoot%\\NTDS\\Ntds.dit</code> of a domain controller.(Citation: Wikipedia Active Directory)  In addition to looking for NTDS files on active Domain Controllers, adversaries may search for backups that contain the same or similar information.(Citation: Metcalf 2015) ... Official MITRE Mitigations: M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_004', g.title = 'MITRE T1003.004: LSA Secrets (credential-access)', g.reference_id = 'MITRE-T1003.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries with SYSTEM access to a host may attempt to access Local Security Authority (LSA) secrets, which can contain a variety of different credential materials, such as credentials for service accounts.(Citation: Passcape LSA Secrets)(Citation: Microsoft AD Admin Tier Model)(Citation: Tilbury Windows Credentials) LSA secrets are stored in the registry at <code>HKEY_LOCAL_MACHINE\\SECURITY\\Policy\\Secrets</code>. LSA secrets can also be dumped from memory.(Citation: ired Dumping LSA Secrets)  [Reg](https://attack.mitre.org/software/S0075) can be used t... Official MITRE Mitigations: M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_005', g.title = 'MITRE T1003.005: Cached Domain Credentials (credential-access)', g.reference_id = 'MITRE-T1003.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access cached domain credentials used to allow authentication to occur in the event a domain controller is unavailable.(Citation: Microsoft - Cached Creds)  On Windows Vista and newer, the hash format is DCC2 (Domain Cached Credentials version 2) hash, also known as MS-Cache v2 hash.(Citation: PassLib mscache) The number of default cached credentials varies and can be altered per system. This hash does not allow pass-the-hash style attacks, and instead requires [Password Cracking](https://attack.mitre.org/techniques/T1110/002) ... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_005'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_006'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_006', g.title = 'MITRE T1003.006: DCSync (credential-access)', g.reference_id = 'MITRE-T1003.006', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access credentials and other sensitive information by abusing a Windows Domain Controller\'s application programming interface (API)(Citation: Microsoft DRSR Dec 2017)(Citation: Microsoft GetNCCChanges)(Citation: Samba DRSUAPI)(Citation: Wine API samlib.dll) to simulate the replication process from a remote domain controller using a technique called DCSync.  Members of the Administrators, Domain Admins, and Enterprise Admin groups or computer accounts on the domain controller are able to run DCSync to pull password data(Citation... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_006'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_006'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_007'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_007', g.title = 'MITRE T1003.007: Proc Filesystem (credential-access)', g.reference_id = 'MITRE-T1003.007', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may gather credentials from the proc filesystem or `/proc`. The proc filesystem is a pseudo-filesystem used as an interface to kernel data structures for Linux based systems managing virtual memory. For each process, the `/proc/<PID>/maps` file shows how memory is mapped within the process’s virtual address space. And `/proc/<PID>/mem`, exposed for debugging purposes, provides access to the process’s virtual address space.(Citation: Picus Labs Proc cump 2022)(Citation: baeldung Linux proc map 2022)  When executing with root privileges, advers... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_007'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_007'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_008'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1003_008', g.title = 'MITRE T1003.008: /etc/passwd and /etc/shadow (credential-access)', g.reference_id = 'MITRE-T1003.008', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to dump the contents of <code>/etc/passwd</code> and <code>/etc/shadow</code> to enable offline password cracking. Most modern Linux operating systems use a combination of <code>/etc/passwd</code> and <code>/etc/shadow</code> to store user account information, including password hashes in <code>/etc/shadow</code>. By default, <code>/etc/shadow</code> is only readable by the root user.(Citation: Linux Password and Shadow File Formats)  Linux stores user information such as user ID, group ID, home directory path, and login shell in ... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_008'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1003_008'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1007'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1007', g.title = 'MITRE T1007: System Service Discovery (discovery)', g.reference_id = 'MITRE-T1007', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may try to gather information about registered local system services. Adversaries may obtain information about services using tools as well as OS utility commands such as <code>sc query</code>, <code>tasklist /svc</code>, <code>systemctl --type=service</code>, and <code>net start</code>. Adversaries may also gather information about schedule tasks via commands such as `schtasks` on Windows or `crontab -l` on Linux and macOS.(Citation: Elastic Security Labs GOSAR 2024)(Citation: SentinelLabs macOS Malware 2021)(Citation: Splunk Linux Gormir 20...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1007'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1007'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1008'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1008', g.title = 'MITRE T1008: Fallback Channels (command-and-control)', g.reference_id = 'MITRE-T1008', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use fallback or alternate communication channels if the primary channel is compromised or inaccessible in order to maintain reliable command and control and to avoid data transfer thresholds. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1008'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1008'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1010'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1010', g.title = 'MITRE T1010: Application Window Discovery (discovery)', g.reference_id = 'MITRE-T1010', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of open application windows. Window listings could convey information about how the system is used.(Citation: Prevailion DarkWatchman 2021) For example, information about application windows could be used to identify potential data to collect as well as identifying security tooling ([Security Software Discovery](https://attack.mitre.org/techniques/T1518/001)) to evade.(Citation: ESET Grandoreiro April 2020)  Adversaries typically abuse system features for this type of enumeration. For example, they may gather info...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1010'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1010'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1011'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1011', g.title = 'MITRE T1011: Exfiltration Over Other Network Medium (exfiltration)', g.reference_id = 'MITRE-T1011', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data over a different network medium than the command and control channel. If the command and control network is a wired Internet connection, the exfiltration may occur, for example, over a WiFi connection, modem, cellular data connection, Bluetooth, or another radio frequency (RF) channel.  Adversaries may choose to do this if they have sufficient access or proximity, and the connection might not be secured or defended as well as the primary Internet-connected channel because it is not routed through the same enterp... Official MITRE Mitigations: M1028 (Operating System Configuration), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1011'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1011'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1011_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1011_001', g.title = 'MITRE T1011.001: Exfiltration Over Bluetooth (exfiltration)', g.reference_id = 'MITRE-T1011.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data over Bluetooth rather than the command and control channel. If the command and control network is a wired Internet connection, an adversary may opt to exfiltrate data using a Bluetooth communication channel.  Adversaries may choose to do this if they have sufficient access and proximity. Bluetooth connections might not be secured or defended as well as the primary Internet-connected channel because it is not routed through the same enterprise network. Official MITRE Mitigations: M1028 (Operating System Configuration), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1011_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1011_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1012'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1012', g.title = 'MITRE T1012: Query Registry (discovery)', g.reference_id = 'MITRE-T1012', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may interact with the Windows Registry to gather information about the system, configuration, and installed software.  The Registry contains a significant amount of information about the operating system, configuration, software, and security.(Citation: Wikipedia Windows Registry) Information can easily be queried using the [Reg](https://attack.mitre.org/software/S0075) utility, though other means to access the Registry exist. Some of the information may help adversaries to further their operation within a network. Adversaries may use the inf...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1012'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1012'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1016', g.title = 'MITRE T1016: System Network Configuration Discovery (discovery)', g.reference_id = 'MITRE-T1016', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may look for details about the network configuration and settings, such as IP and/or MAC addresses, of systems they access or through information discovery of remote systems. Several operating system administration utilities exist that can be used to gather this information. Examples include [Arp](https://attack.mitre.org/software/S0099), [ipconfig](https://attack.mitre.org/software/S0100)/[ifconfig](https://attack.mitre.org/software/S0101), [nbtstat](https://attack.mitre.org/software/S0102), and [route](https://attack.mitre.org/software/S010...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1016_001', g.title = 'MITRE T1016.001: Internet Connection Discovery (discovery)', g.reference_id = 'MITRE-T1016.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may check for Internet connectivity on compromised systems. This may be performed during automated discovery and can be accomplished in numerous ways such as using [Ping](https://attack.mitre.org/software/S0097), <code>tracert</code>, and GET requests to websites, or performing initial speed testing to confirm bandwidth.  Adversaries may use the results and responses from these requests to determine if the system is capable of communicating with their C2 servers before attempting to connect to them. The results may also be used to identify ro...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1016_002', g.title = 'MITRE T1016.002: Wi-Fi Discovery (discovery)', g.reference_id = 'MITRE-T1016.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may search for information about Wi-Fi networks, such as network names and passwords, on compromised systems. Adversaries may use Wi-Fi information as part of [Account Discovery](https://attack.mitre.org/techniques/T1087), [Remote System Discovery](https://attack.mitre.org/techniques/T1018), and other discovery or [Credential Access](https://attack.mitre.org/tactics/TA0006) activity to support both ongoing and future campaigns.  Adversaries may collect various types of information about Wi-Fi networks from hosts. For example, on Windows names...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1016_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1018'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1018', g.title = 'MITRE T1018: Remote System Discovery (discovery)', g.reference_id = 'MITRE-T1018', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of other systems by IP address, hostname, or other logical identifier on a network that may be used for Lateral Movement from the current system. Functionality could exist within remote access tools to enable this, but utilities available on the operating system could also be used such as  [Ping](https://attack.mitre.org/software/S0097), <code>net view</code> using [Net](https://attack.mitre.org/software/S0039), or, on ESXi servers, `esxcli network diag ping`.  Adversaries may also analyze data from local host fil...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1018'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1018'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1020'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1020', g.title = 'MITRE T1020: Automated Exfiltration (exfiltration)', g.reference_id = 'MITRE-T1020', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data, such as sensitive documents, through the use of automated processing after being gathered during Collection.(Citation: ESET Gamaredon June 2020)   When automated exfiltration is used, other exfiltration techniques likely apply as well to transfer the information out of the network, such as [Exfiltration Over C2 Channel](https://attack.mitre.org/techniques/T1041) and [Exfiltration Over Alternative Protocol](https://attack.mitre.org/techniques/T1048).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1020'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1020'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1020_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1020_001', g.title = 'MITRE T1020.001: Traffic Duplication (exfiltration)', g.reference_id = 'MITRE-T1020.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may leverage traffic mirroring in order to automate data exfiltration over compromised infrastructure. Traffic mirroring is a native feature for some devices, often used for network analysis. For example, devices may be configured to forward network traffic to one or more destinations for analysis by a network analyzer or other monitoring device.(Citation: Cisco Traffic Mirroring)(Citation: Juniper Traffic Mirroring)  Adversaries may abuse traffic mirroring to mirror or redirect network traffic through other infrastructure they control. Malic... Official MITRE Mitigations: M1018 (User Account Management), M1041 (Encrypt Sensitive Information), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1020_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1020_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1029'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1029', g.title = 'MITRE T1029: Scheduled Transfer (exfiltration)', g.reference_id = 'MITRE-T1029', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may schedule data exfiltration to be performed only at certain times of day or at certain intervals. This could be done to blend traffic patterns with normal activity or availability.(Citation: Delay Code Execution in Java)  When scheduled exfiltration is used, other exfiltration techniques likely apply as well to transfer the information out of the network, such as [Exfiltration Over C2 Channel](https://attack.mitre.org/techniques/T1041) or [Exfiltration Over Alternative Protocol](https://attack.mitre.org/techniques/T1048). Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1029'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1029'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1030'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1030', g.title = 'MITRE T1030: Data Transfer Size Limits (exfiltration)', g.reference_id = 'MITRE-T1030', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'An adversary may exfiltrate data in fixed size chunks instead of whole files or limit packet sizes below certain thresholds. This approach may be used to avoid triggering network data transfer threshold alerts.(Citation: Chunked Encoding) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1030'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1030'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1033'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1033', g.title = 'MITRE T1033: System Owner/User Discovery (discovery)', g.reference_id = 'MITRE-T1033', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to identify the primary user, currently logged in user, set of users that commonly uses a system, or whether a user is actively using the system. They may do this, for example, by retrieving account usernames or by using [OS Credential Dumping](https://attack.mitre.org/techniques/T1003). The information may be collected in a number of different ways using other Discovery techniques, because user and username details are prevalent throughout a system and include running process ownership, file/directory ownership, session informati...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1033'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1033'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1040'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1040', g.title = 'MITRE T1040: Network Sniffing (credential-access, discovery)', g.reference_id = 'MITRE-T1040', g.chunk_type = 'narrative', g.phase = 'credential-access, discovery', g.content = 'Adversaries may passively sniff network traffic to capture information about an environment, including authentication material passed over the network. Network sniffing refers to using the network interface on a system to monitor or capture information sent over a wired or wireless connection. An adversary may place a network interface into promiscuous mode to passively access data in transit over the network, or use span ports to capture a larger amount of data.  Data captured via this technique may include user credentials, especially those sent over a... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1032 (Multi-factor Authentication), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1040'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1040'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1040'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1041'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1041', g.title = 'MITRE T1041: Exfiltration Over C2 Channel (exfiltration)', g.reference_id = 'MITRE-T1041', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over an existing command and control channel. Stolen data is encoded into the normal communications channel using the same protocol as command and control communications.(Citation: C2 FRAMEWORKS) Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1041'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1041'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1046'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1046', g.title = 'MITRE T1046: Network Service Discovery (discovery)', g.reference_id = 'MITRE-T1046', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of services running on remote hosts and local network infrastructure devices, including those that may be vulnerable to remote software exploitation. Common methods to acquire this information include port, vulnerability, and/or wordlist scans using tools that are brought onto a system.(Citation: CISA AR21-126A FIVEHANDS May 2021)     Within cloud environments, adversaries may attempt to discover services running on other cloud hosts. Additionally, if the cloud environment is connected to an on-premises environmen... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1046'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1046'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1048', g.title = 'MITRE T1048: Exfiltration Over Alternative Protocol (exfiltration)', g.reference_id = 'MITRE-T1048', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over a different protocol than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.    Alternate protocols include FTP, SMTP, HTTP/S, DNS, SMB, or any other network protocol not being used as the main command and control channel. Adversaries may also opt to encrypt and/or obfuscate these alternate channels.   [Exfiltration Over Alternative Protocol](https://attack.mitre.org/techniques/T1048) can be done using var... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1030 (Network Segmentation), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1048_001', g.title = 'MITRE T1048.001: Exfiltration Over Symmetric Encrypted Non-C2 Protocol (exfiltration)', g.reference_id = 'MITRE-T1048.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over a symmetrically encrypted network protocol other than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.   Symmetric encryption algorithms are those that use shared or the same keys/secrets on each end of the channel. This requires an exchange or pre-arranged agreement/possession of the value used to encrypt and decrypt data.(Citation: Exfiltration Over Symmetric Encrypted Non-C2 Protocol)  Network protoco... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1048_002', g.title = 'MITRE T1048.002: Exfiltration Over Asymmetric Encrypted Non-C2 Protocol (exfiltration)', g.reference_id = 'MITRE-T1048.002', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over an asymmetrically encrypted network protocol other than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.   Asymmetric encryption algorithms are those that use different keys on each end of the channel. Also known as public-key cryptography, this requires pairs of cryptographic keys that can encrypt/decrypt data from the corresponding key. Each end of the communication channels requires a private key (onl... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1048_003', g.title = 'MITRE T1048.003: Exfiltration Over Unencrypted Non-C2 Protocol (exfiltration)', g.reference_id = 'MITRE-T1048.003', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may steal data by exfiltrating it over an un-encrypted network protocol other than that of the existing command and control channel. The data may also be sent to an alternate network location from the main command and control server.(Citation: copy_cmd_cisco)  Adversaries may opt to obfuscate this data, without the use of encryption, within network protocols that are natively unencrypted (such as HTTP, FTP, or DNS). This may include custom or publicly available encoding/compression algorithms (such as base64) as well as embedding data within ... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1048_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1049'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1049', g.title = 'MITRE T1049: System Network Connections Discovery (discovery)', g.reference_id = 'MITRE-T1049', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of network connections to or from the compromised system they are currently accessing or from remote systems by querying for information over the network.   An adversary who gains access to a system that is part of a cloud-based environment may map out Virtual Private Clouds or Virtual Networks in order to determine what systems and services are connected. The actions performed are likely the same types of discovery techniques depending on the operating system, but the resulting information may include details abo...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1049'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1049'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1052'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1052', g.title = 'MITRE T1052: Exfiltration Over Physical Medium (exfiltration)', g.reference_id = 'MITRE-T1052', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data via a physical medium, such as a removable drive. In certain circumstances, such as an air-gapped network compromise, exfiltration could occur via a physical medium or device introduced by a user. Such media could be an external hard drive, USB drive, cellular phone, MP3 player, or other removable storage and processing device. The physical medium or device could be used as the final exfiltration point or to hop between otherwise disconnected systems.(Citation: USB Drives Threaten Enterprise Security)(Citation: ... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1042 (Disable or Remove Feature or Program), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1052'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1052'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1052_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1052_001', g.title = 'MITRE T1052.001: Exfiltration over USB (exfiltration)', g.reference_id = 'MITRE-T1052.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may attempt to exfiltrate data over a USB connected physical device. In certain circumstances, such as an air-gapped network compromise, exfiltration could occur via a USB device introduced by a user. The USB device could be used as the final exfiltration point or to hop between otherwise disconnected systems.(Citation: A USB data exfiltration case study) Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1042 (Disable or Remove Feature or Program), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1052_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1052_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1056', g.title = 'MITRE T1056: Input Capture (collection, credential-access)', g.reference_id = 'MITRE-T1056', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may use methods of capturing user input to obtain credentials or collect information. During normal system usage, users often provide credentials to various different locations, such as login pages/portals or system dialog boxes. Input capture mechanisms may be transparent to the user (e.g. [Credential API Hooking](https://attack.mitre.org/techniques/T1056/004)) or rely on deceiving the user into providing input into what they believe to be a genuine service (e.g. [Web Portal Capture](https://attack.mitre.org/techniques/T1056/003)).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1056_001', g.title = 'MITRE T1056.001: Keylogging (collection, credential-access)', g.reference_id = 'MITRE-T1056.001', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may log user keystrokes to intercept credentials as the user types them. Keylogging is likely to be used to acquire credentials for new access opportunities when [OS Credential Dumping](https://attack.mitre.org/techniques/T1003) efforts are not effective, and may require an adversary to intercept keystrokes on a system for a substantial period of time before credentials can be successfully captured. In order to increase the likelihood of capturing credentials quickly, an adversary may also perform actions such as clearing browser cookies to f...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1056_002', g.title = 'MITRE T1056.002: GUI Input Capture (collection, credential-access)', g.reference_id = 'MITRE-T1056.002', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may mimic common operating system GUI components to prompt users for credentials with a seemingly legitimate prompt. When programs are executed that need additional privileges than are present in the current user context, it is common for the operating system to prompt the user for proper credentials to authorize the elevated privileges for the task (ex: [Bypass User Account Control](https://attack.mitre.org/techniques/T1548/002)).  Adversaries may mimic this functionality to prompt users for credentials with a seemingly legitimate prompt for... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1056_003', g.title = 'MITRE T1056.003: Web Portal Capture (collection, credential-access)', g.reference_id = 'MITRE-T1056.003', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may install code on externally facing portals, such as a VPN login page, to capture and transmit credentials of users who attempt to log into the service. For example, a compromised login page may log provided user credentials before logging the user in to the service.  This variation on input capture may be conducted post-compromise using legitimate administrative access as a backup measure to maintain network access through [External Remote Services](https://attack.mitre.org/techniques/T1133) and [Valid Accounts](https://attack.mitre.org/te... Official MITRE Mitigations: M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1056_004', g.title = 'MITRE T1056.004: Credential API Hooking (collection, credential-access)', g.reference_id = 'MITRE-T1056.004', g.chunk_type = 'narrative', g.phase = 'collection, credential-access', g.content = 'Adversaries may hook into Windows application programming interface (API) functions and Linux system functions to collect user credentials. Malicious hooking mechanisms may capture API or function calls that include parameters that reveal user authentication credentials.(Citation: Microsoft TrojanSpy:Win32/Ursnif.gen!I Sept 2017) Unlike [Keylogging](https://attack.mitre.org/techniques/T1056/001), this technique focuses specifically on API functions that include parameters that reveal user credentials.   In Windows, hooking involves redirecting calls to t...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1056_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1057'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1057', g.title = 'MITRE T1057: Process Discovery (discovery)', g.reference_id = 'MITRE-T1057', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get information about running processes on a system. Information obtained could be used to gain an understanding of common software/applications running on systems within the network. Administrator or otherwise elevated access may provide better process details. Adversaries may use the information from [Process Discovery](https://attack.mitre.org/techniques/T1057) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  In Windows...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1057'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1057'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1069', g.title = 'MITRE T1069: Permission Groups Discovery (discovery)', g.reference_id = 'MITRE-T1069', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to discover group and permission settings. This information can help adversaries determine which user accounts and groups are available, the membership of users in particular groups, and which users and groups have elevated permissions.  Adversaries may attempt to discover group permission settings in many different ways. This data may provide the adversary with information about the compromised environment that can be used in follow-on activity and targeting.(Citation: CrowdStrike BloodHound April 2018)', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1069_001', g.title = 'MITRE T1069.001: Local Groups (discovery)', g.reference_id = 'MITRE-T1069.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to find local system groups and permission settings. The knowledge of local system permission groups can help adversaries determine which groups exist and which users belong to a particular group. Adversaries may use this information to determine which users have elevated permissions, such as the users found within the local administrators group.  Commands such as <code>net localgroup</code> of the [Net](https://attack.mitre.org/software/S0039) utility, <code>dscl . -list /Groups</code> on macOS, and <code>groups</code> on Linux c...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1069_002', g.title = 'MITRE T1069.002: Domain Groups (discovery)', g.reference_id = 'MITRE-T1069.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to find domain-level groups and permission settings. The knowledge of domain-level permission groups can help adversaries determine which groups exist and which users belong to a particular group. Adversaries may use this information to determine which users have elevated permissions, such as domain administrators.  Commands such as <code>net group /domain</code> of the [Net](https://attack.mitre.org/software/S0039) utility,  <code>dscacheutil -q group</code> on macOS, and <code>ldapsearch</code> on Linux can list domain-level gro...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1069_003', g.title = 'MITRE T1069.003: Cloud Groups (discovery)', g.reference_id = 'MITRE-T1069.003', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to find cloud groups and permission settings. The knowledge of cloud permission groups can help adversaries determine the particular roles of users and groups within an environment, as well as which users are associated with a particular group.  With authenticated access there are several tools that can be used to find permissions groups. The <code>Get-MsolRole</code> PowerShell cmdlet can be used to obtain roles and permissions groups for Exchange and Office 365 accounts.(Citation: Microsoft Msolrole)(Citation: GitHub Raindance) ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1069_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1071', g.title = 'MITRE T1071: Application Layer Protocol (command-and-control)', g.reference_id = 'MITRE-T1071', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using OSI application layer protocols to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Adversaries may utilize many different protocols, including those used for web browsing, transferring files, electronic mail, DNS, or publishing/subscribing. For connections that occur internally within an enclave (such as those between a proxy or pivot node and other ... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1071_001', g.title = 'MITRE T1071.001: Web Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using application layer protocols associated with web traffic to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as HTTP/S(Citation: CrowdStrike Putter Panda) and WebSocket(Citation: Brazking-Websockets) that carry web traffic may be very common in environments. HTTP/S packets have many fields and headers in which data can be concealed. An a... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1071_002', g.title = 'MITRE T1071.002: File Transfer Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using application layer protocols associated with transferring files to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as SMB(Citation: US-CERT TA18-074A), FTP(Citation: ESET Machete July 2019), FTPS, and TFTP that transfer files may be very common in environments.  Packets produced from these protocols may have many fields and headers in w... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1071_003', g.title = 'MITRE T1071.003: Mail Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using application layer protocols associated with electronic mail delivery to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as SMTP/S, POP3/S, and IMAP that carry electronic mail may be very common in environments.  Packets produced from these protocols may have many fields and headers in which data can be concealed. Data could also be con... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1071_004', g.title = 'MITRE T1071.004: DNS (command-and-control)', g.reference_id = 'MITRE-T1071.004', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using the Domain Name System (DNS) application layer protocol to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   The DNS protocol serves an administrative function in computer networking and thus may be very common in environments. DNS traffic may also be allowed even before network authentication is completed. DNS packets contain many fields and headers i... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_004'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1071_005', g.title = 'MITRE T1071.005: Publish/Subscribe Protocols (command-and-control)', g.reference_id = 'MITRE-T1071.005', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using publish/subscribe (pub/sub) application layer protocols to avoid detection/network filtering by blending in with existing traffic. Commands to the remote system, and often the results of those commands, will be embedded within the protocol traffic between the client and server.   Protocols such as <code>MQTT</code>, <code>XMPP</code>, <code>AMQP</code>, and <code>STOMP</code> use a publish/subscribe design, with message distribution managed by a centralized broker.(Citation: wailing crab sub/pub)(Citation: Mandiant APT1 ... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_005'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1071_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1078', g.title = 'MITRE T1078: Valid Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of existing accounts as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Compromised credentials may be used to bypass access controls placed on various resources on systems within the network and may even be used for persistent access to remote systems and externally available services, such as VPNs, Outlook Web Access, network devices, and remote desktop.(Citation: volexity_0day_sophos_FW) Compromised credentials may also grant an adversary increased privilege to spec... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1015 (Active Directory Configuration), M1017 (User Training), M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1078_001', g.title = 'MITRE T1078.001: Default Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.001', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of a default account as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Default accounts are those that are built-into an OS, such as the Guest or Administrator accounts on Windows systems. Default accounts also include default factory/provider set accounts on other types of systems, software, or devices, including the root user account in AWS, the root user account in ESXi, and the default service account in Kubernetes.(Citation: Microsoft Local Accounts Feb 2019)(Cit... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_001'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1078_002', g.title = 'MITRE T1078.002: Domain Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.002', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of a domain account as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion.(Citation: TechNet Credential Theft) Domain accounts are those managed by Active Directory Domain Services where access and permissions are configured across systems and services that are part of that domain. Domain accounts can cover users, administrators, and services.(Citation: Microsoft AD Accounts)  Adversaries may compromise domain accounts, some with a high level of privileges, through various... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_002'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1078_003', g.title = 'MITRE T1078.003: Local Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.003', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Adversaries may obtain and abuse credentials of a local account as a means of gaining Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Local accounts are those configured by an organization for use by users, remote support, services, or for administration on a single system or service.  Local Accounts may also be abused to elevate privileges and harvest credentials through [OS Credential Dumping](https://attack.mitre.org/techniques/T1003). Password reuse may allow the abuse of local accounts across a set of machines on a network for... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1027 (Password Policies), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_003'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1078_004', g.title = 'MITRE T1078.004: Cloud Accounts (stealth, persistence, privilege-escalation, initial-access)', g.reference_id = 'MITRE-T1078.004', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, privilege-escalation, initial-access', g.content = 'Valid accounts in cloud environments may allow adversaries to perform actions to achieve Initial Access, Persistence, Privilege Escalation, or Defense Evasion. Cloud accounts are those created and configured by an organization for use by users, remote support, services, or for administration of resources within a cloud service provider or SaaS application. Cloud Accounts can exist solely in the cloud; alternatively, they may be hybrid-joined between on-premises systems and the cloud through syncing or federation with other identity sources such as Window... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1018 (User Account Management), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_004'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1078_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1082'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1082', g.title = 'MITRE T1082: System Information Discovery (discovery)', g.reference_id = 'MITRE-T1082', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to get detailed information about the operating system and hardware, including version, patches, hotfixes, service packs, and architecture. Adversaries may use this information to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions. This behavior is distinct from [Local Storage Discovery](https://attack.mitre.org/techniques/T1680) which is an adversary\'s discovery of local drive, disks and/or volumes.  Tools such as [Systeminfo](https://attack.mitre.org/softw...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1082'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1082'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1083'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1083', g.title = 'MITRE T1083: File and Directory Discovery (discovery)', g.reference_id = 'MITRE-T1083', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate files and directories or may search in specific locations of a host or network share for certain information within a file system. Adversaries may use the information from [File and Directory Discovery](https://attack.mitre.org/techniques/T1083) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Many command shell utilities can be used to obtain this information. Examples include <code>dir</code>, <code>tree</code>, <code>ls<...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1083'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1083'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1087', g.title = 'MITRE T1087: Account Discovery (discovery)', g.reference_id = 'MITRE-T1087', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of valid accounts, usernames, or email addresses on a system or within a compromised environment. This information can help adversaries determine which accounts exist, which can aid in follow-on behavior such as brute-forcing, spear-phishing attacks, or account takeovers (e.g., [Valid Accounts](https://attack.mitre.org/techniques/T1078)).  Adversaries may use several methods to enumerate accounts, including abuse of existing tools, built-in commands, and potential misconfigurations that leak account names and role... Official MITRE Mitigations: M1018 (User Account Management), M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1087_001', g.title = 'MITRE T1087.001: Local Account (discovery)', g.reference_id = 'MITRE-T1087.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of local system accounts. This information can help adversaries determine which local accounts exist on a system to aid in follow-on behavior.  Commands such as <code>net user</code> and <code>net localgroup</code> of the [Net](https://attack.mitre.org/software/S0039) utility and <code>id</code> and <code>groups</code> on macOS and Linux can list local users and groups.(Citation: Mandiant APT1)(Citation: id man page)(Citation: groups man page) On Linux, local users can also be enumerated through the use of the <co... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1087_002', g.title = 'MITRE T1087.002: Domain Account (discovery)', g.reference_id = 'MITRE-T1087.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of domain accounts. This information can help adversaries determine which domain accounts exist to aid in follow-on behavior such as targeting specific accounts which possess particular privileges.  Commands such as <code>net user /domain</code> and <code>net group /domain</code> of the [Net](https://attack.mitre.org/software/S0039) utility, <code>dscacheutil -q group</code> on macOS, and <code>ldapsearch</code> on Linux can list domain users and groups. [PowerShell](https://attack.mitre.org/techniques/T1059/001) ... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1087_003', g.title = 'MITRE T1087.003: Email Account (discovery)', g.reference_id = 'MITRE-T1087.003', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of email addresses and accounts. Adversaries may try to dump Exchange address lists such as global address lists (GALs).(Citation: Microsoft Exchange Address Lists)  In on-premises Exchange and Exchange Online, the <code>Get-GlobalAddressList</code> PowerShell cmdlet can be used to obtain email addresses and accounts from a domain using an authenticated session.(Citation: Microsoft getglobaladdresslist)(Citation: Black Hills Attacking Exchange MailSniper, 2016)  In Google Workspace, the GAL is shared with Microsof...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1087_004', g.title = 'MITRE T1087.004: Cloud Account (discovery)', g.reference_id = 'MITRE-T1087.004', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of cloud accounts. Cloud accounts are those created and configured by an organization for use by users, remote support, services, or for administration of resources within a cloud service provider or SaaS application.  With authenticated access there are several tools that can be used to find accounts. The <code>Get-MsolRoleMember</code> PowerShell cmdlet can be used to obtain account names given a role or permissions group in Office 365.(Citation: Microsoft msolrolemember)(Citation: GitHub Raindance) The Azure CL... Official MITRE Mitigations: M1018 (User Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_004'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1087_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1090', g.title = 'MITRE T1090: Proxy (command-and-control)', g.reference_id = 'MITRE-T1090', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use a connection proxy to direct network traffic between systems or act as an intermediary for network communications to a command and control server to avoid direct connections to their infrastructure. Many tools exist that enable traffic redirection through proxies or port redirection, including [HTRAN](https://attack.mitre.org/software/S0040), ZXProxy, and ZXPortMap.(Citation: Trend Micro APT Attack Tools) Adversaries use these types of proxies to manage command and control communications, reduce the number of simultaneous outbound net... Official MITRE Mitigations: M1020 (SSL/TLS Inspection), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1090_001', g.title = 'MITRE T1090.001: Internal Proxy (command-and-control)', g.reference_id = 'MITRE-T1090.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an internal proxy to direct command and control traffic between two or more systems in a compromised environment. Many tools exist that enable traffic redirection through proxies or port redirection, including [HTRAN](https://attack.mitre.org/software/S0040), ZXProxy, and ZXPortMap.(Citation: Trend Micro APT Attack Tools) Adversaries use internal proxies to manage command and control communications inside a compromised environment, to reduce the number of simultaneous outbound network connections, to provide resiliency in the face of ... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1090_002', g.title = 'MITRE T1090.002: External Proxy (command-and-control)', g.reference_id = 'MITRE-T1090.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an external proxy to act as an intermediary for network communications to a command and control server to avoid direct connections to their infrastructure. Many tools exist that enable traffic redirection through proxies or port redirection, including [HTRAN](https://attack.mitre.org/software/S0040), ZXProxy, and ZXPortMap.(Citation: Trend Micro APT Attack Tools) Adversaries use these types of proxies to manage command and control communications, to provide resiliency in the face of connection loss, or to ride over existing trusted co... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1090_003', g.title = 'MITRE T1090.003: Multi-hop Proxy (command-and-control)', g.reference_id = 'MITRE-T1090.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may chain together multiple proxies to disguise the source of malicious traffic. Typically, a defender will be able to identify the last proxy traffic traversed before it enters their network; the defender may or may not be able to identify any previous proxies before the last-hop proxy. This technique makes identifying the original source of the malicious traffic even more difficult by requiring the defender to trace malicious traffic through several proxies to identify its source.  For example, adversaries may construct or use onion routing... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1090_004', g.title = 'MITRE T1090.004: Domain Fronting (command-and-control)', g.reference_id = 'MITRE-T1090.004', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may take advantage of routing schemes in Content Delivery Networks (CDNs) and other services which host multiple domains to obfuscate the intended destination of HTTPS traffic or traffic tunneled through HTTPS.(Citation: Fifield Blocking Resistent Communication through domain fronting 2015) Domain fronting involves using different domain names in the SNI field of the TLS header and the Host field of the HTTP header. If both domains are served from the same CDN, then the CDN may route to the address specified in the HTTP header after unwrappin... Official MITRE Mitigations: M1020 (SSL/TLS Inspection).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_004'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1090_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1091'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1091', g.title = 'MITRE T1091: Replication Through Removable Media (lateral-movement, initial-access)', g.reference_id = 'MITRE-T1091', g.chunk_type = 'narrative', g.phase = 'lateral-movement, initial-access', g.content = 'Adversaries may move onto systems, possibly those on disconnected or air-gapped networks, by copying malware to removable media and taking advantage of Autorun features when the media is inserted into a system and executes. In the case of Lateral Movement, this may occur through modification of executable files stored on removable media or by copying malware and renaming it to look like a legitimate file to trick users into executing it on a separate system. In the case of Initial Access, this may occur through manual manipulation of the media, modificat... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1040 (Behavior Prevention on Endpoint), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1091'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1091'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1092'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1092', g.title = 'MITRE T1092: Communication Through Removable Media (command-and-control)', g.reference_id = 'MITRE-T1092', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries can perform command and control between compromised hosts on potentially disconnected networks using removable media to transfer commands from system to system.(Citation: ESET Sednit USBStealer 2014) Both systems would need to be compromised, with the likelihood that an Internet-connected system was compromised first and the second through lateral movement by [Replication Through Removable Media](https://attack.mitre.org/techniques/T1091). Commands and files would be relayed from the disconnected system to the Internet-connected system to whi... Official MITRE Mitigations: M1028 (Operating System Configuration), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1092'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1092'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1095'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1095', g.title = 'MITRE T1095: Non-Application Layer Protocol (command-and-control)', g.reference_id = 'MITRE-T1095', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an OSI non-application layer protocol for communication between host and C2 server or among infected hosts within a network. The list of possible protocols is extensive.(Citation: Wikipedia OSI) Specific examples include use of network layer protocols, such as the Internet Control Message Protocol (ICMP), transport layer protocols, such as the User Datagram Protocol (UDP), session layer protocols, such as Socket Secure (SOCKS), as well as redirected/tunneled protocols, such as Serial over LAN (SOL).  ICMP communication between hosts i... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1095'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1095'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1102', g.title = 'MITRE T1102: Web Service (command-and-control)', g.reference_id = 'MITRE-T1102', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service as a means for relaying data to/from a compromised system. Popular websites, cloud services, and social media acting as a mechanism for C2 may give a significant amount of cover due to the likelihood that hosts within a network are already communicating with them prior to a compromise. Using common services, such as those offered by Google, Microsoft, or Twitter, makes it easier for adversaries to hide in expected noise.(Citation: Broadcom BirdyClient Microsoft Graph API 2024) Web service p... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1102_001', g.title = 'MITRE T1102.001: Dead Drop Resolver (command-and-control)', g.reference_id = 'MITRE-T1102.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service to host information that points to additional command and control (C2) infrastructure. Adversaries may post content, known as a dead drop resolver, on Web services with embedded (and often obfuscated/encoded) domains or IP addresses. Once infected, victims will reach out to and be redirected by these resolvers.(Citation: Dead Drop Resolver)  Popular websites and social media acting as a mechanism for C2 may give a significant amount of cover due to the likelihood that hosts within a network... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1102_002', g.title = 'MITRE T1102.002: Bidirectional Communication (command-and-control)', g.reference_id = 'MITRE-T1102.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service as a means for sending commands to and receiving output from a compromised system over the Web service channel. Compromised systems may leverage popular websites and social media to host command and control (C2) instructions. Those infected systems can then send the output from those commands back over that Web service channel. The return traffic may occur in a variety of ways, depending on the Web service being utilized. For example, the return traffic may take the form of the compromised ... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1102_003', g.title = 'MITRE T1102.003: One-Way Communication (command-and-control)', g.reference_id = 'MITRE-T1102.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use an existing, legitimate external Web service as a means for sending commands to a compromised system without receiving return output over the Web service channel. Compromised systems may leverage popular websites and social media to host command and control (C2) instructions. Those infected systems may opt to send the output from those commands back over a different C2 channel, including to another distinct Web service. Alternatively, compromised systems may return no output at all in cases where adversaries want to send instructions ... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1102_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1104'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1104', g.title = 'MITRE T1104: Multi-Stage Channels (command-and-control)', g.reference_id = 'MITRE-T1104', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may create multiple stages for command and control that are employed under different conditions or for certain functions. Use of multiple stages may obfuscate the command and control channel to make detection more difficult.  Remote access tools will call back to the first-stage command and control server for instructions. The first stage may have automated capabilities to collect basic host information, update tools, and upload additional files. A second remote access tool (RAT) could be uploaded at that point to redirect the host to the sec... Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1104'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1104'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1105'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1105', g.title = 'MITRE T1105: Ingress Tool Transfer (command-and-control)', g.reference_id = 'MITRE-T1105', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may transfer tools or other files from an external system into a compromised environment. Tools or files may be copied from an external adversary-controlled system to the victim network through the command and control channel or through alternate protocols such as [ftp](https://attack.mitre.org/software/S0095). Once present, adversaries may also transfer/spread tools between victim devices within a compromised environment (i.e. [Lateral Tool Transfer](https://attack.mitre.org/techniques/T1570)).   On Windows, adversaries may use various utili... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1105'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1105'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1110', g.title = 'MITRE T1110: Brute Force (credential-access)', g.reference_id = 'MITRE-T1110', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use brute force techniques to gain access to accounts when passwords are unknown or when password hashes are obtained.(Citation: TrendMicro Pawn Storm Dec 2020) Without knowledge of the password for an account or set of accounts, an adversary may systematically guess the password using a repetitive or iterative mechanism.(Citation: Dragos Crashoverride 2018) Brute forcing passwords can take place via interaction with a service that will check the validity of those credentials or offline against previously acquired credential data, such as... Official MITRE Mitigations: M1018 (User Account Management), M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1110_001', g.title = 'MITRE T1110.001: Password Guessing (credential-access)', g.reference_id = 'MITRE-T1110.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries with no prior knowledge of legitimate credentials within the system or environment may guess passwords to attempt access to accounts. Without knowledge of the password for an account, an adversary may opt to systematically guess the password using a repetitive or iterative mechanism. An adversary may guess login credentials without prior knowledge of system or environment passwords during an operation by using a list of common passwords. Password guessing may or may not take into account the target\'s policies on password complexity or use pol... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1110_002', g.title = 'MITRE T1110.002: Password Cracking (credential-access)', g.reference_id = 'MITRE-T1110.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use password cracking to attempt to recover usable credentials, such as plaintext passwords, when credential material such as password hashes are obtained. [OS Credential Dumping](https://attack.mitre.org/techniques/T1003) can be used to obtain password hashes, this may only get an adversary so far when [Pass the Hash](https://attack.mitre.org/techniques/T1550/002) is not an option. Further,  adversaries may leverage [Data from Configuration Repository](https://attack.mitre.org/techniques/T1602) in order to obtain hashed credentials for n... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1110_003', g.title = 'MITRE T1110.003: Password Spraying (credential-access)', g.reference_id = 'MITRE-T1110.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use a single or small list of commonly used passwords against many different accounts to attempt to acquire valid account credentials. Password spraying uses one password (e.g. \'Password01\'), or a small list of commonly used passwords, that may match the complexity policy of the domain. Logins are attempted with that password against many different accounts on a network to avoid account lockouts that would normally occur when brute forcing a single account with many passwords.(Citation: BlackHillsInfosec Password Spraying)  Typically, man... Official MITRE Mitigations: M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1110_004', g.title = 'MITRE T1110.004: Credential Stuffing (credential-access)', g.reference_id = 'MITRE-T1110.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may use credentials obtained from breach dumps of unrelated accounts to gain access to target accounts through credential overlap. Occasionally, large numbers of username and password pairs are dumped online when a website or service is compromised and the user account credentials accessed. The information may be useful to an adversary attempting to compromise accounts by taking advantage of the tendency for users to use the same passwords across personal and business accounts.  Credential stuffing is a risky option because it could cause num... Official MITRE Mitigations: M1018 (User Account Management), M1027 (Password Policies), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1110_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1111'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1111', g.title = 'MITRE T1111: Multi-Factor Authentication Interception (credential-access)', g.reference_id = 'MITRE-T1111', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may target multi-factor authentication (MFA) mechanisms, (i.e., smart cards, token generators, etc.) to gain access to credentials that can be used to access systems, services, and network resources. Use of MFA is recommended and provides a higher level of security than usernames and passwords alone, but organizations should be aware of techniques that could be used to intercept and bypass these security mechanisms.   If a smart card is used for multi-factor authentication, then a keylogger will need to be used to obtain the password associat... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1111'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1111'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1120'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1120', g.title = 'MITRE T1120: Peripheral Device Discovery (discovery)', g.reference_id = 'MITRE-T1120', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to gather information about attached peripheral devices and components connected to a computer system.(Citation: Peripheral Discovery Linux)(Citation: Peripheral Discovery macOS) Peripheral devices could include auxiliary resources that support a variety of functionalities such as keyboards, printers, cameras, smart card readers, or removable storage. The information may be used to enhance their awareness of the system and network environment or may be used for further actions.', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1120'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1120'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1124'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1124', g.title = 'MITRE T1124: System Time Discovery (discovery)', g.reference_id = 'MITRE-T1124', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may gather the system time and/or time zone settings from a local or remote system. The system time is set and stored by services, such as the Windows Time Service on Windows or <code>systemsetup</code> on macOS.(Citation: MSDN System Time)(Citation: Technet Windows Time Service)(Citation: systemsetup mac time) These time settings may also be synchronized between systems and services in an enterprise network, typically accomplished with a network time server within a domain.(Citation: Mac Time Sync)(Citation: linux system time)  System time ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1124'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1124'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1132', g.title = 'MITRE T1132: Data Encoding (command-and-control)', g.reference_id = 'MITRE-T1132', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may encode data to make the content of command and control traffic more difficult to detect. Command and control (C2) information can be encoded using a standard data encoding system. Use of data encoding may adhere to existing protocol specifications and includes use of ASCII, Unicode, Base64, MIME, or other binary-to-text and character encoding systems.(Citation: Wikipedia Binary-to-text Encoding)(Citation: Wikipedia Character Encoding) Some data encoding systems may also result in data compression, such as gzip. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1132_001', g.title = 'MITRE T1132.001: Standard Encoding (command-and-control)', g.reference_id = 'MITRE-T1132.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may encode data with a standard data encoding system to make the content of command and control traffic more difficult to detect. Command and control (C2) information can be encoded using a standard data encoding system that adheres to existing protocol specifications. Common data encoding schemes include ASCII, Unicode, hexadecimal, Base64, and MIME.(Citation: Wikipedia Binary-to-text Encoding)(Citation: Wikipedia Character Encoding) Some data encoding systems may also result in data compression, such as gzip. Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1132_002', g.title = 'MITRE T1132.002: Non-Standard Encoding (command-and-control)', g.reference_id = 'MITRE-T1132.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may encode data with a non-standard data encoding system to make the content of command and control traffic more difficult to detect. Command and control (C2) information can be encoded using a non-standard data encoding system that diverges from existing protocol specifications. Non-standard data encoding schemes may be based on or related to standard data encoding schemes, such as a modified Base64 encoding for the message body of an HTTP request.(Citation: Wikipedia Binary-to-text Encoding)(Citation: Wikipedia Character Encoding) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1132_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1133'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1133', g.title = 'MITRE T1133: External Remote Services (persistence, initial-access)', g.reference_id = 'MITRE-T1133', g.chunk_type = 'narrative', g.phase = 'persistence, initial-access', g.content = 'Adversaries may leverage external-facing remote services to initially access and/or persist within a network. Remote services such as VPNs, Citrix, and other access mechanisms allow users to connect to internal enterprise network resources from external locations. There are often remote service gateways that manage connections and credential authentication for these services. Services such as [Windows Remote Management](https://attack.mitre.org/techniques/T1021/006) and [VNC](https://attack.mitre.org/techniques/T1021/005) can also be used externally.(Cit... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1030 (Network Segmentation), M1032 (Multi-factor Authentication), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1133'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1133'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1135'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1135', g.title = 'MITRE T1135: Network Share Discovery (discovery)', g.reference_id = 'MITRE-T1135', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may look for folders and drives shared on remote systems as a means of identifying sources of information to gather as a precursor for Collection and to identify potential systems of interest for Lateral Movement. Networks often contain shared network drives and folders that enable users to access file directories on various systems across a network.   File sharing over a Windows network occurs over the SMB protocol.(Citation: Wikipedia Shared Resource)(Citation: TechNet Shared Folder) [Net](https://attack.mitre.org/software/S0039) can be use... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1135'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1135'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1187'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1187', g.title = 'MITRE T1187: Forced Authentication (credential-access)', g.reference_id = 'MITRE-T1187', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may gather credential material by invoking or forcing a user to automatically provide authentication information through a mechanism in which they can intercept that information.  The Server Message Block (SMB) protocol is commonly used in Windows networks for authentication and communication between systems for access to resources and file sharing. When a Windows system attempts to connect to an SMB resource it will automatically attempt to authenticate and send credential information for the current user to the remote system.(Citation: Wiki... Official MITRE Mitigations: M1027 (Password Policies), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1187'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1187'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1189'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1189', g.title = 'MITRE T1189: Drive-by Compromise (initial-access)', g.reference_id = 'MITRE-T1189', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may gain access to a system through a user visiting a website over the normal course of browsing. Multiple ways of delivering exploit code to a browser exist (i.e., [Drive-by Target](https://attack.mitre.org/techniques/T1608/004)), including:  * A legitimate website is compromised, allowing adversaries to inject malicious code * Script files served to a legitimate website from a publicly writeable cloud storage bucket are modified by an adversary * Malicious ads are paid for and served through legitimate ad providers (i.e., [Malvertising](htt... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1048 (Application Isolation and Sandboxing), M1050 (Exploit Protection).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1189'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1189'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1190'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1190', g.title = 'MITRE T1190: Exploit Public-Facing Application (initial-access)', g.reference_id = 'MITRE-T1190', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may attempt to exploit a weakness in an Internet-facing host or system to initially access a network. The weakness in the system can be a software bug, a temporary glitch, or a misconfiguration.  Exploited applications are often websites/web servers, but can also include databases (like SQL), standard services (like SMB or SSH), network device administration and management protocols (like SNMP and Smart Install), and any other system with Internet-accessible open sockets.(Citation: NVD CVE-2016-6662)(Citation: CIS Multiple SMB Vulnerabilities... Official MITRE Mitigations: M1016 (Vulnerability Scanning), M1026 (Privileged Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1190'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1190'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1195', g.title = 'MITRE T1195: Supply Chain Compromise (initial-access)', g.reference_id = 'MITRE-T1195', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate products or product delivery mechanisms prior to receipt by a final consumer for the purpose of data or system compromise.  Supply chain compromise can take place at any stage of the supply chain including:  * Manipulation of development tools * Manipulation of a development environment * Manipulation of source code repositories (public or private) * Manipulation of source code in open-source dependencies * Manipulation of software update/distribution mechanisms * Compromised/infected system images (removable media infected at ... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1016 (Vulnerability Scanning), M1018 (User Account Management), M1033 (Limit Software Installation).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1195_001', g.title = 'MITRE T1195.001: Compromise Software Dependencies and Development Tools (initial-access)', g.reference_id = 'MITRE-T1195.001', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate software dependencies and development tools prior to receipt by a final consumer for the purpose of data or system compromise. Applications often depend on external software to function properly. Popular open source projects that are used as dependencies in many applications, such as pip and NPM packages, may be targeted as a means to add malicious code to users of the dependency.(Citation: Trendmicro NPM Compromise)(Citation: Bitdefender NPM Repositories Compromised 2021)(Citation: MANDVI Malicious npm and PyPI Packages Disgui... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1016 (Vulnerability Scanning), M1033 (Limit Software Installation), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_001'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1195_002', g.title = 'MITRE T1195.002: Compromise Software Supply Chain (initial-access)', g.reference_id = 'MITRE-T1195.002', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate application software prior to receipt by a final consumer for the purpose of data or system compromise. Supply chain compromise of software can take place in a number of ways, including manipulation of the application source code, manipulation of the update/distribution mechanism for that software, or replacing compiled releases with a modified version.  Targeting may be specific to a desired victim set or may be distributed to a broad set of consumers but only move on to additional tactics on specific victims.(Citation: Avast ... Official MITRE Mitigations: M1016 (Vulnerability Scanning), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_002'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1195_003', g.title = 'MITRE T1195.003: Compromise Hardware Supply Chain (initial-access)', g.reference_id = 'MITRE-T1195.003', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may manipulate hardware components in products prior to receipt by a final consumer for the purpose of data or system compromise. By modifying hardware or firmware in the supply chain, adversaries can insert a backdoor into consumer networks that may be difficult to detect and give the adversary a high degree of control over the system. Hardware backdoors may be inserted into various devices, such as servers, workstations, network infrastructure, or peripherals. Official MITRE Mitigations: M1046 (Boot Integrity).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_003'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1195_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1199'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1199', g.title = 'MITRE T1199: Trusted Relationship (initial-access)', g.reference_id = 'MITRE-T1199', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may breach or otherwise leverage organizations who have access to intended victims. Access through trusted third party relationship abuses an existing connection that may not be protected or receives less scrutiny than standard mechanisms of gaining access to a network.  Organizations often grant elevated access to second or third-party external providers in order to allow them to manage internal systems as well as cloud-based environments. Some examples of these relationships include IT services contractors, managed security providers, infra... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1199'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1199'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1200'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1200', g.title = 'MITRE T1200: Hardware Additions (initial-access)', g.reference_id = 'MITRE-T1200', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may physically introduce computer accessories, networking hardware, or other computing devices into a system or network that can be used as a vector to gain access. Rather than just connecting and distributing payloads via removable storage (i.e. [Replication Through Removable Media](https://attack.mitre.org/techniques/T1091)), more robust hardware additions can be used to introduce new functionalities and/or features into a system that can then be abused.  While public references of usage by threat actors are scarce, many red teams/penetrati... Official MITRE Mitigations: M1034 (Limit Hardware Installation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1200'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1200'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1201'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1201', g.title = 'MITRE T1201: Password Policy Discovery (discovery)', g.reference_id = 'MITRE-T1201', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to access detailed information about the password policy used within an enterprise network or cloud environment. Password policies are a way to enforce complex passwords that are difficult to guess or crack through [Brute Force](https://attack.mitre.org/techniques/T1110). This information may help the adversary to create a list of common passwords and launch dictionary and/or brute force attacks which adhere to the policy (e.g. if the minimum password length should be 8, then not trying passwords such as \'pass123\'; not checking fo... Official MITRE Mitigations: M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1201'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1201'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1205', g.title = 'MITRE T1205: Traffic Signaling (stealth, persistence, command-and-control)', g.reference_id = 'MITRE-T1205', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, command-and-control', g.content = 'Adversaries may use traffic signaling to hide open ports or other malicious functionality used for persistence or command and control. Traffic signaling involves the use of a magic value or sequence that must be sent to a system to trigger a special response, such as opening a closed port or executing a malicious task. This may take the form of sending a series of packets with certain characteristics before a port will be opened that the adversary can use for command and control. Usually this series of packets consists of attempted connections to a prede... Official MITRE Mitigations: M1037 (Filter Network Traffic), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1205_001', g.title = 'MITRE T1205.001: Port Knocking (stealth, persistence, command-and-control)', g.reference_id = 'MITRE-T1205.001', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, command-and-control', g.content = 'Adversaries may use port knocking to hide open ports used for persistence or command and control. To enable a port, an adversary sends a series of attempted connections to a predefined sequence of closed ports. After the sequence is completed, opening a port is often accomplished by the host based firewall, but could also be implemented by custom software.  This technique has been observed both for the dynamic opening of a listening port as well as the initiating of a connection to a listening server on a different system.  The observation of the signal ... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1205_002', g.title = 'MITRE T1205.002: Socket Filters (stealth, persistence, command-and-control)', g.reference_id = 'MITRE-T1205.002', g.chunk_type = 'narrative', g.phase = 'stealth, persistence, command-and-control', g.content = 'Adversaries may attach filters to a network socket to monitor then activate backdoors used for persistence or command and control. With elevated permissions, adversaries can use features such as the `libpcap` library to open sockets and install filters to allow or disallow certain types of data to come through the socket. The filter may apply to all traffic passing through the specified network interface (or every interface if not specified). When the network interface receives a packet matching the filter criteria, additional actions can be triggered on... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1205_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1212'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1212', g.title = 'MITRE T1212: Exploitation for Credential Access (credential-access)', g.reference_id = 'MITRE-T1212', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may exploit software vulnerabilities in an attempt to collect credentials. Exploitation of a software vulnerability occurs when an adversary takes advantage of a programming error in a program, service, or within the operating system software or kernel itself to execute adversary-controlled code.   Credentialing and authentication mechanisms may be targeted for exploitation by adversaries as a means to gain access to useful credentials or circumvent the process to gain authenticated access to systems. One example of this is `MS14-068`, which ... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1019 (Threat Intelligence Program), M1048 (Application Isolation and Sandboxing), M1050 (Exploit Protection).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1212'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1212'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1217'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1217', g.title = 'MITRE T1217: Browser Information Discovery (discovery)', g.reference_id = 'MITRE-T1217', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate information about browsers to learn more about compromised environments. Data saved by browsers (such as bookmarks, accounts, and browsing history) may reveal a variety of personal information about users (e.g., banking sites, relationships/interests, social media, etc.) as well as details about internal network resources such as servers, tools/dashboards, or other related infrastructure.(Citation: Kaspersky Autofill)  Browser information may also highlight additional targets after an adversary has access to valid credentials, e...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1217'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1217'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1219', g.title = 'MITRE T1219: Remote Access Tools (command-and-control)', g.reference_id = 'MITRE-T1219', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'An adversary may use legitimate remote access tools to establish an interactive command and control channel within a network. Remote access tools create a session between two trusted hosts through a graphical interface, a command line interaction, a protocol tunnel via development or management software, or hardware-level access such as KVM (Keyboard, Video, Mouse) over IP solutions. Desktop support software (usually graphical interface) and remote management software (typically command line interface) allow a user to control a computer remotely as if th... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1034 (Limit Hardware Installation), M1037 (Filter Network Traffic), M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1219_001', g.title = 'MITRE T1219.001: IDE Tunneling (command-and-control)', g.reference_id = 'MITRE-T1219.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may abuse Integrated Development Environment (IDE) software with remote development features to establish an interactive command and control channel on target systems within a network. IDE tunneling combines SSH, port forwarding, file sharing, and debugging into a single secure connection, letting developers work on remote systems as if they were local. Unlike SSH and port forwarding, IDE tunneling encapsulates an entire session and may use proprietary tunneling protocols alongside SSH, allowing adversaries to blend in with legitimate develop... Official MITRE Mitigations: M1038 (Execution Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1219_002', g.title = 'MITRE T1219.002: Remote Desktop Software (command-and-control)', g.reference_id = 'MITRE-T1219.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'An adversary may use legitimate desktop support software to establish an interactive command and control channel to target systems within networks. Desktop support software provides a graphical interface for remotely controlling another computer, transmitting the display output, keyboard input, and mouse control between devices using various protocols. Desktop support software tools, such as `VNC`, `Team Viewer`, `AnyDesk`, `ScreenConnect`, `LogMein`, `AmmyyAdmin`, and other remote monitoring and management (RMM) tools, are commonly used as legitimate te... Official MITRE Mitigations: M1037 (Filter Network Traffic), M1038 (Execution Prevention), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1219_003', g.title = 'MITRE T1219.003: Remote Access Hardware (command-and-control)', g.reference_id = 'MITRE-T1219.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'An adversary may use legitimate remote access hardware to establish an interactive command and control channel to target systems within networks. These services, including IP-based keyboard, video, or mouse (KVM) devices such as TinyPilot and PiKVM, are commonly used as legitimate tools and may be allowed by peripheral device policies within a target environment.    Remote access hardware may be physically installed and used post-compromise as an alternate communications channel for redundant access or as a way to establish an interactive remote session ... Official MITRE Mitigations: M1034 (Limit Hardware Installation).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1219_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1482'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1482', g.title = 'MITRE T1482: Domain Trust Discovery (discovery)', g.reference_id = 'MITRE-T1482', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to gather information on domain trust relationships that may be used to identify lateral movement opportunities in Windows multi-domain/forest environments. Domain trusts provide a mechanism for a domain to allow access to resources based on the authentication procedures of another domain.(Citation: Microsoft Trusts) Domain trusts allow the users of the trusted domain to access resources in the trusting domain. The information discovered may help the adversary conduct [SID-History Injection](https://attack.mitre.org/techniques/T11... Official MITRE Mitigations: M1030 (Network Segmentation), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1482'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1482'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1485'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1485', g.title = 'MITRE T1485: Data Destruction (impact)', g.reference_id = 'MITRE-T1485', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may destroy data and files on specific systems or in large numbers on a network to interrupt availability to systems, services, and network resources. Data destruction is likely to render stored data irrecoverable by forensic techniques through overwriting files or data on local and remote drives.(Citation: Symantec Shamoon 2012)(Citation: FireEye Shamoon Nov 2016)(Citation: Palo Alto Shamoon Nov 2016)(Citation: Kaspersky StoneDrill 2017)(Citation: Unit 42 Shamoon3 2018)(Citation: Talos Olympic Destroyer 2018) Common operating system file del... Official MITRE Mitigations: M1018 (User Account Management), M1032 (Multi-factor Authentication), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1485'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1485'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1485_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1485_001', g.title = 'MITRE T1485.001: Lifecycle-Triggered Deletion (impact)', g.reference_id = 'MITRE-T1485.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may modify the lifecycle policies of a cloud storage bucket to destroy all objects stored within.    Cloud storage buckets often allow users to set lifecycle policies to automate the migration, archival, or deletion of objects after a set period of time.(Citation: AWS Storage Lifecycles)(Citation: GCP Storage Lifecycles)(Citation: Azure Storage Lifecycles) If a threat actor has sufficient permissions to modify these policies, they may be able to delete all objects at once.   For example, in AWS environments, an adversary with the `PutLifecycl... Official MITRE Mitigations: M1018 (User Account Management), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1485_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1485_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1486'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1486', g.title = 'MITRE T1486: Data Encrypted for Impact (impact)', g.reference_id = 'MITRE-T1486', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may encrypt data on target systems or on large numbers of systems in a network to interrupt availability to system and network resources. They can attempt to render stored data inaccessible by encrypting files or data on local and remote drives and withholding access to a decryption key. This may be done in order to extract monetary compensation from a victim in exchange for decryption or a decryption key (ransomware) or to render data permanently inaccessible in cases where the key is not saved or transmitted.(Citation: US-CERT Ransomware 20... Official MITRE Mitigations: M1040 (Behavior Prevention on Endpoint), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1486'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1486'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1489'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1489', g.title = 'MITRE T1489: Service Stop (impact)', g.reference_id = 'MITRE-T1489', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may stop or disable services on a system to render those services unavailable to legitimate users. Stopping critical services or processes can inhibit or stop response to an incident or aid in the adversary\'s overall objectives to cause damage to the environment.(Citation: Talos Olympic Destroyer 2018)(Citation: Novetta Blockbuster)   Adversaries may accomplish this by disabling individual services of high importance to an organization, such as <code>MSExchangeIS</code>, which will make Exchange content inaccessible.(Citation: Novetta Blockbu... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions), M1030 (Network Segmentation).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1489'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1489'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1490'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1490', g.title = 'MITRE T1490: Inhibit System Recovery (impact)', g.reference_id = 'MITRE-T1490', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may delete or remove built-in data and turn off services designed to aid in the recovery of a corrupted system to prevent recovery.(Citation: Talos Olympic Destroyer 2018)(Citation: FireEye WannaCry 2017) This may deny access to available backups and recovery options.  Operating systems may contain features that can help fix corrupted systems, such as a backup catalog, volume shadow copies, and automatic repair features. Adversaries may disable or delete system recovery features to augment the effects of [Data Destruction](https://attack.mitr... Official MITRE Mitigations: M1018 (User Account Management), M1028 (Operating System Configuration), M1038 (Execution Prevention), M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1490'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1490'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1491', g.title = 'MITRE T1491: Defacement (impact)', g.reference_id = 'MITRE-T1491', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may modify visual content available internally or externally to an enterprise network, thus affecting the integrity of the original content. Reasons for [Defacement](https://attack.mitre.org/techniques/T1491) include delivering messaging, intimidation, or claiming (possibly false) credit for an intrusion. Disturbing or offensive images may be used as a part of [Defacement](https://attack.mitre.org/techniques/T1491) in order to cause user discomfort, or to pressure compliance with accompanying messages.(Citation: Defacement Attacks) Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1491_001', g.title = 'MITRE T1491.001: Internal Defacement (impact)', g.reference_id = 'MITRE-T1491.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'An adversary may deface systems internal to an organization in an attempt to intimidate or mislead users, thus discrediting the integrity of the systems. This may take the form of modifications to internal websites or server login messages, or directly to user systems with the replacement of the desktop wallpaper.(Citation: Novetta Blockbuster)(Citation: Varonis) Disturbing or offensive images may be used as a part of [Internal Defacement](https://attack.mitre.org/techniques/T1491/001) in order to cause user discomfort, or to pressure compliance with acc... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1491_002', g.title = 'MITRE T1491.002: External Defacement (impact)', g.reference_id = 'MITRE-T1491.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'An adversary may deface systems external to an organization in an attempt to deliver messaging, intimidate, or otherwise mislead an organization or users. [External Defacement](https://attack.mitre.org/techniques/T1491/002) may ultimately cause users to distrust the systems and to question/discredit the system’s integrity. Externally-facing websites are a common victim of defacement; often targeted by adversary and hacktivist groups in order to push a political message or spread propaganda.(Citation: FireEye Cyber Threats to Media Industries)(Citation: K... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491_002'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1491_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1495'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1495', g.title = 'MITRE T1495: Firmware Corruption (impact)', g.reference_id = 'MITRE-T1495', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may overwrite or corrupt the flash memory contents of system BIOS or other firmware in devices attached to a system in order to render them inoperable or unable to boot, thus denying the availability to use the devices and/or the system.(Citation: Symantec Chernobyl W95.CIH) Firmware is software that is loaded and executed from non-volatile memory on hardware devices in order to initialize and manage device functionality. These devices may include the motherboard, hard drive, or video cards.  In general, adversaries may manipulate, overwrite,... Official MITRE Mitigations: M1026 (Privileged Account Management), M1046 (Boot Integrity), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1495'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1495'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1496', g.title = 'MITRE T1496: Resource Hijacking (impact)', g.reference_id = 'MITRE-T1496', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage the resources of co-opted systems to complete resource-intensive tasks, which may impact system and/or hosted service availability.   Resource hijacking may take a number of different forms. For example, adversaries may:  * Leverage compute resources in order to mine cryptocurrency * Sell network bandwidth to proxy networks * Generate SMS traffic for profit * Abuse cloud-based messaging services to send large quantities of spam messages  In some cases, adversaries may leverage multiple types of Resource Hijacking at once.(Citatio...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1496_001', g.title = 'MITRE T1496.001: Compute Hijacking (impact)', g.reference_id = 'MITRE-T1496.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage the compute resources of co-opted systems to complete resource-intensive tasks, which may impact system and/or hosted service availability.   One common purpose for [Compute Hijacking](https://attack.mitre.org/techniques/T1496/001) is to validate transactions of cryptocurrency networks and earn virtual currency. Adversaries may consume enough system resources to negatively impact and/or cause affected machines to become unresponsive.(Citation: Kaspersky Lazarus Under The Hood Blog 2017) Servers and cloud-based systems are common ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1496_002', g.title = 'MITRE T1496.002: Bandwidth Hijacking (impact)', g.reference_id = 'MITRE-T1496.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage the network bandwidth resources of co-opted systems to complete resource-intensive tasks, which may impact system and/or hosted service availability.   Adversaries may also use malware that leverages a system\'s network bandwidth as part of a botnet in order to facilitate [Network Denial of Service](https://attack.mitre.org/techniques/T1498) campaigns and/or to seed malicious torrents.(Citation: GoBotKR) Alternatively, they may engage in proxyjacking by selling use of the victims\' network bandwidth and IP address to proxyware serv...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_002'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1496_003', g.title = 'MITRE T1496.003: SMS Pumping (impact)', g.reference_id = 'MITRE-T1496.003', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage messaging services for SMS pumping, which may impact system and/or hosted service availability.(Citation: Twilio SMS Pumping) SMS pumping is a type of telecommunications fraud whereby a threat actor first obtains a set of phone numbers from a telecommunications provider, then leverages a victim’s messaging infrastructure to send large amounts of SMS messages to numbers in that set. By generating SMS traffic to their phone number set, a threat actor may earn payments from the telecommunications provider.(Citation: Twilio SMS Pumpi... Official MITRE Mitigations: M1013 (Application Developer Guidance).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_003'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1496_004', g.title = 'MITRE T1496.004: Cloud Service Hijacking (impact)', g.reference_id = 'MITRE-T1496.004', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may leverage compromised software-as-a-service (SaaS) applications to complete resource-intensive tasks, which may impact hosted service availability.   For example, adversaries may leverage email and messaging services, such as AWS Simple Email Service (SES), AWS Simple Notification Service (SNS), SendGrid, and Twilio, in order to send large quantities of spam / [Phishing](https://attack.mitre.org/techniques/T1566) emails and SMS messages.(Citation: Invictus IR DangerDev 2024)(Citation: Permiso SES Abuse 2023)(Citation: SentinelLabs SNS Send...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_004'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1496_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1497', g.title = 'MITRE T1497: Virtualization/Sandbox Evasion (stealth, discovery)', g.reference_id = 'MITRE-T1497', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various means to detect and avoid virtualization and analysis environments. This may include changing behaviors based on the results of checks for the presence of artifacts indicative of a virtual machine environment (VME) or sandbox. If the adversary detects a VME, they may alter their malware to disengage from the victim or conceal the core functions of the implant. They may also search for VME artifacts before dropping secondary or additional payloads. Adversaries may use the information learned from [Virtualization/Sandbox Evas...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1497_001', g.title = 'MITRE T1497.001: System Checks (stealth, discovery)', g.reference_id = 'MITRE-T1497.001', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various system checks to detect and avoid virtualization and analysis environments. This may include changing behaviors based on the results of checks for the presence of artifacts indicative of a virtual machine environment (VME) or sandbox. If the adversary detects a VME, they may alter their malware to disengage from the victim or conceal the core functions of the implant. They may also search for VME artifacts before dropping secondary or additional payloads. Adversaries may use the information learned from [Virtualization/Sand...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1497_002', g.title = 'MITRE T1497.002: User Activity Based Checks (stealth, discovery)', g.reference_id = 'MITRE-T1497.002', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various user activity checks to detect and avoid virtualization and analysis environments. This may include changing behaviors based on the results of checks for the presence of artifacts indicative of a virtual machine environment (VME) or sandbox. If the adversary detects a VME, they may alter their malware to disengage from the victim or conceal the core functions of the implant. They may also search for VME artifacts before dropping secondary or additional payloads. Adversaries may use the information learned from [Virtualizati...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1497_003', g.title = 'MITRE T1497.003: Time Based Checks (stealth, discovery)', g.reference_id = 'MITRE-T1497.003', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various time-based methods to detect virtualization and analysis environments, particularly those that attempt to manipulate time mechanisms to simulate longer elapses of time. This may include enumerating time-based properties, such as uptime or the system clock.   Adversaries may use calls like `GetTickCount` and `GetSystemTimeAsFileTime` to discover if they are operating within a virtual machine or sandbox, or may be able to identify a sandbox accelerating time by sampling and calculating the expected value for an environment\'s ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1497_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1498', g.title = 'MITRE T1498: Network Denial of Service (impact)', g.reference_id = 'MITRE-T1498', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may perform Network Denial of Service (DoS) attacks to degrade or block the availability of targeted resources to users. Network DoS can be performed by exhausting the network bandwidth services rely on. Example resources include specific websites, email services, DNS, and web-based applications. Adversaries have been observed conducting network DoS attacks for political purposes(Citation: FireEye OpPoisonedHandover February 2016) and to support other malicious activities, including distraction(Citation: FSISAC FraudNetDoS September 2012), ha... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1498_001', g.title = 'MITRE T1498.001: Direct Network Flood (impact)', g.reference_id = 'MITRE-T1498.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may attempt to cause a denial of service (DoS) by directly sending a high-volume of network traffic to a target. This DoS attack may also reduce the availability and functionality of the targeted system(s) and network. [Direct Network Flood](https://attack.mitre.org/techniques/T1498/001)s are when one or more systems are used to send a high-volume of network packets towards the targeted service\'s network. Almost any network protocol may be used for flooding. Stateless protocols such as UDP or ICMP are commonly used but stateful protocols such... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1498_002', g.title = 'MITRE T1498.002: Reflection Amplification (impact)', g.reference_id = 'MITRE-T1498.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may attempt to cause a denial of service (DoS) by reflecting a high-volume of network traffic to a target. This type of Network DoS takes advantage of a third-party server intermediary that hosts and will respond to a given spoofed source IP address. This third-party server is commonly termed a reflector. An adversary accomplishes a reflection attack by sending packets to reflectors with the spoofed address of the victim. Similar to Direct Network Floods, more than one system may be used to conduct the attack, or a botnet may be used. Likewis... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498_002'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1498_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1499', g.title = 'MITRE T1499: Endpoint Denial of Service (impact)', g.reference_id = 'MITRE-T1499', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may perform Endpoint Denial of Service (DoS) attacks to degrade or block the availability of services to users. Endpoint DoS can be performed by exhausting the system resources those services are hosted on or exploiting the system to cause a persistent crash condition. Example services include websites, email services, DNS, and web-based applications. Adversaries have been observed conducting DoS attacks for political purposes(Citation: FireEye OpPoisonedHandover February 2016) and to support other malicious activities, including distraction(... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1499_001', g.title = 'MITRE T1499.001: OS Exhaustion Flood (impact)', g.reference_id = 'MITRE-T1499.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may launch a denial of service (DoS) attack targeting an endpoint\'s operating system (OS). A system\'s OS is responsible for managing the finite resources as well as preventing the entire system from being overwhelmed by excessive demands on its capacity. These attacks do not need to exhaust the actual resources on a system; the attacks may simply exhaust the limits and available resources that an OS self-imposes.  Different ways to achieve this exist, including TCP state-exhaustion attacks such as SYN floods and ACK floods.(Citation: Arbor An... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1499_002', g.title = 'MITRE T1499.002: Service Exhaustion Flood (impact)', g.reference_id = 'MITRE-T1499.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may target the different network services provided by systems to conduct a denial of service (DoS). Adversaries often target the availability of DNS and web services; however, others have been targeted as well.(Citation: Arbor AnnualDoSreport Jan 2018) Web server software can be attacked through a variety of means, some of which apply generally while others are specific to the software being used to provide the service.  One example of this type of attack is known as a simple HTTP flood, where an adversary sends a large number of HTTP request... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_002'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1499_003', g.title = 'MITRE T1499.003: Application Exhaustion Flood (impact)', g.reference_id = 'MITRE-T1499.003', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may target resource intensive features of applications to cause a denial of service (DoS), denying availability to those applications. For example, specific features in web applications may be highly resource intensive. Repeated requests to those features may be able to exhaust system resources and deny access to the application or the server itself.(Citation: Arbor AnnualDoSreport Jan 2018) Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_003'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1499_004', g.title = 'MITRE T1499.004: Application or System Exploitation (impact)', g.reference_id = 'MITRE-T1499.004', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may exploit software vulnerabilities that can cause an application or system to crash and deny availability to users.(Citation: Sucuri BIND9 August 2015) Some systems may automatically restart critical applications and services when crashes occur, but they can likely be re-exploited to cause a persistent denial of service (DoS) condition.  Adversaries may exploit known or zero-day vulnerabilities to crash applications and/or systems, which may also lead to dependent applications and/or systems to be in a DoS condition. Crashed or restarted ap... Official MITRE Mitigations: M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_004'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1499_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1518', g.title = 'MITRE T1518: Software Discovery (discovery)', g.reference_id = 'MITRE-T1518', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of software and software versions that are installed on a system or in a cloud environment. Adversaries may use the information from [Software Discovery](https://attack.mitre.org/techniques/T1518) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Such software may be deployed widely across the environment for configuration management or security reasons, such as [Software Deployment Tools](https://attack.mitre...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1518_001', g.title = 'MITRE T1518.001: Security Software Discovery (discovery)', g.reference_id = 'MITRE-T1518.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of security software, configurations, defensive tools, and sensors that are installed on a system or in a cloud environment. This may include things such as cloud monitoring agents and anti-virus. Adversaries may use the information from [Security Software Discovery](https://attack.mitre.org/techniques/T1518/001) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Example commands that can be used to obtain secu...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1518_002', g.title = 'MITRE T1518.002: Backup Software Discovery (discovery)', g.reference_id = 'MITRE-T1518.002', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to get a listing of backup software or configurations that are installed on a system. Adversaries may use this information to shape follow-on behaviors, such as [Data Destruction](https://attack.mitre.org/techniques/T1485), [Inhibit System Recovery](https://attack.mitre.org/techniques/T1490), or [Data Encrypted for Impact](https://attack.mitre.org/techniques/T1486).    Commands that can be used to obtain security software information are [netsh](https://attack.mitre.org/software/S0108), `reg query` with [Reg](https://attack.mitre....', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1518_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1526'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1526', g.title = 'MITRE T1526: Cloud Service Discovery (discovery)', g.reference_id = 'MITRE-T1526', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to enumerate the cloud services running on a system after gaining access. These methods can differ from platform-as-a-service (PaaS), to infrastructure-as-a-service (IaaS), or software-as-a-service (SaaS). Many services exist throughout the various cloud providers and can include Continuous Integration and Continuous Delivery (CI/CD), Lambda Functions, Entra ID, etc. They may also include security services, such as AWS GuardDuty and Microsoft Defender for Cloud, and logging services, such as AWS CloudTrail and Google Cloud Audit ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1526'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1526'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1528'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1528', g.title = 'MITRE T1528: Steal Application Access Token (credential-access)', g.reference_id = 'MITRE-T1528', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries can steal application access tokens as a means of acquiring credentials to access remote systems and resources.  Application access tokens are used to make authorized API requests on behalf of a user or service and are commonly used as a way to access resources in cloud and container-based applications and software-as-a-service (SaaS).(Citation: Auth0 - Why You Should Always Use Access Tokens to Secure APIs Sept 2019)  Adversaries who steal account API tokens in cloud and containerized environments may be able to access data and perform actio... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1528'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1528'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1529'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1529', g.title = 'MITRE T1529: System Shutdown/Reboot (impact)', g.reference_id = 'MITRE-T1529', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may shut down/reboot systems to interrupt access to, or aid in the destruction of, those systems. Operating systems may contain commands to initiate a shutdown/reboot of a machine or network device. In some cases, these commands may also be used to initiate a shutdown/reboot of a remote computer or network device via [Network Device CLI](https://attack.mitre.org/techniques/T1059/008) (e.g. <code>reload</code>).(Citation: Microsoft Shutdown Oct 2017)(Citation: alert_TA18_106A) They may also include shutdown/reboot of a virtual machine via hype...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1529'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1529'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1531'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1531', g.title = 'MITRE T1531: Account Access Removal (impact)', g.reference_id = 'MITRE-T1531', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may interrupt availability of system and network resources by inhibiting access to accounts utilized by legitimate users. Accounts may be deleted, locked, or manipulated (ex: changed credentials, revoked permissions for SaaS platforms such as Sharepoint) to remove access to accounts.(Citation: Obsidian Security SaaS Ransomware June 2023) Adversaries may also subsequently log off and/or perform a [System Shutdown/Reboot](https://attack.mitre.org/techniques/T1529) to set malicious changes into place.(Citation: CarbonBlack LockerGoga 2019)(Citat...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1531'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1531'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1537'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1537', g.title = 'MITRE T1537: Transfer Data to Cloud Account (exfiltration)', g.reference_id = 'MITRE-T1537', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data by transferring the data, including through sharing/syncing and creating backups of cloud environments, to another cloud account they control on the same service.  A defender who is monitoring for large transfers to outside the cloud environment through normal file transfers or over command and control channels may not be watching for data transfers to another account within the same cloud provider. Such transfers may utilize existing cloud provider APIs and the internal address space of the cloud provider to blend into no... Official MITRE Mitigations: M1018 (User Account Management), M1037 (Filter Network Traffic), M1054 (Software Configuration), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1537'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1537'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1538'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1538', g.title = 'MITRE T1538: Cloud Service Dashboard (discovery)', g.reference_id = 'MITRE-T1538', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may use a cloud service dashboard GUI with stolen credentials to gain useful information from an operational cloud environment, such as specific services, resources, and features. For example, the GCP Command Center can be used to view all assets, review findings of potential security risks, and run additional queries, such as finding public IP addresses and open ports.(Citation: Google Command Center Dashboard)  Depending on the configuration of the environment, an adversary may be able to enumerate more information via the graphical dashbo... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1538'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1538'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1539'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1539', g.title = 'MITRE T1539: Steal Web Session Cookie (credential-access)', g.reference_id = 'MITRE-T1539', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'An adversary may steal web application or service session cookies and use them to gain access to web applications or Internet services as an authenticated user without needing credentials. Web applications and services often use session cookies as an authentication token after a user has authenticated to a website.  Cookies are often valid for an extended period of time, even if the web application is not actively used. Cookies can be found on disk, in the process memory of the browser, and in network traffic to remote systems. Additionally, other applic... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1032 (Multi-factor Authentication), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1539'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1539'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552', g.title = 'MITRE T1552: Unsecured Credentials (credential-access)', g.reference_id = 'MITRE-T1552', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search compromised systems to find and obtain insecurely stored credentials. These credentials can be stored and/or misplaced in many locations on a system, including plaintext files (e.g. [Shell History](https://attack.mitre.org/techniques/T1552/003)), operating system or application-specific repositories (e.g. [Credentials in Registry](https://attack.mitre.org/techniques/T1552/002)),  or other specialized files/artifacts (e.g. [Private Keys](https://attack.mitre.org/techniques/T1552/004)).(Citation: Brining MimiKatz to Unix) Official MITRE Mitigations: M1015 (Active Directory Configuration), M1017 (User Training), M1022 (Restrict File and Directory Permissions), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_001', g.title = 'MITRE T1552.001: Credentials In Files (credential-access)', g.reference_id = 'MITRE-T1552.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search local file systems and remote file shares for files containing insecurely stored credentials. These can be files created by users to store their own credentials, shared credential stores for a group of individuals, configuration files containing passwords for a system or service, or source code/binary files containing embedded passwords.  It is possible to extract passwords from backups or saved virtual machines through [OS Credential Dumping](https://attack.mitre.org/techniques/T1003).(Citation: CG 2014) Passwords may also be obta... Official MITRE Mitigations: M1017 (User Training), M1022 (Restrict File and Directory Permissions), M1027 (Password Policies), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_002', g.title = 'MITRE T1552.002: Credentials in Registry (credential-access)', g.reference_id = 'MITRE-T1552.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search the Registry on compromised systems for insecurely stored credentials. The Windows Registry stores configuration information that can be used by the system or other programs. Adversaries may query the Registry looking for credentials and passwords that have been stored for use by other programs or services. Sometimes these credentials are used for automatic logons.  Example commands to find Registry keys related to password information:(Citation: Pentestlab Stored Credentials)  * Local Machine Hive: <code>reg query HKLM /f password... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_003', g.title = 'MITRE T1552.003: Shell History (credential-access)', g.reference_id = 'MITRE-T1552.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search the command history on compromised systems for insecurely stored credentials.  On Linux and macOS systems, shells such as Bash and Zsh keep track of the commands users type on the command-line with the "history" utility. Once a user logs out, the history is flushed to the user\'s history file. For each user, this file resides at the same location: for example, `~/.bash_history` or `~/.zsh_history`. Typically, these files keep track of the user\'s last 1000 commands.  On Windows, PowerShell has both a command history that is wiped aft... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_004', g.title = 'MITRE T1552.004: Private Keys (credential-access)', g.reference_id = 'MITRE-T1552.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search for private key certificate files on compromised systems for insecurely stored credentials. Private cryptographic keys and certificates are used for authentication, encryption/decryption, and digital signatures.(Citation: Wikipedia Public Key Crypto) Common key and certificate file extensions include: .key, .pgp, .gpg, .ppk, .p12, .pem, .pfx, .cer, .p7b, .asc.   Adversaries may also look in common key directories, such as <code>~/.ssh</code> for SSH keys on * nix-based systems or <code>C:&#92;Users&#92;(username)&#92;.ssh&#92;</cod... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1027 (Password Policies), M1041 (Encrypt Sensitive Information), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_005', g.title = 'MITRE T1552.005: Cloud Instance Metadata API (credential-access)', g.reference_id = 'MITRE-T1552.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to access the Cloud Instance Metadata API to collect credentials and other sensitive data.  Most cloud service providers support a Cloud Instance Metadata API which is a service provided to running virtual instances that allows applications to access information about the running virtual instance. Available information generally includes name, security group, and additional metadata including sensitive data such as credentials and UserData scripts that may contain additional secrets. The Instance Metadata API is provided as a conv... Official MITRE Mitigations: M1035 (Limit Access to Resource Over Network), M1037 (Filter Network Traffic), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_005'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_006'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_006', g.title = 'MITRE T1552.006: Group Policy Preferences (credential-access)', g.reference_id = 'MITRE-T1552.006', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to find unsecured credentials in Group Policy Preferences (GPP). GPP are tools that allow administrators to create domain policies with embedded credentials. These policies allow administrators to set local accounts.(Citation: Microsoft GPP 2016)  These group policies are stored in SYSVOL on a domain controller. This means that any domain user can view the SYSVOL share and decrypt the password (using the AES key that has been made public).(Citation: Microsoft GPP Key)  The following tools and scripts can be used to gather and decr... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1047 (Audit), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_006'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_006'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_007'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_007', g.title = 'MITRE T1552.007: Container API (credential-access)', g.reference_id = 'MITRE-T1552.007', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may gather credentials via APIs within a containers environment. APIs in these environments, such as the Docker API and Kubernetes APIs, allow a user to remotely manage their container resources and cluster components.(Citation: Docker API)(Citation: Kubernetes API)  An adversary may access the Docker API to collect logs that contain credentials to cloud, container, and various other resources in the environment.(Citation: Unit 42 Unsecured Docker Daemons) An adversary with sufficient permissions, such as via a pod\'s service account, may also... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_007'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_007'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_008'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1552_008', g.title = 'MITRE T1552.008: Chat Messages (credential-access)', g.reference_id = 'MITRE-T1552.008', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may directly collect unsecured credentials stored or passed through user communication services. Credentials may be sent and stored in user chat communication applications such as email, chat services like Slack or Teams, collaboration tools like Jira or Trello, and any other services that support user communication. Users may share various forms of credentials (such as usernames and passwords, API keys, or authentication tokens) on private or public corporate internal communications channels.  Rather than accessing the stored chat logs (i.e.... Official MITRE Mitigations: M1017 (User Training), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_008'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1552_008'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555', g.title = 'MITRE T1555: Credentials from Password Stores (credential-access)', g.reference_id = 'MITRE-T1555', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may search for common password storage locations to obtain user credentials.(Citation: F-Secure The Dukes) Passwords are stored in several places on a system, depending on the operating system or application holding the credentials. There are also specific applications and services that store passwords to make them easier for users to manage and maintain, such as password managers and cloud secrets vaults. Once credentials are obtained, they can be used to perform lateral movement and access restricted information. Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555_001', g.title = 'MITRE T1555.001: Keychain (credential-access)', g.reference_id = 'MITRE-T1555.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from Keychain. Keychain (or Keychain Services) is the macOS credential management system that stores account names, passwords, private keys, certificates, sensitive application data, payment data, and secure notes. There are three types of Keychains: Login Keychain, System Keychain, and Local Items (iCloud) Keychain. The default Keychain is the Login Keychain, which stores user passwords and information. The System Keychain stores items accessed by the operating system, such as items shared among users on a host. The L... Official MITRE Mitigations: M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555_002', g.title = 'MITRE T1555.002: Securityd Memory (credential-access)', g.reference_id = 'MITRE-T1555.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'An adversary with root access may gather credentials by reading `securityd`’s memory. `securityd` is a service/daemon responsible for implementing security protocols such as encryption and authorization.(Citation: Apple Dev SecurityD) A privileged adversary may be able to scan through `securityd`\'s memory to find the correct sequence of keys to decrypt the user’s logon keychain. This may provide the adversary with various plaintext passwords, such as those for users, WiFi, mail, browsers, certificates, secure notes, etc.(Citation: OS X Keychain)(Citation...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555_003', g.title = 'MITRE T1555.003: Credentials from Web Browsers (credential-access)', g.reference_id = 'MITRE-T1555.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from web browsers by reading files specific to the target browser.(Citation: Talos Olympic Destroyer 2018) Web browsers commonly save credentials such as website usernames and passwords so that they do not need to be entered manually in the future. Web browsers typically store the credentials in an encrypted format within a credential store; however, methods exist to extract plaintext credentials from web browsers.  For example, on Windows systems, encrypted credentials may be obtained from Google Chrome by reading a d... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555_004', g.title = 'MITRE T1555.004: Windows Credential Manager (credential-access)', g.reference_id = 'MITRE-T1555.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from the Windows Credential Manager. The Credential Manager stores credentials for signing into websites, applications, and/or devices that request authentication through NTLM or Kerberos in Credential Lockers (previously known as Windows Vaults).(Citation: Microsoft Credential Manager store)(Citation: Microsoft Credential Locker)  The Windows Credential Manager separates website credentials from application or network credentials in two lockers. As part of [Credentials from Web Browsers](https://attack.mitre.org/techn... Official MITRE Mitigations: M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555_005', g.title = 'MITRE T1555.005: Password Managers (credential-access)', g.reference_id = 'MITRE-T1555.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire user credentials from third-party password managers.(Citation: ise Password Manager February 2019) Password managers are applications designed to store user credentials, normally in an encrypted database. Credentials are typically accessible after a user provides a master password that unlocks the database. After the database is unlocked, these credentials may be copied to memory. These databases can be stored as files on disk.(Citation: ise Password Manager February 2019)  Adversaries may acquire user credentials from password ma... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1027 (Password Policies), M1051 (Update Software).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_005'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_006'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1555_006', g.title = 'MITRE T1555.006: Cloud Secrets Management Stores (credential-access)', g.reference_id = 'MITRE-T1555.006', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may acquire credentials from cloud-native secret management solutions such as AWS Secrets Manager, GCP Secret Manager, Azure Key Vault, and Terraform Vault.    Secrets managers support the secure centralized management of passwords, API keys, and other credential material. Where secrets managers are in use, cloud services can dynamically acquire credentials via API requests rather than accessing secrets insecurely stored in plain text files or environment variables.    If an adversary is able to gain sufficient privileges in a cloud environme... Official MITRE Mitigations: M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_006'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1555_006'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556', g.title = 'MITRE T1556: Modify Authentication Process (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may modify authentication mechanisms and processes to access user credentials or enable otherwise unwarranted access to accounts. The authentication process is handled by mechanisms, such as the Local Security Authentication Server (LSASS) process and the Security Accounts Manager (SAM) on Windows, pluggable authentication modules (PAM) on Unix-based systems, and authorization plugins on MacOS systems, responsible for gathering, storing, and validating credentials. By modifying an authentication process, an adversary may be able to authentica... Official MITRE Mitigations: M1018 (User Account Management), M1022 (Restrict File and Directory Permissions), M1024 (Restrict Registry Permissions), M1025 (Privileged Process Integrity).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_001', g.title = 'MITRE T1556.001: Domain Controller Authentication (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.001', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may patch the authentication process on a domain controller to bypass the typical authentication mechanisms and enable access to accounts.   Malware may be used to inject false credentials into the authentication process on a domain controller with the intent of creating a backdoor used to access any user’s account and/or credentials (ex: [Skeleton Key](https://attack.mitre.org/software/S0007)). Skeleton key works through a patch on an enterprise domain controller authentication process (LSASS) with credentials that adversaries may use to byp... Official MITRE Mitigations: M1017 (User Training), M1025 (Privileged Process Integrity), M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_002', g.title = 'MITRE T1556.002: Password Filter DLL (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.002', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may register malicious password filter dynamic link libraries (DLLs) into the authentication process to acquire user credentials as they are validated.   Windows password filters are password policy enforcement mechanisms for both domain and local accounts. Filters are implemented as DLLs containing a method to validate potential passwords against password policies. Filter DLLs can be positioned on local computers for local accounts and/or domain controllers for domain accounts. Before registering new passwords in the Security Accounts Manage... Official MITRE Mitigations: M1028 (Operating System Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_003', g.title = 'MITRE T1556.003: Pluggable Authentication Modules (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.003', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may modify pluggable authentication modules (PAM) to access user credentials or enable otherwise unwarranted access to accounts. PAM is a modular system of configuration files, libraries, and executable files which guide authentication for many services. The most common authentication module is <code>pam_unix.so</code>, which retrieves, sets, and verifies account authentication information in <code>/etc/passwd</code> and <code>/etc/shadow</code>.(Citation: Apple PAM)(Citation: Man Pam_Unix)(Citation: Red Hat PAM)  Adversaries may modify compo... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_004', g.title = 'MITRE T1556.004: Network Device Authentication (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.004', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may use [Patch System Image](https://attack.mitre.org/techniques/T1601/001) to hard code a password in the operating system, thus bypassing of native authentication mechanisms for local accounts on network devices.  [Modify System Image](https://attack.mitre.org/techniques/T1601) may include implanted code to the operating system for network devices to provide access for adversaries using a specific password.  The modification includes a specific password which is implanted in the operating system image via the patch.  Upon authentication att... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_005', g.title = 'MITRE T1556.005: Reversible Encryption (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.005', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'An adversary may abuse Active Directory authentication encryption properties to gain access to credentials on Windows systems. The <code>AllowReversiblePasswordEncryption</code> property specifies whether reversible password encryption for an account is enabled or disabled. By default this property is disabled (instead storing user credentials as the output of one-way hashing functions) and should not be enabled unless legacy or other software require it.(Citation: store_pwd_rev_enc)  If the property is enabled and/or a user changes their password after ... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_005'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_006'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_006', g.title = 'MITRE T1556.006: Multi-Factor Authentication (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.006', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may disable or modify multi-factor authentication (MFA) mechanisms to enable persistent access to compromised accounts.  Once adversaries have gained access to a network by either compromising an account lacking MFA or by employing an MFA bypass method such as [Multi-Factor Authentication Request Generation](https://attack.mitre.org/techniques/T1621), adversaries may leverage their access to modify or completely disable MFA defenses. This can be accomplished by abusing legitimate features, such as excluding users from Azure AD Conditional Acc... Official MITRE Mitigations: M1018 (User Account Management), M1032 (Multi-factor Authentication), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_006'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_006'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_007'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_007', g.title = 'MITRE T1556.007: Hybrid Identity (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.007', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may patch, modify, or otherwise backdoor cloud authentication processes that are tied to on-premises user identities in order to bypass typical authentication mechanisms, access credentials, and enable persistent access to accounts.    Many organizations maintain hybrid user and device identities that are shared between on-premises and cloud-based environments. These can be maintained in a number of ways. For example, Microsoft Entra ID includes three options for synchronizing identities between Active Directory and Entra ID(Citation: Azure A... Official MITRE Mitigations: M1026 (Privileged Account Management), M1032 (Multi-factor Authentication), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_007'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_007'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_008'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_008', g.title = 'MITRE T1556.008: Network Provider DLL (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.008', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may register malicious network provider dynamic link libraries (DLLs) to capture cleartext user credentials during the authentication process. Network provider DLLs allow Windows to interface with specific network protocols and can also support add-on credential management functions.(Citation: Network Provider API) During the logon process, Winlogon (the interactive logon module) sends credentials to the local `mpnotify.exe` process via RPC. The `mpnotify.exe` process then shares the credentials in cleartext with registered credential manager... Official MITRE Mitigations: M1024 (Restrict Registry Permissions), M1028 (Operating System Configuration), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_008'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_008'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_009'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1556_009', g.title = 'MITRE T1556.009: Conditional Access Policies (defense-impairment, persistence, credential-access)', g.reference_id = 'MITRE-T1556.009', g.chunk_type = 'narrative', g.phase = 'defense-impairment, persistence, credential-access', g.content = 'Adversaries may disable or modify conditional access policies to enable persistent access to compromised accounts. Conditional access policies are additional verifications used by identity providers and identity and access management systems to determine whether a user should be granted access to a resource.  For example, in Entra ID, Okta, and JumpCloud, users can be denied access to applications based on their IP address, device enrollment status, and use of multi-factor authentication.(Citation: Microsoft Conditional Access)(Citation: JumpCloud Condit... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_009'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1556_009'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1557', g.title = 'MITRE T1557: Adversary-in-the-Middle (credential-access, collection)', g.reference_id = 'MITRE-T1557', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may attempt to position themselves between two or more networked devices using an adversary-in-the-middle (AiTM) technique to support follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040), [Transmitted Data Manipulation](https://attack.mitre.org/techniques/T1565/002), or replay attacks ([Exploitation for Credential Access](https://attack.mitre.org/techniques/T1212)). By abusing features of common networking protocols that can determine the flow of network traffic (e.g. ARP, DNS, LLMNR, etc.), adversaries ma... Official MITRE Mitigations: M1017 (User Training), M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1557_001', g.title = 'MITRE T1557.001: Name Resolution Poisoning and SMB Relay (credential-access, collection)', g.reference_id = 'MITRE-T1557.001', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'By responding to LLMNR/NBT-NS/mDNS network traffic, adversaries may spoof an authoritative source for name resolution to force communication with an adversary controlled system.(Citation: BlackCat ransomware) This activity may be used to collect or relay authentication materials.   Link-Local Multicast Name Resolution (LLMNR) and NetBIOS Name Service (NBT-NS) are Microsoft Windows components that serve as alternate methods of host identification. LLMNR is based upon the Domain Name System (DNS) format and allows hosts on the same local link to perform na... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1557_002', g.title = 'MITRE T1557.002: ARP Cache Poisoning (credential-access, collection)', g.reference_id = 'MITRE-T1557.002', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may poison Address Resolution Protocol (ARP) caches to position themselves between the communication of two or more networked devices. This activity may be used to enable follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040) or [Transmitted Data Manipulation](https://attack.mitre.org/techniques/T1565/002).  The ARP protocol is used to resolve IPv4 addresses to link layer addresses, such as a media access control (MAC) address.(Citation: RFC826 ARP) Devices in a local network segment communicate with each ot... Official MITRE Mitigations: M1017 (User Training), M1031 (Network Intrusion Prevention), M1035 (Limit Access to Resource Over Network), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1557_003', g.title = 'MITRE T1557.003: DHCP Spoofing (credential-access, collection)', g.reference_id = 'MITRE-T1557.003', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may redirect network traffic to adversary-owned systems by spoofing Dynamic Host Configuration Protocol (DHCP) traffic and acting as a malicious DHCP server on the victim network. By achieving the adversary-in-the-middle (AiTM) position, adversaries may collect network communications, including passed credentials, especially those sent over insecure, unencrypted protocols. This may also enable follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040) or [Transmitted Data Manipulation](https://attack.mitre.org/t... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1557_004', g.title = 'MITRE T1557.004: Evil Twin (credential-access, collection)', g.reference_id = 'MITRE-T1557.004', g.chunk_type = 'narrative', g.phase = 'credential-access, collection', g.content = 'Adversaries may host seemingly genuine Wi-Fi access points to deceive users into connecting to malicious networks as a way of supporting follow-on behaviors such as [Network Sniffing](https://attack.mitre.org/techniques/T1040), [Transmitted Data Manipulation](https://attack.mitre.org/techniques/T1565/002), or [Input Capture](https://attack.mitre.org/techniques/T1056).(Citation: Australia ‘Evil Twin’)  By using a Service Set Identifier (SSID) of a legitimate Wi-Fi network, fraudulent Wi-Fi access points may trick devices or users into connecting to malici... Official MITRE Mitigations: M1017 (User Training), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1557_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1558', g.title = 'MITRE T1558: Steal or Forge Kerberos Tickets (credential-access)', g.reference_id = 'MITRE-T1558', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to subvert Kerberos authentication by stealing or forging Kerberos tickets to enable [Pass the Ticket](https://attack.mitre.org/techniques/T1550/003). Kerberos is an authentication protocol widely used in modern Windows domain environments. In Kerberos environments, referred to as “realms”, there are three basic participants: client, service, and Key Distribution Center (KDC).(Citation: ADSecurity Kerberos Ring Decoder) Clients request access to a service and through the exchange of Kerberos tickets, originating from KDC, they are... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1558_001', g.title = 'MITRE T1558.001: Golden Ticket (credential-access)', g.reference_id = 'MITRE-T1558.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries who have the KRBTGT account password hash may forge Kerberos ticket-granting tickets (TGT), also known as a golden ticket.(Citation: AdSecurity Kerberos GT Aug 2015) Golden tickets enable adversaries to generate authentication material for any account in Active Directory.(Citation: CERT-EU Golden Ticket Protection)   Using a golden ticket, adversaries are then able to request ticket granting service (TGS) tickets, which enable access to specific resources. Golden tickets require adversaries to interact with the Key Distribution Center (KDC) i... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1026 (Privileged Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1558_002', g.title = 'MITRE T1558.002: Silver Ticket (credential-access)', g.reference_id = 'MITRE-T1558.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries who have the password hash of a target service account (e.g. SharePoint, MSSQL) may forge Kerberos ticket granting service (TGS) tickets, also known as silver tickets. Kerberos TGS tickets are also known as service tickets.(Citation: ADSecurity Silver Tickets)  Silver tickets are more limited in scope than golden tickets in that they only enable adversaries to access a particular resource (e.g. MSSQL) and the system that hosts the resource; however, unlike golden tickets, adversaries with the ability to forge silver tickets are able to create... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1558_003', g.title = 'MITRE T1558.003: Kerberoasting (credential-access)', g.reference_id = 'MITRE-T1558.003', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may abuse a valid Kerberos ticket-granting ticket (TGT) or sniff network traffic to obtain a ticket-granting service (TGS) ticket that may be vulnerable to [Brute Force](https://attack.mitre.org/techniques/T1110).(Citation: Empire InvokeKerberoast Oct 2016)(Citation: AdSecurity Cracking Kerberos Dec 2015)   Service principal names (SPNs) are used to uniquely identify each instance of a Windows service. To enable authentication, Kerberos requires that SPNs be associated with at least one service logon account (an account specifically tasked wi... Official MITRE Mitigations: M1026 (Privileged Account Management), M1027 (Password Policies), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_003'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1558_004', g.title = 'MITRE T1558.004: AS-REP Roasting (credential-access)', g.reference_id = 'MITRE-T1558.004', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may reveal credentials of accounts that have disabled Kerberos preauthentication by [Password Cracking](https://attack.mitre.org/techniques/T1110/002) Kerberos messages.(Citation: Harmj0y Roasting AS-REPs Jan 2017)   Preauthentication offers protection against offline [Password Cracking](https://attack.mitre.org/techniques/T1110/002). When enabled, a user requesting access to a resource initiates communication with the Domain Controller (DC) by sending an Authentication Server Request (AS-REQ) message with a timestamp that is encrypted with t... Official MITRE Mitigations: M1027 (Password Policies), M1041 (Encrypt Sensitive Information), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_004'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1558_005', g.title = 'MITRE T1558.005: Ccache Files (credential-access)', g.reference_id = 'MITRE-T1558.005', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to steal Kerberos tickets stored in credential cache files (or ccache). These files are used for short term storage of a user\'s active session credentials. The ccache file is created upon user authentication and allows for access to multiple services without the user having to re-enter credentials.   The <code>/etc/krb5.conf</code> configuration file and the <code>KRB5CCNAME</code> environment variable are used to set the storage location for ccache entries. On Linux, credentials are typically stored in the `/tmp` directory with a... Official MITRE Mitigations: M1043 (Credential Access Protection), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_005'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1558_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1561', g.title = 'MITRE T1561: Disk Wipe (impact)', g.reference_id = 'MITRE-T1561', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may wipe or corrupt raw disk data on specific systems or in large numbers in a network to interrupt availability to system and network resources. With direct write access to a disk, adversaries may attempt to overwrite portions of disk data. Adversaries may opt to wipe arbitrary portions of disk data and/or wipe disk structures like the master boot record (MBR). A complete wipe of all disk sectors may be attempted.  To maximize impact on the target organization in operations where network-wide availability interruption is the goal, malware us... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1561_001', g.title = 'MITRE T1561.001: Disk Content Wipe (impact)', g.reference_id = 'MITRE-T1561.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may erase the contents of storage devices on specific systems or in large numbers in a network to interrupt availability to system and network resources.  Adversaries may partially or completely overwrite the contents of a storage device rendering the data irrecoverable through the storage interface.(Citation: Novetta Blockbuster)(Citation: Novetta Blockbuster Destructive Malware)(Citation: DOJ Lazarus Sony 2018) Instead of wiping specific disk structures or files, adversaries with destructive intent may wipe arbitrary portions of disk conten... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1561_002', g.title = 'MITRE T1561.002: Disk Structure Wipe (impact)', g.reference_id = 'MITRE-T1561.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may corrupt or wipe the disk data structures on a hard drive necessary to boot a system; targeting specific critical systems or in large numbers in a network to interrupt availability to system and network resources.   Adversaries may attempt to render the system unable to boot by overwriting critical data located in structures such as the master boot record (MBR) or partition table.(Citation: Symantec Shamoon 2012)(Citation: FireEye Shamoon Nov 2016)(Citation: Palo Alto Shamoon Nov 2016)(Citation: Kaspersky StoneDrill 2017)(Citation: Unit 42... Official MITRE Mitigations: M1053 (Data Backup).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561_002'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1561_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1565', g.title = 'MITRE T1565: Data Manipulation (impact)', g.reference_id = 'MITRE-T1565', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may insert, delete, or manipulate data in order to influence external outcomes or hide activity, thus threatening the integrity of the data.(Citation: Sygnia Elephant Beetle Jan 2022) By manipulating data, adversaries may attempt to affect a business process, organizational understanding, or decision making.  The type of modification and the impact it will have depends on the target application and process as well as the goals and objectives of the adversary. For complex systems, an adversary would likely need special expertise and possibly a... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1029 (Remote Data Storage), M1030 (Network Segmentation), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1565_001', g.title = 'MITRE T1565.001: Stored Data Manipulation (impact)', g.reference_id = 'MITRE-T1565.001', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may insert, delete, or manipulate data at rest in order to influence external outcomes or hide activity, thus threatening the integrity of the data.(Citation: FireEye APT38 Oct 2018)(Citation: DOJ Lazarus Sony 2018) By manipulating stored data, adversaries may attempt to affect a business process, organizational understanding, and decision making.  Stored data could include a variety of file formats, such as Office files, databases, stored emails, and custom file formats. The type of modification and the impact it will have depends on the typ... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1029 (Remote Data Storage), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_001'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1565_002', g.title = 'MITRE T1565.002: Transmitted Data Manipulation (impact)', g.reference_id = 'MITRE-T1565.002', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may alter data en route to storage or other systems in order to manipulate external outcomes or hide activity, thus threatening the integrity of the data.(Citation: FireEye APT38 Oct 2018)(Citation: DOJ Lazarus Sony 2018) By manipulating transmitted data, adversaries may attempt to affect a business process, organizational understanding, and decision making.  Manipulation may be possible over a network connection or between system processes where there is an opportunity deploy a tool that will intercept and change information. The type of mod... Official MITRE Mitigations: M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_002'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1565_003', g.title = 'MITRE T1565.003: Runtime Data Manipulation (impact)', g.reference_id = 'MITRE-T1565.003', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may modify systems in order to manipulate the data as it is accessed and displayed to an end user, thus threatening the integrity of the data.(Citation: FireEye APT38 Oct 2018)(Citation: DOJ Lazarus Sony 2018) By manipulating runtime data, adversaries may attempt to affect a business process, organizational understanding, and decision making.  Adversaries may alter application binaries used to display data in order to cause runtime manipulations. Adversaries may also conduct [Change Default File Association](https://attack.mitre.org/technique... Official MITRE Mitigations: M1022 (Restrict File and Directory Permissions), M1030 (Network Segmentation).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_003'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1565_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1566', g.title = 'MITRE T1566: Phishing (initial-access)', g.reference_id = 'MITRE-T1566', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send phishing messages to gain access to victim systems. All forms of phishing are electronically delivered social engineering. Phishing can be targeted, known as spearphishing. In spearphishing, a specific individual, company, or industry will be targeted by the adversary. More generally, adversaries can conduct non-targeted phishing, such as in mass malware spam campaigns.  Adversaries may send victims emails containing malicious attachments or links, typically to execute malicious code on victim systems. Phishing may also be conducted ... Official MITRE Mitigations: M1017 (User Training), M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1566_001', g.title = 'MITRE T1566.001: Spearphishing Attachment (initial-access)', g.reference_id = 'MITRE-T1566.001', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send spearphishing emails with a malicious attachment in an attempt to gain access to victim systems. Spearphishing attachment is a specific variant of spearphishing. Spearphishing attachment is different from other forms of spearphishing in that it employs the use of malware attached to an email. All forms of spearphishing are electronically delivered social engineering targeted at a specific individual, company, or industry. In this scenario, adversaries attach a file to the spearphishing email and usually rely upon [User Execution](htt... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_001'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1566_002', g.title = 'MITRE T1566.002: Spearphishing Link (initial-access)', g.reference_id = 'MITRE-T1566.002', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send spearphishing emails with a malicious link in an attempt to gain access to victim systems. Spearphishing with a link is a specific variant of spearphishing. It is different from other forms of spearphishing in that it employs the use of links to download malware contained in email, instead of attaching malicious files to the email itself, to avoid defenses that may inspect email attachments. Spearphishing may also involve social engineering techniques, such as posing as a trusted source.  All forms of spearphishing are electronically... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_002'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1566_003', g.title = 'MITRE T1566.003: Spearphishing via Service (initial-access)', g.reference_id = 'MITRE-T1566.003', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may send spearphishing messages via third-party services in an attempt to gain access to victim systems. Spearphishing via service is a specific variant of spearphishing. It is different from other forms of spearphishing in that it employs the use of third party services rather than directly via enterprise email channels.   All forms of spearphishing are electronically delivered social engineering targeted at a specific individual, company, or industry. In this scenario, adversaries send messages through various social media services, persona... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1021 (Restrict Web-Based Content), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_003'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1566_004', g.title = 'MITRE T1566.004: Spearphishing Voice (initial-access)', g.reference_id = 'MITRE-T1566.004', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may use voice communications to ultimately gain access to victim systems. Spearphishing voice is a specific variant of spearphishing. It is different from other forms of spearphishing in that it employs the use of manipulating a user into providing access to systems through a phone call or other forms of voice communications. Spearphishing frequently involves social engineering techniques, such as posing as a trusted source (ex: [Impersonation](https://attack.mitre.org/techniques/T1684/001)) and/or creating a sense of urgency or alarm for the... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_004'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1566_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1567', g.title = 'MITRE T1567: Exfiltration Over Web Service (exfiltration)', g.reference_id = 'MITRE-T1567', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may use an existing, legitimate external Web service to exfiltrate data rather than their primary command and control channel. Popular Web services acting as an exfiltration mechanism may give a significant amount of cover due to the likelihood that hosts within a network are already communicating with them prior to compromise. Firewall rules may also already exist to permit traffic to these services.  Web service providers also commonly use SSL/TLS encryption, giving adversaries an added level of protection. Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1567_001', g.title = 'MITRE T1567.001: Exfiltration to Code Repository (exfiltration)', g.reference_id = 'MITRE-T1567.001', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to a code repository rather than over their primary command and control channel. Code repositories are often accessible via an API (ex: https://api.github.com). Access to these APIs is often over HTTPS, which gives the adversary an additional level of protection.  Exfiltration to a code repository can also provide a significant amount of cover to the adversary if it is a popular service already used by hosts within the network. Official MITRE Mitigations: M1021 (Restrict Web-Based Content).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1567_002', g.title = 'MITRE T1567.002: Exfiltration to Cloud Storage (exfiltration)', g.reference_id = 'MITRE-T1567.002', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to a cloud storage service rather than over their primary command and control channel. Cloud storage services allow for the storage, edit, and retrieval of data from a remote cloud storage server over the Internet.  Examples of cloud storage services include Dropbox and Google Docs. Exfiltration to these cloud storage services can provide a significant amount of cover to the adversary if hosts within the network are already communicating with the service. Official MITRE Mitigations: M1021 (Restrict Web-Based Content).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1567_003', g.title = 'MITRE T1567.003: Exfiltration to Text Storage Sites (exfiltration)', g.reference_id = 'MITRE-T1567.003', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to text storage sites instead of their primary command and control channel. Text storage sites, such as <code>pastebin[.]com</code>, are commonly used by developers to share code and other information.    Text storage sites are often used to host malicious code for C2 communication (e.g., [Stage Capabilities](https://attack.mitre.org/techniques/T1608)), but adversaries may also use these sites to exfiltrate collected data. Furthermore, paid features and encryption options may allow adversaries to conceal and store data mor... Official MITRE Mitigations: M1021 (Restrict Web-Based Content).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1567_004', g.title = 'MITRE T1567.004: Exfiltration Over Webhook (exfiltration)', g.reference_id = 'MITRE-T1567.004', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may exfiltrate data to a webhook endpoint rather than over their primary command and control channel. Webhooks are simple mechanisms for allowing a server to push data over HTTP/S to a client without the need for the client to continuously poll the server.(Citation: RedHat Webhooks) Many public and commercial services, such as Discord, Slack, and `webhook.site`, support the creation of webhook endpoints that can be used by other services, such as Github, Jira, or Trello.(Citation: Discord Intro to Webhooks) When changes happen in the linked s... Official MITRE Mitigations: M1057 (Data Loss Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_004'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1567_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1568', g.title = 'MITRE T1568: Dynamic Resolution (command-and-control)', g.reference_id = 'MITRE-T1568', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may dynamically establish connections to command and control infrastructure to evade common detections and remediations. This may be achieved by using malware that shares a common algorithm with the infrastructure the adversary uses to receive the malware\'s communications. These calculations can be used to dynamically adjust parameters such as the domain name, IP address, or port number the malware uses for command and control.  Adversaries may use dynamic resolution for the purpose of [Fallback Channels](https://attack.mitre.org/techniques/T... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1568_001', g.title = 'MITRE T1568.001: Fast Flux DNS (command-and-control)', g.reference_id = 'MITRE-T1568.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may use Fast Flux DNS to hide a command and control channel behind an array of rapidly changing IP addresses linked to a single domain resolution. This technique uses a fully qualified domain name, with multiple IP addresses assigned to it which are swapped with high frequency, using a combination of round robin IP addressing and short Time-To-Live (TTL) for a DNS resource record.(Citation: MehtaFastFluxPt1)(Citation: MehtaFastFluxPt2)(Citation: Fast Flux - Welivesecurity)  The simplest, "single-flux" method, involves registering and de-regis...', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1568_002', g.title = 'MITRE T1568.002: Domain Generation Algorithms (command-and-control)', g.reference_id = 'MITRE-T1568.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may make use of Domain Generation Algorithms (DGAs) to dynamically identify a destination domain for command and control traffic rather than relying on a list of static IP addresses or domains. This has the advantage of making it much harder for defenders to block, track, or take over the command and control channel, as there potentially could be thousands of domains that malware can check for instructions.(Citation: Cybereason Dissecting DGAs)(Citation: Cisco Umbrella DGA)(Citation: Unit 42 DGA Feb 2019)  DGAs can take the form of apparently... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1568_003', g.title = 'MITRE T1568.003: DNS Calculation (command-and-control)', g.reference_id = 'MITRE-T1568.003', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may perform calculations on addresses returned in DNS results to determine which port and IP address to use for command and control, rather than relying on a predetermined port number or the actual returned IP address. An IP and/or port number calculation can be used to bypass egress filtering on a C2 channel.(Citation: Meyers Numbered Panda)  One implementation of [DNS Calculation](https://attack.mitre.org/techniques/T1568/003) is to take the first three octets of an IP address in a DNS response and use those values to calculate the port for...', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_003'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1568_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1571'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1571', g.title = 'MITRE T1571: Non-Standard Port (command-and-control)', g.reference_id = 'MITRE-T1571', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may communicate using a protocol and port pairing that are typically not associated (for example, HTTPS over port 8088(Citation: Symantec Elfin Mar 2019) or port 587(Citation: Fortinet Agent Tesla April 2018) as opposed to the traditional port 443). Adversaries may make changes to the standard port used by a protocol to bypass filtering or muddle analysis/parsing of network data.  Adversaries may also make changes to victim systems to abuse non-standard ports. For example, Registry keys and other configuration settings can be used to modify p... Official MITRE Mitigations: M1030 (Network Segmentation), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1571'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1571'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1572'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1572', g.title = 'MITRE T1572: Protocol Tunneling (command-and-control)', g.reference_id = 'MITRE-T1572', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may tunnel network communications to and from a victim system within a separate protocol to avoid detection/network filtering and/or enable access to otherwise unreachable systems. Tunneling involves explicitly encapsulating a protocol within another. This behavior may conceal malicious traffic by blending in with existing traffic and/or provide an outer layer of encryption (similar to a VPN). Tunneling could also enable routing of network packets that would otherwise not reach their intended destination, such as SMB, RDP, or other traffic th... Official MITRE Mitigations: M1031 (Network Intrusion Prevention), M1037 (Filter Network Traffic).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1572'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1572'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1573', g.title = 'MITRE T1573: Encrypted Channel (command-and-control)', g.reference_id = 'MITRE-T1573', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may employ an encryption algorithm to conceal command and control traffic rather than relying on any inherent protections provided by a communication protocol. Despite the use of a secure algorithm, these implementations may be vulnerable to reverse engineering if secret keys are encoded and/or generated within malware samples/configuration files. Official MITRE Mitigations: M1020 (SSL/TLS Inspection), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1573_001', g.title = 'MITRE T1573.001: Symmetric Cryptography (command-and-control)', g.reference_id = 'MITRE-T1573.001', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may employ a known symmetric encryption algorithm to conceal command and control traffic rather than relying on any inherent protections provided by a communication protocol. Symmetric encryption algorithms use the same key for plaintext encryption and ciphertext decryption. Common symmetric encryption algorithms include AES, DES, 3DES, Blowfish, and RC4.(Citation: Destination Certification)(Citation: Symmetric vs Asymmetric Cryptography) Official MITRE Mitigations: M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573_001'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1573_002', g.title = 'MITRE T1573.002: Asymmetric Cryptography (command-and-control)', g.reference_id = 'MITRE-T1573.002', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may employ a known asymmetric encryption algorithm to conceal command and control traffic rather than relying on any inherent protections provided by a communication protocol. Asymmetric cryptography, also known as public key cryptography, uses a keypair per party: one public that can be freely distributed, and one private. Due to how the keys are generated, the sender encrypts data with the receiver’s public key and the receiver decrypts the data with their private key. This ensures that only the intended recipient can read the encrypted dat... Official MITRE Mitigations: M1020 (SSL/TLS Inspection), M1031 (Network Intrusion Prevention).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573_002'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1573_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1580'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1580', g.title = 'MITRE T1580: Cloud Infrastructure Discovery (discovery)', g.reference_id = 'MITRE-T1580', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to discover infrastructure and resources that are available within an infrastructure-as-a-service (IaaS) environment. This includes compute service resources such as instances, virtual machines, and snapshots as well as resources of other services including the storage and database services.  Cloud providers offer methods such as APIs and commands issued through CLIs to serve information about infrastructure. For example, AWS provides a <code>DescribeInstances</code> API within the Amazon EC2 API that can return information about... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1580'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1580'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1589', g.title = 'MITRE T1589: Gather Victim Identity Information (reconnaissance)', g.reference_id = 'MITRE-T1589', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s identity that can be used during targeting. Information about identities may include a variety of details, including personal data (ex: employee names, email addresses, security question responses, etc.) as well as sensitive details such as credentials or multi-factor authentication (MFA) configurations.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about users could also be en... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1589_001', g.title = 'MITRE T1589.001: Credentials (reconnaissance)', g.reference_id = 'MITRE-T1589.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather credentials that can be used during targeting. Account credentials gathered by adversaries may be those directly associated with the target victim organization or attempt to take advantage of the tendency for users to use the same passwords across personal and business accounts.  Adversaries may gather credentials from potential victims in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Adversaries may also compromise sites then add malicious content designed to co... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1589_002', g.title = 'MITRE T1589.002: Email Addresses (reconnaissance)', g.reference_id = 'MITRE-T1589.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather email addresses that can be used during targeting. Even if internal instances exist, organizations may have public-facing email infrastructure and addresses for employees.  Adversaries may easily gather email addresses, since they may be readily available and exposed via online or other accessible data sets (ex: [Social Media](https://attack.mitre.org/techniques/T1593/001) or [Search Victim-Owned Websites](https://attack.mitre.org/techniques/T1594)).(Citation: HackersArise Email)(Citation: CNET Leaks) Email addresses could also be ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1589_003', g.title = 'MITRE T1589.003: Employee Names (reconnaissance)', g.reference_id = 'MITRE-T1589.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather employee names that can be used during targeting. Employee names can be used to derive email addresses as well as to help guide other reconnaissance efforts and/or craft more-believable lures.  Adversaries may easily gather employee names, since they may be readily available and exposed via online or other accessible data sets (ex: [Social Media](https://attack.mitre.org/techniques/T1593/001) or [Search Victim-Owned Websites](https://attack.mitre.org/techniques/T1594)).(Citation: OPM Leak) Gathering this information may reveal oppo... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1589_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590', g.title = 'MITRE T1590: Gather Victim Network Information (reconnaissance)', g.reference_id = 'MITRE-T1590', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s networks that can be used during targeting. Information about networks may include a variety of details, including administrative data (ex: IP ranges, domain names, etc.) as well as specifics regarding its topology and operations.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) or [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about networks may also be expos... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590_001', g.title = 'MITRE T1590.001: Domain Properties (reconnaissance)', g.reference_id = 'MITRE-T1590.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network domain(s) that can be used during targeting. Information about domains and their properties may include a variety of details, including what domain(s) the victim owns as well as administrative data (ex: name, registrar, etc.) and more directly actionable information such as contacts (email addresses and phone numbers), business addresses, and name servers.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590_002', g.title = 'MITRE T1590.002: DNS (reconnaissance)', g.reference_id = 'MITRE-T1590.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s DNS that can be used during targeting. DNS information may include a variety of details, including registered name servers as well as records that outline addressing for a target’s subdomains, mail servers, and other hosts. DNS MX, TXT, and SPF records may also reveal the use of third party cloud and SaaS providers, such as Office 365, G Suite, Salesforce, or Zendesk.(Citation: Sean Metcalf Twitter DNS Records)  Adversaries may gather this information in various ways, such as querying or otherwise col... Official MITRE Mitigations: M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590_003', g.title = 'MITRE T1590.003: Network Trust Dependencies (reconnaissance)', g.reference_id = 'MITRE-T1590.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network trust dependencies that can be used during targeting. Information about network trusts may include a variety of details, including second or third-party organizations/domains (ex: managed service providers, contractors, etc.) that have connected (and potentially elevated) network access.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about network trusts may also be expo... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590_004', g.title = 'MITRE T1590.004: Network Topology (reconnaissance)', g.reference_id = 'MITRE-T1590.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network topology that can be used during targeting. Information about network topologies may include a variety of details, including the physical and/or logical arrangement of both external-facing and internal network environments. This information may also include specifics regarding network devices (gateways, routers, etc.) and other infrastructure.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_004'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590_005', g.title = 'MITRE T1590.005: IP Addresses (reconnaissance)', g.reference_id = 'MITRE-T1590.005', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather the victim\'s IP addresses that can be used during targeting. Public IP addresses may be allocated to organizations by block, or a range of sequential addresses. Information about assigned IP addresses may include a variety of details, such as which IP addresses are in use. IP addresses may also enable an adversary to derive other details about a victim, such as organizational size, physical location(s), Internet service provider, and where/how their publicly-facing infrastructure is hosted.  Adversaries may gather this information ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_005'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_006'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1590_006', g.title = 'MITRE T1590.006: Network Security Appliances (reconnaissance)', g.reference_id = 'MITRE-T1590.006', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s network security appliances that can be used during targeting. Information about network security appliances may include a variety of details, such as the existence and specifics of deployed firewalls, content filters, and proxies/bastion hosts. Adversaries may also target information about victim network-based intrusion detection systems (NIDS) or other appliances related to defensive cybersecurity operations.  Adversaries may gather this information in various ways, such as direct collection actions... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_006'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1590_006'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1591', g.title = 'MITRE T1591: Gather Victim Org Information (reconnaissance)', g.reference_id = 'MITRE-T1591', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s organization that can be used during targeting. Information about an organization may include a variety of details, including the names of divisions/departments, specifics of business operations, as well as the roles and responsibilities of key employees.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about an organization may also be exposed to adversaries via online or other a... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1591_001', g.title = 'MITRE T1591.001: Determine Physical Locations (reconnaissance)', g.reference_id = 'MITRE-T1591.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather the victim\'s physical location(s) that can be used during targeting. Information about physical locations of a target organization may include a variety of details, including where key resources and infrastructure are housed. Physical locations may also indicate what legal jurisdiction and/or authorities the victim operates within.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Physical locations of a target organization... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1591_002', g.title = 'MITRE T1591.002: Business Relationships (reconnaissance)', g.reference_id = 'MITRE-T1591.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s business relationships that can be used during targeting. Information about an organization’s business relationships may include a variety of details, including second or third-party organizations/domains (ex: managed service providers, contractors, etc.) that have connected (and potentially elevated) network access. This information may also reveal supply chains and shipment paths for the victim’s hardware and software resources.  Adversaries may gather this information in various ways, such as direc... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1591_003', g.title = 'MITRE T1591.003: Identify Business Tempo (reconnaissance)', g.reference_id = 'MITRE-T1591.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s business tempo that can be used during targeting. Information about an organization’s business tempo may include a variety of details, including operational hours/days of the week. This information may also reveal times/dates of purchases and shipments of the victim’s hardware and software resources.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about business tempo may also be... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1591_004', g.title = 'MITRE T1591.004: Identify Roles (reconnaissance)', g.reference_id = 'MITRE-T1591.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about identities and roles within the victim organization that can be used during targeting. Information about business roles may reveal a variety of targetable details, including identifiable information for key personnel as well as what data/resources they have access to.  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about business roles may also be exposed to adversaries via online or other ac... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_004'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1591_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1592', g.title = 'MITRE T1592: Gather Victim Host Information (reconnaissance)', g.reference_id = 'MITRE-T1592', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s hosts that can be used during targeting. Information about hosts may include a variety of details, including administrative data (ex: name, assigned IP, functionality, etc.) as well as specifics regarding its configuration (ex: operating system, language, etc.).  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) or [Phishing for Information](https://attack.mitre.org/techniques/T1598). Adversaries ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1592_001', g.title = 'MITRE T1592.001: Hardware (reconnaissance)', g.reference_id = 'MITRE-T1592.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s host hardware that can be used during targeting. Information about hardware infrastructure may include a variety of details such as types and versions on specific hosts, as well as the presence of additional components that might be indicative of added defensive protections (ex: card/biometric readers, dedicated encryption hardware, etc.).  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) (ex: ho... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1592_002', g.title = 'MITRE T1592.002: Software (reconnaissance)', g.reference_id = 'MITRE-T1592.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s host software that can be used during targeting. Information about installed software may include a variety of details such as types and versions on specific hosts, as well as the presence of additional components that might be indicative of added defensive protections (ex: antivirus, SIEMs, etc.).  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) (ex: listening ports, server banners, user agent ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1592_003', g.title = 'MITRE T1592.003: Firmware (reconnaissance)', g.reference_id = 'MITRE-T1592.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s host firmware that can be used during targeting. Information about host firmware may include a variety of details such as type and versions on specific hosts, which may be used to infer more information about hosts in the environment (ex: configuration, purpose, age/patch level, etc.).  Adversaries may gather this information in various ways, such as direct elicitation via [Phishing for Information](https://attack.mitre.org/techniques/T1598). Information about host firmware may only be exposed to adve... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1592_004', g.title = 'MITRE T1592.004: Client Configurations (reconnaissance)', g.reference_id = 'MITRE-T1592.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may gather information about the victim\'s client configurations that can be used during targeting. Information about client configurations may include a variety of details and settings, including operating system/version, virtualization, architecture (ex: 32 or 64 bit), language, and/or time zone.  Adversaries may gather this information in various ways, such as direct collection actions via [Active Scanning](https://attack.mitre.org/techniques/T1595) (ex: listening ports, server banners, user agent strings) or [Phishing for Information](http... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_004'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1592_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1593', g.title = 'MITRE T1593: Search Open Websites/Domains (reconnaissance)', g.reference_id = 'MITRE-T1593', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search freely available websites and/or domains for information about victims that can be used during targeting. Information about victims may be available in various online sites, such as social media, news sites, or those hosting information about business operations such as hiring or requested/rewarded contracts.(Citation: Cyware Social Media)(Citation: SecurityTrails Google Hacking)(Citation: ExploitDB GoogleHacking)  Adversaries may search in different online sites depending on what information they seek to gather. Information from t... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1593_001', g.title = 'MITRE T1593.001: Social Media (reconnaissance)', g.reference_id = 'MITRE-T1593.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search social media for information about victims that can be used during targeting. Social media sites may contain various information about a victim organization, such as business announcements as well as information about the roles, locations, and interests of staff.  Adversaries may search in different social media sites depending on what information they seek to gather. Threat actors may passively harvest data from these sites, as well as use information gathered to create fake profiles/groups to entice victims into revealing specifi... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1593_002', g.title = 'MITRE T1593.002: Search Engines (reconnaissance)', g.reference_id = 'MITRE-T1593.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may use search engines to collect information about victims that can be used during targeting. Search engine services typically crawl online sites to index content and may provide users with specialized syntax to search for specific keywords or specific types of content (i.e. filetypes).(Citation: SecurityTrails Google Hacking)(Citation: ExploitDB GoogleHacking)  Adversaries may craft various search engine queries depending on what information they seek to gather. Threat actors may use search engines to harvest general information about victi... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1593_003', g.title = 'MITRE T1593.003: Code Repositories (reconnaissance)', g.reference_id = 'MITRE-T1593.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search public code repositories for information about victims that can be used during targeting. Victims may store code in repositories on various third-party websites such as GitHub, GitLab, SourceForge, and BitBucket. Users typically interact with code repositories through a web application or command-line utilities such as git.    Adversaries may search various public code repositories for various information about a victim. Public code repositories can often be a source of various general information about victims, such as commonly us... Official MITRE Mitigations: M1013 (Application Developer Guidance), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1593_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1594'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1594', g.title = 'MITRE T1594: Search Victim-Owned Websites (reconnaissance)', g.reference_id = 'MITRE-T1594', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search websites owned by the victim for information that can be used during targeting. Victim-owned websites may contain a variety of details, including names of departments/divisions, physical locations, and data about key employees such as names, roles, and contact info (ex: [Email Addresses](https://attack.mitre.org/techniques/T1589/002)). These sites may also have details highlighting business operations and relationships.(Citation: Comparitech Leak)  Adversaries may search victim-owned websites to gather actionable information. Infor... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1594'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1594'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1595', g.title = 'MITRE T1595: Active Scanning (reconnaissance)', g.reference_id = 'MITRE-T1595', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may execute active reconnaissance scans to gather information that can be used during targeting. Active scans are those where the adversary probes victim infrastructure via network traffic, as opposed to other forms of reconnaissance that do not involve direct interaction.  Adversaries may perform different forms of active scanning depending on what information they seek to gather. These scans can also be performed in various ways, including using native features of network protocols such as ICMP.(Citation: Botnet Scan)(Citation: OWASP Finger... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1595_001', g.title = 'MITRE T1595.001: Scanning IP Blocks (reconnaissance)', g.reference_id = 'MITRE-T1595.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may scan victim IP blocks to gather information that can be used during targeting. Public IP addresses may be allocated to organizations by block, or a range of sequential addresses.  Adversaries may scan IP blocks in order to [Gather Victim Network Information](https://attack.mitre.org/techniques/T1590), such as which IP addresses are actively in use as well as more detailed information about hosts assigned these addresses. Scans may range from simple pings (ICMP requests and responses) to more nuanced scans that may reveal host software/ver... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1595_002', g.title = 'MITRE T1595.002: Vulnerability Scanning (reconnaissance)', g.reference_id = 'MITRE-T1595.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may scan victims for vulnerabilities that can be used during targeting. Vulnerability scans typically check if the configuration of a target host/application (ex: software and version) potentially aligns with the target of a specific exploit the adversary may seek to use.  These scans may also include more broad attempts to [Gather Victim Host Information](https://attack.mitre.org/techniques/T1592) that can be used to identify more commonly known, exploitable vulnerabilities. Vulnerability scans typically harvest running software and version ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1595_003', g.title = 'MITRE T1595.003: Wordlist Scanning (reconnaissance)', g.reference_id = 'MITRE-T1595.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may iteratively probe infrastructure using brute-forcing and crawling techniques. While this technique employs similar methods to [Brute Force](https://attack.mitre.org/techniques/T1110), its goal is the identification of content and infrastructure rather than the discovery of valid credentials. Wordlists used in these scans may contain generic, commonly used names and file extensions or terms specific to a particular software. Adversaries may also create custom, target-specific wordlists using data gathered from other Reconnaissance techniqu... Official MITRE Mitigations: M1042 (Disable or Remove Feature or Program), M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1595_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1596', g.title = 'MITRE T1596: Search Open Technical Databases (reconnaissance)', g.reference_id = 'MITRE-T1596', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search freely available technical databases for information about victims that can be used during targeting. Information about victims may be available in online databases and repositories, such as registrations of domains/certificates as well as public collections of network data/artifacts gathered from traffic and/or scans.(Citation: WHOIS)(Citation: DNS Dumpster)(Citation: Circl Passive DNS)(Citation: Medium SSL Cert)(Citation: SSLShopper Lookup)(Citation: DigitalShadows CDN)(Citation: Shodan)  Adversaries may search in different open ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1596_001', g.title = 'MITRE T1596.001: DNS/Passive DNS (reconnaissance)', g.reference_id = 'MITRE-T1596.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search DNS data for information about victims that can be used during targeting. DNS information may include a variety of details, including registered name servers as well as records that outline addressing for a target’s subdomains, mail servers, and other hosts.  Adversaries may search DNS data to gather actionable information. Threat actors can query nameservers for a target organization directly, or search through centralized repositories of logged DNS query responses (known as passive DNS).(Citation: DNS Dumpster)(Citation: Circl Pa... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1596_002', g.title = 'MITRE T1596.002: WHOIS (reconnaissance)', g.reference_id = 'MITRE-T1596.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search public WHOIS data for information about victims that can be used during targeting. WHOIS data is stored by regional Internet registries (RIR) responsible for allocating and assigning Internet resources such as domain names. Anyone can query WHOIS servers for information about a registered domain, such as assigned IP blocks, contact information, and DNS nameservers.(Citation: WHOIS)  Adversaries may search WHOIS data to gather actionable information. Threat actors can use online resources or command-line utilities to pillage through... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1596_003', g.title = 'MITRE T1596.003: Digital Certificates (reconnaissance)', g.reference_id = 'MITRE-T1596.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search public digital certificate data for information about victims that can be used during targeting. Digital certificates are issued by a certificate authority (CA) in order to cryptographically verify the origin of signed content. These certificates, such as those used for encrypted web traffic (HTTPS SSL/TLS communications), contain information about the registered organization such as name and location.  Adversaries may search digital certificate data to gather actionable information. Threat actors can use online resources and looku... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1596_004', g.title = 'MITRE T1596.004: CDNs (reconnaissance)', g.reference_id = 'MITRE-T1596.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search content delivery network (CDN) data about victims that can be used during targeting. CDNs allow an organization to host content from a distributed, load balanced array of servers. CDNs may also allow organizations to customize content delivery based on the requestor’s geographical region.  Adversaries may search CDN data to gather actionable information. Threat actors can use online resources and lookup tools to harvest information about content servers within a CDN. Adversaries may also seek and target CDN misconfigurations that l... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_004'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_005'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1596_005', g.title = 'MITRE T1596.005: Scan Databases (reconnaissance)', g.reference_id = 'MITRE-T1596.005', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search within public scan databases for information about victims that can be used during targeting. Various online services continuously publish the results of Internet scans/surveys, often harvesting information such as active IP addresses, hostnames, open ports, certificates, and even server banners.(Citation: Shodan)  Adversaries may search scan databases to gather actionable information. Threat actors can use online resources and lookup tools to harvest information from these services. Adversaries may seek information about their alr... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_005'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1596_005'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1597', g.title = 'MITRE T1597: Search Closed Sources (reconnaissance)', g.reference_id = 'MITRE-T1597', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search and gather information about victims from closed (e.g., paid, private, or otherwise not freely available) sources that can be used during targeting. Information about victims may be available for purchase from reputable private sources and databases, such as paid subscriptions to feeds of technical/threat intelligence data. Adversaries may also purchase information from less-reputable sources such as dark web or cybercrime blackmarkets.(Citation: ZDNET Selling Data)  Adversaries may search in different closed databases depending on... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1597_001', g.title = 'MITRE T1597.001: Threat Intel Vendors (reconnaissance)', g.reference_id = 'MITRE-T1597.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may search private data from threat intelligence vendors for information that can be used during targeting. Threat intelligence vendors may offer paid feeds or portals that offer more data than what is publicly reported. Although sensitive details (such as customer names and other identifiers) may be redacted, this information may contain trends regarding breaches such as target industries, attribution claims, and successful TTPs/countermeasures.(Citation: D3Secutrity CTI Feeds)  Adversaries may search in private threat intelligence vendor da... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1597_002', g.title = 'MITRE T1597.002: Purchase Technical Data (reconnaissance)', g.reference_id = 'MITRE-T1597.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may purchase technical information about victims that can be used during targeting. Information about victims may be available for purchase within reputable private sources and databases, such as paid subscriptions to feeds of scan databases or other data aggregation services. Adversaries may also purchase information from less-reputable sources such as dark web or cybercrime blackmarkets.  Adversaries may purchase information about their already identified targets, or use purchased data to discover opportunities for successful breaches. Thre... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1597_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1598', g.title = 'MITRE T1598: Phishing for Information (reconnaissance)', g.reference_id = 'MITRE-T1598', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send phishing messages to elicit sensitive information that can be used during targeting. Phishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Phishing for information is different from [Phishing](https://attack.mitre.org/techniques/T1566) in that the objective is gathering data from the victim rather than executing malicious code.  All forms of phishing are electronically delivered social engineering. Phishing can be targeted, known as spearphishing. I... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1598_001', g.title = 'MITRE T1598.001: Spearphishing Service (reconnaissance)', g.reference_id = 'MITRE-T1598.001', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send spearphishing messages via third-party services to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Establish Accounts](https://attack.mitre.org/techniques/T1585) or [Compromise Accounts](https://attack.mitre.org/techniques/T158... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1598_002', g.title = 'MITRE T1598.002: Spearphishing Attachment (reconnaissance)', g.reference_id = 'MITRE-T1598.002', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send spearphishing messages with a malicious attachment to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Establish Accounts](https://attack.mitre.org/techniques/T1585) or [Compromise Accounts](https://attack.mitre.org/techniques/T... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_002'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_003'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1598_003', g.title = 'MITRE T1598.003: Spearphishing Link (reconnaissance)', g.reference_id = 'MITRE-T1598.003', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may send spearphishing messages with a malicious link to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Establish Accounts](https://attack.mitre.org/techniques/T1585) or [Compromise Accounts](https://attack.mitre.org/techniques/T1586))... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_003'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_003'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_004'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1598_004', g.title = 'MITRE T1598.004: Spearphishing Voice (reconnaissance)', g.reference_id = 'MITRE-T1598.004', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may use voice communications to elicit sensitive information that can be used during targeting. Spearphishing for information is an attempt to trick targets into divulging information, frequently credentials or other actionable information. Spearphishing for information frequently involves social engineering techniques, such as posing as a source with a reason to collect information (ex: [Impersonation](https://attack.mitre.org/techniques/T1684/001)) and/or creating a sense of urgency or alarm for the recipient.  All forms of phishing are ele... Official MITRE Mitigations: M1017 (User Training).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_004'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1598_004'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1606', g.title = 'MITRE T1606: Forge Web Credentials (credential-access)', g.reference_id = 'MITRE-T1606', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may forge credential materials that can be used to gain access to web applications or Internet services. Web applications and services (hosted in cloud SaaS environments or on-premise servers) often use session cookies, tokens, or other materials to authenticate and authorize user access.  Adversaries may generate these credential materials in order to gain access to web resources. This differs from [Steal Web Session Cookie](https://attack.mitre.org/techniques/T1539), [Steal Application Access Token](https://attack.mitre.org/techniques/T1528... Official MITRE Mitigations: M1018 (User Account Management), M1026 (Privileged Account Management), M1047 (Audit), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1606_001', g.title = 'MITRE T1606.001: Web Cookies (credential-access)', g.reference_id = 'MITRE-T1606.001', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may forge web cookies that can be used to gain access to web applications or Internet services. Web applications and services (hosted in cloud SaaS environments or on-premise servers) often use session cookies to authenticate and authorize user access.  Adversaries may generate these cookies in order to gain access to web resources. This differs from [Steal Web Session Cookie](https://attack.mitre.org/techniques/T1539) and other similar behaviors in that the cookies are new and forged by the adversary, rather than stolen or intercepted from l... Official MITRE Mitigations: M1047 (Audit), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606_001'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606_002'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1606_002', g.title = 'MITRE T1606.002: SAML Tokens (credential-access)', g.reference_id = 'MITRE-T1606.002', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'An adversary may forge SAML tokens with any permissions claims and lifetimes if they possess a valid SAML token-signing certificate.(Citation: Microsoft SolarWinds Steps) The default lifetime of a SAML token is one hour, but the validity period can be specified in the <code>NotOnOrAfter</code> value of the <code>conditions ...</code> element in a token. This value can be changed using the <code>AccessTokenLifetime</code> in a <code>LifetimeTokenPolicy</code>.(Citation: Microsoft SAML Token Lifetimes) Forged SAML tokens enable adversaries to authenticate ... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1018 (User Account Management), M1026 (Privileged Account Management), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606_002'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1606_002'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1613'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1613', g.title = 'MITRE T1613: Container and Resource Discovery (discovery)', g.reference_id = 'MITRE-T1613', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to discover containers and other resources that are available within a containers environment. Other resources may include images, deployments, pods, nodes, and other information such as the status of a cluster.  These resources can be viewed within web applications such as the Kubernetes dashboard or can be queried via the Docker and Kubernetes APIs.(Citation: Docker API)(Citation: Kubernetes API) In Docker, logs may leak information about the environment, such as the environment’s configuration, which services are available, and... Official MITRE Mitigations: M1018 (User Account Management), M1030 (Network Segmentation), M1035 (Limit Access to Resource Over Network).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1613'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1613'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1614'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1614', g.title = 'MITRE T1614: System Location Discovery (discovery)', g.reference_id = 'MITRE-T1614', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may gather information in an attempt to calculate the geographical location of a victim host. Adversaries may use the information from [System Location Discovery](https://attack.mitre.org/techniques/T1614) during automated discovery to shape follow-on behaviors, including whether or not the adversary fully infects the target and/or attempts specific actions.  Adversaries may attempt to infer the location of a system using various system checks, such as time zone, keyboard layout, and/or language settings.(Citation: FBI Ragnar Locker 2020)(Cit...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1614'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1614'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1614_001'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1614_001', g.title = 'MITRE T1614.001: System Language Discovery (discovery)', g.reference_id = 'MITRE-T1614.001', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to gather information about the system language of a victim in order to infer the geographical location of that host. This information may be used to shape follow-on behaviors, including whether the adversary infects the target and/or attempts specific actions. This decision may be employed by malware developers and operators to reduce their risk of attracting the attention of specific law enforcement agencies or prosecution/scrutiny from other entities.(Citation: Malware System Language Check)  There are various sources of data a...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1614_001'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1614_001'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1615'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1615', g.title = 'MITRE T1615: Group Policy Discovery (discovery)', g.reference_id = 'MITRE-T1615', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may gather information on Group Policy settings to identify paths for privilege escalation, security measures applied within a domain, and to discover patterns in domain objects that can be manipulated or used to blend in the environment. Group Policy allows for centralized management of user and computer settings in Active Directory (AD). Group policy objects (GPOs) are containers for group policy settings made up of files stored within a predictable network path `\\<DOMAIN>\\SYSVOL\\<DOMAIN>\\Policies\\`.(Citation: TechNet Group Policy Basics)(C...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1615'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1615'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1619'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1619', g.title = 'MITRE T1619: Cloud Storage Object Discovery (discovery)', g.reference_id = 'MITRE-T1619', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate objects in cloud storage infrastructure. Adversaries may use this information during automated discovery to shape follow-on behaviors, including requesting all or specific objects from cloud storage.  Similar to [File and Directory Discovery](https://attack.mitre.org/techniques/T1083) on a local host, after identifying available storage services (i.e. [Cloud Infrastructure Discovery](https://attack.mitre.org/techniques/T1580)) adversaries may access the contents/objects stored in cloud infrastructure.  Cloud service providers of... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1619'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1619'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1621'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1621', g.title = 'MITRE T1621: Multi-Factor Authentication Request Generation (credential-access)', g.reference_id = 'MITRE-T1621', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may attempt to bypass multi-factor authentication (MFA) mechanisms and gain access to accounts by generating MFA requests sent to users.  Adversaries in possession of credentials to [Valid Accounts](https://attack.mitre.org/techniques/T1078) may be unable to complete the login process if they lack access to the 2FA or MFA mechanisms required as an additional credential and security control. To circumvent this, adversaries may abuse the automatic generation of push notifications to MFA services such as Duo Push, Microsoft Authenticator, Okta, ... Official MITRE Mitigations: M1017 (User Training), M1032 (Multi-factor Authentication), M1036 (Account Use Policies).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1621'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1621'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1622'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1622', g.title = 'MITRE T1622: Debugger Evasion (stealth, discovery)', g.reference_id = 'MITRE-T1622', g.chunk_type = 'narrative', g.phase = 'stealth, discovery', g.content = 'Adversaries may employ various means to detect and avoid debuggers. Debuggers are typically used by defenders to trace and/or analyze the execution of potential malware payloads.(Citation: ProcessHacker Github)  Debugger evasion may include changing behaviors based on the results of the checks for the presence of artifacts indicative of a debugged environment. Similar to [Virtualization/Sandbox Evasion](https://attack.mitre.org/techniques/T1497), if the adversary detects a debugger, they may alter their malware to disengage from the victim or conceal the...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1622'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1622'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1649'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1649', g.title = 'MITRE T1649: Steal or Forge Authentication Certificates (credential-access)', g.reference_id = 'MITRE-T1649', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may steal or forge certificates used for authentication to access remote systems or resources. Digital certificates are often used to sign and encrypt messages and/or files. Certificates are also used as authentication material. For example, Entra ID device certificates and Active Directory Certificate Services (AD CS) certificates bind to an identity and can be used as credentials for domain accounts.(Citation: O365 Blog Azure AD Device IDs)(Citation: Microsoft AD CS Overview)  Authentication certificates can be both stolen and forged. For e... Official MITRE Mitigations: M1015 (Active Directory Configuration), M1041 (Encrypt Sensitive Information), M1042 (Disable or Remove Feature or Program), M1047 (Audit).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1649'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1649'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1652'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1652', g.title = 'MITRE T1652: Device Driver Discovery (discovery)', g.reference_id = 'MITRE-T1652', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may attempt to enumerate local device drivers on a victim host. Information about device drivers may highlight various insights that shape follow-on behaviors, such as the function/purpose of the host, present security tools (i.e. [Security Software Discovery](https://attack.mitre.org/techniques/T1518/001)) or other defenses (e.g., [Virtualization/Sandbox Evasion](https://attack.mitre.org/techniques/T1497)), as well as potential exploitable vulnerabilities (e.g., [Exploitation for Privilege Escalation](https://attack.mitre.org/techniques/T106...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1652'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1652'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1654'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1654', g.title = 'MITRE T1654: Log Enumeration (discovery)', g.reference_id = 'MITRE-T1654', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate system and service logs to find useful data. These logs may highlight various types of valuable insights for an adversary, such as user authentication records ([Account Discovery](https://attack.mitre.org/techniques/T1087)), security or vulnerable software ([Software Discovery](https://attack.mitre.org/techniques/T1518)), or hosts within a compromised network ([Remote System Discovery](https://attack.mitre.org/techniques/T1018)).  Host binaries may be leveraged to collect system logs. Examples include using `wevtutil.exe` or [Po... Official MITRE Mitigations: M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1654'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1654'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1657'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1657', g.title = 'MITRE T1657: Financial Theft (impact)', g.reference_id = 'MITRE-T1657', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may steal monetary resources from targets through extortion, social engineering, technical theft, or other methods aimed at their own financial gain at the expense of the availability of these resources for victims. Financial theft is the ultimate objective of several popular campaign types including extortion by ransomware,(Citation: FBI-ransomware) business email compromise (BEC) and fraud,(Citation: FBI-BEC) "pig butchering,"(Citation: wired-pig butchering) bank hacking,(Citation: DOJ-DPRK Heist) and exploiting cryptocurrency networks.(Cit... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1657'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1657'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1659'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1659', g.title = 'MITRE T1659: Content Injection (initial-access, command-and-control)', g.reference_id = 'MITRE-T1659', g.chunk_type = 'narrative', g.phase = 'initial-access, command-and-control', g.content = 'Adversaries may gain access and continuously communicate with victims by injecting malicious content into systems through online network traffic. Rather than luring victims to malicious payloads hosted on a compromised website (i.e., [Drive-by Target](https://attack.mitre.org/techniques/T1608/004) followed by [Drive-by Compromise](https://attack.mitre.org/techniques/T1189)), adversaries may initially access victims through compromised data-transfer channels where they can manipulate traffic and/or inject their own content. These compromised online networ... Official MITRE Mitigations: M1021 (Restrict Web-Based Content), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1659'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1659'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1659'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1665'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1665', g.title = 'MITRE T1665: Hide Infrastructure (command-and-control)', g.reference_id = 'MITRE-T1665', g.chunk_type = 'narrative', g.phase = 'command-and-control', g.content = 'Adversaries may manipulate network traffic in order to hide and evade detection of their C2 infrastructure. This can be accomplished by identifying and filtering traffic from defensive tools,(Citation: TA571) masking malicious domains to obfuscate the true destination from both automated scanning tools and security researchers,(Citation: Schema-abuse)(Citation: Facad1ng)(Citation: Browser-updates) and otherwise hiding malicious artifacts to delay discovery and prolong the effectiveness of adversary infrastructure that could otherwise be identified, block...', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1665'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1665'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1667'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1667', g.title = 'MITRE T1667: Email Bombing (impact)', g.reference_id = 'MITRE-T1667', g.chunk_type = 'narrative', g.phase = 'impact', g.content = 'Adversaries may flood targeted email addresses with an overwhelming volume of messages. This may bury legitimate emails in a flood of spam and disrupt business operations.(Citation: sophos-bombing)(Citation: krebs-email-bombing)  An adversary may accomplish email bombing by leveraging an automated bot to register a targeted address for e-mail lists that do not validate new signups, such as online newsletters. The result can be a wave of thousands of e-mails that effectively overloads the victim’s inbox.(Citation: krebs-email-bombing)(Citation: hhs-email-... Official MITRE Mitigations: M1017 (User Training), M1054 (Software Configuration).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1667'}), (n:DAGNode {uid: 'cyber_cicids::Impact_DoS_TA0040'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1667'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1669'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1669', g.title = 'MITRE T1669: Wi-Fi Networks (initial-access)', g.reference_id = 'MITRE-T1669', g.chunk_type = 'narrative', g.phase = 'initial-access', g.content = 'Adversaries may gain initial access to target systems by connecting to wireless networks. They may accomplish this by exploiting open Wi-Fi networks used by target devices or by accessing secured Wi-Fi networks — requiring [Valid Accounts](https://attack.mitre.org/techniques/T1078) — belonging to a target organization.(Citation: DOJ GRU Charges 2018)(Citation: Nearest Neighbor Volexity) Establishing a connection to a Wi-Fi access point requires a certain level of proximity to both discover and maintain a stable network connection.   Adversaries may estab... Official MITRE Mitigations: M1030 (Network Segmentation), M1032 (Multi-factor Authentication), M1041 (Encrypt Sensitive Information).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1669'}), (n:DAGNode {uid: 'cyber_cicids::InitialAccess_TA0001'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1669'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1673'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1673', g.title = 'MITRE T1673: Virtual Machine Discovery (discovery)', g.reference_id = 'MITRE-T1673', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'An adversary may attempt to enumerate running virtual machines (VMs) after gaining access to a host or hypervisor. For example, adversaries may enumerate a list of VMs on an ESXi hypervisor using a [Hypervisor CLI](https://attack.mitre.org/techniques/T1059/012) such as `esxcli` or `vim-cmd` (e.g. `esxcli vm process list or vim-cmd vmsvc/getallvms`).(Citation: Crowdstrike Hypervisor Jackpotting Pt 2 2021)(Citation: TrendMicro Play) Adversaries may also directly leverage a graphical user interface, such as VMware vCenter, in order to view virtual machines ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1673'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1673'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1680'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1680', g.title = 'MITRE T1680: Local Storage Discovery (discovery)', g.reference_id = 'MITRE-T1680', g.chunk_type = 'narrative', g.phase = 'discovery', g.content = 'Adversaries may enumerate local drives, disks, and/or volumes and their attributes like total or free space and volume serial number. This can be done to prepare for ransomware-related encryption, to perform [Lateral Movement](https://attack.mitre.org/tactics/TA0109), or as a precursor to [Direct Volume Access](https://attack.mitre.org/techniques/T1006).   On ESXi systems, adversaries may use [Hypervisor CLI](https://attack.mitre.org/techniques/T1059/012) commands such as `esxcli` to list storage connected to the host as well as `.vmdk` files.(Citation: ...', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1680'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1680'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1681'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1681', g.title = 'MITRE T1681: Search Threat Vendor Data (reconnaissance)', g.reference_id = 'MITRE-T1681', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Threat actors may seek information/indicators from closed or open threat intelligence sources gathered about their own campaigns, as well as those conducted by other adversaries that may align with their target industries, capabilities/objectives, or other operational concerns. These reports may include descriptions of behavior, detailed breakdowns of attacks, atomic indicators such as malware hashes or IP addresses, timelines of a group’s activity, and more. Adversaries may change their behavior when planning their future operations.   Adversaries have ... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1681'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1681'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1682'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1682', g.title = 'MITRE T1682: Query Public AI Services (reconnaissance)', g.reference_id = 'MITRE-T1682', g.chunk_type = 'narrative', g.phase = 'reconnaissance', g.content = 'Adversaries may query publicly accessible artificial intelligence (AI) services, such as large language models (LLMs), to support targeting and operations. In addition to searching websites or databases directly (i.e., [Search Open Websites/Domains](https://attack.mitre.org/techniques/T1593)), adversaries may use AI services to synthesize, aggregate, and analyze publicly available information at scale. This may include identifying individuals or organizations to target, researching organizational structures and personnel, identifying technologies used by... Official MITRE Mitigations: M1056 (Pre-compromise).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1682'}), (n:DAGNode {uid: 'cyber_cicids::Recon_TA0043'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1682'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1697'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1697', g.title = 'MITRE T1697: Steal Application Specific Passwords (credential-access)', g.reference_id = 'MITRE-T1697', g.chunk_type = 'narrative', g.phase = 'credential-access', g.content = 'Adversaries may steal Application Specific Passwords (ASPs) to gain access to [Valid Accounts](https://attack.mitre.org/techniques/T1078), bypassing multifactor authentication (MFA) methods. ASPs are passwords typically used to give third-party applications or legacy devices (which do not support MFA methods) account access.(Citation: Application Specific Passwords)(Citation: Application Specific Passwords Push Sec)    An adversary may socially engineer a user into providing an ASP(Citation: UNC6293 ASP Creative Phishing Attack)(Citation: Application Spe... Official MITRE Mitigations: M1017 (User Training), M1018 (User Account Management), M1036 (Account Use Policies), M1042 (Disable or Remove Feature or Program).', g.supporting_signals = [], g.contradicting_signals = ['Scheduled_Admin_Activity=True'];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1697'}), (n:DAGNode {uid: 'cyber_cicids::CredAccess_TA0006'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1697'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MERGE (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1700'})
SET g.domain = 'cyber_cicids', g.doc_id = 'mitre_cicids_t1700', g.title = 'MITRE T1700: AI-Enabled Exfiltration (exfiltration)', g.reference_id = 'MITRE-T1700', g.chunk_type = 'narrative', g.phase = 'exfiltration', g.content = 'Adversaries may utilize [Direct Prompt Injection](https://attack.mitre.org/techniques/T1699), [Indirect Prompt Injection](https://attack.mitre.org/techniques/T1698) or other methods to instruct enterprise AI agents to exfiltrate data.(Citation: Prompt-Injection Exfil)(Citation: Anthropic Report Sep 2026) When enterprise systems incorporate the use of AI assistants or other AI agents, adversaries may abuse these systems to weaponize sanctioned tools available to the agent.(Citation: Google Security State of Prompt Injections)   As an AI agent processes qu... Official MITRE Mitigations: M1017 (User Training), M1022 (Restrict File and Directory Permissions), M1048 (Application Isolation and Sandboxing).', g.supporting_signals = [], g.contradicting_signals = [];

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1700'}), (n:DAGNode {uid: 'cyber_cicids::C2_TA0011'})
MERGE (g)-[:GROUNDS_NODE]->(n);

MATCH (g:Guideline {uid: 'cyber_cicids::mitre_cicids_t1700'}), (n:DAGNode {uid: 'cyber_cicids::Threat_State'})
MERGE (g)-[:GROUNDS_NODE]->(n);
