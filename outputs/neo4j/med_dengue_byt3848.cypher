CREATE CONSTRAINT dag_node_name IF NOT EXISTS FOR (n:DAGNode) REQUIRE n.name IS UNIQUE;

CREATE CONSTRAINT guideline_id IF NOT EXISTS FOR (g:Guideline) REQUIRE g.doc_id IS UNIQUE;

CREATE CONSTRAINT patient_day_id IF NOT EXISTS FOR (p:PatientDay) REQUIRE p.case_id IS UNIQUE;

MERGE (n:DAGNode:Context {name: 'Illness_Phase'})
SET n.role = 'context',
    n.states = ['Febrile_D1_2', 'Critical_D3_6', 'Resorption_D7plus'],
    n.active_states = ['Resorption_D7plus'];

MERGE (n:DAGNode:Context {name: 'Prior_Shock_Resuscitation'})
SET n.role = 'context',
    n.states = ['False', 'True'],
    n.active_states = ['True'];

MERGE (n:DAGNode:Context {name: 'Baseline_Liver_Comorbidity'})
SET n.role = 'context',
    n.states = ['False', 'True'],
    n.active_states = ['True'];

MERGE (n:DAGNode:CausalRoot {name: 'Plasma_Leakage_Shock'})
SET n.role = 'latent_root',
    n.states = ['False', 'True'],
    n.active_states = ['True'];

MERGE (n:DAGNode:CausalRoot {name: 'Fluid_Overload'})
SET n.role = 'latent_root',
    n.states = ['False', 'True'],
    n.active_states = ['True'];

MERGE (n:DAGNode:CausalRoot {name: 'Severe_Liver_Injury'})
SET n.role = 'latent_root',
    n.states = ['False', 'True'],
    n.active_states = ['True'];

MERGE (n:DAGNode:CausalRoot {name: 'Hemorrhagic_Risk'})
SET n.role = 'latent_root',
    n.states = ['False', 'True'],
    n.active_states = ['True'];

MERGE (n:DAGNode:TargetState {name: 'Clinical_Severity_State'})
SET n.role = 'latent_target',
    n.states = ['Stable_Recovery', 'Shock_Active', 'Fluid_Overload_State', 'Severe_Organ_Hemorrhage'],
    n.active_states = ['Shock_Active', 'Fluid_Overload_State', 'Severe_Organ_Hemorrhage'];

MERGE (n:DAGNode:Observation {name: 'Hemoconcentration_HCT'})
SET n.role = 'observed',
    n.states = ['Normal_Or_Drop', 'Elevated', 'High_Rising'],
    n.active_states = ['Elevated', 'High_Rising'];

MERGE (n:DAGNode:Observation {name: 'Thrombocytopenia_PLT'})
SET n.role = 'observed',
    n.states = ['Mild_Normal', 'Moderate', 'Severe'],
    n.active_states = ['Moderate', 'Severe'];

MERGE (n:DAGNode:Observation {name: 'Hemodynamic_Instability'})
SET n.role = 'observed',
    n.states = ['Stable', 'Borderline', 'Shock_Signs'],
    n.active_states = ['Borderline', 'Shock_Signs'];

MERGE (n:DAGNode:Observation {name: 'Effusion_Resp_Distress'})
SET n.role = 'observed',
    n.states = ['None', 'Effusion_Only', 'Resp_Distress'],
    n.active_states = ['Effusion_Only', 'Resp_Distress'];

MERGE (n:DAGNode:Observation {name: 'AST_ALT_Spike'})
SET n.role = 'observed',
    n.states = ['Normal_Mild_lt400', 'Warning_400_999', 'Severe_ge1000'],
    n.active_states = ['Warning_400_999', 'Severe_ge1000'];

MERGE (n:DAGNode:Observation {name: 'Hepatomegaly_AbdomPain'})
SET n.role = 'observed',
    n.states = ['None', 'Single_Sign', 'Severe_Both'],
    n.active_states = ['Single_Sign', 'Severe_Both'];

MERGE (n:DAGNode:Observation {name: 'Bleeding_Manifestation'})
SET n.role = 'observed',
    n.states = ['None', 'Mucosal_Mild', 'Severe_Bleeding'],
    n.active_states = ['Mucosal_Mild', 'Severe_Bleeding'];

MATCH (u:DAGNode {name: 'Illness_Phase'}), (v:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Illness_Phase'}), (v:DAGNode {name: 'Fluid_Overload'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Prior_Shock_Resuscitation'}), (v:DAGNode {name: 'Fluid_Overload'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Clinical_Severity_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Fluid_Overload'}), (v:DAGNode {name: 'Clinical_Severity_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Severe_Liver_Injury'}), (v:DAGNode {name: 'Clinical_Severity_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Hemorrhagic_Risk'}), (v:DAGNode {name: 'Clinical_Severity_State'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Hemoconcentration_HCT'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Fluid_Overload'}), (v:DAGNode {name: 'Hemoconcentration_HCT'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Thrombocytopenia_PLT'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Hemorrhagic_Risk'}), (v:DAGNode {name: 'Thrombocytopenia_PLT'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Hemodynamic_Instability'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Hemorrhagic_Risk'}), (v:DAGNode {name: 'Hemodynamic_Instability'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Effusion_Resp_Distress'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Fluid_Overload'}), (v:DAGNode {name: 'Effusion_Resp_Distress'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Severe_Liver_Injury'}), (v:DAGNode {name: 'AST_ALT_Spike'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Baseline_Liver_Comorbidity'}), (v:DAGNode {name: 'AST_ALT_Spike'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Severe_Liver_Injury'}), (v:DAGNode {name: 'Hepatomegaly_AbdomPain'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Hepatomegaly_AbdomPain'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Baseline_Liver_Comorbidity'}), (v:DAGNode {name: 'Hepatomegaly_AbdomPain'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Hemorrhagic_Risk'}), (v:DAGNode {name: 'Bleeding_Manifestation'})
MERGE (u)-[:CAUSES {slice: 'intra'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (u)-[:TRANSITIONS_TO {slice: 't-1_to_t'}]->(v);

MATCH (u:DAGNode {name: 'Fluid_Overload'}), (v:DAGNode {name: 'Fluid_Overload'})
MERGE (u)-[:TRANSITIONS_TO {slice: 't-1_to_t'}]->(v);

MATCH (u:DAGNode {name: 'Plasma_Leakage_Shock'}), (v:DAGNode {name: 'Fluid_Overload'})
MERGE (u)-[:TRANSITIONS_TO {slice: 't-1_to_t'}]->(v);

MATCH (u:DAGNode {name: 'Severe_Liver_Injury'}), (v:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (u)-[:TRANSITIONS_TO {slice: 't-1_to_t'}]->(v);

MATCH (u:DAGNode {name: 'Hemorrhagic_Risk'}), (v:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (u)-[:TRANSITIONS_TO {slice: 't-1_to_t'}]->(v);

MERGE (g:Guideline {doc_id: '3848_qd_by_1'})
SET g.name = 'BYT-3848-2026 | Mục 1 (Tr. 12)',
    g.reference_id = 'BYT-3848-2026 | Mục 1 (Tr. 12)',
    g.title = '1: Đại Cương',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '1: Đại Cương\nSốt xuất huyết Dengue là bệnh truyền nhiễm gây dịch do vi rút Dengue gây nên.\nVi rút Dengue có 4 týp huyết thanh (serotype) là DEN-1, DEN-2, DEN-3 và DEN-4. Vi rút truyền từ người bệnh sang người lành do muỗi đốt. Muỗi Aedes aegypti là côn trùng trung gian truyền bệnh chủ yếu; muỗi Aedes albopictus là côn trùng trung gian truyền bệnh thứ yếu.\nBệnh xảy ra quanh năm, thường gia tăng vào mùa mưa; mức độ lưu hành và thời điểm cao điểm khác nhau giữa các vùng. Bệnh gặp ở cả trẻ em và người lớn. Đặc điểm của sốt xuất huyết Dengue là sốt, xuất huyết và thoát huyết tương, có thể dẫn đến sốc giảm thể tích tuần hoàn, rối loạn đông máu, suy tạng, nếu không được chẩn đoán sớm và xử trí kịp thời dễ dẫn đến tử vong.\nCác giai đoạn lâm sàng của sốt xuất huyết Dengue\n+ Giai đoạn sốt từ ngày 1 đến ngày 3\n+ Giai đoạn nguy hiểm từ ngày 3 đến ngày 6 (thường ngày 4 – ngày 5) có thể có biến chứng sốc và xuất huyết nặng (5-10%)\n+ Giai đoạn hồi phục từ ngày 7 (Xem phụ lục 1: Các giai đoạn lâm sàng của sốt xuất huyết Dengue)',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_1'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_2_1_1_1'})
SET g.name = 'BYT-3848-2026 | Mục 2.1.1.1 (Tr. 12)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.1.1.1 (Tr. 12)',
    g.title = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.1. Giai đoạn khởi phát',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.1. Giai đoạn khởi phát\n- Sốt cao đột ngột, liên tục.\n- Nhức đầu, chán ăn, buồn nôn.\n- Da sung huyết.\n- Đau cơ, đau khớp, nhức hai hố mắt.\n- Nghiệm pháp dây thắt dương tính.\n- Thường có chấm xuất huyết ở dưới da, chảy máu chân răng hoặc chảy máu mũi.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_1'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p1'})
SET g.name = 'BYT-3848-2026 | Mục 2.1.1.2 (Tr. 12-13)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.1.1.2 (Tr. 12-13)',
    g.title = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.2. Giai đoạn toàn phát',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.2. Giai đoạn toàn phát\n- Người bệnh có thể còn sốt hoặc đã giảm sốt.\n- Có thể có các biểu hiện sau:\n+ Đau bụng nhiều và liên tục hoặc tăng cảm giác đau nhất là ở vùng gan.\n+ Vật vã, lừ đừ, li bì.\n+ Gan to > 2 cm dưới bờ sườn, có thể đau.\n+ Nôn.\n+ Biểu hiện thoát huyết tương do tăng tính thấm thành mạch (thường kéo dài 24 - 48 giờ).\n• Tràn dịch màng phổi, mô kẽ (có thể gây suy hô hấp), màng bụng, phù nề mi mắt.\n• Nếu thoát huyết tương nhiều sẽ dẫn đến sốc với các biểu hiện vật vã, bứt rứt hoặc li bì, lạnh đầu chi, mạch nhanh nhỏ, huyết áp kẹt (hiệu số huyết áp tối đa và tối thiểu ≤ 20 mmHg) hoặc tụt huyết áp, không đo được huyết áp, mạch không bắt được, da lạnh, nổi vân tím (sốc nặng), tiểu ít.\n+ Xuất huyết.\n• Xuất huyết dưới da: Nốt xuất huyết rải rác hoặc chấm xuất huyết thường ở mặt trước hai cẳng chân và mặt trong hai cánh tay, bụng, đùi, mạn sườn hoặc mảng bầm tím.\n• Xuất huyết niêm mạc như chảy máu chân răng, chảy máu mũi, nôn ra máu, đi ngoài (tiêu) phân đen hoặc máu, xuất huyết âm đạo hoặc tiểu máu.\n• Xuất huyết nặng: chảy máu mũi nặng (cần nhét bấc hoặc gạc cầm máu), xuất huyết âm đạo nặng, xuất huyết trong cơ và phần mềm, xuất huyết đường tiêu hóa và nội tạng (phổi, não, gan, lách, thận), thường kèm theo tình trạng sốc, giảm tiểu cầu, thiếu oxy mô và toan chuyển hóa có thể dẫn đến suy đa phủ tạng và đông máu nội mạch nặng. Xuất huyết nặng cũng có thể xảy ra ở người bệnh dùng các thuốc kháng viêm như acetylsalicylic acid (aspirin), ibuprofen hoặc dùng corticoid, tiền sử loét dạ dày - tá tràng, viêm gan mạn.\n+ Dấu hiệu cảnh báo thường xuất hiện trước sốc.',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p1'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p1'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p2'})
SET g.name = 'BYT-3848-2026 | Mục 2.1.1.2 (Tr. 12-13)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.1.1.2 (Tr. 12-13)',
    g.title = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.2. Giai đoạn toàn phát',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.2. Giai đoạn toàn phát (tiếp)\n+ Một số trường hợp nặng có thể có biểu hiện suy tạng như tổn thương gan nặng/suy gan, thận, tim, phổi, não. Những biểu hiện nặng này có thể xảy ra ở người bệnh có hoặc không có sốc do thoát huyết tương.\n• Tổn thương gan nặng/suy gan cấp, men gan AST, ALT ≥ 1000 U/L.\n• Tổn thương/suy thận cấp.\n• Rối loạn tri giác (tổn thương thần kinh sốt xuất huyết Dengue).\n• Viêm cơ tim, suy tim hoặc suy chức năng các cơ quan khác.',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both'],
    g.contradicting_signals = ['Baseline_Liver_Comorbidity=True'];

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p2'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_2_p2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_2_1_1_3'})
SET g.name = 'BYT-3848-2026 | Mục 2.1.1.3 (Tr. 13)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.1.1.3 (Tr. 13)',
    g.title = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.3. Giai đoạn hồi phục',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.1. Chẩn đoán > 2.1.1. Triệu chứng lâm sàng > 2.1.1.3. Giai đoạn hồi phục\n- Người bệnh hết sốt, toàn trạng tốt lên, thèm ăn, huyết động ổn định và tiểu nhiều.\n- Có thể phát ban hồi phục hoặc ngứa ngoài da.\n- Có thể có nhịp tim chậm, không đều, có thể có suy hô hấp do quá tải dịch truyền.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_3'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_1_3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_2_1_2_1'})
SET g.name = 'BYT-3848-2026 | Mục 2.1.2.1 (Tr. 13-14)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.1.2.1 (Tr. 13-14)',
    g.title = '2.1. Chẩn đoán > 2.1.2. Cận lâm sàng > 2.1.2.1. Xét nghiệm',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.1. Chẩn đoán > 2.1.2. Cận lâm sàng > 2.1.2.1. Xét nghiệm\n- Xét nghiệm thường quy:\n+ Tổng phân tích tế bào máu\n+ Đường huyết\n+ AST, ALT\n+ Creatinin máu\n- Xét nghiệm khi SXHD có dấu hiệu cảnh báo, sốc hoặc biến chứng:\n+ Định nhóm máu\n+ Khí máu tĩnh mạch hoặc động mạch\n+ Lactat máu\n+ Điện giải đồ\n+ Albumin máu\n+ Chức năng gan, thận\n+ Chức năng đông máu\n+ XQ ngực\n+ Siêu âm ngực, bụng, não xuyên thóp\n+ Siêu âm tại giường POCUS (Xem phụ lục 13: Phiếu siêu âm tại giường sốt xuất huyết Dengue)\n+ CT hoặc MRI não (nghi xuất huyết não màng não)\n+ Điện tâm đồ; troponin, CK-MB, NT-proBNP (khi nghi ngờ tổn thương cơ tim)\n+ Xét nghiệm đánh giá nhiễm khuẩn: CRP, procalcitonin, cấy máu khi chưa loại trừ được nhiễm khuẩn huyết.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_2_1_2_2'})
SET g.name = 'BYT-3848-2026 | Mục 2.1.2.2 (Tr. 14)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.1.2.2 (Tr. 14)',
    g.title = '2.1.2. Cận lâm sàng > 2.1.2.2. Xét nghiệm chẩn đoán căn nguyên vi rút Dengue',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.1.2. Cận lâm sàng > 2.1.2.2. Xét nghiệm chẩn đoán căn nguyên vi rút Dengue\n- Xét nghiệm huyết thanh\n+ Xét nghiệm tìm kháng nguyên NS1 từ ngày 1 đến ngày 7 của bệnh (ưu tiên trong 5 ngày đầu): Xét nghiệm miễn dịch liên kết enzyme (ELISA) hoặc xét nghiệm chẩn đoán nhanh (RDT)\n+ Xét nghiệm ELISA hoặc xét nghiệm nhanh tìm kháng thể IgM, IgG từ ngày thứ 5 của bệnh nếu NS1 âm tính.\n+ Xét nghiệm RT-PCR, phân lập vi rút: lấy máu trong giai đoạn sốt (thực hiện ở các cơ sở xét nghiệm có điều kiện).',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_2_2'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_1_2_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_2_2'})
SET g.name = 'BYT-3848-2026 | Mục 2.2 (Tr. 14)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.2 (Tr. 14)',
    g.title = '2. Chẩn Đoán Và Phân Độ Sốt Xuất Huyết Dengue > 2.2. Chẩn đoán phân biệt',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2. Chẩn Đoán Và Phân Độ Sốt Xuất Huyết Dengue > 2.2. Chẩn đoán phân biệt\n- Sốt phát ban do vi rút (sởi, rubella…).\n- Bệnh do vi rút Chikungunya, vi rút Zika.\n- Tay chân miệng.\n- Sốt mò.\n- Bệnh do Leptospira.\n- Sốt rét.\n- Nhiễm khuẩn huyết do liên cầu lợn, não mô cầu, vi khuẩn Gram âm ...\n- Sốc nhiễm khuẩn.\n- Các bệnh máu.\n- Bệnh lý ổ bụng cấp.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_2_3'})
SET g.name = 'BYT-3848-2026 | Mục 2.3 (Tr. 14-15)',
    g.reference_id = 'BYT-3848-2026 | Mục 2.3 (Tr. 14-15)',
    g.title = '2.3. Phân độ bệnh sốt xuất huyết Dengue',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '2.3. Phân độ bệnh sốt xuất huyết Dengue\n- Bệnh sốt xuất huyết Dengue được chia làm 3 mức độ (theo Tổ chức Y tế Thế giới năm 2009).\n+ Sốt xuất huyết Dengue.\n+ Sốt xuất huyết Dengue có dấu hiệu cảnh báo.\n+ Sốt xuất huyết Dengue nặng.\nLưu ý:\nTrong quá trình diễn biến, bệnh có thể chuyển từ mức độ nhẹ sang mức độ nặng, vì vậy khi thăm khám cần phân độ lâm sàng để tiên lượng bệnh và có kế hoạch xử trí thích hợp.\nPhân độ\nSXHD\nSXHD có dấu hiệu cảnh báo\nSXHD nặng\nTriệu chứng lâm sàng, cận lâm sàng\nSống/đi đến vùng có dịch. Sốt ≤ 7 ngày và có 2 trong các dấu hiệu sau:\n- Buồn nôn, nôn.\n- Phát ban.\n- Đau cơ, đau khớp, nhức hai hố mắt.\n- Xuất huyết da hoặc dấu hiệu dây thắt (+).\n- Giảm bạch cầu.\n(Xét nghiệm NS1, RT-PCR hoặc IgM dương tính giúp khẳng định chẩn đoán.) Ít nhất 1 trong các dấu hiệu sau:\n- Vật vã, lừ đừ, li bì.\n- Đau bụng nhiều và liên tục hoặc tăng cảm giác đau vùng gan.\n- Nôn nhiều ≥ 3 lần/1 giờ hoặc ≥ 4 lần/6 giờ.\n- Xuất huyết niêm mạc:\nchảy máu chân răng, mũi, nôn ra máu, đi ngoài phân đen hoặc có máu, xuất huyết âm đạo hoặc tiểu máu.\n- Gan to > 2 cm dưới bờ sườn.\n- Tiểu ít (< 0,5 ml/kg/giờ hoặc không đi tiểu trên 6 giờ).\n- Hct tăng dần (ít nhất 2 lần xét nghiệm liên tiếp) kèm tiểu cầu giảm nhanh.\n- AST/ALT ≥ 400 U/L.\n- Tràn dịch màng phổi, màng bụng trên siêu âm hoặc X-quang Ít nhất 1 trong các dấu hiệu sau:\n1. Thoát huyết tương nặng dẫn tới\n- Sốc SXHD, sốc SXHD nặng.\n- Ứ dịch, biểu hiện suy hô hấp.\n2. Xuất huyết nặng\n3. Suy các tạng\n- Gan: AST hoặc ALT ≥ 1000 U/L.\n- Thận: tổn thương thận cấp.\n- Thần kinh trung ương:\nrối loạn ý thức.\n- Tim và các cơ quan khác.',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_2_3'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_3'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_3'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_2_3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_1'})
SET g.name = 'BYT-3848-2026 | Mục 3.1 (Tr. 15-16)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.1 (Tr. 15-16)',
    g.title = '3.1. Điều trị sốt xuất huyết Dengue',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.1. Điều trị sốt xuất huyết Dengue\n- Điều trị ngoại trú: Phần lớn các trường hợp đều được điều trị ngoại trú và theo dõi tại y tế cơ sở, chủ yếu là điều trị triệu chứng và phải theo dõi chặt chẽ phát hiện sớm sốc xảy ra để xử trí kịp thời.\n- Chỉ định nhập viện:\n+ Sống một mình.\n+ Nhà xa cơ sở y tế, không thể nhập viện kịp thời khi bệnh trở nặng.\n+ Gia đình không có khả năng theo dõi sát.\n+ Trẻ nhũ nhi.\n+ Thừa cân, béo phì.\n+ Phụ nữ có thai.\n+ Người cao tuổi (≥ 60 tuổi).\n+ Bệnh mạn tính đi kèm (thận, tim, gan, hen, COPD kém kiểm soát, đái tháo đường, thiếu máu tan máu...).\n+ Không uống được hoặc uống không đủ lượng dịch theo hướng dẫn.\n(Xem Phụ lục 2: Sơ đồ phân nhóm điều trị người bệnh sốt xuất huyết Dengue)',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_1_1'})
SET g.name = 'BYT-3848-2026 | Mục 3.1.1 (Tr. 16)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.1.1 (Tr. 16)',
    g.title = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.1. Bù dịch',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.1. Bù dịch\n- Bù dịch sớm bằng đường uống: khuyến khích người bệnh uống nhiều Oresol áp lực thẩm thấu thấp, nước điện giải hoặc nước trái cây (nước dừa, cam, chanh...) hoặc nước cháo loãng với muối. Không ăn uống những thực phẩm có màu nâu hoặc đỏ như xá xị, sô cô la,...\n- Tổng lượng ml dịch cần uống ít nhất bằng nhu cầu cơ bản.\n+ Trẻ em:\nCân nặng (CN)\nLượng dịch/ngày\n<10 kg 100 ml x CN\n10–20 kg 1000 + 50 ml x (CN - 10) >20 kg 1500 + 20 ml x (CN - 20)\n+ Người lớn: tối thiểu 2000 - 2500 ml/24 giờ\n- Theo dõi uống đủ lượng dịch',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_1'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_1_2'})
SET g.name = 'BYT-3848-2026 | Mục 3.1.2 (Tr. 16-17)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.1.2 (Tr. 16-17)',
    g.title = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.2. Điều trị triệu chứng',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.2. Điều trị triệu chứng\n- Nếu sốt cao ≥ 38,5°C, cho thuốc hạ nhiệt, nới lỏng quần áo và lau mát bằng nước ấm.\n- Thuốc hạ nhiệt chỉ được dùng là paracetamol đơn chất, liều dùng từ 10 - 15 mg/kg/lần (người lớn 500 mg – 1 g/lần), cách nhau mỗi 4 - 6 giờ\n* Chú ý:\n- Tổng liều paracetamol không quá 60 mg/kg/24 giờ, người lớn không quá 4 g/ngày.\n- Không dùng các thuốc NSAID như aspirin (acetylsalicylic acid), ibuprofen, diclofenac,… để điều trị vì có thể gây xuất huyết, toan máu.\n- Không sử dụng corticoid trong điều trị SXHD không có biến chứng.\n- Có thể kết hợp điều trị hỗ trợ bằng y học cổ truyền ở người bệnh SXHD chưa có dấu hiệu cảnh báo theo hướng dẫn chuyên môn về y học cổ truyền do Bộ Y tế ban hành;\nviệc kết hợp không được làm chậm theo dõi, phát hiện dấu hiệu cảnh báo và xử trí theo hướng dẫn này; không dùng các chế phẩm có nguy cơ gây xuất huyết hoặc độc với gan.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_2'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_1_3'})
SET g.name = 'BYT-3848-2026 | Mục 3.1.3 (Tr. 17)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.1.3 (Tr. 17)',
    g.title = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.3. Theo dõi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.3. Theo dõi\nTái khám và làm xét nghiệm hàng ngày. Nếu xuất hiện dấu hiệu cảnh báo cho nhập viện điều trị.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_3'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_1_4'})
SET g.name = 'BYT-3848-2026 | Mục 3.1.4 (Tr. 17)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.1.4 (Tr. 17)',
    g.title = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.4. Tái khám và hướng dẫn dấu hiệu nặng cần tái khám ngay',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.1. Điều trị sốt xuất huyết Dengue > 3.1.4. Tái khám và hướng dẫn dấu hiệu nặng cần tái khám ngay\n- Người bệnh đến khám lại ngay khi có một trong các dấu hiệu sau:\n- Người bệnh thấy khó chịu hơn mặc dù sốt giảm hoặc hết sốt.\n- Không ăn, uống được.\n- Nôn nhiều.\n- Đau bụng nhiều.\n- Tay chân lạnh, ẩm.\n- Mệt lả, bứt rứt.\n- Chảy máu mũi, miệng hoặc xuất huyết âm đạo.\n- Không tiểu trên 6 giờ.\n- Biểu hiện hành vi thay đổi như lú lẫn, tăng kích thích, vật vã hoặc li bì.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_4'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_1_4'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_1'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.1 (Tr. 17)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.1 (Tr. 17)',
    g.title = '3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em\n- Nhập viện\n- Nằm buồng bệnh nặng',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_1'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_1_1'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.1.1 (Tr. 17)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.1.1 (Tr. 17)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.1. Bù dịch đường uống',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.1. Bù dịch đường uống\n- Khuyến khích người bệnh uống nhiều Oresol áp lực thẩm thấu thấp hoặc nước trái cây (nước dừa, cam, chanh...).\n- Trẻ em: tổng lượng dịch cần uống khoảng 1,5 lần nhu cầu cơ bản (NCCB)/24 giờ, chia nhiều lần; điều chỉnh theo lượng mất tiếp diễn (sốt, nôn), lượng nước tiểu và diễn biến Hct.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_1_3'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.1.3 (Tr. 17)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.1.3 (Tr. 17)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.3. Theo dõi: độ ấm chi, CRT hoặc chỉ số tưới máu ngoại biên (PI), mạch, HA,',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.3. Theo dõi: độ ấm chi, CRT hoặc chỉ số tưới máu ngoại biên (PI), mạch, HA,\nnhững dấu hiệu cảnh báo, lượng dịch đưa vào, nước tiểu và Hct mỗi 4 - 6 giờ. (Xem phụ lục 14: Hướng dẫn tìm chỉ số tưới máu ngoại biên (PI) trên monitor đa thông số hoặc máy đo độ bão hòa oxy máu ngón tay).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_1_4_p1'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.1.4 (Tr. 17-18)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.1.4 (Tr. 17-18)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.4. Truyền dịch sốt xuất huyết Dengue có dấu hiệu cảnh báo',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.4. Truyền dịch sốt xuất huyết Dengue có dấu hiệu cảnh báo\n(Xem phụ lục 3,4: Sơ đồ truyền dịch trong sốt xuất huyết Dengue có dấu hiệu cảnh báo ở trẻ em)\na. Chỉ định truyền dịch\nKhi có ít nhất 1 trong các dấu hiệu sau:\n- Sốt xuất huyết Dengue có dấu hiệu cảnh báo\n- Không uống được nước.\n- Có dấu hiệu mất nước.\n- Uống không đủ lượng theo hướng dẫn kèm Hct tăng cao\nDịch truyền bao gồm: Ringer lactat, Ringer acetat, NaCl 0,9%.\nb. Phương thức truyền dịch\n(i) Nếu SXHD cảnh báo kèm chi mát, thời gian đổ đầy mao mạch (CRT) ≥ 3 giây hoặc PI thấp <0,7, mạch nhanh, HA bình thường: truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 10 ml/kg/giờ trong 1 giờ, sau đó đánh giá lại.\n- Nếu cải thiện lâm sàng và Hct: giảm tốc độ 6 - 7 ml/kg/giờ (Xem phần (ii)).\n- Nếu sốc: LR hoặc NaCl 0,9% 20 ml/kg/giờ (xem thêm phụ lục 6 Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue ở trẻ em)\n(ii) Nếu SXHD cảnh báo có chỉ định truyền dịch: Truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9%: 6 - 7 ml/kg/giờ trong 1 - 3 giờ, sau đó 5 ml/kg/giờ trong 2 - 4 giờ, 3 ml/kg/giờ trong 2 - 4 giờ sau đó 1,5 ml/kg/giờ.\n- Nếu lâm sàng tiếp tục cải thiện, xem xét ngưng dịch sau 24 - 48 giờ. Theo dõi lâm sàng, lượng dịch đưa vào, nước tiểu và Hct mỗi 4 - 6 giờ\n- Nếu sốc và Hct tăng:\n+ Khi tổng dịch truyền ≤ 60 ml/kg: tăng tốc độ truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 10 - 20 ml/kg/giờ trong 1 giờ.\n+ Khi tổng dịch truyền > 60 ml/kg:\n• Nếu có tổn thương gan nặng: dùng dung dịch Albumin 10%',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_1_4_p1'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_1_4_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_1_4_p2'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.1.4 (Tr. 17-18)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.1.4 (Tr. 17-18)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.4. Truyền dịch sốt xuất huyết Dengue có dấu hiệu cảnh báo',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.1. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo trẻ em > 3.2.1.4. Truyền dịch sốt xuất huyết Dengue có dấu hiệu cảnh báo (tiếp)\n• Nếu không tổn thương gan nặng: chuyển sang cao phân tử truyền tĩnh mạch 10 - 20 ml/kg/giờ trong 1 giờ.\n* Lưu ý:\n- Nếu SXHD cảnh báo kèm chi lạnh, thời gian đổ đầy mao mạch (CRT) ≥ 3 giây hoặc PI thấp <0,7, lừ đừ hay vật vã, bứt rứt; huyết áp còn bình thường nhưng hiệu áp ≤ 25 mmHg: điều trị như sốc SXHD.\n- Thời gian truyền dịch: thường là không quá 24 - 48 giờ.',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_1_4_p2'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_1_4_p2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_2'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.2 (Tr. 18)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.2 (Tr. 18)',
    g.title = '3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn\n- Nhập viện\n- Nằm buồng bệnh nặng',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_2'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_2_1'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.2.1 (Tr. 18)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.2.1 (Tr. 18)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn > 3.2.2.1. Bù dịch đường uống',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn > 3.2.2.1. Bù dịch đường uống\n- Khuyến khích người bệnh uống nhiều Oresol áp lực thẩm thấu thấp, nước bù điện giải hoặc nước trái cây (nước dừa, cam, chanh...).\n- Người lớn: tổng lượng dịch cần uống khoảng 1,5 lần NCCB/24 giờ, chia nhiều lần;\nđiều chỉnh theo lượng mất tiếp diễn (sốt, nôn), lượng nước tiểu và diễn biến Hct',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_2_2'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.2.2 (Tr. 18-19)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.2.2 (Tr. 18-19)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn > 3.2.2.2. Truyền dịch sốt xuất huyết Dengue có dấu hiệu cảnh báo',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn > 3.2.2.2. Truyền dịch sốt xuất huyết Dengue có dấu hiệu cảnh báo\n(Xem Phụ lục 5: Sơ đồ truyền dịch trong sốt xuất huyết Dengue có dấu hiệu cảnh báo ở người lớn)\na. Chỉ định truyền dịch\nXem xét truyền dịch khi người bệnh nôn nhiều, không uống được hoặc uống không đủ lượng theo hướng dẫn kèm Hct tăng cao hoặc có dấu hiệu mất nước.\nb. Phương thức truyền dịch\n- Truyền Ringer lactat, Ringer acetat (nếu có tổn thương gan) hoặc NaCl 0,9% 6 ml/kg/giờ trong 1 -2 giờ, sau đó 3 ml/kg/giờ trong 2 - 4 giờ.\n- Theo dõi lâm sàng, Hct mỗi 2 – 4 giờ:\n+ Nếu chi ấm, CRT hoặc PI bình thường, mạch, HA ổn định, Hct giảm, nước tiểu ≥ 0,5 - 1 ml/kg/giờ: giảm tốc độ truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 1,5 ml/kg/giờ trong 6 - 18 giờ. Nếu lâm sàng tiếp tục cải thiện, có thể ngưng dịch sau 24 – 48 giờ.\n+ Nếu người bệnh có biểu hiện sốc (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, nhẹ, khó bắt, huyết áp kẹt, tụt, khó đo và Hct tăng): truyền dịch chống sốc như phác đồ điều trị sốc SXHD ở người lớn với liều chống sốc đầu tiên là cao phân tử 10 - 15 ml/kg/giờ. Chú ý: điều trị toan hóa máu, xuất huyết, hạ đường huyết, hạ calci máu nếu có.',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_2_2'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_2_2_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_2_2_4'})
SET g.name = 'BYT-3848-2026 | Mục 3.2.2.4 (Tr. 19)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.2.2.4 (Tr. 19)',
    g.title = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn > 3.2.2.4. Theo dõi: độ ấm chi, CRT hoặc PI, mạch, HA, lượng dịch đưa vào, nước tiểu',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo > 3.2.2. Điều trị sốt xuất huyết Dengue có dấu hiệu cảnh báo người lớn > 3.2.2.4. Theo dõi: độ ấm chi, CRT hoặc PI, mạch, HA, lượng dịch đưa vào, nước tiểu\nvà Hct mỗi 4 - 6 giờ. (Xem phụ lục 14: Hướng dẫn tìm chỉ số tưới máu ngoại biên (PI) trên monitor đa thông số hoặc máy đo độ bão hòa oxy máu ngón tay).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p1'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh\n(Xem phụ lục 6,7: Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue ở trẻ em).\nLưu ý: Đối với trẻ thừa cân hoặc béo phì, sử dụng cân nặng hiệu chỉnh để truyền dịch.\n(Xem Phụ lục 11: Cân nặng hiệu chỉnh truyền dịch người bệnh dư cân béo phì)\n- Trong 1 giờ đầu, phải thay thế nhanh chóng lượng huyết tương mất:\n+ Ringer lactat hoặc NaCl 0,9% 20 ml/kg/giờ.\n+ Ringer lactat hoặc NaCl 0,9% 20 ml/kg/30 phút trường hợp tụt HA nặng (HA tâm thu:\ntrẻ < 10 tuổi < [70 + (2 × tuổi tính bằng năm)] mmHg, trẻ ≥ 10 tuổi < 90 mmHg).\n- Sau đó đánh giá lại lâm sàng, Hct:\na. Nếu cải thiện lâm sàng (mạch giảm, HA bình thường, hết kẹt)\n+ Tiếp tục truyền Ringer lactat hoặc NaCl 0,9% tốc độ 10 ml/kg/giờ x 1 - 2 giờ, sau đó 7 ml/kg/giờ trong 1 - 2 giờ, 5 ml/kg/giờ x 3 - 4 giờ, 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ, xem xét ngưng dịch truyền sau 24 - 48 giờ.\nb. Nếu không cải thiện lâm sàng (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, nhẹ, HA còn tụt hoặc kẹt, hiệu áp ≤ 20 mmHg).\n(i) Nếu hematocrit còn tăng cao hoặc ≥ 40%:',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p1'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p2'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh (tiếp)\n- Chuyển sang truyền cao phân tử (CPT) 10 - 20 ml/kg/giờ trong 1 giờ. Cao phân tử được chọn trong SXHD là dextran 40 trong NaCl 0,9%, dextran 70 trong NaCl 0,9%, hoặc 6% HES 200. Tác dụng phụ của CPT là rối loạn đông máu, tổn thương gan, thận đặc biệt là khi tổng liều CPT >60 ml/kg. Trường hợp không có dextran 40, dextran 70 hoặc 6% HES 200, có thể thay thế bằng dung dịch 6% HES 130 hoặc gelatin, nhưng cần theo dõi sát đáp ứng điều trị (cải thiện lâm sàng, Hct) vì khả năng tăng thể tích ít và thời gian lưu trong lòng mạch ngắn.\n- Lưu ý khi sử dụng dung dịch cao phân tử: WHO (2025) khuyến cáo ưu tiên dung dịch tinh thể; chỉ sử dụng dung dịch cao phân tử theo chỉ định trong phác đồ. Ưu tiên dextran hoặc gelatin; hạn chế dùng HES (hydroxyethyl starch) do làm tăng nguy cơ tổn thương thận cấp, rối loạn đông máu và tử vong ở người bệnh nặng – chỉ dùng khi không có lựa chọn thay thế, không dùng ở người bệnh tổn thương thận cấp, rối loạn đông máu nặng, tổn thương gan nặng hoặc nhiễm khuẩn huyết; theo dõi chức năng thận, đông máu.\n- Nếu không cải thiện lâm sàng, Hct tăng cao: Cần hội chẩn, xét nghiệm Albumin máu, khí máu động mạch hoặc tĩnh mạch, đường huyết, điện giải đồ, lactat máu và xem xét chỉ định truyền dung dịch Albumin. Truyền CPT 10 - 20 ml/kg/giờ trong 1 giờ, hoặc truyền Albumin 10% khi có chỉ định và xử trí như sốc SXHD nặng. Điều trị toan, xuất huyết, hạ đường huyết, hạ calci máu nếu có (xem phần điều trị ABCD).',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p2'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p3'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh (tiếp)\nĐo HA động mạch xâm lấn, áp lực tĩnh mạch trung tâm hoặc siêu âm POCUS khảo sát sự thay đổi đường kính của tĩnh mạch chủ dưới theo nhịp thở\n- Nếu cải thiện lâm sàng, hematocrit giảm: giảm tốc độ CPT dần 10 ml/kg/giờ x 1 giờ, sau đó 7 ml /kg/giờ x 1 - 2 giờ, tiếp đến là 5 ml/kg/giờ x 1 - 2 giờ. Đánh giá lâm sàng, Hct sau mỗi lần chuyển tốc độ truyền.\n+ CPT tốc độ 5 ml/kg/giờ kèm ra sốc (tỉnh táo, tay chân ấm, thời gian đổ đầy mao mạch < 2 giây, PI bình thường, mạch và huyết áp bình thường theo tuổi, nước tiểu ≥ 0,5 - 1 ml/kg/giờ) và Hct bình thường kèm lactat máu bình thường: Chuyển sang truyền Ringer lactat hoặc NaCl 0,9% tốc độ 5 ml/kg/giờ x 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ, xem xét ngưng dịch truyền sau 24 - 48 giờ\n+ CPT tốc độ 5 ml/kg/giờ kèm sốc: CPT tốc độ 10-20 ml/kg/giờ (xem Phụ lục 8:\nSơ đồ truyền dịch trong sốc sốt xuất huyết Dengue nặng ở trẻ em)\n(ii) Nếu hematocrit ≤ 35% hoặc giảm 20% so với ban đầu:\n- Cần phải thăm khám để phát hiện xuất huyết nội và truyền máu, tốt nhất là truyền hồng cầu lắng 5 ml/kg hoặc máu toàn phần mới (mới lấy < 7 ngày) 10 ml/kg, tốc độ truyền tùy tình trạng chảy máu và hematocrit, thường trong 1 - 2 giờ, song song đó truyền CPT 10 ml/kg/giờ. Xem xét truyền huyết tương tươi đông lạnh để cầm máu (Xem phụ lục 12: Lưu đồ xử trí xuất huyết tiêu hóa trên nặng sốt xuất huyết Dengue).\nSau 1 giờ, đánh giá lại tình trạng lâm sàng, hematocrit.\n- Nếu cải thiện lâm sàng, hematocrit > 35%.',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p3'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p4'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.2. Bù dịch nhanh (tiếp)\n+ Tiếp tục giảm dần CPT 7 ml/kg/giờ x 1 - 2 giờ, sau đó 5 ml/kg/giờ x 1 - 2 giờ.\nSau đó đánh giá lại tình trạng lâm sàng, hematocrit.\n+ Nếu ra sốc: chuyển sang điện giải Ringer lactat hay NaCl 0,9% 5 ml/kg/giờ trong 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ, sau đó 1,5 ml/kg/giờ. Có thể xem xét ngưng dịch truyền sau 24 - 48 giờ.\n- Theo dõi:\n+ Dấu hiệu sinh tồn (DHST), độ ấm chi, CRT hoặc PI, SpO2: mỗi 15 – 30 phút trong giờ đầu chống sốc và sau mỗi lần thay đổi tốc độ dịch, mỗi 1 giờ trong thời gian bù dịch nhanh, mỗi 2 – 4 giờ khi mới ra sốc và mỗi 4 – 6 giờ khi đã ổn định.\nHct mỗi 1 giờ trong lúc bù dịch nhanh hồi sức sốc, sau đó mỗi 4 – 6 giờ khi ra sốc. (Xem phụ lục 14: Hướng dẫn tìm chỉ số tưới máu ngoại biên (PI) trên monitor đa thông số hoặc máy đo độ bão hòa oxy máu ngón tay).\n+ Nước tiểu mỗi 1 giờ khi đang sốc (đặt ống thông tiểu khi cần), mỗi 4 – 6 giờ khi đã ra sốc ổn định.\n+ Lượng nước xuất nhập.\n- Nếu không cải thiện lâm sàng và Hct: Xem xét truyền máu, truyền CPT 10 – 20 ml/kg/giờ trong 1 giờ. Nếu chưa có catheter động mạch nên xét nghiệm khí máu tĩnh mạch để xác định toan máu dựa vào pH và HCO3 và xét nghiệm đường huyết, điện giải đồ, lactat máu. Điều trị toan, xuất huyết, hạ đường huyết, hạ calci máu nếu có.\nĐo HA động mạch xâm lấn (động mạch cổ tay), đo áp lực tĩnh mạch trung tâm (CVP) hoặc siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở và xử trí như sốc SXHD nặng.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p4'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_2_p4'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_1_3'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.1.3 (Tr. 21-22)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.1.3 (Tr. 21-22)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.3. Đo áp lực tĩnh mạch trung tâm (CVP)',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.3. Đo áp lực tĩnh mạch trung tâm (CVP)\n- Vị trí: tĩnh mạch được chọn đo CVP trong SXHD là tĩnh mạch nền ở khuỷu tay (không dùng tĩnh mạch cảnh trong, tĩnh mạch dưới đòn do nguy cơ xuất huyết) bằng phương pháp Seldinger cải tiến dưới hướng dẫn siêu âm để tăng tỉ lệ thành công, ít biến chứng, hoặc sử dụng kỹ thuật bộc lộ tĩnh mạch để đặt CVP.\n- Phương pháp đo: có thể qua cột nước hoặc monitor. Nếu có điều kiện, nên đo CVP qua monitor để theo dõi liên tục.\n- Chỉ định đo CVP\n+ Quá tải, nghi ngờ quá tải.\n+ Sốc kéo dài, sốc không đáp ứng với bù dịch ≥ 60 ml/kg cân nặng.\n+ Tái sốc.\n+ Sốc kèm bệnh lý tim, phổi, thận.\n+ Sốc ở trẻ nhũ nhi, béo phì.\n- Phân tích kết quả CVP\n+ Bình thường CVP 5 -10 cmH2O; Thấp khi CVP ≤ 5cmH2O; Cao khi CVP ≥ 15 cmH2O.\n+ Xử trí luôn phải kết hợp giữa lâm sàng, hematocrit và CVP.\n- Khi có tĩnh mạch trung tâm nên xét nghiệm ScvO2 để đánh giá sử dụng O2. Trị số ScvO2 bình thường là ≥ 70%.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_3'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_1_4'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.1.4 (Tr. 22)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.1.4 (Tr. 22)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.4. Siêu âm POCUS khảo sát sự thay đổi đường kính của tĩnh mạch chủ dưới (IVC)',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.1. Điều trị sốc sốt xuất huyết Dengue trẻ em > 3.3.1.4. Siêu âm POCUS khảo sát sự thay đổi đường kính của tĩnh mạch chủ dưới (IVC)\ntheo nhịp thở ở người bệnh còn tự thở để giúp đánh giá thể tích dịch nội mạch thay thế CVP.\nXử trí luôn phải kết hợp giữa lâm sàng, hematocrit và Siêu âm POCUS (tĩnh mạch chủ dưới ).\nThể tích tuần hoàn\nNgười lớn:\nđường kính\nIVC\nTrẻ em: Tỷ lệ đường kính\nIVC/động mạch chủ bụng\nChỉ số xẹp IVC theo nhịp thở\nHướng xử trí\n1. Bình thường 1,5 – 2,1 cm 0,8 - 1,2 20% - 50%.\nTruyền dịch duy trì hoặc ngưng dịch\n2. Thiếu dịch Nhỏ < 1,5 cm < 0,8 > 50% (IVC nhỏ và xẹp gần hoàn toàn cả 2 thì hô hấp) Bù dịch nhanh LR/CPT theo phác đồ\n3. Dư dịch / Quá tải\nTo > 2,1 cm > 1,2 < 20%.\n(IVC căng phồng cả 2 thì hô hấp)\n- Ngưng dịch\n- Xem xét thuốc tăng co bóp cơ tim và vận mạch hoặc thuốc lợi tiểu',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_4'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_1_4'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_2'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.2 (Tr. 22)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.2 (Tr. 22)',
    g.title = '3.3.2. Điều trị sốc sốt xuất huyết Dengue người lớn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3.2. Điều trị sốc sốt xuất huyết Dengue người lớn\n(Xem phụ lục 9: Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue ở người lớn).',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_2'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_2_2_p1'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.2.2 (Tr. 22-23)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.2.2 (Tr. 22-23)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.2. Điều trị sốc sốt xuất huyết Dengue người lớn > 3.3.2.2. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.2. Điều trị sốc sốt xuất huyết Dengue người lớn > 3.3.2.2. Bù dịch nhanh\n- Trong 1 giờ đầu, phải thay thế nhanh chóng lượng huyết tương mất đi bằng Ringer lactat hoặc NaCl 0,9% 15 ml/kg/giờ.\n- Sau đó đánh giá lâm sàng, Hct:\na. Nếu cải thiện lâm sàng (chi ấm, CRT hoặc PI bình thường, mạch bình thường, HA bình thường, hiệu áp > 20 mmHg): Tiếp tục truyền Ringer lactat hoặc NaCl 0,9% tốc độ 10 ml/kg/giờ x 2 giờ. Nếu người bệnh cải thiện lâm sàng và hematocrit giảm, giảm tốc độ Ringer lactat hoặc NaCl 0,9% 6 ml/kg/giờ trong 2 giờ, sau đó 3 ml/kg/giờ trong 5 - 7 giờ, sau đó 1,5 ml/kg/giờ trong 12 giờ. Xem xét ngưng dịch truyền sau 24 giờ.\nb. Nếu không cải thiện lâm sàng (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, nhẹ, HA còn tụt, hiệu áp ≤ 20 mmHg)\n(i) Nếu hematocrit giảm > 20% hematocrit lúc vào sốc, hoặc hematocrit < 35%: tiếp tục chống sốc bằng truyền nhanh dung dịch điện giải trong khi chờ máu, khẩn trương truyền hồng cầu lắng 5-10 ml/kg hoặc máu toàn phần 10-20 ml/kg trong 1-2 giờ. (Xem phụ lục 12: Lưu đồ xử trí xuất huyết tiêu hóa trên nặng sốt xuất huyết Dengue).\n(ii) Nếu hematocrit tăng, không đổi, hoặc giảm < 20% hematocrit lúc vào sốc: chuyển sang truyền cao phân tử (CPT) 10 - 15 ml/kg/giờ trong 1 giờ. Sau đó đánh giá lại:\n- Nếu cải thiện lâm sàng: xem phần (a)\n- Nếu không cải thiện lâm sàng: xem phần điều trị sốc SXHD nặng người lớn.',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_2_2_p1'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_3_2_2_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_3_2_2_p2'})
SET g.name = 'BYT-3848-2026 | Mục 3.3.2.2 (Tr. 22-23)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.3.2.2 (Tr. 22-23)',
    g.title = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.2. Điều trị sốc sốt xuất huyết Dengue người lớn > 3.3.2.2. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.3. Điều trị sốc sốt xuất huyết Dengue > 3.3.2. Điều trị sốc sốt xuất huyết Dengue người lớn > 3.3.2.2. Bù dịch nhanh (tiếp)\nLưu ý: Tất cả sự thay đổi tốc độ truyền phải dựa vào độ ấm chi, CRT hoặc PI, mạch, huyết áp, lượng bài tiết nước tiểu, tình trạng tim phổi, hematocrit mỗi 1 hoặc 2 giờ một lần và các phương pháp đánh giá khả năng đáp ứng bù dịch (PLR, PPV, SVV, IVC, CVP…) (Xem phụ lục 14: Hướng dẫn tìm chỉ số tưới máu ngoại biên (PI) trên monitor đa thông số hoặc máy đo độ bão hòa oxy máu ngón tay).\n- Hematocrit nền ở nam 15 - 40 tuổi là 43%, ở nữ 15 - 40 tuổi là 38%.\n- Trong trường hợp tổn thương gan, chống chỉ định sử dụng Ringer lactat chỉ có tính tương đối, ưu tiên dùng Ringer acetat nếu men gan AST, ALT ≥ 1000 U/L.\n- Trường hợp tái sốc (tình trạng sốc trở lại sau khi huyết động ổn định hơn 6 giờ) cần được đánh giá hematocrit như trên để xử lý truyền dịch. Tuy nhiên thời gian truyền dịch có thể ngắn hơn tùy vào thời điểm tái sốc, lâm sàng và diễn tiến hematocrit.\n- Cân nặng hiệu chỉnh chống sốc ở người lớn (Xem phụ lục 11: Cân nặng hiệu chỉnh truyền dịch người bệnh thừa cân béo phì)\n+ BMI < 25 kg/m2: sử dụng CN thực.\n+ BMI ≥ 25 kg/m2: sử dụng CN hiệu chỉnh.\nCN hiệu chỉnh = CN lý tưởng + 0,4 x (CN thực - CN lý tưởng).\nCN lý tưởng (kg)\n+ Nữ: 45,5 + 0,91 x (chiều cao (cm) - 152,4).\n+ Nam: 50,0 + 0,91 x (chiều cao (cm) - 152,4).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1 (Tr. 23)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1 (Tr. 23)',
    g.title = '3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em\nTrường hợp người bệnh vào viện trong tình trạng sốc nặng (mạch quay không bắt được, huyết áp không đo được (HA=0)) hoặc tụt huyết áp nặng (HA tâm thu < 70 mmHg ở trẻ > 1 tuổi) hoặc hiệu áp ≤ 10 mmHg thì phải xử trí rất khẩn trương.\nĐánh giá ngay đường thở, nhịp thở, mạch trung tâm (mạch cảnh, mạch bẹn; mạch cánh tay ở nhũ nhi) và dấu hiệu tuần hoàn: nếu không có mạch trung tâm hoặc không có dấu hiệu tuần hoàn, tiến hành hồi sinh tim phổi theo quy trình cấp cứu ngừng tuần hoàn;\nnếu còn mạch trung tâm, xử trí theo phác đồ sốc SXHD nặng dưới đây và đánh giá lại liên tục.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p1'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh\n(Xem phụ lục 8: Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue nặng ở trẻ em)\n- Truyền dịch nhanh: dùng bơm tiêm to bơm trực tiếp vào tĩnh mạch Ringer lactat hoặc NaCl 0,9% với tốc độ 20 ml/kg cân nặng trong vòng 15 phút.\nLưu ý: Đối với trẻ thừa cân hoặc béo phì, sử dụng cân nặng hiệu chỉnh để truyền dịch (Xem phụ lục 11: Cân nặng hiệu chỉnh truyền dịch người bệnh thừa cân béo phì).\n- Sau đó đánh giá lại mạch và huyết áp người bệnh, có 3 khả năng xảy ra:\na. Nếu mạch rõ, huyết áp bình thường hết kẹt: dung dịch CPT 10 ml/kg/giờ trong 1 giờ (CPT: dextran 40 trong NaCl 0,9%, dextran 70 trong NaCl 0,9%, hoặc 6% HES 200).\nSau đó nếu cải thiện lâm sàng và Hct giảm ≤ 10% so với ban đầu thì giảm tốc độ truyền CPT 7 ml/kg/giờ trong 1 - 2 giờ, sau đó 5 ml/kg/giờ trong 1 - 2 giờ. Sau đó nếu ra sốc và Hct bình thường sẽ chuyển sang truyền dung dịch điện giải Ringer lactat hoặc NaCl 0,9% 5 ml/kg/giờ trong 2 - 4 giờ, tiếp đến là 3 ml/kg/giờ trong 4-6 giờ, sau đó 1,5 ml/kg/giờ Xem xét ngưng dịch sau 24 - 48 giờ nếu mạch, huyết áp, Hct bình thường hoặc nước tiểu ≥ 0,5 ml/kg/giờ.\nb. Nếu mạch = 0, huyết áp = 0 dung dịch CPT 20 ml/kg/giờ trong 1 giờ. Sau đó nếu cải thiện lâm sàng và Hct giảm, giảm CPT 10 ml/kg/giờ (xem phần a).\nc. Nếu mạch nhanh, huyết áp còn kẹt hoặc huyết áp hạ: truyền dung dịch CPT 15 - 20 ml/kg/giờ, có 2 khả năng xảy ra:\n- Nếu cải thiện lâm sàng thì xử trí theo (a).\n- Nếu không cải thiện lâm sàng, kiểm tra Hct:\n(i) Nếu Hct cao hay > 40%: truyền CPT 10 - 20 ml/kg/giờ.',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p1'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p2'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh (tiếp)\n- Nếu cải thiện lâm sàng thì xử trí theo (a).\n- Nếu còn sốc: Sốc thất bại bù dịch (Sốc SXHD thất bại bù dịch: Còn sốc với tổng lượng dịch điện giải và cao phân tử đã bù ≥ 40–60 ml/kg.)\n- Hội chẩn khoa, hội chẩn bệnh viện hoặc hội chẩn tuyến trên.\n- Điều trị toan, xuất huyết, hạ đường huyết, hạ calci máu nếu có (Xem phần điều trị ABCD).\n- Xem xét đặt nội khí quản giúp thở.\n- Xét nghiệm Hct, đo áp lực tĩnh mạch trung tâm (CVP) hoặc siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở, đo HA động mạch xâm lấn, đánh giá chức năng tim nếu được. Sau đó có 3 khả năng xảy ra:\n- CVP < 10 cmH2O hoặc siêu âm POCUS thiếu dịch (đường kính của tĩnh mạch chủ dưới nhỏ và xẹp gần hoàn toàn cả 2 thì hô hấp): Truyền CPT 10-20 ml/kg/giờ hoặc chỉ định truyền dung dịch Albumin 10% khi có chỉ định:\n+ Chỉ định truyền dung dịch Albumin 10% khi:\n• Albumin máu <2,5 g/dL.\n• Người bệnh ARDS.\n• Hoặc tổng lượng CPT ≥ 40- 60 ml/kg và huyết động không ổn định còn có chỉ định CPT.\n+ Lưu ý: Dùng dung dịch Albumin 10% không phối hợp CPT. Hiệu quả của truyền Albumin: giảm tổng lượng cao phân tử, tăng áp lực keo, giảm tác dụng không mong muốn của cao phân tử.\n+ Cách pha: Nồng độ Albumin 10%: 1 lọ Albumin 20% 50 ml + 50 ml NaCl 0,9% = 100 ml Albumin 10%.\n+ Liều Albumin (g) = [nồng độ Albumin cần đạt (g/dL) - nồng độ Albumin hiện tại (g/dL)] x thể tích huyết tương (0,8 x cân nặng (kg)).\n+ Tốc độ truyền Albumin 5 - 20 ml/kg/giờ tùy thuộc theo tình trạng huyết động học của người bệnh.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p3'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh (tiếp)\n+ Đánh giá lâm sàng, Hct, Albumin máu sau truyền Albumin mỗi 4 - 6 giờ. Có thể lặp lại truyền Albumin nếu nồng độ Albumin máu thấp < 2,5 g/dL và người bệnh vẫn còn thất thoát dịch.\n- CVP 10 - 15 cmH2O hoặc siêu âm POCUS nghi thiếu dịch kèm không có dấu hiệu quá tải: Nghiệm pháp nâng chân thụ động (PLR) hoặc nghiệm pháp truyền dịch CPT 5 ml/kg/30 phút. Nếu lâm sàng cải thiện hoặc siêu âm cung lượng tim tăng ≥ 10% hoặc PI tăng ≥ 10%, người bệnh còn thiếu dịch sẽ đáp ứng tốt với bù dịch thì tiếp tục bù dịch. Nếu có dấu hiệu quá tải (xem phần điều trị dư dịch).\n- CVP > 15 cmH2O hoặc siêu âm POCUS dư dịch (đường kính của tĩnh mạch chủ dưới to và căng cả 2 thì hô hấp):\n+ Nếu sốc: adrenalin liều 0,05 - 1 µg/kg/phút hoặc noradrenalin liều 0,05 - 1 µg/kg/phút trong trường hợp giảm kháng lực mạch máu. Sau đó nếu còn sốc: hội chẩn, điều trị ABCD, đo cung lượng tim nếu có.\n+ Nếu có dấu hiệu quá tải hoặc phù phổi: ngưng dịch và cho thuốc tăng co cơ tim dobutamin liều 5 - 10 µg/kg/phút.\n+ Xem thêm phần 4.3. Dư dịch, quá tải sốt xuất huyết Dengue.\n(ii) Nếu Hct thấp (< 35%) hoặc giảm > 20% so với ban đầu.\n- Cần phải thăm khám để phát hiện xuất huyết nội và truyền máu, tốt nhất là truyền hồng cầu lắng (HCL) 5 ml/kg hoặc máu toàn phần 10 ml/kg. Tốc độ truyền tùy tình trạng chảy máu và hematocrit, thường trong 1 - 2 giờ, song song đó truyền CPT 10 ml/kg/giờ. Xem xét truyền huyết tương tươi đông lạnh để cầm máu (Xem phần điều trị xuất huyết nặng).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p4'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.3. Bù dịch nhanh (tiếp)\n- Nếu mạch, huyết áp vẫn không đo được: bơm tĩnh mạch trực tiếp dung dịch cao phân tử 20 ml/kg/15 phút. Nên đo CVP hoặc siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở để có phương hướng xử trí.\n* Những lưu ý khi truyền dịch:\n- Ngừng truyền dịch tĩnh mạch khi huyết áp và mạch trở về bình thường, tiểu nhiều.\nNói chung không cần thiết bù dịch sau khi hết sốc 24 giờ.\n- Cần chú ý đến sự tái hấp thu huyết tương từ ngoài lòng mạch trở lại lòng mạch (Biểu hiện bằng huyết áp, mạch bình thường và hematocrit giảm), cần theo dõi triệu chứng phù phổi cấp nếu còn tiếp tục truyền dịch. Khi có hiện tượng bù dịch quá tải gây suy tim hoặc phù phổi cấp cần phải dùng thuốc lợi tiểu như furosemid 0,5 - 1 mg/kg/lần (tĩnh mạch). Trong trường hợp sau khi sốc hồi phục mà huyết áp kẹt nhưng chi ấm mạch chậm, rõ, tiểu nhiều thì không truyền dịch, nhưng vẫn lưu kim tĩnh mạch, theo dõi tại phòng cấp cứu.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Prior_Shock_Resuscitation=True', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p4'}), (n:DAGNode {name: 'Fluid_Overload'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_1_3_p4'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_4_p1'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.4 (Tr. 26)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.4 (Tr. 26)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.4. Tiêu chuẩn ngưng truyền dịch',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.4. Tiêu chuẩn ngưng truyền dịch\n- Lâm sàng ổn định, chi ấm, mạch rõ, HA ổn định, tiểu khá.\n- Hct ổn định.\n- Thời điểm ngưng truyền dịch thường 24 giờ sau khi hết sốc và người bệnh có các dấu hiệu của giai đoạn hồi phục, thường là sau ngày 6 - 7. Tổng dịch truyền thường 120 – 150 ml/kg trong trường hợp sốc SXHD. Trường hợp sốc SXHD nặng, thời gian truyền dịch và thể tích dịch truyền có thể nhiều hơn.\n- Ngưng dịch truyền khi có dấu hiệu quá tải hoặc dọa phù phổi.\n- Đối với người bệnh đến trong tình trạng sốc, đã được chống sốc từ tuyến trước thì điều trị như một trường hợp không cải thiện (tái sốc), cần lưu ý đến số lượng dịch đã được truyền từ tuyến trước để tính toán lượng dịch sắp đưa vào.\n- Nếu diễn tiến không thuận lợi, nên tiến hành:\n+ Đo CVP hoặc siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở, dùng vận mạch khi CVP cao > 15 cmH2O hoặc siêu âm POCUS đường kính của tĩnh mạch chủ dưới to và căng cả 2 thì hô hấp\n+ Theo dõi sát mạch, huyết áp, nhịp thở, da, niêm mạc, tìm xuất huyết nội để chỉ định truyền máu kịp thời.\n+ Thận trọng khi tiến hành thủ thuật tại các vị trí khó cầm máu như tĩnh mạch cổ, tĩnh mạch dưới đòn, động mạch bẹn, đùi.\n- Nếu huyết áp kẹt, nhất là sau một thời gian đã trở lại bình thường cần phân biệt các nguyên nhân sau:\n+ Hạ đường huyết.\n+ Tái sốc do không bù đắp đủ lượng dịch tiếp tục thoát mạch.\n+ Xuất huyết nội.\n+ Quá tải do truyền dịch hoặc do tái hấp thu.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_1_4_p1'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_1_4_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_4_p2'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.4 (Tr. 26)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.4 (Tr. 26)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.4. Tiêu chuẩn ngưng truyền dịch',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.4. Tiêu chuẩn ngưng truyền dịch (tiếp)\n- Khi điều trị sốc, cần phải chú ý đến điều chỉnh rối loạn điện giải và thăng bằng kiềm toan: hạ natri máu thường xảy ra ở hầu hết các trường hợp sốc nặng kéo dài và đôi khi có toan chuyển hóa. Do đó cần phải xác định mức độ rối loạn điện giải và nếu có điều kiện thì đo các khí trong máu ở người bệnh sốc nặng và người bệnh sốc không đáp ứng nhanh chóng với điều trị.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_1_5'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.1.5 (Tr. 26-27)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.1.5 (Tr. 26-27)',
    g.title = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.5. Theo dõi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4. Điều trị sốc sốt xuất huyết Dengue nặng > 3.4.1. Điều trị sốc sốt xuất huyết Dengue nặng trẻ em > 3.4.1.5. Theo dõi\n- DHST, độ ấm chi, CRT hoặc PI, SpO2: mỗi 15 – 30 phút trong giờ đầu chống sốc và sau mỗi lần thay đổi tốc độ dịch, mỗi 1 giờ trong thời gian bù dịch nhanh, mỗi 2\n– 4 giờ khi mới ra sốc và mỗi 4 – 6 giờ khi đã ổn định; Hct mỗi 1 giờ trong lúc bù dịch nhanh hồi sức sốc và sau đó mỗi 4 – 6 giờ khi ra sốc (Xem phụ lục 14: Hướng dẫn tìm chỉ số tưới máu ngoại biên (PI) trên monitor đa thông số hoặc máy đo độ bão hòa oxy máu ngón tay).\n- Lactat máu mỗi 2-4 giờ trong lúc hồi sức sốc.\n- CVP hoặc siêu âm POCUS nếu có điều kiện.\n- Nước tiểu mỗi 1 giờ khi đang sốc (đặt ống thông tiểu khi cần), mỗi 4 – 6 giờ khi đã ra sốc ổn định.\n- Lượng nước xuất nhập.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_2_p1'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.2 (Tr. 27-28)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.2 (Tr. 27-28)',
    g.title = '3.4.2. Điều trị sốc sốt xuất huyết Dengue nặng người lớn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4.2. Điều trị sốc sốt xuất huyết Dengue nặng người lớn\n(Xem phụ lục 10: Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue nặng ở người lớn).\n• Trước khi truyền dịch: đánh giá ngay đường thở, nhịp thở, mạch trung tâm (mạch cảnh, mạch bẹn) và dấu hiệu tuần hoàn; nếu không có mạch trung tâm, tiến hành hồi sinh tim phổi theo quy trình cấp cứu ngừng tuần hoàn.\n• Trường hợp người bệnh nhập viện trong tình trạng sốc nặng (mạch không bắt được (M = 0) và HA không đo được (HA=0)) thì khẩn trương truyền nhanh Ringer lactat hoặc NaCl 0,9% 15 ml/kg trong vòng 15 phút, đánh giá lại ngay sau liều bolus: nếu mạch, huyết áp chưa phục hồi hoặc phục hồi chưa ổn định, chuyển sang truyền cao phân tử 15 ml/kg/giờ trong 1 giờ (CPT: dextran 40 trong NaCl 0,9%, dextran 70 trong NaCl 0,9%, hoặc 6% HES 200), sau đó đánh giá lại lâm sàng và Hct; nếu huyết động phục hồi tốt (đạt tiêu chí cải thiện lâm sàng), tiếp tục dung dịch điện giải 15 ml/kg/giờ × 1 giờ và xử trí theo phần a.\na. Nếu cải thiện lâm sàng (chi ấm, CRT ≤ 2 giây, PI bình thường, mạch giảm, HA bình thường, hiệu áp > 20 mmHg) thì chuyển sang truyền Ringer lactat hoặc NaCl 0,9% 15 ml/kg/giờ x 1 giờ. Nếu huyết động cải thiện, chuyển sang Ringer lactat hoặc NaCl 0,9% tốc độ 10 ml/kg/giờ x 1-2 giờ, sau đó giảm liều còn 6 ml/kg/giờ trong vòng 2 giờ, sau đó 3 ml/kg/giờ trong 5-7 giờ, sau đó 1,5 ml/kg/giờ trong vòng 12 giờ.\nb. Nếu không cải thiện lâm sàng (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, HA còn tụt hoặc kẹt):\n- Hct tăng hoặc không đổi hoặc giảm < 20%: truyền CPT 10-15 ml/kg/giờ trong 1 giờ.\nSau đó đánh giá lại:\n+ Nếu lâm sàng cải thiện: xem phần a',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_2_p1'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_4_2_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_2_p2'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.2 (Tr. 27-28)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.2 (Tr. 27-28)',
    g.title = '3.4.2. Điều trị sốc sốt xuất huyết Dengue nặng người lớn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4.2. Điều trị sốc sốt xuất huyết Dengue nặng người lớn (tiếp)\n+ Nếu LS không cải thiện: hội chẩn chuyên gia, điều trị ABCD, đo CVP hoặc siêu âm POCUS hoặc đo cung lượng tim nếu có, xem xét đặt NKQ thở máy.\n- Nếu Hct giảm > 20% Hct lúc vào sốc hoặc Hct < 35%: truyền HCL 5-10 ml/kg hoặc máu toàn phần 10-20 ml/kg trong 1-2 giờ (Xem thêm điều trị Xuất huyết tiêu hóa trên nặng).\n- Nếu Hct tăng/ không đổi/ giảm < 20% Hct trước đó: thì truyền CPT 10 ml/kg/giờ trong 1 giờ.\n+ Nếu vẫn không cải thiện lâm sàng: đánh giá khả năng đáp ứng bù dịch (nghiệm pháp nâng chân thụ động hoặc nghiệm pháp truyền dịch, PPV, SVV, IVC, CVP…):\n• Có đáp ứng bù dịch (cung lượng tim hoặc PI tăng > 10%): CPT 10-15 ml/kg/giờ hoặc Albumin 10-20% khi có chỉ định\n• Không đáp ứng bù dịch hoặc có quá tải, phù phổi (CVP > 15 cmH2O hoặc siêu âm POCUS dư dịch): Nếu phù phổi thì ngưng dịch và sử dụng dobutamin 5-10 µg/kg/phút hoặc nếu sốc thì dùng adrenalin 0,05-1 µg/kg/phút hoặc noradrenalin 0,05 – 2 µg/kg/phút. Tìm nguyên nhân sốc khác. Xem thêm phần 4.3 Dư dịch, quá tải sốt xuất huyết Dengue.\n+ Nếu cải thiện lâm sàng: xem phần (a).\n- Nếu Hct giảm >20% Hct lúc vào sốc: truyền HCL 5-10 ml/kg hoặc máu toàn phần 10-20 ml/kg trong 1-2 giờ (Xem thêm điều trị Xuất huyết tiêu hóa trên nặng).\n- Xem xét truyền Albumin 10 - 20% khi người bệnh có Albumin máu ≤ 2,5 g/dL kèm một trong các tình huống sau:\n+ Người bệnh suy gan nặng, suy thận, ARDS.\n+ Hoặc tổng lượng CPT ≥ 20-30 ml/kg và huyết động không ổn định còn có chỉ định CPT.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_4_2_p3'})
SET g.name = 'BYT-3848-2026 | Mục 3.4.2 (Tr. 27-28)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.4.2 (Tr. 27-28)',
    g.title = '3.4.2. Điều trị sốc sốt xuất huyết Dengue nặng người lớn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3.4.2. Điều trị sốc sốt xuất huyết Dengue nặng người lớn (tiếp)\n- Sử dụng Albumin 10% - 20% truyền tĩnh mạch liều 1 g/kg trong 4 - 6 giờ. Albumin 20% chỉ sử dụng khi đang sốc nặng và phải theo dõi sát dấu hiệu quá tải. Nếu diễn tiến lâm sàng không thuận lợi, cần kiểm tra lại Albumin máu trước khi quyết định truyền thêm Albumin.\n- Siêu âm POCUS nếu có điều kiện',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_3_5'})
SET g.name = 'BYT-3848-2026 | Mục 3.5 (Tr. 28)',
    g.reference_id = 'BYT-3848-2026 | Mục 3.5 (Tr. 28)',
    g.title = '3. Điều Trị > 3.5. Tiêu chuẩn xuất viện',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '3. Điều Trị > 3.5. Tiêu chuẩn xuất viện\nXuất viện khi có đủ tất cả các tiêu chí sau đây:\na) Sau ngày 6 - 7 của bệnh và ít nhất 2-3 ngày sau khi ra sốc.\nb) Mạch, huyết áp, nhịp thở, nhiệt độ bình thường.\nc) Không sốt trong ít nhất 48 giờ mà không cần dùng thuốc hạ sốt.\nd) Tổng trạng tốt.\ne) Hematocrit bình thường hoặc ổn định.\nf) Số lượng tiểu cầu có xu hướng tăng, tốt nhất là trên 50 G/L',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_3_5'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_3_5'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_1_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.1.1 (Tr. 28)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.1.1 (Tr. 28)',
    g.title = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.1. Nguyên nhân',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.1. Nguyên nhân\nDo giảm tiểu cầu, rối loạn đông máu (đông máu nội mạch lan tỏa do sốc kéo dài), loét dạ dày - tá tràng, thiếu vitamin K',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_1'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_1_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.1.2 (Tr. 28-29)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.1.2 (Tr. 28-29)',
    g.title = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.2. Chẩn đoán',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.2. Chẩn đoán\nBiểu hiện đa dạng chảy máu mũi nặng, nôn ra máu, tiêu phân đen hoặc có máu, xuất huyết âm đạo, xuất huyết trong cơ, tiểu máu, xuất huyết phổi, não… đặc biệt xuất huyết tiêu hóa thường gặp.\nCác tình huống gợi ý xuất huyết nặng:\n- Người bệnh có xuất huyết lượng lớn hoặc tiến triển kèm huyết động không ổn định.\n- Sau khi điều trị chống sốc nhưng huyết động không ổn định kèm hematocrit giảm nhanh (> 20% so với hematocrit lúc vào sốc) hoặc hematocrit < 35%.\n- Sốc không cải thiện sau khi truyền dịch 40 - 60 ml/kg.\n- Hematocrit thấp khi vào sốc.\n- Toan chuyển hóa kéo dài hoặc tiến triển xấu mặc dù huyết áp tâm thu bình thường, đặc biệt khi có đau bụng, chướng bụng.\n- Các biểu hiện xuất huyết theo cơ quan.',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_2'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_1_3_p1'})
SET g.name = 'BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)',
    g.title = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.3. Điều trị xuất huyết tiêu hóa trên nặng',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.3. Điều trị xuất huyết tiêu hóa trên nặng\n• Ngưng ăn uống đường miệng.\n• Tránh đặt ống thông dạ dày ngoại trừ xuất huyết tiêu hóa ồ ạt thì nên đặt qua đường miệng.\n• Nếu huyết động ổn định: Điều trị nội khoa, xem xét hội chẩn nội soi tiêu hóa nếu còn xuất huyết nhiều và Hct giảm.\n- Omeprazol 1 mg/kg, ngày 2 lần, truyền tĩnh mạch, người lớn 40 mg x 2 lần/ngày TTM hoặc các thuốc ức chế bơm proton khác (PPI): pantoprazol, esomeprazol nếu nghi viêm loét dạ dày.\n• Nếu sốc:\n- Thở oxy\n- Thiết lập 2 đường truyền tĩnh mạch\n- Bù dịch chống sốc với dung dịch điện giải\n- Truyền máu, truyền huyết tương tươi đông lạnh, kết tủa lạnh và tiểu cầu đậm đặc nếu có rối loạn đông máu nặng.\n+ Truyền máu\n• Khi người bệnh có sốc nghi mất máu cần phải tiến hành xác định nhóm máu để truyền máu khi cần.\n• Chỉ định truyền máu.\nü Hct ≤ 35% kèm sốc thất bại hoặc đáp ứng kém với bù dịch ≥ 40 ml/kg.\nü Hct giảm nhanh > 20% kèm sốc thất bại hoặc đáp ứng kém với bù dịch.\nü Hct ≤ 40% kèm đang xuất huyết ồ ạt.\n• Truyền hồng cầu lắng hoặc máu toàn phần mới (mới lấy < 7 ngày) trong đó ưu tiên hồng cầu lắng.\nü Hồng cầu lắng 5 - 10 ml/kg, người lớn 250 – 500 ml hoặc\nü Máu toàn phần mới: 10 - 20 ml/kg. (Người lớn 500 – 1000 ml)\n+ Truyền huyết tương tươi đông lạnh\n• Chỉ định truyền huyết tương tươi đông lạnh: rối loạn đông máu nặng (PT > 2 lần bình thường hoặc INR > 1,5) kèm ít nhất 1 tiêu chuẩn:\nü Đang xuất huyết nặng.\nü Có chỉ định chọc màng phổi, màng bụng.\nü Truyền máu khối lượng lớn (≥ 1/2 thể tích máu).\n• Liều: 10 - 20 ml/kg/2 - 4 giờ. (Người lớn 300 -500 ml TTM 2-4 giờ)\n+ Truyền kết tủa lạnh',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_3_p1'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_3_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_1_3_p2'})
SET g.name = 'BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)',
    g.title = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.3. Điều trị xuất huyết tiêu hóa trên nặng',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.3. Điều trị xuất huyết tiêu hóa trên nặng (tiếp)\n• Chỉ định truyền kết tủa lạnh: đang xuất huyết nặng kèm fibrinogen < 1 g/L.\n• Liều: 1 túi/6 kg (1 túi chứa 150 mg fibrinogen). Người lớn 5-10 túi TTM 2-4 giờ.\n+ Truyền tiểu cầu\n• Chỉ định truyền tiểu cầu:\nü Tiểu cầu < 5 G/L (xem xét tùy từng trường hợp, như trước phẫu thuật, thủ thuật xâm lấn hoặc người bệnh đang dùng thuốc chống đông).\nü Tiểu cầu < 50 G/L kèm đang xuất huyết nặng hoặc có chỉ định chọc màng phổi, màng bụng.\n• Liều:\n• Người lớn: 1 đơn vị khối tiểu cầu gạn tách 250 – 300 ml (khoảng 3,0 × 10¹¹ tiểu cầu) hoặc 1 đơn vị khối tiểu cầu pool lọc bạch cầu 250 ml (≥ 3,0 × 10¹¹ tiểu cầu); có thể dùng khối tiểu cầu pool 150 ml (≥ 1,4 × 10¹¹ tiểu cầu).\n• Trẻ em: 1 đơn vị khối tiểu cầu điều chế từ 250 ml máu toàn phần (≥ 0,35 × 10¹¹ tiểu cầu)/5 kg cân nặng, không vượt quá liều người lớn; ưu tiên khối tiểu cầu pool thể tích nhỏ (40, 80, 120 ml) hoặc khối tiểu cầu gạn tách 120 ml phù hợp cân nặng.\n• Truyền ngay sau khi nhận chế phẩm, dùng bộ dây truyền máu mới, không làm ấm;\nthường truyền trong 30 – 60 phút, không quá 4 giờ mỗi đơn vị.\n• Đánh giá hiệu quả dựa vào tình trạng chảy máu và số lượng tiểu cầu sau truyền 1 giờ và/hoặc 24 giờ (có thể tính chỉ số CCI); mục tiêu là kiểm soát chảy máu, không nhằm đưa tiểu cầu về mức bình thường.\n- Xem xét vitamin K1 tiêm tĩnh mạch chậm 1 mg/kg/ngày (tối đa 10 mg/ngày; người lớn 10 mg/ngày), thường trong 3 ngày khi có rối loạn đông máu',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_3_p2'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_3_p2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_1_3_p3'})
SET g.name = 'BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)',
    g.title = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.3. Điều trị xuất huyết tiêu hóa trên nặng',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.1. Xuất huyết nặng sốt xuất huyết Dengue > 4.1.3. Điều trị xuất huyết tiêu hóa trên nặng (tiếp)\n- Omeprazol 1 mg/kg, ngày 2 lần, truyền tĩnh mạch, người lớn 40 mg x2/ngày truyền tĩnh mạch hoặc các thuốc ức chế bơm proton khác (PPI): pantoprazol, esomeprazol.\n- Nếu có chảy máu mũi nặng: Hội chẩn Tai Mũi Họng xem xét vấn đề đặt bấc mũi trước hoặc sau.\n- Hội chẩn nội soi tiêu hóa xem xét nội soi dạ dày cầm máu sau khi điều chỉnh rối loạn đông máu.\n- Nếu thất bại cầm máu với nội soi dạ dày: Hội chẩn bệnh viện hoặc hội chẩn liên viện, xem xét chụp mạch số hóa xóa nền (DSA) và nút mạch hoặc ngoại khoa để phẫu thuật cầm máu nếu cần.\n• Theo dõi:\n- Sinh hiệu, SpO2, các dấu hiệu xuất huyết.\n- Xét nghiệm Hct, chức năng đông máu, tiểu cầu, chức năng gan, chức năng thận, siêu âm POCUS.',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_3_p3'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_1_3_p3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.2 (Tr. 30)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2 (Tr. 30)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue\nSuy hô hấp cấp thường gặp trong sốc nặng, sốc kéo dài.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.1 (Tr. 31)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.1 (Tr. 31)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.1. Nguyên nhân',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.1. Nguyên nhân\n- Quá tải, phù phổi cấp\n- Toan chuyển hóa nặng\n- Tràn dịch màng phổi, màng bụng lượng nhiều gây chèn ép\n- Hội chứng suy hô hấp cấp tiến triển (ARDS)\n- Tổn thương thần kinh.\n- Viêm phổi bệnh viện',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Prior_Shock_Resuscitation=True', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_2_1'}), (n:DAGNode {name: 'Fluid_Overload'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_2_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.2 (Tr. 31)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.2 (Tr. 31)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.2. Chẩn đoán',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.2. Chẩn đoán\nNgười bệnh tăng nhịp thở, co kéo lồng ngực, rì rào phế nang giảm ở 2 đáy (tràn dịch màng phổi) hoặc có ran nổ, ran ngáy (viêm phổi), SpO2 thấp. Chẩn đoán dựa vào X- quang phổi, siêu âm POCUS phổi, khí máu',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_3_3'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.3.3 (Tr. 31)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.3.3 (Tr. 31)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3.3. Điều trị toan chuyển hóa nặng nếu có: natri bicarbonat 4,2% 2 ml/kg tĩnh mạch',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3.3. Điều trị toan chuyển hóa nặng nếu có: natri bicarbonat 4,2% 2 ml/kg tĩnh mạch\nchậm.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_3_4'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.3.4 (Tr. 31)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.3.4 (Tr. 31)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.4. Thở không xâm lấn áp lực dương liên tục qua mũi (NCPAP) hoặc thở máy',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.4. Thở không xâm lấn áp lực dương liên tục qua mũi (NCPAP) hoặc thở máy\nkhông xâm lấn khi thất bại oxy (không áp dụng cho xuất huyết tổn thương thần kinh).\nThông số ban đầu NCPAP: Áp lực 4-6 cmH2O và FiO2 40-60%, sau đó tăng dần áp lực 8- 10 cmH2O và FiO2 80- 100%. Đối với trẻ lớn và người lớn, có thể thở oxy lưu lượng cao qua mũi (HFNC) nếu có.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_3_5'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.3.5 (Tr. 31-32)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.3.5 (Tr. 31-32)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.5. Đặt nội khí quản thở máy',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.5. Đặt nội khí quản thở máy\nLưu ý ưu tiên sử dụng ketamin tiêm tĩnh mạch để an thần, giảm đau khi đặt nội khí quản trong sốt xuất huyết Dengue do ketamin không ảnh hưởng đáng kể đến huyết động học;\nhạn chế sử dụng midazolam, diazepam hoặc morphin vì có thể gây tác dụng phụ tụt huyết áp.\n•\nChỉ định đặt nội khí quản thở máy\n- Sốc SXHD kèm suy hô hấp thất bại với các phương pháp hỗ trợ hô hấp không xâm lấn (NCPAP, HFNC, thở máy không xâm lấn). Các tình huống cần cân nhắc đặt nội khí quản sớm:\n+ Tràn dịch màng bụng, màng phổi lượng nhiều gây chèn ép (thường vào N3 – N5 của bệnh), đáp ứng kém với NCPAP và dẫn lưu dịch màng bụng theo chỉ định.\n+ Phù phổi, quá tải dịch kèm sốc phải dùng vận mạch.\n+ ARDS.\n+ Đang thở NCPAP kèm tổn thương gan nặng (AST/ALT ≥ 1000 U/L hoặc tăng dần).\n+ Đang sốc, còn thở nhanh, rút lõm ngực khi thở NCPAP dù SpO2 ≥ 95% và cần duy trì tốc độ dịch truyền ≥ 7 ml/kg/giờ trong nhiều giờ.\n- SXHD tổn thương thần kinh kèm suy hô hấp:\n+ Suy hô hấp thất bại với thở oxy.\n+ Ngưng thở hoặc cơn ngưng thở.\n•\nThông số ban đầu thở máy:\n- Chế độ: Kiểm soát áp lực\n- Tần số thở:\n+ Trẻ nhũ nhi: 25-30 lần/phút\n+ Trẻ nhỏ: 20-25 lần/phút\n+ Trẻ lớn, người lớn: 16-20 lần/phút\n- Tỷ lệ I:E = 1:2\n- Áp lực thở vào (IP): 10-20 cmH2O\n- (Điều chỉnh để đạt thể tích khí lưu thông 6 – 8 ml/kg).\n- PEEP: 6-8 cmH2O (Khi có tăng áp lực ổ bụng nặng, có thể tăng PEEP ≤ áp lực ổ bụng (thường = 1/2 áp lực ổ bụng), PIP = IP + PEEP ≤ 30 + 1/2 áp lực ổ bụng (cmH2O), ARDS: Xem xét thở máy với chiến lược bảo vệ phổi (Vt 6 ml/kg, PEEP 8-16 cmH2O)).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_3_6_p1'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.3.6 (Tr. 32-33)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.3.6 (Tr. 32-33)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.6. Chọc hút màng bụng và chọc hút màng phổi.',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.6. Chọc hút màng bụng và chọc hút màng phổi.\n•\nCần hạn chế do nguy cơ xuất huyết ổ bụng, tràn máu màng phổi nặng có thể tử vong;\nđánh giá lợi ích – nguy cơ trước mỗi thủ thuật.\n•\nPhải điều chỉnh rối loạn đông máu trước khi chọc: truyền huyết tương tươi đông lạnh, kết tủa lạnh, tiểu cầu để phòng ngừa biến chứng chảy máu khi chọc hút.\n•\nChỉ định chọc hút - dẫn lưu màng bụng.\n- Suy hô hấp thất bại với thở NCPAP kèm tràn dịch màng bụng lượng nhiều có dấu hiệu chèn ép (siêu âm bụng: dịch ổ bụng nhiều, cơ hoành nâng cao, kém hoặc không di động) và áp lực ổ bụng cao > 27 cmH2O (≈ 20 mmHg).\n- Người bệnh thở máy: Áp lực ổ bụng > 34 cmH2O (≈ 25 mmHg) kèm áp lực tưới máu ổ bụng < 60 mmHg và thông số thở máy cao (PEEP: 14-16 cmH2O kèm IP: 28- 30 cmH2O và Vt < 6 ml/kg).\n- Lưu ý: áp lực ổ bụng đo qua bàng quang ở tư thế nằm ngửa, cuối thì thở ra (1 mmHg ≈ 1,36 cmH2O). Theo WSACS: ở người lớn, tăng áp lực ổ bụng khi ≥ 12 mmHg, hội chứng chèn ép khoang bụng khi > 20 mmHg kèm rối loạn chức năng cơ quan mới xuất hiện; ở trẻ em, tăng áp lực ổ bụng khi > 10 mmHg, hội chứng chèn ép khoang bụng khi > 10 mmHg kèm rối loạn chức năng cơ quan mới. Các ngưỡng 27 cmH2O, 34 cmH2O nêu trên là ngưỡng cân nhắc dẫn lưu trong SXHD, áp dụng kết hợp với tình trạng hô hấp, huyết động.\n•\nĐo áp lực ổ bụng gián tiếp bằng phương pháp đo áp lực bàng quang qua cột nước hoặc monitor. Kỹ thuật chọc hút – dẫn lưu màng bụng:\n- Tư thế: nằm ngửa, đầu cao.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_2_3_6_p2'})
SET g.name = 'BYT-3848-2026 | Mục 4.2.3.6 (Tr. 32-33)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.2.3.6 (Tr. 32-33)',
    g.title = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.6. Chọc hút màng bụng và chọc hút màng phổi.',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.2. Suy hô hấp sốt xuất huyết Dengue > 4.2.3. Điều trị > 4.2.3.6. Chọc hút màng bụng và chọc hút màng phổi. (tiếp)\n- Vị trí: xác định dưới hướng dẫn siêu âm (chọn vùng nhiều dịch, đánh giá độ sâu, tránh mạch máu, ruột, tạng); khi không có siêu âm: đường giữa, 2-3 cm dưới rốn.\n- Đâm kim luồn số 16-18G có gắn ống tiêm 20 ml thẳng góc với mặt da, vừa đâm vừa hút đến khi thấy dịch chảy ra ống tiêm.\n- Gỡ ống tiêm, rút nòng kim cùng lúc đẩy nhẹ catheter vào sâu trong khoang màng bụng. Gắn ba chia vào ống tiêm.\n- Hút dịch qua ống tiêm sau đó có thể gắn vào hệ thống dẫn lưu ổ bụng kín (dùng túi dẫn lưu kín nước tiểu).\n- Ngừng dẫn lưu khi không hoặc ít dịch chảy ra.\n- Rút kim luồn, ấn chặt 5-10 phút sau đó băng ép để dịch không rỉ qua vết thương.\n•\nChọc hút màng phổi.\n- Chỉ định: tràn dịch màng phổi lượng nhiều có dấu hiệu chèn ép phổi (phế âm giảm hoặc mất hẳn, X-quang: mờ hơn 1/2 hoặc toàn bộ phế trường, siêu âm: lượng dịch màng phổi nhiều hoặc phổi bị co nhỏ lại) gây suy hô hấp.\n- Kỹ thuật: đòi hỏi bác sĩ nhiều kinh nghiệm vì tai biến tràn máu màng phổi, có thể đặt nội khí quản thở máy nếu có điều kiện.\n+ Tư thế: nằm đầu cao.\n+ Vị trí: xác định dưới hướng dẫn siêu âm (vùng nhiều dịch, đánh giá độ sâu, tránh tạng); khi không có siêu âm: khoang liên sườn 4-5 đường nách giữa, ngang vú.\n+ Đâm kim luồn số 18 - 20G, có gắn ống tiêm 20 ml thẳng góc với mặt da, bờ trên xương sườn dưới (để tránh tổn thương mạch máu và thần kinh nằm ở bờ dưới xương sườn) vừa đâm vừa hút đến khi thấy dịch chảy ra ống tiêm. Gỡ ống tiêm.\nRút nòng kim cùng lúc đẩy nhẹ catheter vào sâu trong khoang màng phổi. Gắn ba chia vào ống tiêm.\n+ Hút dịch chậm qua ống tiêm.\n+ Ngừng hút dịch khi không hoặc ít dịch chảy ra.\n+ Không dẫn lưu màng phổi',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_3_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.3.1 (Tr. 33)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.3.1 (Tr. 33)',
    g.title = '4.3. Dư dịch, quá tải sốt xuất huyết Dengue > 4.3.1. Chẩn đoán',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.3. Dư dịch, quá tải sốt xuất huyết Dengue > 4.3.1. Chẩn đoán\n- Dư dịch ngoài lòng mạch: Phù nhẹ mi mắt, mặt, chi, bụng báng, không phù phổi.\n- Quá tải dịch, hoặc phù phổi: Phù nhẹ mi mắt, mặt, chi, bụng báng to, thở nhanh, tĩnh mạch cổ nổi, gan to, có thể kèm phù phổi: khó thở, ran rít, trào bọt hồng, phổi có ran ẩm, nổ, rì rào phế nang giảm, nhịp ngựa phi (gallop).\n- X-quang phổi, đo và theo dõi áp lực tĩnh mạch trung tâm.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Prior_Shock_Resuscitation=True', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_3_1'}), (n:DAGNode {name: 'Fluid_Overload'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_3_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_3_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.3.2 (Tr. 33-34)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.3.2 (Tr. 33-34)',
    g.title = '4.3. Dư dịch, quá tải sốt xuất huyết Dengue > 4.3.2. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.3. Dư dịch, quá tải sốt xuất huyết Dengue > 4.3.2. Điều trị\n•\nDư dịch, không phù phổi, kèm sốc ngày 4- 5 của bệnh.\n- Hct cao: Truyền dịch cao phân tử tốc độ 10 ml/kg trong 1–2 giờ hoặc Albumin 10% nếu có chỉ định.\n- Hct bình thường hoặc thấp: truyền máu, hồng cầu lắng 5 ml/kg/1 giờ.\n•\nQuá tải dịch, không phù phổi kèm huyết động học bình thường và Hct bình thường hoặc thấp ở ngày tái hấp thu (N6 - N7). Thường do Hct bị pha loãng do tái hấp thu.\n- Giảm tốc độ hoặc ngưng dịch truyền.\n- Nằm đầu cao thở NCPAP hoặc thở máy không xâm lấn.\n- Xem xét sử dụng dobutamin khi có giảm co bóp cơ tim.\n- Xem xét furosemid vào N7 của bệnh, liều thấp 0,5 mg/kg tĩnh mạch chậm sau đó xem xét truyền furosemid liên tục.\n- Theo dõi sát hô hấp (nhịp thở, cách thở, nhịp tim, rì rào phế nang), theo dõi lượng nước tiểu và xem xét ngưng dịch.\n•\nPhù phổi\n- Ngưng dịch.\n- Nằm đầu cao thở NCPAP hoặc thở máy không xâm lấn hoặc xâm lấn.\n- Dobutamin 5 - 10 µg/kg/phút.\n- Furosemid 0,5 - 1 mg/kg tĩnh mạch chậm lặp lại sau 1 giờ khi cần và tình trạng huyết động cho phép.\n* Lưu ý: Khi có tràn dịch màng bụng, màng phổi gây khó thở, SpO2 giảm xuống dưới 92%, nên cho người bệnh thở NCPAP trước. Nếu không cải thiện mới xem xét chỉ định chọc hút để giảm bớt dịch màng bụng, màng phổi.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Prior_Shock_Resuscitation=True', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_3_2'}), (n:DAGNode {name: 'Fluid_Overload'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_3_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_4'})
SET g.name = 'BYT-3848-2026 | Mục 4.4 (Tr. 34)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.4 (Tr. 34)',
    g.title = '4.4. Điều trị biến chứng toan chuyển hóa, hạ đường huyết, hạ calci máu, hạ natri',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.4. Điều trị biến chứng toan chuyển hóa, hạ đường huyết, hạ calci máu, hạ natri\nmáu',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_4_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.4.1 (Tr. 34)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.4.1 (Tr. 34)',
    g.title = '4.4. Điều trị biến chứng toan chuyển hóa, hạ đường huyết, hạ calci máu, hạ natri > 4.4.1. Ở trẻ em',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.4. Điều trị biến chứng toan chuyển hóa, hạ đường huyết, hạ calci máu, hạ natri > 4.4.1. Ở trẻ em\n- Toan chuyển hóa (pH < 7,35 và/hoặc HCO3- < 17 mmol/L): natri bicarbonat 4,2% 2 ml/kg tĩnh mạch chậm.\n- Hạ đường huyết (đường huyết < 40 mg/dL hay < 2,2 mmol/L): dextrose 30% 1 - 2 ml/kg tĩnh mạch chậm.\n- Hạ calci máu (calci ion hóa < 1 mmol/L): calci clorid 10% 0,1 - 0,2 ml/kg (tối đa 2\n- 5 ml/liều), pha loãng trong dextrose 5% 10 - 20 ml tĩnh mạch chậm 5 -10 phút.\n- Hạ natri máu nặng kèm rối loạn tri giác (natri máu < 125 mmol/L): natri clorid 3% 4 ml/kg truyền tĩnh mạch trong 30 phút, lặp lại khi cần.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_4_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.4.2 (Tr. 34-35)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.4.2 (Tr. 34-35)',
    g.title = '4.4. Điều trị biến chứng toan chuyển hóa, hạ đường huyết, hạ calci máu, hạ natri > 4.4.2. Ở người lớn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.4. Điều trị biến chứng toan chuyển hóa, hạ đường huyết, hạ calci máu, hạ natri > 4.4.2. Ở người lớn\n- Toan chuyển hóa nặng (pH < 7,2 và HCO3- < 10 mmol/L) kèm tổn thương thận cấp:\nnatri bicarbonat 4,2% 125 – 250 ml (tương đương 62,5 – 125 mmol bicarbonat) truyền tĩnh mạch trong 30 phút, kiểm tra lại khí máu sau truyền, mục tiêu pH ≥ 7,3;\ntổng liều không quá 1000 ml (500 mmol)/24 giờ. Đồng thời bảo đảm thông khí và điều trị nguyên nhân (sốc, giảm tưới máu).\n- Hạ đường huyết (đường huyết < 70 mg/dL hay < 3,9 mmol/L): truyền nhanh glucose 10% hoặc 30% với liều 15 – 25 g glucose, kiểm tra lại đường huyết sau 15 phút, sau đó truyền duy trì glucose; mục tiêu đường huyết 140 – 180 mg/dL (7,8 – 10 mmol/L).\n- Hạ calci máu (calci ion hóa < 1 mmol/L hoặc có triệu chứng): calci clorid 10% 10 – 20 ml (1 – 2 g) pha loãng trong glucose 5% hoặc NaCl 0,9% 10 – 20 ml, tiêm tĩnh mạch chậm trên 10 phút, theo dõi thoát mạch (có thể thay bằng calci gluconat 10% 20 – 30 ml).\n- Hạ natri máu nặng (natri máu < 125 mmol/L kèm rối loạn tri giác): natri clorid 3% truyền tĩnh mạch với tốc độ để tăng natri máu 1 – 2 mmol/L/giờ trong 1 – 2 giờ đầu hoặc đến khi cải thiện triệu chứng thần kinh, đánh giá lặp lại; không tăng natri máu quá 10 – 12 mmol/L/24 giờ (không quá 8 mmol/L/24 giờ ở người có nguy cơ cao hội chứng hủy myelin do thẩm thấu).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_5_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.5.1 (Tr. 35)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.5.1 (Tr. 35)',
    g.title = '4.5. Viêm cơ tim sốt xuất huyết Dengue > 4.5.1. Nguyên nhân',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.5. Viêm cơ tim sốt xuất huyết Dengue > 4.5.1. Nguyên nhân\nVi rút xâm nhập trực tiếp cơ tim hoặc cytokine gây viêm hoặc thiếu oxy mô và toan chuyển hóa hoặc do quá tải dịch',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_5_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.5.2 (Tr. 35)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.5.2 (Tr. 35)',
    g.title = '4.5. Viêm cơ tim sốt xuất huyết Dengue > 4.5.2. Chẩn đoán',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.5. Viêm cơ tim sốt xuất huyết Dengue > 4.5.2. Chẩn đoán\nDựa vào:\n- Lâm sàng: đau ngực, khó thở, tăng khi truyền dịch, phù phổi, ran ẩm, tim nhanh, nhịp ngựa phi (gallop), rối loạn nhịp tim, tụt huyết áp, sốc, gan to nhanh.\n- Cận lâm sàng:\n+ Tăng men tim (troponin I, CK-MB, BNP, NT-proBNP), lactat máu tăng, thay đổi điện giải đồ, thay đổi điện tâm đồ thay đổi ST-T, nhịp nhanh xoang, blốc nhĩ thất, ngoại tâm thu, rung nhĩ, nhanh thất, rung thất.\n+ Đánh giá huyết động: Ưu tiên sử dụng siêu âm tại giường (POCUS) đánh giá tiền tải (đo kích thước IVC và thay đổi theo hô hấp), đánh giá sức co bóp cơ tim (thất phải và trái), đánh giá dịch màng tim, đánh giá phổi-màng phổi, dịch ổ bụng nhằm phân biệt sốc tim với các cơ chế sốc khác như sốc giảm thể tích, sốc tắc nghẽn. Đo CVP.\n+ X-quang phổi thâm nhiễm 2 rốn phổi, hình cánh bướm, tràn dịch màng phổi, bóng tim to.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_5_3'})
SET g.name = 'BYT-3848-2026 | Mục 4.5.3 (Tr. 35-36)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.5.3 (Tr. 35-36)',
    g.title = '4.5. Viêm cơ tim sốt xuất huyết Dengue > 4.5.3. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.5. Viêm cơ tim sốt xuất huyết Dengue > 4.5.3. Điều trị\n- Theo dõi và hỗ trợ hô hấp sớm.\n- Nếu có chỉ định đặt nội khí quản, ưu tiên sử dụng ketamin\n- Sử dụng vận mạch: dobutamin, noradrenalin, adrenalin, milrinon.\n- Thuốc chống loạn nhịp tim (amiodaron, lidocain) hoặc tạo nhịp tim tạm thời (qua da hoặc đường tĩnh mạch) nếu có chỉ định\n- Điều chỉnh rối loạn điện giải.\n- Xem xét lọc máu liên tục (CRRT), thay huyết tương (TPE), truyền corticoid, IVIG nếu sốc kháng trị hoặc suy cơ quan tiến triển (không sử dụng thường quy; chỉ cân nhắc sau hội chẩn chuyên gia)\n- Xem xét chỉ định ECMO khi kém đáp ứng các biện pháp điều trị nội khoa\n- Theo dõi:\n+ DHST, SpO2, độ ấm chi, thời gian đổ đầy mao mạch (CRT) hoặc PI, huyết áp động mạch xâm lấn, áp lực tĩnh mạch trung tâm (CVP), siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở, siêu âm tim đánh giá phục hồi tổn thương tim.\n+ Xét nghiệm lactat máu, men tim.\n+ Dịch xuất nhập',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_6_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.6.1 (Tr. 36)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.6.1 (Tr. 36)',
    g.title = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.1. Nguyên nhân',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.1. Nguyên nhân\nTổn thương gan trong sốt xuất huyết Dengue thường do sốc gây giảm tưới máu gan.\nNgoài ra tổn thương gan có thể do độc lực vi rút Dengue, tăng phản ứng viêm hoặc do sử dụng các thuốc có hại với gan.',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both'],
    g.contradicting_signals = ['Baseline_Liver_Comorbidity=True'];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_6_1'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_6_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_6_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.6.2 (Tr. 36)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.6.2 (Tr. 36)',
    g.title = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.2. Phân độ tổn thương gan trong SXHD',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.2. Phân độ tổn thương gan trong SXHD\n- Nhẹ: AST và/hoặc ALT tăng trên giới hạn bình thường nhưng < 400 U/L.\n- Trung bình: AST, ALT 400 - < 1000 U/L.\n- Nặng: AST và/hoặc ALT ≥ 1000 U/L, có hoặc không có bệnh não gan.\n- Suy gan cấp: khi có biểu hiện vàng da, gan lớn, tăng men gan cao, tiểu cầu giảm kéo dài, thời gian Prothrombin > 15 giây, INR ≥ 1,5.',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both'],
    g.contradicting_signals = ['Baseline_Liver_Comorbidity=True'];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_6_2'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_6_2'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_6_3_p1'})
SET g.name = 'BYT-3848-2026 | Mục 4.6.3 (Tr. 36-37)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.6.3 (Tr. 36-37)',
    g.title = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.3. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.3. Điều trị\n• Điều trị tổn thương gan cấp trung bình:\n- Nhập viện điều trị.\n- Tránh dùng các thuốc hại gan.\n- Truyền dịch nếu có chỉ định.\n+ Tránh dùng dung dịch Ringer lactat, paracetamol trong trường hợp tổn thương gan mức độ trung bình, nặng.\n+ Dung dịch được chọn: NaCl 0,9% hoặc Ringer acetat, Dextrosaline. Hạn chế dùng dung dịch cao phân tử. Nếu có chỉ định truyền cao phân tử thì nên xem xét sử dụng dung dịch Albumin 5% hoặc 10%, nhất là khi có tổn thương gan nặng.\n• Điều trị tổn thương gan nặng, suy gan cấp: điều trị tương tự tổn thương gan trung bình kèm:\n- Hỗ trợ hô hấp khi cần.\n- Điều trị hạ đường huyết nếu có.\n- Hạn chế dịch 2/3-3/4 nhu cầu.\n- Điều trị rối loạn điện giải nếu có.\n- Vitamin K1 tiêm tĩnh mạch chậm 1 mg/kg/ngày (tối đa 10 mg/ngày; người lớn 10 mg/ngày), thường trong 3 ngày khi có rối loạn đông máu.\n- Điều trị rối loạn đông máu: truyền huyết tương tươi đông lạnh.\n- Kháng sinh phổ rộng khi nghi ngờ nhiễm khuẩn.\n• Trong bệnh não gan.\n- Xem xét truyền tĩnh mạch N-acetylcystein khi suy gan cấp nếu có điều kiện.\n- Liều N-acetylcystein: 100 mg/kg/ngày hoặc sử dụng N-acetylcystein theo phác đồ chia 3 mức liều tùy theo cân nặng trường hợp ngộ độc paracetamol.\nCân nặng\nLiều bắt đầu\nLiều thứ hai\nLiều thứ ba\n5-20 kg 150 mg/kg pha dung dịch pha loãng 3 ml/kg TTM trong 1 giờ 50 mg/kg pha dung dịch pha loãng 7 ml/kg TTM trong 4 giờ 100 mg/kg pha dung dịch pha loãng 14 ml/kg TTM trong 16 giờ\n21-40 kg 150 mg/kg pha dung dịch pha loãng 100 ml\nTTM trong 1 giờ 50 mg/kg pha dung dịch pha loãng 250 ml TTM trong 4 giờ 100 mg/kg pha dung dịch pha loãng 500 ml TTM trong 16 giờ',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both'],
    g.contradicting_signals = ['Baseline_Liver_Comorbidity=True'];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_6_3_p1'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_6_3_p1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_6_3_p2'})
SET g.name = 'BYT-3848-2026 | Mục 4.6.3 (Tr. 36-37)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.6.3 (Tr. 36-37)',
    g.title = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.3. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.6. Tổn thương gan sốt xuất huyết Dengue > 4.6.3. Điều trị (tiếp)\n≥41 kg 150 mg/kg pha dung dịch pha loãng 200 ml\nTTM trong 1 giờ 50 mg/kg pha dung dịch pha loãng 500 ml TTM trong 4 giờ 100 mg/kg pha dung dịch pha loãng 1000 ml TTM trong 16 giờ Pha loãng N-acetylcystein bằng một trong 3 dung dịch: nước cất, natri clorid 0,45% hoặc dextrose 5% Sau đó có thể tiếp tục TTM 100 mg/kg/ngày trong 48-72 giờ.\n- Lactulose và/hoặc thụt tháo.\n- Kháng sinh rifaximin.\n- Lọc máu liên tục CVVHDF khi suy đa cơ quan hoặc thất bại điều trị nội khoa.\n- Thay huyết tương, ưu tiên thể tích cao, khi thất bại với lọc máu liên tục hoặc tổn thương gan nặng, diễn tiến nhanh.\n- Điều trị tăng áp lực nội sọ (nếu có): natri clorid 3% 4 ml/kg TTM nhanh 30 phút, lặp lại khi còn dấu hiệu tăng áp lực nội sọ (thường cách 6 – 8 giờ), duy trì natri máu 145\n– 155 mmol/L. Ở trẻ em, có thể phối hợp xen kẽ mannitol 20% liều 0,5 g/kg/lần TTM nhanh 30 phút, lặp lại khi cần. Trước mỗi liều đánh giá đáp ứng lâm sàng, natri máu, áp lực thẩm thấu máu, chức năng thận, huyết động và cân bằng dịch.\n* Lưu ý trong điều trị hỗ trợ tổn thương gan: Chống sốc tích cực nếu có, thở máy sớm nếu sốc không cải thiện, theo dõi điện giải đồ, đường huyết nhanh, khí máu động mạch, amoniac máu, lactat máu, đông máu toàn bộ mỗi 4-6 giờ để điều chỉnh kịp thời các bất thường nếu có.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_7_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.7.1 (Tr. 37)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.7.1 (Tr. 37)',
    g.title = '4.7. Tổn thương thận cấp sốt xuất huyết Dengue > 4.7.1. Chẩn đoán tổn thương thận cấp theo tiêu chuẩn KDIGO 2012',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.7. Tổn thương thận cấp sốt xuất huyết Dengue > 4.7.1. Chẩn đoán tổn thương thận cấp theo tiêu chuẩn KDIGO 2012\nKhi có 1 trong các tiêu chuẩn sau:\n- Creatinin máu tăng ≥ 0,3 mg/dL (26,5 µmol/L) trong 48 giờ.\n- Creatinin máu tăng ≥ 1,5 lần so với giá trị nền (đã biết hoặc được cho là xảy ra trong vòng 7 ngày trước đó).\n- Nước tiểu < 0,5 ml/kg/giờ trong 6 giờ.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_7_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.7.2 (Tr. 37-38)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.7.2 (Tr. 37-38)',
    g.title = '4.7. Tổn thương thận cấp sốt xuất huyết Dengue > 4.7.2. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.7. Tổn thương thận cấp sốt xuất huyết Dengue > 4.7.2. Điều trị\n• Chống sốc (nếu có): dịch truyền, hạn chế dùng hydroxyethyl starch, dextran, xem xét chỉ định dùng Albumin.\n• Điều trị bảo tồn tổn thương thận: cân bằng dịch xuất - nhập, tránh các thuốc gây tổn thương thận.\n• Xem xét chọc dẫn lưu ổ bụng khi có tăng áp lực ổ bụng nặng (áp lực bàng quang > 27 cmH2O, ≈ 20 mmHg).\n• Xem xét chỉ định lọc máu liên tục trong các tình huống sau:\n- Người bệnh tổn thương thận cấp có biến chứng không đáp ứng điều trị nội khoa.\n- Người bệnh có toan chuyển hóa mất bù (pH < 7,35 và HCO3- < 17 mmol/L) kèm một trong các yếu tố như lactat động mạch ≥ 4 mmol/L, lactat động mạch tăng hơn so với trị số trước đó, huyết động không ổn định hoặc tổn thương tạng khác (gan, thận, tim…).\n- Người bệnh cần truyền dịch, máu và/hoặc chế phẩm máu nhưng có nguy cơ phù phổi cao (tràn dịch đa màng lượng lớn, PaO2/FiO2 ≤ 300 hoặc SpO2/FiO2 ≤ 315, AaDO2 ≥ 250 hoặc có dấu hiệu suy tim cấp) mà thất bại hoặc không thể điều trị nội khoa (thuốc lợi tiểu, giãn mạch).',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_8_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.8.1 (Tr. 38)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.8.1 (Tr. 38)',
    g.title = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.1. Nguyên nhân',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.1. Nguyên nhân\nTổn thương não do vi rút, hạ đường huyết, rối loạn điện giải, thiếu oxy não do sốc nặng kéo dài, suy gan cấp hoặc xuất huyết não màng não.',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both'],
    g.contradicting_signals = ['Baseline_Liver_Comorbidity=True'];

MATCH (g:Guideline {doc_id: '3848_qd_by_4_8_1'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_4_8_1'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_4_8_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.8.2 (Tr. 38)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.8.2 (Tr. 38)',
    g.title = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.2. Chẩn đoán',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.2. Chẩn đoán\nRối loạn hành vi, rối loạn tri giác, co giật hoặc có dấu thần kinh khu trú.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_8_3_p1'})
SET g.name = 'BYT-3848-2026 | Mục 4.8.3 (Tr. 38-39)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.8.3 (Tr. 38-39)',
    g.title = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.3. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.3. Điều trị\n- Đầu cao 30°.\n- Thở oxy.\n- Chống co giật (nếu có): diazepam 0,2 mg/kg (người lớn 10 mg) tĩnh mạch chậm.\nNếu không hiệu quả lặp lại liều thứ 2 sau 10 phút, tối đa 3 liều. Nếu thất bại thêm Phenobarbital 10 - 20 mg/kg (người lớn 200-400 mg) TTM trong 15 - 30 phút.\n- Thuốc hạ nhiệt paracetamol 10 - 15 mg/kg/lần (người lớn 500 mg – 1 g/lần), ngày 4 lần nếu có sốt; lựa chọn đường dùng phù hợp với tình trạng người bệnh; thận trọng khi có tổn thương gan (xem mục 4.6).\n- Điều trị hạ đường huyết (nếu có): dextrose 30% 1 - 2 ml/kg (trẻ < 1 tuổi: dextrose 10% 2 ml/kg).\n- Điều chỉnh rối loạn điện giải - toan kiềm.\n- Chống phù não, chỉ định khi lâm sàng người bệnh có dấu hiệu tăng áp lực nội sọ:\nmất phản xạ mắt búp bê, dấu hiệu mất vỏ (tay co chân duỗi) hoặc mất não (duỗi tứ chi), đồng tử giãn một hoặc hai bên, phù gai thị, thở Cheyne-Stokes hay cơn ngừng thở hoặc tam chứng Cushing (mạch chậm, huyết áp cao, nhịp thở bất thường).\n+ Điều trị tăng áp lực nội sọ: mannitol 20% liều 0,5 g/kg/lần TTM nhanh 30 phút, lặp lại khi còn dấu hiệu tăng áp lực nội sọ (thường cách 6 – 8 giờ), có thể phối hợp xen kẽ natri clorid 3% 4 ml/kg/30 phút, lặp lại khi cần; trước mỗi liều đánh giá đáp ứng lâm sàng, natri máu, áp lực thẩm thấu máu, chức năng thận, huyết động và cân bằng dịch.\n+ Truyền dịch ¾ lượng dịch nhu cầu cơ bản',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_8_3_p2'})
SET g.name = 'BYT-3848-2026 | Mục 4.8.3 (Tr. 38-39)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.8.3 (Tr. 38-39)',
    g.title = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.3. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.8. Tổn thương thần kinh sốt xuất huyết Dengue > 4.8.3. Điều trị (tiếp)\n+ Đặt nội khí quản thở máy các trường hợp hôn mê (Glasgow ≤ 8 điểm) hoặc không bảo vệ được đường thở; duy trì PaCO2 35 – 40 mmHg. Chỉ tăng thông khí tạm thời khi có dấu hiệu tụt não hoặc tăng áp lực nội sọ cấp, trong thời gian ngắn trong khi chờ các biện pháp điều trị khác.\n+ Điều trị suy gan cấp theo phác đồ nếu có\n- Xem xét chỉ định phẫu thuật thần kinh lấy khối máu tụ nếu có\n+ Hội chẩn ngoại thần kinh và xem xét chỉ định phẫu thuật khi người bệnh có khối máu tụ lớn, gây hiệu ứng choán chỗ đáng kể, nguy cơ hoặc đã có thoát vị não và đủ điều kiện về đông máu, tiểu cầu.\n+ Nên truyền tiểu cầu/huyết tương và điều chỉnh PT-INR trước mổ, nhằm đạt tiểu cầu ≥ 100 G/L và INR ≤ 1,5–1,7.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_9'})
SET g.name = 'BYT-3848-2026 | Mục 4.9 (Tr. 39)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.9 (Tr. 39)',
    g.title = '4.9. Điều trị hội chứng thực bào máu và hội chứng tăng viêm nặng sốt xuất huyết',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.9. Điều trị hội chứng thực bào máu và hội chứng tăng viêm nặng sốt xuất huyết\nDengue',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_9_1'})
SET g.name = 'BYT-3848-2026 | Mục 4.9.1 (Tr. 39)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.9.1 (Tr. 39)',
    g.title = '4.9. Điều trị hội chứng thực bào máu và hội chứng tăng viêm nặng sốt xuất huyết > 4.9.1. Chẩn đoán',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.9. Điều trị hội chứng thực bào máu và hội chứng tăng viêm nặng sốt xuất huyết > 4.9.1. Chẩn đoán\nHội chứng tăng viêm nặng (Severe Hyperinflammatory Syndrome) và hội chứng thực bào máu trong sốt xuất huyết Dengue hiếm gặp, đặc trưng bởi tình trạng tăng hoạt động miễn dịch bất thường sau nhiễm vi rút Dengue gây ra rối loạn chức năng đa cơ quan, có thể dẫn đến tử vong.\nHội chứng tăng phản ứng viêm nặng\nHội chứng thực bào máu\n1. Sốt cao ≥ 38,5°C và kéo dài ≥ 7 ngày\n2. Kèm có ≥ 4/6 tiêu chuẩn sau:\n- Tăng ferritin máu ≥ 5000 µg/L hoặc LDH ≥ 1000 U/L\n- Tổn thương gan nặng: tăng men gan ≥ 1000 U/L\n- Tổn thương huyết học: giảm ≥ 2/3 dòng tế bào máu ngoại vi: Hb < 9 g/dL, bạch cầu trung tính < 1 G/L, tiểu cầu < 100 G/L\n- Giảm fibrinogen máu < 1,5 g/L\n- C-reactive protein ≥ 30 mg/L\n- Tăng triglycerid máu khi đói ≥ 265 mg/dL (≥ 3 mmol/L) Ngoài ra, có thể đánh giá thêm bằng xét nghiệm định lượng interleukin (IL-3, IL-6, IL-18,..) (nếu có thể).\nCó ≥ 5 trong 8 tiêu chuẩn sau:\n1. Sốt >38,5°C\n2. Lách to\n3. Giảm tế bào máu (ảnh hưởng đến ≥ 2 trong số 3 dòng tế bào máu ngoại vi):\n- Hemoglobin < 9 g/dL (ở trẻ sơ sinh <4 tuần: Hb < 10 g/dL)\n- Tiểu cầu < 100 G/L\n- Bạch cầu trung tính < 1 G/L\n4. Tăng triglycerid máu và/hoặc giảm fibrinogen máu: triglycerid lúc đói ≥ 265 mg/dL (≥ 3,0 mmol/L) hoặc fibrinogen <1,5 g/L\n5. Thực bào tế bào máu trong tủy xương, lách, gan, hạch bạch huyết hoặc các mô khác\n6. Hoạt tính tế bào NK giảm hoặc không có\n7. Nồng độ ferritin huyết thanh ≥ 500 µg/L\n8. CD25 hòa tan ≥ 2400 U/ml',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_4_9_2'})
SET g.name = 'BYT-3848-2026 | Mục 4.9.2 (Tr. 40)',
    g.reference_id = 'BYT-3848-2026 | Mục 4.9.2 (Tr. 40)',
    g.title = '4.9. Điều trị hội chứng thực bào máu và hội chứng tăng viêm nặng sốt xuất huyết > 4.9.2. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '4.9. Điều trị hội chứng thực bào máu và hội chứng tăng viêm nặng sốt xuất huyết > 4.9.2. Điều trị\n• Điều trị tăng phản ứng viêm nặng\n- Điều trị suy hô hấp, sốc, rối loạn đông máu, tổn thương gan nặng nếu có\n- Theo dõi sát các dấu hiệu lâm sàng và tiến triển bệnh khi cân nhắc điều trị với corticoid\n- Thuốc điều hòa miễn dịch:\n+ Bắt đầu:\n•\nDexamethason liều cao tĩnh mạch: liều tấn công 10 mg/m2 da/ngày tiêm tĩnh mạch trong 2-3 ngày.\n•\nHoặc methylprednisolon liều cao tĩnh mạch: liều tấn công 30 mg/kg/ngày (tối đa 1 g/ngày) trong 2-3 ngày.\nLưu ý: Ưu tiên dexamethason nếu không loại trừ hội chứng thực bào máu kèm biến chứng thần kinh do dexamethason thấm qua hàng rào máu não tốt hơn.\n+ Đánh giá lại sau 3-5 ngày\n•\nNếu đáp ứng tốt\nü\nDexamethason: giảm liều dexamethason 5 mg/m2 da/ngày, sau đó 2,5 mg/m2 da/ngày và 1,25 mg/m2 da/ngày trong 1-2 tuần.\nü\nMethylprednisolon hoặc prednisolon/prednison: giảm liều còn 2 mg/kg/ngày, sau đó 1 mg/kg/ngày và 0,5 mg/kg/ngày trong 1-2 tuần\n•\nNếu không đáp ứng\nü\nIVIG: truyền tĩnh mạch liều 0,5-1 g/kg/ngày 1 lần trong 6-8 giờ. Thời gian điều trị 1-2 ngày.\nü\nTiếp tục phối hợp corticoid liều cao cho đủ 3 – 5 ngày.\n- Lọc máu liên tục, thay huyết tương: khi suy gan cấp, tổn thương thận cấp thất bại điều trị nội khoa hoặc không đáp ứng với các thuốc điều hòa miễn dịch.\n- Điều trị hội chứng thực bào máu theo phác đồ điều trị của bệnh viện.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_1'})
SET g.name = 'BYT-3848-2026 | Mục 5.1 (Tr. 40-41)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.1 (Tr. 40-41)',
    g.title = '5.1. Điều trị sốt xuất huyết Dengue sơ sinh, nhũ nhi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.1. Điều trị sốt xuất huyết Dengue sơ sinh, nhũ nhi\nSốt xuất huyết Dengue sơ sinh nhũ nhi ≤ 12 tháng tuổi\n- Lưu ý các triệu chứng ban đầu không đặc hiệu dễ nhầm lẫn với các bệnh cảnh nhiễm vi rút hô hấp, vi rút tiêu hóa.\n- Phát hiện sốc thường trễ do ít nghĩ đến chẩn đoán SXHD và khó đo huyết áp.\n- Trẻ nhũ nhi có nguy cơ xuất huyết, tiêm tĩnh mạch khó khăn.\n- Hematocrit bình thường có thể ở mức thấp (30 - 35%) do có thiếu máu sinh lý.\n- Chú ý lượng dịch và tốc độ dịch truyền để tránh nguy cơ dư dịch, suy hô hấp.\n- Do ở trẻ nhũ nhi rất khó đo áp lực tĩnh mạch trung tâm nên xem xét dùng siêu âm POCUS khảo sát sự thay đổi đường kính của tĩnh mạch chủ dưới theo nhịp thở để giúp đánh giá thể tích dịch nội mạch thay cho CVP.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_2'})
SET g.name = 'BYT-3848-2026 | Mục 5.2 (Tr. 41)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.2 (Tr. 41)',
    g.title = '5.2. Điều trị sốt xuất huyết Dengue tuổi thiếu niên 13 – 15 tuổi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.2. Điều trị sốt xuất huyết Dengue tuổi thiếu niên 13 – 15 tuổi\nTrong hướng dẫn này, trẻ thiếu niên là trẻ từ đủ 13 tuổi đến dưới 16 tuổi; trẻ em là trẻ dưới 16 tuổi; người lớn là người từ đủ 16 tuổi trở lên.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_2_1'})
SET g.name = 'BYT-3848-2026 | Mục 5.2.1 (Tr. 41)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.2.1 (Tr. 41)',
    g.title = '5.2. Điều trị sốt xuất huyết Dengue tuổi thiếu niên 13 – 15 tuổi > 5.2.1. Điều trị SXHD có dấu hiệu cảnh báo ở trẻ thiếu niên 13 – 15 tuổi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.2. Điều trị sốt xuất huyết Dengue tuổi thiếu niên 13 – 15 tuổi > 5.2.1. Điều trị SXHD có dấu hiệu cảnh báo ở trẻ thiếu niên 13 – 15 tuổi\n(Xem phụ lục 4: Sơ đồ truyền dịch trong sốt xuất huyết Dengue có dấu hiệu cảnh báo ở trẻ thiếu niên 13 – 15 tuổi)',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_2_2'})
SET g.name = 'BYT-3848-2026 | Mục 5.2.2 (Tr. 41)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.2.2 (Tr. 41)',
    g.title = '5.2. Điều trị sốt xuất huyết Dengue tuổi thiếu niên 13 – 15 tuổi > 5.2.2. Sốc SXHD ở trẻ thiếu niên 13 – 15 tuổi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.2. Điều trị sốt xuất huyết Dengue tuổi thiếu niên 13 – 15 tuổi > 5.2.2. Sốc SXHD ở trẻ thiếu niên 13 – 15 tuổi\n(Xem phụ lục 7: Sơ đồ truyền dịch trong sốc SXHD ở trẻ thiếu niên 13 – 15 tuổi)\n- Trẻ thiếu niên có đặc điểm sinh lý giống với người lớn, có tình trạng thất thoát huyết tương ít hơn trẻ em nên lượng dịch truyền có thể ít hơn nhằm tránh tình trạng quá tải dịch.\n- Sử dụng cân nặng hiệu chỉnh cho trẻ thừa cân, béo phì (xem Phụ lục 11).\n- Trong 1 giờ đầu, truyền Ringer lactat hoặc NaCl 0,9% 20 ml/kg/giờ sau đó đánh giá lại lâm sàng, Hct.\n+ Nếu cải thiện về lâm sàng và hematocrit: giảm dịch như phác đồ dành cho trẻ em với thời gian duy trì ở mỗi mức dịch bằng 1/2 trẻ nhỏ; sau đó duy trì 1,5 ml/kg/giờ trong 12 - 18 giờ.\n+ Nếu không cải thiện lâm sàng và hematocrit còn cao hoặc ≥ 40%: Chuyển sang dung dịch cao phân tử với tốc độ như trẻ em, nhưng thời gian giảm 1/2 so với trẻ em.\n+ Nếu không cải thiện lâm sàng và hematocrit < 35% hay giảm 20% so với ban đầu: Điều trị như trẻ em.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_3'})
SET g.name = 'BYT-3848-2026 | Mục 5.3 (Tr. 41-42)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.3 (Tr. 41-42)',
    g.title = '5.3. Điều trị sốt xuất huyết Dengue ở người cao tuổi',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.3. Điều trị sốt xuất huyết Dengue ở người cao tuổi\n- Tỷ lệ nhập viện và tử vong cao hơn 3–5 lần so với người trẻ.\n- Triệu chứng lâm sàng thường không điển hình: sốt nhẹ hoặc không sốt, các biểu hiện đau nhức không rõ ràng.\n- Khuynh hướng giảm khả năng bù trừ tim mạch: nhịp tim không tăng bù trừ ngay cả khi tụt HA nên khó phát hiện sốc sớm.\n- Thường có nhiều bệnh nền đi kèm như: tăng huyết áp, đái tháo đường, bệnh thận mạn. Có tiền sử dùng nhiều thuốc: NSAID, aspirin, clopidogrel, warfarin, thuốc ức chế men chuyển/chẹn thụ thể angiotensin. Do đó dễ tăng nguy cơ xuất huyết/tổn thương thận cấp.\n- Tần suất nhập khoa Hồi sức và thời gian nằm viện thường kéo dài hơn người trẻ.\n- Dễ bị quá tải dịch truyền nên bù dịch cần thận trọng. Theo dõi sát tình trạng phù phổi: SpO₂, ran phổi, tĩnh mạch cổ mỗi 2–4 giờ trong giai đoạn nguy hiểm.\n- Ngưng toàn bộ các loại thuốc NSAID, aspirin, clopidogrel ngay khi nghi ngờ SXHD;\nchỉ dùng paracetamol để hạ sốt.\n- Xét nghiệm thường xuyên điện giải đồ và urê máu, creatinin hàng ngày; điều chỉnh liều thuốc theo mức lọc cầu thận (eGFR).',
    g.supporting_signals = ['Baseline_Liver_Comorbidity=True'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_5_3'}), (n:DAGNode {name: 'Baseline_Liver_Comorbidity'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_5_4_1'})
SET g.name = 'BYT-3848-2026 | Mục 5.4.1 (Tr. 42)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.4.1 (Tr. 42)',
    g.title = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.1. Đặc điểm SXHD ở phụ nữ mang thai',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.1. Đặc điểm SXHD ở phụ nữ mang thai\n- Thay đổi sinh lý 3 tháng cuối: mạch nhanh (tăng 10 - 15 lần/phút), HA thấp (HA tâm thu giảm 5 - 10 mmHg), tăng cân nhanh và Hct giảm.\n- Thường diễn biến nặng hơn, nhiều biến chứng, sinh non, nhẹ cân, nhất là xuất huyết khi sinh và sau sinh.\n- Biến chứng xuất huyết nặng thường gặp khi sinh hoặc phẫu thuật ở giai đoạn nguy hiểm từ ngày 3 đến ngày 6 do giảm tiểu cầu.\n- SXHD không phải là lý do chấm dứt thai kỳ.\n- Trẻ sơ sinh có thể mắc SXHD do mẹ lây truyền.\n* Lưu ý: Dung tích hồng cầu thay đổi sinh lý như sau 3 tháng đầu 3 tháng giữa 3 tháng cuối 31 - 41% 30 - 39% 28 - 40%',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_4_2_p1'})
SET g.name = 'BYT-3848-2026 | Mục 5.4.2 (Tr. 42-43)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.4.2 (Tr. 42-43)',
    g.title = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.2. Điều trị SXHD ở phụ nữ mang thai',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.2. Điều trị SXHD ở phụ nữ mang thai\nLưu ý hội chẩn với chuyên khoa sản nếu diễn biến người bệnh không thuận lợi; thực hiện theo dõi, chăm sóc và xử trí theo quy trình kỹ thuật sản khoa về hướng dẫn chăm sóc sức khỏe phụ nữ trước, trong và sau đẻ (áp dụng cho tất cả các mức độ trong bảng dưới).\nMức độ\nĐiều trị\nSXHD\n- Tương tự phụ nữ không mang thai.\n- Nhập bệnh viện Sản, Sản Nhi hoặc bệnh viện đa khoa.\n- Xét nghiệm công thức máu và Hct ở ngày 1 hoặc ngày 2 để phát hiện sớm biểu hiện cô đặc máu (nghi SXHD nếu tiểu cầu giảm kèm Hct tăng >10%).\n- Hct tăng khi > 38 - 40% (nếu không có Hct nền ở N1/N2).\nSXHD cảnh báo\n- Tương tự phụ nữ không mang thai.\n- Nhập bệnh viện Sản, Sản Nhi hoặc bệnh viện đa khoa.\n- Đau bụng cần phân biệt với đau bụng do chuyển dạ. Tránh chuyển dạ hoặc can thiệp phẫu thuật trong giai đoạn này.\n- Do mang thai nên khó phát hiện tràn dịch màng bụng.\nSốc SXHD\n- Nhập viện cấp cứu tại bệnh viện Sản, Sản Nhi hoặc bệnh viện đa khoa.\n- Hội chẩn chuyên gia SXHD.\n- Truyền dịch chống sốc tương tự phụ nữ không mang thai.\n- Tính cân nặng khi truyền dịch:\n▪ Đối với PNCT 3 tháng đầu và 3 tháng giữa: sử dụng CN chống sốc như người lớn bình thường.\n▪ Đối với PNCT 3 tháng cuối: sử dụng CN hiệu chỉnh để chống sốc (với CN thực là CN tại thời điểm nhập viện).\n- Cần chẩn đoán phân biệt tình trạng giảm tiểu cầu với các bệnh lý khác liên quan đến sản khoa như hội chứng HELLP, bệnh gan thoái hóa mỡ cấp, nhiễm trùng …\n- Theo dõi sát tim thai.\nXuất huyết nặng\n- Nhập viện cấp cứu tại bệnh viện Sản, Sản Nhi hoặc bệnh viện đa khoa.\n- Hội chẩn chuyên gia SXHD.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_4_2_p2'})
SET g.name = 'BYT-3848-2026 | Mục 5.4.2 (Tr. 42-43)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.4.2 (Tr. 42-43)',
    g.title = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.2. Điều trị SXHD ở phụ nữ mang thai',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.2. Điều trị SXHD ở phụ nữ mang thai (tiếp)\n- Truyền máu và chế phẩm máu tương tự phụ nữ không mang thai.\n- Mục tiêu duy trì Hct ≥ 35%.\n- Cần loại trừ các bệnh lý của sản khoa gây xuất huyết như nhau bong non, nhau tiền đạo, nhau cài răng lược, thai ngoài tử cung vỡ, vỡ tử cung, vỡ mạch máu bất thường …',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_4_3'})
SET g.name = 'BYT-3848-2026 | Mục 5.4.3 (Tr. 43)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.4.3 (Tr. 43)',
    g.title = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.3. Can thiệp sản khoa',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.3. Can thiệp sản khoa\n• Nếu có chỉ định bắt buộc cần chấm dứt thai kỳ thì có thể cân nhắc trong giai đoạn đầu của bệnh (≤ 3 ngày đầu) khi tiểu cầu ≥ 130 G/L.\n• Trong giai đoạn nguy hiểm:\n- Tránh khởi phát chuyển dạ hoặc mổ lấy thai. Tốt nhất là nên trì hoãn cho đến giai đoạn hồi phục bằng thuốc cắt cơn co tử cung (nếu không có chống chỉ định sản khoa).\n- Khi tính mạng mẹ bị đe dọa cần hội chẩn đa chuyên khoa để đưa ra quyết định chấm dứt thai kỳ.\n- Nếu có chỉ định do thai cần hội chẩn đa chuyên khoa để đưa ra quyết định có can thiệp hay không.\n• Nếu có dấu hiệu chuyển dạ cần:\n- Dự trù máu, truyền máu khi có chỉ định.\n- Truyền tiểu cầu trong vòng 6 giờ trước khi chuyển dạ và trong khi sinh, duy trì số lượng tiểu cầu > 50 G/L nếu sinh đường âm đạo và > 75 G/L nếu mổ lấy thai.\n- Theo dõi và xử trí nguy cơ băng huyết ở PNCT mắc SXHD.\n• Nếu thai lưu:\n- Cần loại trừ các bệnh lý không thể trì hoãn khởi phát chuyển dạ như tiền sản giật, sản giật, hội chứng HELLP, nhiễm trùng, xuất huyết do nguyên nhân sản khoa.\n- Có thể trì hoãn chấm dứt thai kỳ ≥ 1 tuần nếu tổng trạng sản phụ tốt, ối còn, không kèm các nguyên nhân trên. Lưu ý, nếu trì hoãn chấm dứt thai kỳ > 48 giờ, cần xét nghiệm đông máu ≥ 2 lần/tuần.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_5_4_3'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: '3848_qd_by_5_4_3'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_5_4_4'})
SET g.name = 'BYT-3848-2026 | Mục 5.4.4 (Tr. 44)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.4.4 (Tr. 44)',
    g.title = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.4. Trẻ sinh từ mẹ bị SXHD',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.4. Điều trị sốt xuất huyết Dengue phụ nữ mang thai > 5.4.4. Trẻ sinh từ mẹ bị SXHD\n- Trẻ sinh từ mẹ SXHD có thể mắc SXHD ngay do mẹ lây truyền trước hoặc khi sinh (tỉ lệ khoảng 6%). Trẻ cần được xét nghiệm công thức máu và huyết thanh chẩn đoán.\n- Phần lớn SXHD ở trẻ sơ sinh là thể bệnh nhẹ, sốt thường xuất hiện sớm từ ngày 1 đến ngày 6 sau sinh, vì thế trẻ cần được theo dõi sát trong những ngày đầu tiên.\n- Tiếp tục cho bú mẹ.\n- Chuyển khoa sơ sinh khi trẻ có dấu hiệu nặng, suy hô hấp.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_5'})
SET g.name = 'BYT-3848-2026 | Mục 5.5 (Tr. 44)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.5 (Tr. 44)',
    g.title = '5.5. Điều trị sốt xuất huyết Dengue người bệnh thiếu máu tan máu',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.5. Điều trị sốt xuất huyết Dengue người bệnh thiếu máu tan máu\n• Người có bệnh thiếu máu tan máu như thalassemia, bệnh hemoglobin, thiếu men G6PD, bệnh hồng cầu hình cầu… khi bị SXHD có thể làm cho tình trạng thiếu máu tan máu nặng hơn.\n• So với người bình thường bị SXHD, người bệnh thalassemia và các bệnh thiếu máu tan máu mạn tính khác khi bị SXHD:\n- Có Hct nền thấp, vì thế cô đặc máu khi Hct tăng 20% so với Hct nền\n- Tổn thương cơ tim, suy tim, gan nhiều hơn\n- Sốc SXHD ở những người bệnh này thường nặng\n• Điều trị SXHD ở người bệnh thiếu máu tan máu:\n- SXHD, SXHD có dấu hiệu cảnh báo: Truyền máu sớm, duy trì Hct 25% đến 30% và sử dụng dung dịch natri clorid 0,9%, Ringer acetat khi có chỉ định do thường có tổn thương gan.\n- Sốc SXHD:\n+ Lựa chọn ban đầu là natri clorid 0,9%, Ringer acetat.\n+ Trường hợp sốc nặng: tốc độ dịch chống sốc ban đầu là 15-20 ml/kg/15-30 phút và theo dõi sát tình trạng quá tải, suy hô hấp.\n+ Truyền máu sớm khi Hct dưới 30% sau khi bù dịch chống sốc.\n+ Đo CVP, siêu âm POCUS khảo sát sự thay đổi của IVC theo nhịp thở, huyết áp xâm lấn, siêu âm bụng, tim, phổi, X-quang phổi, khí máu động mạch, ion đồ, men tim, chức năng gan, thận, chức năng đông máu, đo cung lượng tim (nếu có).\n+ Xem xét thuốc vận mạch khi bù đủ dịch mà huyết áp còn thấp.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_6_1'})
SET g.name = 'BYT-3848-2026 | Mục 5.6.1 (Tr. 44)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.6.1 (Tr. 44)',
    g.title = '5.6. Điều trị sốt xuất huyết Dengue thừa cân, béo phì > 5.6.1. Đặc điểm',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.6. Điều trị sốt xuất huyết Dengue thừa cân, béo phì > 5.6.1. Đặc điểm\nNgười thừa cân, béo phì là nhóm có nguy cơ cao khi mắc sốt xuất huyết Dengue do các nguyên nhân sau:\n- Dễ bị sốc và quá tải dịch\n- Dễ suy hô hấp do yếu tố cơ học\n- Bệnh lý phối hợp: thường kết hợp nhiều loại bệnh lý mạn tính khác như đái tháo đường, tăng huyết áp, bệnh lý tim mạch ….',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_6_2'})
SET g.name = 'BYT-3848-2026 | Mục 5.6.2 (Tr. 45)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.6.2 (Tr. 45)',
    g.title = '5.6. Điều trị sốt xuất huyết Dengue thừa cân, béo phì > 5.6.2. Điều trị',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.6. Điều trị sốt xuất huyết Dengue thừa cân, béo phì > 5.6.2. Điều trị\n- Sử dụng cân nặng hiệu chỉnh trong điều trị bù dịch: loại dịch truyền, lượng dịch, tốc độ truyền, liều lượng thuốc cũng như các chế phẩm máu.\n- (Xem phụ lục 11: Cân nặng hiệu chỉnh truyền dịch người bệnh thừa cân béo phì)\n- Đánh giá đáp ứng bù dịch bằng cách phối hợp chặt chẽ giữa lâm sàng, chỉ số huyết động và kết quả cận lâm sàng.\n- Sử dụng siêu âm tại giường POCUS để chẩn đoán, đánh giá tình trạng thoát dịch trong ổ bụng, màng phổi và đánh giá chức năng tim và xác định tình trạng cơ thể đang thiếu, đủ hay thừa dịch.\n- Đặt ống thông tiểu sớm cho người bệnh để theo dõi sát lượng nước tiểu. Tính nước tiểu theo cân nặng hiệu chỉnh.\n- Xem xét đặt CVP (Áp lực tĩnh mạch trung tâm)\n- Xem xét sử dụng cao phân tử, Albumin sớm nếu đang phải truyền dịch điện giải tốc độ cao hoặc kém đáp ứng với dịch điện giải.\n- Điều chỉnh rối loạn điện giải, ngăn ngừa hạ calci máu.\n- Hỗ trợ hô hấp, thở máy sớm khi có chỉ định.\n- Hội chẩn chuyên gia SXHD nếu tình trạng người bệnh không cải thiện.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_7_1'})
SET g.name = 'BYT-3848-2026 | Mục 5.7.1 (Tr. 45)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.7.1 (Tr. 45)',
    g.title = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.1. SXHD ở người bệnh đái tháo đường (ĐTĐ)',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.1. SXHD ở người bệnh đái tháo đường (ĐTĐ)\n- Nguy cơ SXHD nặng tăng 2–4 lần so với không ĐTĐ\n- Tỷ lệ tử vong: ~ 0,3–0,8% so với ~ 0,05–0,1% ở người không có ĐTĐ\n- Đặc điểm tổn thương nội mô sẵn có nên tình trạng thoát huyết tương và tổn thương thận cấp do Dengue có khuynh hướng nặng hơn\n- Rối loạn kiểm soát đường huyết do sốt, stress dị hóa gây tăng cortisol, glucagon dẫn đến tăng đường huyết phản ứng. Mặt khác, chán ăn, buồn nôn, nôn ói dễ gây hạ đường huyết (đặc biệt người bệnh dùng insulin/sulfonylure).\n- Điều chỉnh thuốc điều trị đái tháo đường (ĐTĐ) ngay khi nhập viện: tạm ngưng metformin (nguy cơ toan lactic), thuốc ức chế SGLT2 (nguy cơ nhiễm toan ceton với đường huyết bình thường). Nên dùng insulin điều chỉnh liều theo đường huyết thực tế. Mục tiêu đường huyết ICU: 140–180 mg/dL (7,8 – 10 mmol/L; ADA 2025);\nngười bệnh điều trị ngoài khoa hồi sức: 140–200 mg/dL (7,8 – 11,1 mmol/L)\n- Bù dịch: Ringer lactat được ưu tiên hơn NaCl 0,9%. Tránh dextrose 5% trong dịch truyền trừ khi hạ đường huyết.\n- Dễ bị biến chứng nhiễm toan ceton đồng thời: điều trị song song theo phác đồ nhiễm toan ceton do đái tháo đường, bù dịch cẩn thận tránh quá tải. Điều chỉnh đường huyết bằng insulin tác dụng nhanh, theo dõi đường huyết mỗi 1-2 giờ cho đến khi đường huyết và tốc độ truyền insulin ổn định, sau đó theo dõi đường huyết mỗi 4 giờ. Chú ý cân bằng điện giải, nhất là tình trạng hạ kali máu.\n- Theo dõi: ngoài theo dõi sát hơn các dấu hiệu cảnh báo, sốc, Hct, lượng nước tiểu còn cần theo dõi dấu hiệu mất nước, đường huyết, điện giải, chức năng thận.',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_5_7_2'})
SET g.name = 'BYT-3848-2026 | Mục 5.7.2 (Tr. 46)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.7.2 (Tr. 46)',
    g.title = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.2. SXHD ở người bệnh có bệnh tim mạch mạn tính',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.2. SXHD ở người bệnh có bệnh tim mạch mạn tính\n- Tụt HA và nhịp tim nhanh trong sốc SXHD dễ gây nặng thêm tình trạng thiếu máu cơ tim, nhồi máu cơ tim.\n- Người bệnh đang dùng thuốc ức chế thụ thể beta trong tim mạch làm nhịp tim nhanh bù trừ bị ức chế, sốc Dengue xuất hiện muộn và nặng hơn.\n- Aspirin và clopidogrel đang dùng: tăng nguy cơ xuất huyết do SXHD.\n- Suy tim nền làm phân suất tống máu (EF) giảm, dễ phù phổi cấp khi bù dịch.\n- Giai đoạn nguy hiểm SXHD: thoát huyết tương gây hạ HA, nhưng khi hồi phục bệnh, tình trạng tái hấp thu dễ gây quá tải tuần hoàn.\n- BNP/NT-proBNP: tăng nền trong suy tim nên khó đánh giá mức độ quá tải dịch cấp.\n- Suy tim cung lượng thấp gây tụt HA trong SXHD, dễ nhầm với sốc tim.\n- Spironolacton/ARNI: tăng kali gây nguy hiểm nếu có tổn thương thận cấp đồng thời.\n- Bù dịch: mục tiêu chặt chẽ hơn, nghiệm pháp nâng chân thụ động hoặc nghiệm pháp truyền dịch khoảng 5 ml/kg, đánh giá lại mỗi 15–30 phút. Cần siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở để hướng dẫn hồi sức dịch.\n- Xem xét dobutamin nếu sốc kèm EF giảm nặng (<30%); tránh noradrenalin đơn thuần.\n- Cần thận trọng sử dụng thuốc lợi tiểu trong sốc; hữu ích trong giai đoạn hồi phục để giải quyết quá tải dịch.',
    g.supporting_signals = ['Baseline_Liver_Comorbidity=True'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_5_7_2'}), (n:DAGNode {name: 'Baseline_Liver_Comorbidity'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_5_7_3_p1'})
SET g.name = 'BYT-3848-2026 | Mục 5.7.3 (Tr. 46-47)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.7.3 (Tr. 46-47)',
    g.title = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.3. SXHD ở người bệnh có bệnh thận mạn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.3. SXHD ở người bệnh có bệnh thận mạn\n- Do bệnh thận mạn: dự trữ chức năng thận giảm, tổn thương thận cấp dễ xảy ra hơn và nặng hơn. Bệnh thận mạn giai đoạn 3–5: nguy cơ tổn thương thận cấp tăng 3–5 lần so với thận bình thường.\n- Các xét nghiệm cần lưu ý creatinin căn bản của người bệnh để đánh giá tổn thương thận cấp (KDIGO 2012: tăng ≥ 0,3 mg/dL (26,5 µmol/L) trong 48 giờ hoặc ≥ 1,5 lần giá trị nền).\n- Nước tiểu màu nâu sẫm (myoglobin): xét nghiệm CK, myoglobin niệu.\n- Phân suất bài tiết natri (FeNa): <1% nguyên nhân trước thận; >2% tổn thương thận thực thể.\n- Siêu âm thận: loại trừ tắc nghẽn, đánh giá kích thước, hồi âm nhu mô.\n- Theo dõi điện giải hàng ngày, cân bằng dịch vào-ra: đo lường chính xác tránh quá tải dịch hay thiếu dịch.\n- Tổng phân tích nước tiểu: protein niệu, trụ hạt, hồng cầu niệu gợi ý tổn thương cầu thận.\n- Điều chỉnh tất cả thuốc theo eGFR: kháng sinh, thuốc hạ áp, thuốc đái tháo đường.\n- Bù dịch thận trọng: tối đa 5–7 ml/kg/giờ; giảm hơn nếu bệnh thận mạn giai đoạn 4–5\n- Mục tiêu lượng nước tiểu: 0,5–1 ml/kg/giờ\n- Tránh dùng các thuốc độc cho thận: aminoglycosid, amphotericin B, thuốc cản quang.\n- Chỉ định lọc máu cấp (lọc máu liên tục hoặc thận nhân tạo ngắt quãng): tăng kali máu kháng trị, quá tải dịch kháng lợi tiểu, hội chứng tăng urê máu nặng. Người bệnh đang chạy thận nhân tạo: điều chỉnh lịch lọc, theo dõi huyết áp liên tục, tránh heparin khi tiểu cầu < 50 G/L.',
    g.supporting_signals = ['Baseline_Liver_Comorbidity=True'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_5_7_3_p1'}), (n:DAGNode {name: 'Baseline_Liver_Comorbidity'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_5_7_3_p2'})
SET g.name = 'BYT-3848-2026 | Mục 5.7.3 (Tr. 46-47)',
    g.reference_id = 'BYT-3848-2026 | Mục 5.7.3 (Tr. 46-47)',
    g.title = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.3. SXHD ở người bệnh có bệnh thận mạn',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = '5.7. Điều trị sốt xuất huyết Dengue người có bệnh nền > 5.7.3. SXHD ở người bệnh có bệnh thận mạn (tiếp)\n* Lưu ý: những người bệnh thuộc người cao tuổi, có bệnh nền nên được cho nhập viện sớm dù xếp loại SXHD không có dấu hiệu cảnh báo và các bác sĩ trực tiếp điều trị nên tổ chức hội chẩn sớm bác sĩ chuyên khoa thích hợp như: nội tiết, tim mạch, thận, … nhằm cá thể hóa từng người bệnh cụ thể.',
    g.supporting_signals = ['Baseline_Liver_Comorbidity=True'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: '3848_qd_by_5_7_3_p2'}), (n:DAGNode {name: 'Baseline_Liver_Comorbidity'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: '3848_qd_by_pl11'})
SET g.name = 'BYT-3848-2026 | Phụ lục 11 (Tr. 63-64)',
    g.reference_id = 'BYT-3848-2026 | Phụ lục 11 (Tr. 63-64)',
    g.title = 'PL11: CÂN NẶNG HIỆU CHỈNH TRUYỀN DỊCH NGƯỜI BỆNH THỪA CÂN BÉO PHÌ',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'PL11: CÂN NẶNG HIỆU CHỈNH TRUYỀN DỊCH NGƯỜI BỆNH THỪA CÂN BÉO PHÌ\nKhuyến cáo áp dụng tính cân nặng bù dịch cho người bệnh thừa cân, béo phì. Nên đánh giá lại sau giờ đầu tiên bằng cách đo áp lực tĩnh mạch trung tâm hoặc siêu âm tại giường (POCUS) khảo sát sự biến thiên của đường kính tĩnh mạch chủ dưới (IVC) để quyết định tốc độ dịch truyền tiếp theo.\n1. CÂN NẶNG HIỆU CHỈNH TRUYỀN DỊCH Ở TRẺ EM THỪA CÂN HOẶC BÉO PHÌ (dựa theo hướng dẫn của CDC 2014) Cân nặng hiệu chỉnh truyền dịch ở mức 50% bách phân vị Tuổi (năm) Nam (kg) Nữ (kg) 2 13 12 3 14 14 4 16 16 5 18 18 6 21 20 7 23 23 8 26 26 9 29 29 10 32 33 11 36 37 12 40 42 13 45 46 14 51 49 15 56 52 16 61 54\n2. CÂN NẶNG HIỆU CHỈNH TRUYỀN DỊCH Ở NGƯỜI LỚN THỪA CÂN HOẶC BÉO PHÌ Cân nặng chống sốc SXHD – NAM Cân nặng chống sốc SXHD – NỮ',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: '3848_qd_by_pl14'})
SET g.name = 'BYT-3848-2026 | Phụ lục 14 (Tr. 68-70)',
    g.reference_id = 'BYT-3848-2026 | Phụ lục 14 (Tr. 68-70)',
    g.title = 'PL14: HƯỚNG DẪN ĐO CHỈ SỐ TƯỚI MÁU NGOẠI BIÊN (PI) TRÊN MONITOR ĐA THÔNG SỐ HOẶC MÁY ĐO ĐỘ BÃO HÒA OXY MÁU NGÓN TAY.',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'PL14: HƯỚNG DẪN ĐO CHỈ SỐ TƯỚI MÁU NGOẠI BIÊN (PI) TRÊN MONITOR ĐA THÔNG SỐ HOẶC MÁY ĐO ĐỘ BÃO HÒA OXY MÁU NGÓN TAY.\n4. Phân tích kết quả PI\nChỉ số tưới máu ngoại biên bình thường dao động từ 2 đến 10%.\n(Trẻ em: 1,5 – 4,5, Người lớn: 2 – 10)\nChỉ số tưới máu ngoại biên (PI)\nÝ nghĩa\nPI > 1,4 → Bình thường\nPI ≤ 1,4 → Giảm tưới máu, cảnh báo sốc\nPI < 0,7 → Sốc → PI < 0,5\nSốc nặng',
    g.supporting_signals = [],
    g.contradicting_signals = [];

MERGE (g:Guideline {doc_id: 'canonical_card_plasma_leakage_shock'})
SET g.name = 'BYT-3848-2026 | Thẻ Chuẩn Plasma_Leakage_Shock (Tr. 17-28)',
    g.reference_id = 'BYT-3848-2026 | Thẻ Chuẩn Plasma_Leakage_Shock (Tr. 17-28)',
    g.title = 'Canonical Rule Card: Sốc sốt xuất huyết Dengue [Plasma_Leakage_Shock]',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'Thẻ Bệnh Cảnh Chuẩn (Canonical Card): Sốc sốt xuất huyết Dengue [Plasma_Leakage_Shock]\nNguồn phác đồ: BYT-3848-2026 | Mục 3.2.1 (Tr. 17); BYT-3848-2026 | Mục 3.2.1.4 (Tr. 17-18); BYT-3848-2026 | Mục 3.2.2 (Tr. 18); BYT-3848-2026 | Mục 3.2.2.2 (Tr. 18-19); BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21)\nTiêu chí lâm sàng (:Symptom): Sốt xuất huyết Dengue có dấu hiệu cảnh báo | (i) Nếu SXHD cảnh báo kèm chi mát, thời gian đổ đầy mao mạch (CRT) ≥ 3 giây hoặc PI thấp <0,7, mạch nhanh, HA bình thường: truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 10 ml/kg/giờ trong 1 giờ, sau đó đánh giá lại. | Nếu sốc: LR hoặc NaCl 0,9% 20 ml/kg/giờ (xem thêm phụ lục 6 Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue ở trẻ em) | Nếu SXHD cảnh báo kèm chi lạnh, thời gian đổ đầy mao mạch (CRT) ≥ 3 giây hoặc PI thấp <0,7, lừ đừ hay vật vã, bứt rứt; huyết áp còn bình thường nhưng hiệu áp ≤ 25 mmHg: điều trị như sốc SXHD. | Xem xét truyền dịch khi người bệnh nôn nhiều, không uống được hoặc uống không đủ lượng theo hướng dẫn kèm Hct tăng cao hoặc có dấu hiệu mất nước. | Nếu chi ấm, CRT hoặc PI bình thường, mạch, HA ổn định, Hct giảm, nước tiểu ≥ 0,5 - 1 ml/kg/giờ: giảm tốc độ truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 1,5 ml/kg/giờ trong 6 - 18 giờ. | Nếu người bệnh có biểu hiện sốc (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, nhẹ, khó bắt, huyết áp kẹt, tụt, khó đo và Hct tăng): truyền dịch chống sốc như phác đồ điều trị sốc SXHD ở người lớn với liều chống sốc đầu tiên là cao phân tử 10 - 15 ml/kg/giờ. | Chú ý: điều trị toan hóa máu, xuất huyết, hạ đường huyết, hạ calci máu nếu có.\nNgưỡng cận lâm sàng (:LabTest): Uống không đủ lượng theo hướng dẫn kèm Hct tăng cao | Nếu cải thiện lâm sàng và Hct: giảm tốc độ 6 - 7 ml/kg/giờ (Xem phần (ii)). | Theo dõi lâm sàng, lượng dịch đưa vào, nước tiểu và Hct mỗi 4 - 6 giờ | Nếu sốc và Hct tăng | Xem xét truyền dịch khi người bệnh nôn nhiều, không uống được hoặc uống không đủ lượng theo hướng dẫn kèm Hct tăng cao hoặc có dấu hiệu mất nước. | Theo dõi lâm sàng, Hct mỗi 2 – 4 giờ | Nếu chi ấm, CRT hoặc PI bình thường, mạch, HA ổn định, Hct giảm, nước tiểu ≥ 0,5 - 1 ml/kg/giờ: giảm tốc độ truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 1,5 ml/kg/giờ trong 6 - 18 giờ. | Nếu người bệnh có biểu hiện sốc (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, nhẹ, khó bắt, huyết áp kẹt, tụt, khó đo và Hct tăng): truyền dịch chống sốc như phác đồ điều trị sốc SXHD ở người lớn với liều chống sốc đầu tiên là cao phân tử 10 - 15 ml/kg/giờ.\nXử trí theo phác đồ: Chỉ định truyền dịch | Dịch truyền bao gồm: Ringer lactat, Ringer acetat, NaCl 0,9%. | Phương thức truyền dịch | (i) Nếu SXHD cảnh báo kèm chi mát, thời gian đổ đầy mao mạch (CRT) ≥ 3 giây hoặc PI thấp <0,7, mạch nhanh, HA bình thường: truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9% 10 ml/kg/giờ trong 1 giờ, sau đó đánh giá lại. | Nếu sốc: LR hoặc NaCl 0,9% 20 ml/kg/giờ (xem thêm phụ lục 6 Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue ở trẻ em) | (ii) Nếu SXHD cảnh báo có chỉ định truyền dịch: Truyền Ringer lactat, Ringer acetat hoặc NaCl 0,9%: 6 - 7 ml/kg/giờ trong 1 - 3 giờ, sau đó 5 ml/kg/giờ trong 2 - 4 giờ, 3 ml/kg/giờ trong 2 - 4 giờ sau đó 1,5 ml/kg/giờ.\nPhân biệt nhân quả (Collider Explaining Away): Loại trừ/giảm xác suất Plasma_Leakage_Shock khi có Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True, Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop.\nKhông suy diễn / Chống chỉ định: Nếu lâm sàng tiếp tục cải thiện, xem xét ngưng dịch sau 24 - 48 giờ. | Nếu lâm sàng tiếp tục cải thiện, có thể ngưng dịch sau 24 – 48 giờ. | Tiếp tục truyền Ringer lactat hoặc NaCl 0,9% tốc độ 10 ml/kg/giờ x 1 - 2 giờ, sau đó 7 ml/kg/giờ trong 1 - 2 giờ, 5 ml/kg/giờ x 3 - 4 giờ, 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ, xem xét ngưng dịch truyền sau 24 - 48 giờ. | Ưu tiên dextran hoặc gelatin; hạn chế dùng HES (hydroxyethyl starch) do làm tăng nguy cơ tổn thương thận cấp, rối loạn đông máu và tử vong ở người bệnh nặng – chỉ dùng khi không có lựa chọn thay thế, không dùng ở người bệnh tổn thương thận cấp, rối loạn đông máu nặng, tổn thương gan nặng hoặc nhiễm khuẩn huyết; theo dõi chức năng thận, đông máu. | Sau đó nếu ra sốc và Hct bình thường sẽ chuyển sang truyền dung dịch điện giải Ringer lactat hoặc NaCl 0,9% 5 ml/kg/giờ trong 2 - 4 giờ, tiếp đến là 3 ml/kg/giờ trong 4-6 giờ, sau đó 1,5 ml/kg/giờ Xem xét ngưng dịch sau 24 - 48 giờ nếu mạch, huyết áp, Hct bình thường hoặc nước tiểu ≥ 0,5 ml/kg/giờ.',
    g.supporting_signals = ['Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs'],
    g.contradicting_signals = ['Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True', 'Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop'];

MATCH (g:Guideline {doc_id: 'canonical_card_plasma_leakage_shock'}), (n:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: 'canonical_card_plasma_leakage_shock'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: 'canonical_card_fluid_overload'})
SET g.name = 'BYT-3848-2026 | Thẻ Chuẩn Fluid_Overload (Tr. 23-34)',
    g.reference_id = 'BYT-3848-2026 | Thẻ Chuẩn Fluid_Overload (Tr. 23-34)',
    g.title = 'Canonical Rule Card: Dư dịch [Fluid_Overload]',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'Thẻ Bệnh Cảnh Chuẩn (Canonical Card): Dư dịch [Fluid_Overload]\nNguồn phác đồ: BYT-3848-2026 | Mục 3.4.1.3 (Tr. 23-25); BYT-3848-2026 | Mục 4.2.1 (Tr. 31); BYT-3848-2026 | Mục 4.3.1 (Tr. 33); BYT-3848-2026 | Mục 4.3.2 (Tr. 33-34)\nTiêu chí lâm sàng (:Symptom): Ngừng truyền dịch tĩnh mạch khi huyết áp và mạch trở về bình thường, tiểu nhiều. | Cần chú ý đến sự tái hấp thu huyết tương từ ngoài lòng mạch trở lại lòng mạch (Biểu hiện bằng huyết áp, mạch bình thường và hematocrit giảm), cần theo dõi triệu chứng phù phổi cấp nếu còn tiếp tục truyền dịch. | Khi có hiện tượng bù dịch quá tải gây suy tim hoặc phù phổi cấp cần phải dùng thuốc lợi tiểu như furosemid 0,5 - 1 mg/kg/lần (tĩnh mạch). | Trong trường hợp sau khi sốc hồi phục mà huyết áp kẹt nhưng chi ấm mạch chậm, rõ, tiểu nhiều thì không truyền dịch, nhưng vẫn lưu kim tĩnh mạch, theo dõi tại phòng cấp cứu. | Quá tải, phù phổi cấp | Tràn dịch màng phổi, màng bụng lượng nhiều gây chèn ép | Hội chứng suy hô hấp cấp tiến triển (ARDS) | Dư dịch ngoài lòng mạch: Phù nhẹ mi mắt, mặt, chi, bụng báng, không phù phổi.\nNgưỡng cận lâm sàng (:LabTest): Nên đo CVP hoặc siêu âm POCUS khảo sát sự thay đổi của tĩnh mạch chủ dưới theo nhịp thở để có phương hướng xử trí. | Cần chú ý đến sự tái hấp thu huyết tương từ ngoài lòng mạch trở lại lòng mạch (Biểu hiện bằng huyết áp, mạch bình thường và hematocrit giảm), cần theo dõi triệu chứng phù phổi cấp nếu còn tiếp tục truyền dịch. | Hct cao: Truyền dịch cao phân tử tốc độ 10 ml/kg trong 1–2 giờ hoặc Albumin 10% nếu có chỉ định. | Hct bình thường hoặc thấp: truyền máu, hồng cầu lắng 5 ml/kg/1 giờ. | Quá tải dịch, không phù phổi kèm huyết động học bình thường và Hct bình thường hoặc thấp ở ngày tái hấp thu (N6 - N7). | Thường do Hct bị pha loãng do tái hấp thu.\nXử trí theo phác đồ: Nếu mạch, huyết áp vẫn không đo được: bơm tĩnh mạch trực tiếp dung dịch cao phân tử 20 ml/kg/15 phút. | Những lưu ý khi truyền dịch | Ngừng truyền dịch tĩnh mạch khi huyết áp và mạch trở về bình thường, tiểu nhiều. | Nói chung không cần thiết bù dịch sau khi hết sốc 24 giờ. | Cần chú ý đến sự tái hấp thu huyết tương từ ngoài lòng mạch trở lại lòng mạch (Biểu hiện bằng huyết áp, mạch bình thường và hematocrit giảm), cần theo dõi triệu chứng phù phổi cấp nếu còn tiếp tục truyền dịch. | Khi có hiện tượng bù dịch quá tải gây suy tim hoặc phù phổi cấp cần phải dùng thuốc lợi tiểu như furosemid 0,5 - 1 mg/kg/lần (tĩnh mạch).\nKhông suy diễn / Chống chỉ định: Ngừng truyền dịch tĩnh mạch khi huyết áp và mạch trở về bình thường, tiểu nhiều. | Trong trường hợp sau khi sốc hồi phục mà huyết áp kẹt nhưng chi ấm mạch chậm, rõ, tiểu nhiều thì không truyền dịch, nhưng vẫn lưu kim tĩnh mạch, theo dõi tại phòng cấp cứu. | Giảm tốc độ hoặc ngưng dịch truyền. | Theo dõi sát hô hấp (nhịp thở, cách thở, nhịp tim, rì rào phế nang), theo dõi lượng nước tiểu và xem xét ngưng dịch. | Ngưng dịch.',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Prior_Shock_Resuscitation=True', 'Hemoconcentration_HCT=Elevated', 'Hemoconcentration_HCT=High_Rising', 'Effusion_Resp_Distress=Effusion_Only', 'Effusion_Resp_Distress=Resp_Distress'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: 'canonical_card_fluid_overload'}), (n:DAGNode {name: 'Fluid_Overload'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: 'canonical_card_fluid_overload'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: 'canonical_card_severe_liver_injury'})
SET g.name = 'BYT-3848-2026 | Thẻ Chuẩn Severe_Liver_Injury (Tr. 12-38)',
    g.reference_id = 'BYT-3848-2026 | Thẻ Chuẩn Severe_Liver_Injury (Tr. 12-38)',
    g.title = 'Canonical Rule Card: Tổn thương gan cấp nặng [Severe_Liver_Injury]',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'Thẻ Bệnh Cảnh Chuẩn (Canonical Card): Tổn thương gan cấp nặng [Severe_Liver_Injury]\nNguồn phác đồ: BYT-3848-2026 | Mục 2.1.1.2 (Tr. 12-13); BYT-3848-2026 | Mục 4.6.1 (Tr. 36); BYT-3848-2026 | Mục 4.6.2 (Tr. 36); BYT-3848-2026 | Mục 4.6.3 (Tr. 36-37); BYT-3848-2026 | Mục 4.8.1 (Tr. 38)\nTiêu chí lâm sàng (:Symptom): Một số trường hợp nặng có thể có biểu hiện suy tạng như tổn thương gan nặng/suy gan, thận, tim, phổi, não. | Những biểu hiện nặng này có thể xảy ra ở người bệnh có hoặc không có sốc do thoát huyết tương. | Tổn thương/suy thận cấp. | Rối loạn tri giác (tổn thương thần kinh sốt xuất huyết Dengue). | Viêm cơ tim, suy tim hoặc suy chức năng các cơ quan khác. | Tổn thương gan trong sốt xuất huyết Dengue thường do sốc gây giảm tưới máu gan. | Suy gan cấp: khi có biểu hiện vàng da, gan lớn, tăng men gan cao, tiểu cầu giảm kéo dài, thời gian Prothrombin > 15 giây, INR ≥ 1,5. | Điều trị tổn thương gan nặng, suy gan cấp: điều trị tương tự tổn thương gan trung bình kèm\nNgưỡng cận lâm sàng (:LabTest): Tổn thương gan nặng/suy gan cấp, men gan AST, ALT ≥ 1000 U/L. | Nhẹ: AST và/hoặc ALT tăng trên giới hạn bình thường nhưng < 400 U/L. | Trung bình: AST, ALT 400 - < 1000 U/L. | Nặng: AST và/hoặc ALT ≥ 1000 U/L, có hoặc không có bệnh não gan. | Suy gan cấp: khi có biểu hiện vàng da, gan lớn, tăng men gan cao, tiểu cầu giảm kéo dài, thời gian Prothrombin > 15 giây, INR ≥ 1,5. | Điều trị hạ đường huyết nếu có. | Tổn thương não do vi rút, hạ đường huyết, rối loạn điện giải, thiếu oxy não do sốc nặng kéo dài, suy gan cấp hoặc xuất huyết não màng não.\nXử trí theo phác đồ: Truyền dịch nếu có chỉ định. | Dung dịch được chọn: NaCl 0,9% hoặc Ringer acetat, Dextrosaline. | Hạn chế dùng dung dịch cao phân tử. | Nếu có chỉ định truyền cao phân tử thì nên xem xét sử dụng dung dịch Albumin 5% hoặc 10%, nhất là khi có tổn thương gan nặng. | Vitamin K1 tiêm tĩnh mạch chậm 1 mg/kg/ngày (tối đa 10 mg/ngày; người lớn 10 mg/ngày), thường trong 3 ngày khi có rối loạn đông máu. | Điều trị rối loạn đông máu: truyền huyết tương tươi đông lạnh.\nPhân biệt nhân quả (Collider Explaining Away): Loại trừ/giảm xác suất Severe_Liver_Injury khi có Baseline_Liver_Comorbidity=True.\nKhông suy diễn / Chống chỉ định: Tránh dùng các thuốc hại gan. | Tránh dùng dung dịch Ringer lactat, paracetamol trong trường hợp tổn thương gan mức độ trung bình, nặng. | Hạn chế dùng dung dịch cao phân tử.',
    g.supporting_signals = ['AST_ALT_Spike=Warning_400_999', 'AST_ALT_Spike=Severe_ge1000', 'Hepatomegaly_AbdomPain=Single_Sign', 'Hepatomegaly_AbdomPain=Severe_Both'],
    g.contradicting_signals = ['Baseline_Liver_Comorbidity=True'];

MATCH (g:Guideline {doc_id: 'canonical_card_severe_liver_injury'}), (n:DAGNode {name: 'Severe_Liver_Injury'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: 'canonical_card_severe_liver_injury'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: 'canonical_card_hemorrhagic_risk'})
SET g.name = 'BYT-3848-2026 | Thẻ Chuẩn Hemorrhagic_Risk (Tr. 19-30)',
    g.reference_id = 'BYT-3848-2026 | Thẻ Chuẩn Hemorrhagic_Risk (Tr. 19-30)',
    g.title = 'Canonical Rule Card: Xuất huyết nặng sốt xuất huyết Dengue [Hemorrhagic_Risk]',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'Thẻ Bệnh Cảnh Chuẩn (Canonical Card): Xuất huyết nặng sốt xuất huyết Dengue [Hemorrhagic_Risk]\nNguồn phác đồ: BYT-3848-2026 | Mục 3.3.1.2 (Tr. 19-21); BYT-3848-2026 | Mục 3.3.2.2 (Tr. 22-23); BYT-3848-2026 | Mục 4.1.1 (Tr. 28); BYT-3848-2026 | Mục 4.1.2 (Tr. 28-29); BYT-3848-2026 | Mục 4.1.3 (Tr. 29-30)\nTiêu chí lâm sàng (:Symptom): CPT tốc độ 5 ml/kg/giờ kèm ra sốc (tỉnh táo, tay chân ấm, thời gian đổ đầy mao mạch < 2 giây, PI bình thường, mạch và huyết áp bình thường theo tuổi, nước tiểu ≥ 0,5 - 1 ml/kg/giờ) và Hct bình thường kèm lactat máu bình thường: Chuyển sang truyền Ringer lactat hoặc NaCl 0,9% tốc độ 5 ml/kg/giờ x 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ,... | Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue nặng ở trẻ em) | Cần phải thăm khám để phát hiện xuất huyết nội và truyền máu, tốt nhất là truyền hồng cầu lắng 5 ml/kg hoặc máu toàn phần mới (mới lấy < 7 ngày) 10 ml/kg, tốc độ truyền tùy tình trạng chảy máu và hematocrit, thường trong 1 - 2 giờ, song song đó truyền CPT 10 ml/kg/giờ. | Xem xét truyền huyết tương tươi đông lạnh để cầm máu (Xem phụ lục 12: Lưu đồ xử trí xuất huyết tiêu hóa trên nặng sốt xuất huyết Dengue). | Nếu cải thiện lâm sàng (chi ấm, CRT hoặc PI bình thường, mạch bình thường, HA bình thường, hiệu áp > 20 mmHg): Tiếp tục truyền Ringer lactat hoặc NaCl 0,9% tốc độ 10 ml/kg/giờ x 2 giờ. | Nếu không cải thiện lâm sàng (chi lạnh, CRT > 3 giây hoặc PI thấp <0,7, mạch nhanh, nhẹ, HA còn tụt, hiệu áp ≤ 20 mmHg) | (i) Nếu hematocrit giảm > 20% hematocrit lúc vào sốc, hoặc hematocrit < 35%: tiếp tục chống sốc bằng truyền nhanh dung dịch điện giải trong khi chờ máu, khẩn trương truyền hồng cầu lắng 5-10 ml/kg hoặc máu toàn phần 10-20 ml/kg trong 1-2 giờ. (Xem phụ lục 12: Lưu đồ xử trí xuất huyết tiêu hóa trên nặng sốt xuất huyết Dengue). | Biểu hiện đa dạng chảy máu mũi nặng, nôn ra máu, tiêu phân đen hoặc có máu, xuất huyết âm đạo, xuất huyết trong cơ, tiểu máu, xuất huyết phổi, não… đặc biệt xuất huyết tiêu hóa thường gặp.\nNgưỡng cận lâm sàng (:LabTest): Nếu cải thiện lâm sàng, hematocrit giảm: giảm tốc độ CPT dần 10 ml/kg/giờ x 1 giờ, sau đó 7 ml /kg/giờ x 1 - 2 giờ, tiếp đến là 5 ml/kg/giờ x 1 - 2 giờ. | Đánh giá lâm sàng, Hct sau mỗi lần chuyển tốc độ truyền. | CPT tốc độ 5 ml/kg/giờ kèm ra sốc (tỉnh táo, tay chân ấm, thời gian đổ đầy mao mạch < 2 giây, PI bình thường, mạch và huyết áp bình thường theo tuổi, nước tiểu ≥ 0,5 - 1 ml/kg/giờ) và Hct bình thường kèm lactat máu bình thường: Chuyển sang truyền Ringer lactat hoặc NaCl 0,9% tốc độ 5 ml/kg/giờ x 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ,... | (ii) Nếu hematocrit ≤ 35% hoặc giảm 20% so với ban đầu | Cần phải thăm khám để phát hiện xuất huyết nội và truyền máu, tốt nhất là truyền hồng cầu lắng 5 ml/kg hoặc máu toàn phần mới (mới lấy < 7 ngày) 10 ml/kg, tốc độ truyền tùy tình trạng chảy máu và hematocrit, thường trong 1 - 2 giờ, song song đó truyền CPT 10 ml/kg/giờ. | Sau 1 giờ, đánh giá lại tình trạng lâm sàng, hematocrit. | Nếu cải thiện lâm sàng, hematocrit > 35%. | Sau đó đánh giá lâm sàng, Hct\nXử trí theo phác đồ: Nếu cải thiện lâm sàng, hematocrit giảm: giảm tốc độ CPT dần 10 ml/kg/giờ x 1 giờ, sau đó 7 ml /kg/giờ x 1 - 2 giờ, tiếp đến là 5 ml/kg/giờ x 1 - 2 giờ. | CPT tốc độ 5 ml/kg/giờ kèm ra sốc (tỉnh táo, tay chân ấm, thời gian đổ đầy mao mạch < 2 giây, PI bình thường, mạch và huyết áp bình thường theo tuổi, nước tiểu ≥ 0,5 - 1 ml/kg/giờ) và Hct bình thường kèm lactat máu bình thường: Chuyển sang truyền Ringer lactat hoặc NaCl 0,9% tốc độ 5 ml/kg/giờ x 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ,... | CPT tốc độ 5 ml/kg/giờ kèm sốc: CPT tốc độ 10-20 ml/kg/giờ (xem Phụ lục 8 | Sơ đồ truyền dịch trong sốc sốt xuất huyết Dengue nặng ở trẻ em) | Cần phải thăm khám để phát hiện xuất huyết nội và truyền máu, tốt nhất là truyền hồng cầu lắng 5 ml/kg hoặc máu toàn phần mới (mới lấy < 7 ngày) 10 ml/kg, tốc độ truyền tùy tình trạng chảy máu và hematocrit, thường trong 1 - 2 giờ, song song đó truyền CPT 10 ml/kg/giờ. | Xem xét truyền huyết tương tươi đông lạnh để cầm máu (Xem phụ lục 12: Lưu đồ xử trí xuất huyết tiêu hóa trên nặng sốt xuất huyết Dengue).\nKhông suy diễn / Chống chỉ định: CPT tốc độ 5 ml/kg/giờ kèm ra sốc (tỉnh táo, tay chân ấm, thời gian đổ đầy mao mạch < 2 giây, PI bình thường, mạch và huyết áp bình thường theo tuổi, nước tiểu ≥ 0,5 - 1 ml/kg/giờ) và Hct bình thường kèm lactat máu bình thường: Chuyển sang truyền Ringer lactat hoặc NaCl 0,9% tốc độ 5 ml/kg/giờ x 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ sau đó 1,5 ml/kg/giờ,... | Xem xét ngưng dịch truyền sau 24 giờ. | Tránh đặt ống thông dạ dày ngoại trừ xuất huyết tiêu hóa ồ ạt thì nên đặt qua đường miệng.',
    g.supporting_signals = ['Thrombocytopenia_PLT=Moderate', 'Thrombocytopenia_PLT=Severe', 'Hemodynamic_Instability=Borderline', 'Hemodynamic_Instability=Shock_Signs', 'Bleeding_Manifestation=Mucosal_Mild', 'Bleeding_Manifestation=Severe_Bleeding'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: 'canonical_card_hemorrhagic_risk'}), (n:DAGNode {name: 'Hemorrhagic_Risk'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: 'canonical_card_hemorrhagic_risk'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: 'canonical_card_illness_phase'})
SET g.name = 'BYT-3848-2026 | Thẻ Chuẩn Illness_Phase (Tr. 12-43)',
    g.reference_id = 'BYT-3848-2026 | Thẻ Chuẩn Illness_Phase (Tr. 12-43)',
    g.title = 'Canonical Rule Card: Giai đoạn lâm sàng sốt xuất huyết Dengue: giai đoạn sốt khởi phát ngày 1-2 [Illness_Phase]',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'Thẻ Bệnh Cảnh Chuẩn (Canonical Card): Giai đoạn lâm sàng sốt xuất huyết Dengue: giai đoạn sốt khởi phát ngày 1-2 [Illness_Phase]\nNguồn phác đồ: BYT-3848-2026 | Mục 1 (Tr. 12); BYT-3848-2026 | Mục 2.1.1.1 (Tr. 12); BYT-3848-2026 | Mục 2.1.1.3 (Tr. 13); BYT-3848-2026 | Mục 2.1.2.2 (Tr. 14); BYT-3848-2026 | Mục 3.1 (Tr. 15-16); BYT-3848-2026 | Mục 3.1.1 (Tr. 16)\nTiêu chí lâm sàng (:Symptom): Sốt xuất huyết Dengue là bệnh truyền nhiễm gây dịch do vi rút Dengue gây nên. | Đặc điểm của sốt xuất huyết Dengue là sốt, xuất huyết và thoát huyết tương, có thể dẫn đến sốc giảm thể tích tuần hoàn, rối loạn đông máu, suy tạng, nếu không được chẩn đoán sớm và xử trí kịp thời dễ dẫn đến tử vong. | Các giai đoạn lâm sàng của sốt xuất huyết Dengue | Giai đoạn sốt từ ngày 1 đến ngày 3 | Giai đoạn nguy hiểm từ ngày 3 đến ngày 6 (thường ngày 4 – ngày 5) có thể có biến chứng sốc và xuất huyết nặng (5-10%) | Giai đoạn hồi phục từ ngày 7 (Xem phụ lục 1: Các giai đoạn lâm sàng của sốt xuất huyết Dengue) | Sốt cao đột ngột, liên tục. | Nhức đầu, chán ăn, buồn nôn.\nNgưỡng cận lâm sàng (:LabTest): Xét nghiệm huyết thanh | Xét nghiệm tìm kháng nguyên NS1 từ ngày 1 đến ngày 7 của bệnh (ưu tiên trong 5 ngày đầu): Xét nghiệm miễn dịch liên kết enzyme (ELISA) hoặc xét nghiệm chẩn đoán nhanh (RDT) | Xét nghiệm ELISA hoặc xét nghiệm nhanh tìm kháng thể IgM, IgG từ ngày thứ 5 của bệnh nếu NS1 âm tính. | Xét nghiệm RT-PCR, phân lập vi rút: lấy máu trong giai đoạn sốt (thực hiện ở các cơ sở xét nghiệm có điều kiện). | Sau đó đánh giá lại tình trạng lâm sàng, hematocrit. | Hct mỗi 1 giờ trong lúc bù dịch nhanh hồi sức sốc, sau đó mỗi 4 – 6 giờ khi ra sốc. (Xem phụ lục 14: Hướng dẫn tìm chỉ số tưới máu ngoại biên (PI) trên monitor đa thông số hoặc máy đo độ bão hòa oxy máu ngón tay). | Nếu không cải thiện lâm sàng và Hct: Xem xét truyền máu, truyền CPT 10 – 20 ml/kg/giờ trong 1 giờ. | Nếu chưa có catheter động mạch nên xét nghiệm khí máu tĩnh mạch để xác định toan máu dựa vào pH và HCO3 và xét nghiệm đường huyết, điện giải đồ, lactat máu.\nXử trí theo phác đồ: Bù dịch sớm bằng đường uống: khuyến khích người bệnh uống nhiều Oresol áp lực thẩm thấu thấp, nước điện giải hoặc nước trái cây (nước dừa, cam, chanh...) hoặc nước cháo loãng với muối. | Nếu sốt cao ≥ 38,5°C, cho thuốc hạ nhiệt, nới lỏng quần áo và lau mát bằng nước ấm. | Thuốc hạ nhiệt chỉ được dùng là paracetamol đơn chất, liều dùng từ 10 - 15 mg/kg/lần (người lớn 500 mg – 1 g/lần), cách nhau mỗi 4 - 6 giờ | Tổng liều paracetamol không quá 60 mg/kg/24 giờ, người lớn không quá 4 g/ngày. | Tiếp tục giảm dần CPT 7 ml/kg/giờ x 1 - 2 giờ, sau đó 5 ml/kg/giờ x 1 - 2 giờ. | Nếu ra sốc: chuyển sang điện giải Ringer lactat hay NaCl 0,9% 5 ml/kg/giờ trong 3 - 4 giờ, sau đó 3 ml/kg/giờ x 4 - 6 giờ, sau đó 1,5 ml/kg/giờ.\nKhông suy diễn / Chống chỉ định: Không dùng các thuốc NSAID như aspirin (acetylsalicylic acid), ibuprofen, diclofenac,… để điều trị vì có thể gây xuất huyết, toan máu. | Không sử dụng corticoid trong điều trị SXHD không có biến chứng. | việc kết hợp không được làm chậm theo dõi, phát hiện dấu hiệu cảnh báo và xử trí theo hướng dẫn này; không dùng các chế phẩm có nguy cơ gây xuất huyết hoặc độc với gan. | Có thể xem xét ngưng dịch truyền sau 24 - 48 giờ. | Vị trí: tĩnh mạch được chọn đo CVP trong SXHD là tĩnh mạch nền ở khuỷu tay (không dùng tĩnh mạch cảnh trong, tĩnh mạch dưới đòn do nguy cơ xuất huyết) bằng phương pháp Seldinger cải tiến dưới hướng dẫn siêu âm để tăng tỉ lệ thành công, ít biến chứng, hoặc sử dụng kỹ thuật bộc lộ tĩnh mạch để đặt CVP. | Truyền dịch duy trì hoặc ngưng dịch',
    g.supporting_signals = ['Illness_Phase=Resorption_D7plus', 'Hemoconcentration_HCT=Normal_Or_Drop', 'Thrombocytopenia_PLT=Mild_Normal', 'Hemodynamic_Instability=Stable', 'Effusion_Resp_Distress=None'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: 'canonical_card_illness_phase'}), (n:DAGNode {name: 'Illness_Phase'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: 'canonical_card_illness_phase'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (g:Guideline {doc_id: 'canonical_card_baseline_liver_comorbidity'})
SET g.name = 'BYT-3848-2026 | Thẻ Chuẩn Baseline_Liver_Comorbidity (Tr. 41-47)',
    g.reference_id = 'BYT-3848-2026 | Thẻ Chuẩn Baseline_Liver_Comorbidity (Tr. 41-47)',
    g.title = 'Canonical Rule Card: Người bệnh có bệnh nền mạn tính [Baseline_Liver_Comorbidity]',
    g.source = 'Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)',
    g.content = 'Thẻ Bệnh Cảnh Chuẩn (Canonical Card): Người bệnh có bệnh nền mạn tính [Baseline_Liver_Comorbidity]\nNguồn phác đồ: BYT-3848-2026 | Mục 5.3 (Tr. 41-42); BYT-3848-2026 | Mục 5.7.2 (Tr. 46); BYT-3848-2026 | Mục 5.7.3 (Tr. 46-47)\nTiêu chí lâm sàng (:Symptom): Triệu chứng lâm sàng thường không điển hình: sốt nhẹ hoặc không sốt, các biểu hiện đau nhức không rõ ràng. | Do đó dễ tăng nguy cơ xuất huyết/tổn thương thận cấp. | Theo dõi sát tình trạng phù phổi: SpO₂, ran phổi, tĩnh mạch cổ mỗi 2–4 giờ trong giai đoạn nguy hiểm. | chỉ dùng paracetamol để hạ sốt. | Aspirin và clopidogrel đang dùng: tăng nguy cơ xuất huyết do SXHD. | Suy tim nền làm phân suất tống máu (EF) giảm, dễ phù phổi cấp khi bù dịch. | Giai đoạn nguy hiểm SXHD: thoát huyết tương gây hạ HA, nhưng khi hồi phục bệnh, tình trạng tái hấp thu dễ gây quá tải tuần hoàn. | BNP/NT-proBNP: tăng nền trong suy tim nên khó đánh giá mức độ quá tải dịch cấp.\nNgưỡng cận lâm sàng (:LabTest): Xét nghiệm thường xuyên điện giải đồ và urê máu, creatinin hàng ngày; điều chỉnh liều thuốc theo mức lọc cầu thận (eGFR). | Các xét nghiệm cần lưu ý creatinin căn bản của người bệnh để đánh giá tổn thương thận cấp (KDIGO 2012: tăng ≥ 0,3 mg/dL (26,5 µmol/L) trong 48 giờ hoặc ≥ 1,5 lần giá trị nền). | Người bệnh đang chạy thận nhân tạo: điều chỉnh lịch lọc, theo dõi huyết áp liên tục, tránh heparin khi tiểu cầu < 50 G/L.\nXử trí theo phác đồ: Dễ bị quá tải dịch truyền nên bù dịch cần thận trọng. | chỉ dùng paracetamol để hạ sốt. | Suy tim nền làm phân suất tống máu (EF) giảm, dễ phù phổi cấp khi bù dịch. | Bù dịch: mục tiêu chặt chẽ hơn, nghiệm pháp nâng chân thụ động hoặc nghiệm pháp truyền dịch khoảng 5 ml/kg, đánh giá lại mỗi 15–30 phút. | Xem xét dobutamin nếu sốc kèm EF giảm nặng (<30%); tránh noradrenalin đơn thuần. | Cần thận trọng sử dụng thuốc lợi tiểu trong sốc; hữu ích trong giai đoạn hồi phục để giải quyết quá tải dịch.\nKhông suy diễn / Chống chỉ định: Có tiền sử dùng nhiều thuốc: NSAID, aspirin, clopidogrel, warfarin, thuốc ức chế men chuyển/chẹn thụ thể angiotensin. | Ngưng toàn bộ các loại thuốc NSAID, aspirin, clopidogrel ngay khi nghi ngờ SXHD | Tránh dùng các thuốc độc cho thận: aminoglycosid, amphotericin B, thuốc cản quang.',
    g.supporting_signals = ['Baseline_Liver_Comorbidity=True'],
    g.contradicting_signals = [];

MATCH (g:Guideline {doc_id: 'canonical_card_baseline_liver_comorbidity'}), (n:DAGNode {name: 'Baseline_Liver_Comorbidity'})
MERGE (g)-[:GUIDES]->(n);

MATCH (g:Guideline {doc_id: 'canonical_card_baseline_liver_comorbidity'}), (n:DAGNode {name: 'Clinical_Severity_State'})
MERGE (g)-[:GUIDES]->(n);

MERGE (p:PatientDay {case_id: 'PT_04ca3d963e_D5'})
SET p.name = 'PT_04ca3d963e_D5',
    p.entity_id = 'PT_04ca3d963e',
    p.day = 5,
    p.ground_truth = 'Shock_Active',
    p.gamma_t = 0.85,
    p.kl_divergence = 0.492621,
    p.top1_path = 'Plasma_Leakage_Shock -> Clinical_Severity_State',
    p.top1_prob = 0.9797,
    p.observations = 'Hemoconcentration_HCT=High_Rising; Thrombocytopenia_PLT=Severe; Hemodynamic_Instability=Borderline; Effusion_Resp_Distress=Resp_Distress; AST_ALT_Spike=Normal_Mild_lt400; Hepatomegaly_AbdomPain=Severe_Both; Bleeding_Manifestation=Mucosal_Mild',
    p.context_meta = 'Illness_Phase=Critical_D3_6; Prior_Shock_Resuscitation=True; Baseline_Liver_Comorbidity=False';

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D5'}), (r:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (p)-[:TOP1_CAUSE {prob: 0.9797, score: -0.0103}]->(r);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D5'}), (g:Guideline {doc_id: '3848_qd_by_3_2_2'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 1, verdict: 'Support', score: 21.65, reason: 'Matches path entities [\'Clinical_Severity_State\', \'Plasma_Leakage_Shock\'] and signals Hemoconcentration_HCT=High_Rising, Thrombocytopenia_PLT=Severe, Hemodynamic_Instability=Borderline, Effusion_Resp_Distress=Resp_Distress.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D5'}), (g:Guideline {doc_id: '3848_qd_by_3_3_2'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 2, verdict: 'Support', score: 21.65, reason: 'Matches path entities [\'Clinical_Severity_State\', \'Plasma_Leakage_Shock\'] and signals Hemoconcentration_HCT=High_Rising, Thrombocytopenia_PLT=Severe, Hemodynamic_Instability=Borderline, Effusion_Resp_Distress=Resp_Distress.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D5'}), (g:Guideline {doc_id: '3848_qd_by_3_2_1'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 3, verdict: 'Support', score: 21.65, reason: 'Matches path entities [\'Clinical_Severity_State\', \'Plasma_Leakage_Shock\'] and signals Hemoconcentration_HCT=High_Rising, Thrombocytopenia_PLT=Severe, Hemodynamic_Instability=Borderline, Effusion_Resp_Distress=Resp_Distress.'}]->(g);

MERGE (p:PatientDay {case_id: 'PT_04ca3d963e_D7'})
SET p.name = 'PT_04ca3d963e_D7',
    p.entity_id = 'PT_04ca3d963e',
    p.day = 7,
    p.ground_truth = 'Severe_Organ_Hemorrhage',
    p.gamma_t = 0.85,
    p.kl_divergence = 0.998613,
    p.top1_path = 'Plasma_Leakage_Shock -> Clinical_Severity_State',
    p.top1_prob = 0.7905,
    p.observations = 'Hemoconcentration_HCT=Elevated; Thrombocytopenia_PLT=Severe; Hemodynamic_Instability=Borderline; Effusion_Resp_Distress=Effusion_Only; Hepatomegaly_AbdomPain=Severe_Both; Bleeding_Manifestation=Mucosal_Mild',
    p.context_meta = 'Illness_Phase=Resorption_D7plus; Prior_Shock_Resuscitation=True; Baseline_Liver_Comorbidity=False';

MATCH (p1:PatientDay {case_id: 'PT_04ca3d963e_D5'}), (p2:PatientDay {case_id: 'PT_04ca3d963e_D7'})
MERGE (p1)-[:NEXT_DAY]->(p2);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D7'}), (r:DAGNode {name: 'Plasma_Leakage_Shock'})
MERGE (p)-[:TOP1_CAUSE {prob: 0.7905, score: -0.1176}]->(r);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D7'}), (g:Guideline {doc_id: '3848_qd_by_3_2_2'})
MERGE (p)-[:CONTRADICTS_GUIDELINE {rank: 1, verdict: 'Contradict', score: 21.63, reason: 'Contextual confounder(s) active: Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D7'}), (g:Guideline {doc_id: '3848_qd_by_3_3_2'})
MERGE (p)-[:CONTRADICTS_GUIDELINE {rank: 2, verdict: 'Contradict', score: 21.63, reason: 'Contextual confounder(s) active: Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D7'}), (g:Guideline {doc_id: '3848_qd_by_3_2_1'})
MERGE (p)-[:CONTRADICTS_GUIDELINE {rank: 3, verdict: 'Contradict', score: 21.63, reason: 'Contextual confounder(s) active: Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True.'}]->(g);

MERGE (p:PatientDay {case_id: 'PT_04ca3d963e_D9'})
SET p.name = 'PT_04ca3d963e_D9',
    p.entity_id = 'PT_04ca3d963e',
    p.day = 9,
    p.ground_truth = 'Stable_Recovery',
    p.gamma_t = 0.85,
    p.kl_divergence = 0.130129,
    p.top1_path = 'Fluid_Overload -> Clinical_Severity_State',
    p.top1_prob = 0.0771,
    p.observations = 'Hemoconcentration_HCT=Normal_Or_Drop; Thrombocytopenia_PLT=Mild_Normal; Hemodynamic_Instability=Stable; Effusion_Resp_Distress=Effusion_Only; Hepatomegaly_AbdomPain=Single_Sign; Bleeding_Manifestation=None',
    p.context_meta = 'Illness_Phase=Resorption_D7plus; Prior_Shock_Resuscitation=True; Baseline_Liver_Comorbidity=False';

MATCH (p1:PatientDay {case_id: 'PT_04ca3d963e_D7'}), (p2:PatientDay {case_id: 'PT_04ca3d963e_D9'})
MERGE (p1)-[:NEXT_DAY]->(p2);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D9'}), (r:DAGNode {name: 'Fluid_Overload'})
MERGE (p)-[:TOP1_CAUSE {prob: 0.0771, score: -1.2814}]->(r);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D9'}), (g:Guideline {doc_id: 'canonical_card_illness_phase'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 1, verdict: 'Support', score: 21.52, reason: 'Matches path entities [\'Clinical_Severity_State\'] and signals Illness_Phase=Resorption_D7plus, Hemoconcentration_HCT=Normal_Or_Drop, Thrombocytopenia_PLT=Mild_Normal, Hemodynamic_Instability=Stable.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D9'}), (g:Guideline {doc_id: '3848_qd_by_2_1_1_1'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 2, verdict: 'Support', score: 21.03, reason: 'Matches path entities [\'Clinical_Severity_State\'] and signals Illness_Phase=Resorption_D7plus, Hemoconcentration_HCT=Normal_Or_Drop, Thrombocytopenia_PLT=Mild_Normal, Hemodynamic_Instability=Stable.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_04ca3d963e_D9'}), (g:Guideline {doc_id: '3848_qd_by_3_1_3'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 3, verdict: 'Support', score: 21.03, reason: 'Matches path entities [\'Clinical_Severity_State\'] and signals Illness_Phase=Resorption_D7plus, Hemoconcentration_HCT=Normal_Or_Drop, Thrombocytopenia_PLT=Mild_Normal, Hemodynamic_Instability=Stable.'}]->(g);

MERGE (p:PatientDay {case_id: 'PT_1d7b040aef_D15'})
SET p.name = 'PT_1d7b040aef_D15',
    p.entity_id = 'PT_1d7b040aef',
    p.day = 15,
    p.ground_truth = 'Fluid_Overload_State',
    p.gamma_t = 0.85,
    p.kl_divergence = 0.596168,
    p.top1_path = 'Fluid_Overload -> Clinical_Severity_State',
    p.top1_prob = 0.9109,
    p.observations = 'Hemoconcentration_HCT=Normal_Or_Drop; Thrombocytopenia_PLT=Mild_Normal; Hemodynamic_Instability=Shock_Signs; Effusion_Resp_Distress=Resp_Distress; AST_ALT_Spike=Normal_Mild_lt400; Hepatomegaly_AbdomPain=Single_Sign; Bleeding_Manifestation=None',
    p.context_meta = 'Illness_Phase=Resorption_D7plus; Prior_Shock_Resuscitation=True; Baseline_Liver_Comorbidity=True';

MATCH (p:PatientDay {case_id: 'PT_1d7b040aef_D15'}), (r:DAGNode {name: 'Fluid_Overload'})
MERGE (p)-[:TOP1_CAUSE {prob: 0.9109, score: -0.0467}]->(r);

MATCH (p:PatientDay {case_id: 'PT_1d7b040aef_D15'}), (g:Guideline {doc_id: 'canonical_card_fluid_overload'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 1, verdict: 'Support', score: 21.54, reason: 'Matches path entities [\'Clinical_Severity_State\', \'Fluid_Overload\'] and signals Illness_Phase=Resorption_D7plus, Prior_Shock_Resuscitation=True, Effusion_Resp_Distress=Resp_Distress.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_1d7b040aef_D15'}), (g:Guideline {doc_id: '3848_qd_by_4_2_1'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 2, verdict: 'Support', score: 21.13, reason: 'Matches path entities [\'Clinical_Severity_State\', \'Fluid_Overload\'] and signals Illness_Phase=Resorption_D7plus, Prior_Shock_Resuscitation=True, Effusion_Resp_Distress=Resp_Distress.'}]->(g);

MATCH (p:PatientDay {case_id: 'PT_1d7b040aef_D15'}), (g:Guideline {doc_id: '3848_qd_by_4_3_1'})
MERGE (p)-[:SUPPORTS_GUIDELINE {rank: 3, verdict: 'Support', score: 21.08, reason: 'Matches path entities [\'Clinical_Severity_State\', \'Fluid_Overload\'] and signals Illness_Phase=Resorption_D7plus, Prior_Shock_Resuscitation=True, Effusion_Resp_Distress=Resp_Distress.'}]->(g);
