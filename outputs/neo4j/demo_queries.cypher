// ============================================================================
// CAG-DBN + PHÁC ĐỒ BỘ Y TẾ 3848/QĐ-BYT (2026) — CÁC CÂU TRUY VẤN DEMO NEO4J
// ============================================================================

// 1. Xem toàn bộ 15 nút đồ thị nhân quả 2T-DBN (cả cạnh trong ngày & cạnh chuyển pha t-1 -> t)
MATCH (n:DAGNode)-[r:CAUSES|TRANSITIONS_TO]->(m:DAGNode)
RETURN n, r, m;

// 2. Xem riêng cấu trúc Collider "Sốc Dengue vs. Quá tải dịch" nối thẳng tới phác đồ 3848/QĐ-BYT
MATCH (c:DAGNode)-[r1:CAUSES|TRANSITIONS_TO*1..2]-(e:Observation {name: 'Effusion_Resp_Distress'})
OPTIONAL MATCH (g:Guideline)-[r2:GUIDES]->(c)
RETURN c, r1, e, g, r2;

// 3. Demo trực quan bệnh nhân thật PT_04ca3d963e (Ngày 5 Support -> Ngày 7 Contradict -> Ngày 9 Xuất viện)
MATCH (p:PatientDay {entity_id: 'PT_04ca3d963e'})-[r]-(target)
RETURN p, r, target;

// 4. Demo bệnh nhân thật PT_1d7b040aef (Ngày 15: Quá tải dịch -> kéo đúng Mục 4.3 Tr. 33-34)
MATCH (p:PatientDay {case_id: 'PT_1d7b040aef_D15'})-[r]-(target)
RETURN p, r, target;

// 5. Xem toàn bộ 47 đoạn phác đồ 3848/QĐ-BYT đang gắn với 4 nguyên nhân gốc
MATCH (g:Guideline)-[r:GUIDES]->(root:CausalRoot)
RETURN g, r, root;
