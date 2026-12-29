"""Domain 3 Plugin: 15-Node Clinical Severe Dengue 2T-DBN (MEDdataset + WHO/BYT Guidelines)."""

from __future__ import annotations

from pathlib import Path
from typing import Dict, List, Mapping, Optional, Tuple

import numpy as np
import pandas as pd

from cadbn.core.dbn import CPT, TwoSliceDBN
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.schema import NodeRole, NodeSpec, SafetyAlert, StructuredContext
from cadbn.domains.base import CounterfactualCase, DomainPlugin
from cadbn.domains.med_dengue.alerts import dengue_safety_alerts
from cadbn.domains.med_dengue.corpus import build_dengue_corpus
from cadbn.domains.med_dengue.data_loader import (
    generate_synthetic_dengue_splits,
    load_meddataset_splits,
)
from cadbn.rag.corpus import EvidenceCorpus


def _norm(arr: list | np.ndarray) -> np.ndarray:
    a = np.asarray(arr, dtype=np.float64)
    return a / a.sum(axis=-1, keepdims=True)


class MedDenguePlugin(DomainPlugin):
    """15-Node Causal 2T-DBN for Longitudinal Severe Dengue Complication Reasoning.

    Latent state space: 2^4 * 4 = 64 joint states, doubled to 128 because the belief also carries
    yesterday's shock state (exact millisecond inference).
    Natively handles MNAR missing labs (e.g., AST/ALT not ordered on stable days).

    `temporal_memory=False` gives the earlier model, kept as an ablation. It has a memoryless shock
    transition, a first-day prior taken from all days, and a Prior_Shock_Resuscitation input that has no
    effect after the first day.
    """

    def __init__(self, med_dir: Optional[str | Path] = None, temporal_memory: bool = True) -> None:
        self.med_dir = Path(med_dir) if med_dir is not None else Path("MEDdataset")
        self.temporal_memory = temporal_memory

    @property
    def name(self) -> str:
        return "med_dengue"

    @property
    def target_node(self) -> str:
        return "Clinical_Severity_State"

    @property
    def continuous_feature_specs(self) -> Dict[str, Dict]:
        # Clinical WHO/BYT discretization is already encoded cleanly in data_loader;
        # keep auxiliary raw feature discretizer specs for compatibility with DomainPlugin.
        return {
            "HCT_raw": {"states": ["Normal_Or_Drop", "Elevated", "High_Rising"], "method": "fixed", "edges": [43.0, 48.0]},
            "PLT_raw": {"states": ["Severe", "Moderate", "Mild_Normal"], "method": "fixed", "edges": [20.0, 50.0]},
        }

    def build_base_dbn(self) -> TwoSliceDBN:
        bool_s = ["False", "True"]
        # Exact 3 clinical phases per MOH Decision 3848/QĐ-BYT Section 1 (p. 12) & Appendix 1:
        #   - Febrile_D1_2     : Giai đoạn sốt khởi phát (Ngày 1-2)
        #   - Critical_D3_6    : Giai đoạn nguy hiểm (Ngày 3-6, reference acute inpatient phase)
        #   - Resorption_D7plus: Giai đoạn hồi phục / tái hấp thu (Từ ngày 7 trở đi)
        phase_s = ["Febrile_D1_2", "Critical_D3_6", "Resorption_D7plus"]
        hct_s = ["Normal_Or_Drop", "Elevated", "High_Rising"]
        plt_s = ["Mild_Normal", "Moderate", "Severe"]
        hemo_s = ["Stable", "Borderline", "Shock_Signs"]
        resp_s = ["None", "Effusion_Only", "Resp_Distress"]
        # Exact 3 hepatic tiers per MOH Decision 3848/QĐ-BYT Section 2.3 (p. 15) & Section 4.6.2 (p. 36):
        #   - Normal_Mild_lt400: Bình thường hoặc tăng nhẹ (< 400 U/L)
        #   - Warning_400_999  : Dấu hiệu cảnh báo / Tổn thương gan trung bình (400 - < 1000 U/L)
        #   - Severe_ge1000    : SXHD nặng / Tổn thương gan nặng - suy gan cấp (AST hoặc ALT >= 1000 U/L)
        ast_s = ["Normal_Mild_lt400", "Warning_400_999", "Severe_ge1000"]
        hep_s = ["None", "Single_Sign", "Severe_Both"]
        bld_s = ["None", "Mucosal_Mild", "Severe_Bleeding"]
        sev_s = ["Stable_Recovery", "Shock_Active", "Fluid_Overload_State", "Severe_Organ_Hemorrhage"]

        nodes = [
            # Context M_t (3)
            NodeSpec(
                name="Illness_Phase",
                role=NodeRole.CONTEXT,
                states=phase_s,
                inactive_state="Critical_D3_6",
                active_states=["Resorption_D7plus"],
                description=(
                    "Giai đoạn lâm sàng sốt xuất huyết Dengue: giai đoạn sốt khởi phát ngày 1-2, "
                    "giai đoạn nguy hiểm ngày 3-6, giai đoạn hồi phục tái hấp thu từ ngày 7 trở đi, "
                    "tiêu chuẩn xuất viện, điều trị ngoại trú "
                    "/ dengue clinical phase febrile days 1-2 critical days 3-6 resorption recovery discharge."
                ),
            ),
            NodeSpec(
                name="Prior_Shock_Resuscitation",
                role=NodeRole.CONTEXT,
                states=bool_s,
                active_states=["True"],
                description=(
                    "Tiền sử đã truyền dịch hồi sức chống sốc trước đó, bù dịch điện giải cao phân tử lượng lớn "
                    "/ prior heavy IV fluid resuscitation for dengue shock."
                ),
            ),
            NodeSpec(
                name="Baseline_Liver_Comorbidity",
                role=NodeRole.CONTEXT,
                states=bool_s,
                active_states=["True"],
                description=(
                    "Người bệnh có bệnh nền mạn tính, viêm gan mạn, xơ gan, gan nhiễm mỡ, đái tháo đường, "
                    "tim mạch mạn, bệnh thận mạn, người cao tuổi "
                    "/ baseline chronic liver disease comorbidity diabetes cardiovascular CKD."
                ),
            ),
            # Latent Causal Mechanisms S_root (4)
            NodeSpec(
                name="Plasma_Leakage_Shock",
                role=NodeRole.LATENT_ROOT,
                states=bool_s,
                active_states=["True"],
                description=(
                    "Sốc sốt xuất huyết Dengue, sốc SXHD nặng, thoát huyết tương, dấu hiệu cảnh báo, "
                    "truyền dịch Ringer lactat NaCl cao phân tử HES Albumin vận mạch sơ đồ truyền dịch sốc "
                    "/ dengue shock syndrome DSS plasma leakage warning signs fluid resuscitation."
                ),
            ),
            NodeSpec(
                name="Fluid_Overload",
                role=NodeRole.LATENT_ROOT,
                states=bool_s,
                active_states=["True"],
                description=(
                    "Dư dịch, quá tải dịch truyền, phù phổi cấp giai đoạn tái hấp thu, ngưng dịch truyền, "
                    "lợi tiểu furosemid, dobutamin, thở NCPAP tĩnh mạch cổ nổi "
                    "/ fluid overload pulmonary edema stop IV fluids diuretics furosemide resorption."
                ),
            ),
            NodeSpec(
                name="Severe_Liver_Injury",
                role=NodeRole.LATENT_ROOT,
                states=bool_s,
                active_states=["True"],
                description=(
                    "Tổn thương gan cấp nặng, suy gan cấp sốt xuất huyết Dengue, men gan AST ALT >= 400 1000 U/L, "
                    "bệnh não gan, vàng da, rối loạn đông máu vitamin K1 N-acetylcystein tránh Ringer lactat paracetamol "
                    "/ severe dengue hepatitis acute liver injury failure elevated transaminases."
                ),
            ),
            NodeSpec(
                name="Hemorrhagic_Risk",
                role=NodeRole.LATENT_ROOT,
                states=bool_s,
                active_states=["True"],
                description=(
                    "Xuất huyết nặng sốt xuất huyết Dengue, xuất huyết tiêu hóa trên nặng, nôn ra máu tiêu phân đen, "
                    "Hct giảm tụt nhanh, truyền máu tươi hồng cầu lắng tiểu cầu huyết tương tươi đông lạnh "
                    "/ severe hemorrhage gastrointestinal bleeding blood product transfusion."
                ),
            ),
            # Latent Target S_target (1)
            NodeSpec(
                name="Clinical_Severity_State",
                role=NodeRole.LATENT_TARGET,
                states=sev_s,
                active_states=["Shock_Active", "Fluid_Overload_State", "Severe_Organ_Hemorrhage"],
                description=(
                    "Phân độ mức độ nặng sốt xuất huyết Dengue: hồi phục ổn định xuất viện, sốc đang hoạt động, "
                    "quá tải dịch, xuất huyết nặng hoặc suy tạng "
                    "/ dengue clinical severity classification recovery shock fluid overload organ hemorrhage."
                ),
            ),
            # Observed Daily Clinical & Lab Signals O_t (7)
            NodeSpec(
                name="Hemoconcentration_HCT",
                role=NodeRole.OBSERVED,
                states=hct_s,
                active_states=["Elevated", "High_Rising"],
                description="Cô đặc máu dung tích hồng cầu hematocrit Hct tăng cao hoặc Hct giảm pha loãng.",
            ),
            NodeSpec(
                name="Thrombocytopenia_PLT",
                role=NodeRole.OBSERVED,
                states=plt_s,
                active_states=["Moderate", "Severe"],
                description="Giảm tiểu cầu nhanh nặng PLT < 50 G/L < 20 G/L.",
            ),
            NodeSpec(
                name="Hemodynamic_Instability",
                role=NodeRole.OBSERVED,
                states=hemo_s,
                active_states=["Borderline", "Shock_Signs"],
                description="Rối loạn huyết động mạch nhanh nhỏ huyết áp kẹt <= 20 mmHg tụt huyết áp chi lạnh CRT PI.",
            ),
            NodeSpec(
                name="Effusion_Resp_Distress",
                role=NodeRole.OBSERVED,
                states=resp_s,
                active_states=["Effusion_Only", "Resp_Distress"],
                description="Suy hô hấp khó thở tràn dịch màng phổi màng bụng thở oxy HFNC NCPAP thở máy chọc hút dịch.",
            ),
            NodeSpec(
                name="AST_ALT_Spike",
                role=NodeRole.OBSERVED,
                states=ast_s,
                active_states=["Warning_400_999", "Severe_ge1000"],
                description="Tăng men gan transaminase AST ALT < 400 U/L, cảnh báo trung bình 400 - < 1000 U/L, tổn thương gan nặng >= 1000 U/L.",
            ),
            NodeSpec(
                name="Hepatomegaly_AbdomPain",
                role=NodeRole.OBSERVED,
                states=hep_s,
                active_states=["Single_Sign", "Severe_Both"],
                description="Gan to > 2 cm dưới bờ sườn đau bụng nhiều liên tục vùng gan.",
            ),
            NodeSpec(
                name="Bleeding_Manifestation",
                role=NodeRole.OBSERVED,
                states=bld_s,
                active_states=["Mucosal_Mild", "Severe_Bleeding"],
                description="Biểu hiện xuất huyết niêm mạc chảy máu mũi chân răng xuất huyết tiêu hóa nội tạng.",
            ),
        ]

        intra_edges = [
            # Context -> Latent priors (WHO pathophysiology)
            ("Illness_Phase", "Plasma_Leakage_Shock"),
            ("Illness_Phase", "Fluid_Overload"),
            ("Prior_Shock_Resuscitation", "Fluid_Overload"),
            # Causal mechanisms -> Target clinical severity
            ("Plasma_Leakage_Shock", "Clinical_Severity_State"),
            ("Fluid_Overload", "Clinical_Severity_State"),
            ("Severe_Liver_Injury", "Clinical_Severity_State"),
            ("Hemorrhagic_Risk", "Clinical_Severity_State"),
            # Diagnostic evidence + Clinical Colliders (Explaining Away)
            ("Plasma_Leakage_Shock", "Hemoconcentration_HCT"),
            ("Fluid_Overload", "Hemoconcentration_HCT"),             # Collider 1: hemodilution vs hemoconcentration
            ("Plasma_Leakage_Shock", "Thrombocytopenia_PLT"),
            ("Hemorrhagic_Risk", "Thrombocytopenia_PLT"),
            ("Plasma_Leakage_Shock", "Hemodynamic_Instability"),
            ("Hemorrhagic_Risk", "Hemodynamic_Instability"),         # Collider 2: DSS vs hemorrhagic shock
            ("Plasma_Leakage_Shock", "Effusion_Resp_Distress"),
            ("Fluid_Overload", "Effusion_Resp_Distress"),            # Clean clinical collider: shock vs fluid overload!
            ("Severe_Liver_Injury", "AST_ALT_Spike"),
            ("Baseline_Liver_Comorbidity", "AST_ALT_Spike"),         # Collider 4: acute dengue vs chronic liver
            ("Severe_Liver_Injury", "Hepatomegaly_AbdomPain"),
            ("Plasma_Leakage_Shock", "Hepatomegaly_AbdomPain"),
            ("Baseline_Liver_Comorbidity", "Hepatomegaly_AbdomPain"),# Collider 5
            ("Hemorrhagic_Risk", "Bleeding_Manifestation"),
        ]

        # Inter-slice temporal progression (persistence + shock -> subsequent fluid overload!)
        inter_edges = [
            ("Plasma_Leakage_Shock", "Plasma_Leakage_Shock"),
            ("Fluid_Overload", "Fluid_Overload"),
            ("Plasma_Leakage_Shock", "Fluid_Overload"),  # Post-resuscitation progression!
            ("Severe_Liver_Injury", "Severe_Liver_Injury"),
            ("Hemorrhagic_Risk", "Hemorrhagic_Risk"),
        ]

        # Clinical_Severity_State | (Shock, Overload, Liver, Bleed) -> [Stable, Shock, Overload, Organ_Hemorrhage]
        sev_tab = np.zeros((2, 2, 2, 2, 4), dtype=np.float64)
        for sh in range(2):
            for ov in range(2):
                for lv in range(2):
                    for bl in range(2):
                        if sh == 1:
                            row = [0.02, 0.90, 0.04, 0.04]
                        elif ov == 1:
                            row = [0.03, 0.04, 0.89, 0.04]
                        elif lv == 1 or bl == 1:
                            row = [0.04, 0.04, 0.04, 0.88]
                        else:
                            row = [0.94, 0.02, 0.02, 0.02]
                        sev_tab[sh, ov, lv, bl] = row
        sev_tab = _norm(sev_tab)

        initial_cpts: Dict[str, CPT] = {
            "Illness_Phase": CPT("Illness_Phase", (), tuple(phase_s), (), _norm([0.05, 0.45, 0.50])),
            "Prior_Shock_Resuscitation": CPT("Prior_Shock_Resuscitation", (), tuple(bool_s), (), _norm([0.55, 0.45])),
            "Baseline_Liver_Comorbidity": CPT("Baseline_Liver_Comorbidity", (), tuple(bool_s), (), _norm([0.77, 0.23])),
            # Plasma_Leakage_Shock | Illness_Phase ([Febrile_D1_2, Critical_D3_6, Resorption_D7plus])
            "Plasma_Leakage_Shock": CPT(
                "Plasma_Leakage_Shock", ("Illness_Phase",), tuple(bool_s), (tuple(phase_s),),
                _norm([[0.94, 0.06], [0.45, 0.55], [0.88, 0.12]]),
            ),
            # Fluid_Overload | Illness_Phase, Prior_Shock_Resuscitation
            "Fluid_Overload": CPT(
                "Fluid_Overload", ("Illness_Phase", "Prior_Shock_Resuscitation"),
                tuple(bool_s), (tuple(phase_s), tuple(bool_s)),
                _norm([
                    [[0.99, 0.01], [0.95, 0.05]],  # Febrile D1-2: essentially no fluid overload
                    [[0.96, 0.04], [0.82, 0.18]],  # Critical D3-6: no prior shock / prior shock
                    [[0.92, 0.08], [0.58, 0.42]],  # Resorption D7+: prior shock markedly raises overload risk!
                ]),
            ),
            "Severe_Liver_Injury": CPT("Severe_Liver_Injury", (), tuple(bool_s), (), _norm([0.82, 0.18])),
            "Hemorrhagic_Risk": CPT("Hemorrhagic_Risk", (), tuple(bool_s), (), _norm([0.95, 0.05])),
            "Clinical_Severity_State": CPT(
                "Clinical_Severity_State",
                ("Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk"),
                tuple(sev_s),
                (tuple(bool_s),) * 4,
                sev_tab,
            ),
            # Hemoconcentration_HCT | Plasma_Leakage_Shock, Fluid_Overload
            "Hemoconcentration_HCT": CPT(
                "Hemoconcentration_HCT", ("Plasma_Leakage_Shock", "Fluid_Overload"),
                tuple(hct_s), (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.62, 0.28, 0.10], [0.80, 0.15, 0.05]],  # Shock=F, Overload=F/T (hemodilution)
                    [[0.15, 0.35, 0.50], [0.35, 0.40, 0.25]],  # Shock=T, Overload=F/T
                ]),
            ),
            # Thrombocytopenia_PLT | Plasma_Leakage_Shock, Hemorrhagic_Risk
            "Thrombocytopenia_PLT": CPT(
                "Thrombocytopenia_PLT", ("Plasma_Leakage_Shock", "Hemorrhagic_Risk"),
                tuple(plt_s), (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.45, 0.35, 0.20], [0.10, 0.25, 0.65]],
                    [[0.12, 0.38, 0.50], [0.05, 0.20, 0.75]],
                ]),
            ),
            # Hemodynamic_Instability | Plasma_Leakage_Shock, Hemorrhagic_Risk
            "Hemodynamic_Instability": CPT(
                "Hemodynamic_Instability", ("Plasma_Leakage_Shock", "Hemorrhagic_Risk"),
                tuple(hemo_s), (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.78, 0.16, 0.06], [0.15, 0.30, 0.55]],
                    [[0.18, 0.34, 0.48], [0.06, 0.24, 0.70]],
                ]),
            ),
            # Clean Collider 3: Effusion_Resp_Distress | Plasma_Leakage_Shock, Fluid_Overload
            # Prior_Shock_Resuscitation drives Fluid_Overload directly, which in turn explains away Shock!
            "Effusion_Resp_Distress": CPT(
                "Effusion_Resp_Distress",
                ("Plasma_Leakage_Shock", "Fluid_Overload"),
                tuple(resp_s), (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.52, 0.40, 0.08], [0.06, 0.18, 0.76]],  # Shock=F, Overload=F/T
                    [[0.16, 0.48, 0.36], [0.04, 0.16, 0.80]],  # Shock=T, Overload=F/T
                ]),
            ),
            # Collider 4: AST_ALT_Spike | Severe_Liver_Injury, Baseline_Liver_Comorbidity
            # States: [Normal_Mild_lt400, Warning_400_999, Severe_ge1000] (3848/QĐ-BYT Sec. 4.6.2)
            # Chronic liver comorbidity explains away moderate 400-999 U/L elevation, whereas >= 1000 U/L confirms acute failure!
            "AST_ALT_Spike": CPT(
                "AST_ALT_Spike", ("Severe_Liver_Injury", "Baseline_Liver_Comorbidity"),
                tuple(ast_s), (tuple(bool_s), tuple(bool_s)),
                _norm([
                    [[0.90, 0.09, 0.01], [0.76, 0.23, 0.01]],  # Acute=F, Comorbid=F/T
                    [[0.15, 0.27, 0.58], [0.12, 0.26, 0.62]],  # Acute=T, Comorbid=F/T
                ]),
            ),
            # Collider 5: Hepatomegaly_AbdomPain | Severe_Liver_Injury, Plasma_Leakage_Shock, Baseline_Liver_Comorbidity
            "Hepatomegaly_AbdomPain": CPT(
                "Hepatomegaly_AbdomPain",
                ("Severe_Liver_Injury", "Plasma_Leakage_Shock", "Baseline_Liver_Comorbidity"),
                tuple(hep_s), (tuple(bool_s), tuple(bool_s), tuple(bool_s)),
                _norm([
                    [  # Liver=F
                        [[0.58, 0.32, 0.10], [0.22, 0.48, 0.30]],  # Shock=F, Comorbid=F/T
                        [[0.22, 0.45, 0.33], [0.14, 0.42, 0.44]],  # Shock=T, Comorbid=F/T
                    ],
                    [  # Liver=T
                        [[0.12, 0.33, 0.55], [0.08, 0.28, 0.64]],  # Shock=F
                        [[0.08, 0.27, 0.65], [0.05, 0.22, 0.73]],  # Shock=T
                    ],
                ]),
            ),
            # Bleeding_Manifestation | Hemorrhagic_Risk
            "Bleeding_Manifestation": CPT(
                "Bleeding_Manifestation", ("Hemorrhagic_Risk",),
                tuple(bld_s), (tuple(bool_s),),
                _norm([[0.76, 0.22, 0.02], [0.10, 0.35, 0.55]]),
            ),
        }

        # Inter-slice transition CPTs
        # Plasma_Leakage_Shock | Plasma_Leakage_Shock_prev, Illness_Phase ([Febrile_D1_2, Critical_D3_6, Resorption_D7plus])
        t_shock = _norm([
            [[0.95, 0.05], [0.75, 0.25], [0.95, 0.05]],  # Shock_prev=F
            [[0.65, 0.35], [0.38, 0.62], [0.78, 0.22]],  # Shock_prev=T
        ])
        # Fluid_Overload | Fluid_Overload_prev, Plasma_Leakage_Shock_prev, Illness_Phase
        t_ov = _norm([
            [  # Ov_prev=F
                [[0.99, 0.01], [0.97, 0.03], [0.93, 0.07]],  # Shock_prev=F
                [[0.96, 0.04], [0.85, 0.15], [0.60, 0.40]],  # Shock_prev=T (post-shock resorption overload!)
            ],
            [  # Ov_prev=T
                [[0.50, 0.50], [0.35, 0.65], [0.30, 0.70]],
                [[0.45, 0.55], [0.30, 0.70], [0.25, 0.75]],
            ],
        ])
        t_liver = _norm([[0.94, 0.06], [0.18, 0.82]])
        t_bleed = _norm([[0.97, 0.03], [0.35, 0.65]])

        transition_cpts: Dict[str, CPT] = {
            "Plasma_Leakage_Shock": CPT(
                "Plasma_Leakage_Shock", ("Plasma_Leakage_Shock_prev", "Illness_Phase"),
                tuple(bool_s), (tuple(bool_s), tuple(phase_s)), t_shock,
            ),
            "Fluid_Overload": CPT(
                "Fluid_Overload", ("Fluid_Overload_prev", "Plasma_Leakage_Shock_prev", "Illness_Phase"),
                tuple(bool_s), (tuple(bool_s), tuple(bool_s), tuple(phase_s)), t_ov,
            ),
            "Severe_Liver_Injury": CPT(
                "Severe_Liver_Injury", ("Severe_Liver_Injury_prev",),
                tuple(bool_s), (tuple(bool_s),), t_liver,
            ),
            "Hemorrhagic_Risk": CPT(
                "Hemorrhagic_Risk", ("Hemorrhagic_Risk_prev",),
                tuple(bool_s), (tuple(bool_s),), t_bleed,
            ),
        }

        memory: Dict[str, Dict[str, CPT]] = {}
        if self.temporal_memory:
            # The expert tables say nothing about the added parents, so they are copied along the new axis;
            # `fit_parameters` learns the differences from the training split.
            two_states = (tuple(bool_s),)
            transition_cpts["Plasma_Leakage_Shock"] = CPT(
                "Plasma_Leakage_Shock",
                ("Plasma_Leakage_Shock_prev2", "Plasma_Leakage_Shock_prev", "Illness_Phase"),
                tuple(bool_s), (tuple(bool_s), tuple(bool_s), tuple(phase_s)), np.stack([t_shock, t_shock]),
            )
            transition_cpts["Fluid_Overload"] = CPT(
                "Fluid_Overload",
                ("Prior_Shock_Resuscitation", *transition_cpts["Fluid_Overload"].parents),
                tuple(bool_s), two_states + transition_cpts["Fluid_Overload"].parent_states, np.stack([t_ov, t_ov]),
            )
            roots = ("Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk")
            memory["first_slice_cpts"] = {n: initial_cpts[n] for n in roots}
            # Resuscitation history switches on the day after a shock day and then stays on
            inter_edges.append(("Plasma_Leakage_Shock", "Prior_Shock_Resuscitation"))
            memory["context_transition_cpts"] = {
                "Prior_Shock_Resuscitation": CPT(
                    "Prior_Shock_Resuscitation",
                    ("Plasma_Leakage_Shock_prev", "Prior_Shock_Resuscitation_prev"),
                    tuple(bool_s), two_states * 2,
                    _norm([[[0.98, 0.02], [0.02, 0.98]], [[0.02, 0.98], [0.02, 0.98]]]),
                ),
            }

        return TwoSliceDBN(
            nodes=nodes,
            intra_edges=intra_edges,
            inter_edges=inter_edges,
            initial_cpts=initial_cpts,
            transition_cpts=transition_cpts,
            **memory,
        )

    def build_evidence_corpus(self) -> EvidenceCorpus:
        return build_dengue_corpus(dbn=self.build_base_dbn())

    def counterfactual_suite(self) -> List[CounterfactualCase]:
        """Clinically grounded Counterfactual & Explaining Away test suite (WHO/BYT)."""
        return [
            CounterfactualCase(
                case_id="dengue_cf_01_ea_overload_vs_shock",
                description=(
                    "Resorption phase + Prior_Shock_Resuscitation=True explains away Resp_Distress "
                    "with dropping HCT via Fluid_Overload, suppressing active Plasma_Leakage_Shock."
                ),
                base_context=StructuredContext(
                    entity_id="CF_MED_1",
                    t=5,
                    observations={
                        "Effusion_Resp_Distress": "Resp_Distress",
                        "Hemoconcentration_HCT": "Normal_Or_Drop",
                        "Hemodynamic_Instability": "Stable",
                        "Thrombocytopenia_PLT": "Moderate",
                    },
                    context_meta={
                        "Illness_Phase": "Critical_D3_6",
                        "Prior_Shock_Resuscitation": "False",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_MED_1",
                    t=8,
                    observations={
                        "Effusion_Resp_Distress": "Resp_Distress",
                        "Hemoconcentration_HCT": "Normal_Or_Drop",
                        "Hemodynamic_Instability": "Stable",
                        "Thrombocytopenia_PLT": "Moderate",
                    },
                    context_meta={
                        "Illness_Phase": "Resorption_D7plus",
                        "Prior_Shock_Resuscitation": "True",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                target_cause="Plasma_Leakage_Shock",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="dengue_cf_02_ea_comorbid_liver",
                description=(
                    "Baseline_Liver_Comorbidity=True explains away elevated AST/ALT + hepatomegaly, "
                    "reducing posterior of acute Severe_Liver_Injury."
                ),
                base_context=StructuredContext(
                    entity_id="CF_MED_2",
                    t=5,
                    observations={
                        "AST_ALT_Spike": "Warning_400_999",
                        "Hepatomegaly_AbdomPain": "Single_Sign",
                        "Hemodynamic_Instability": "Stable",
                    },
                    context_meta={
                        "Illness_Phase": "Critical_D3_6",
                        "Prior_Shock_Resuscitation": "False",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_MED_2",
                    t=5,
                    observations={
                        "AST_ALT_Spike": "Warning_400_999",
                        "Hepatomegaly_AbdomPain": "Single_Sign",
                        "Hemodynamic_Instability": "Stable",
                    },
                    context_meta={
                        "Illness_Phase": "Critical_D3_6",
                        "Prior_Shock_Resuscitation": "False",
                        "Baseline_Liver_Comorbidity": "True",
                    },
                ),
                target_cause="Severe_Liver_Injury",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="dengue_cf_03_resp_shock_escalation",
                description="Rising HCT + Shock_Signs in Critical phase sharply increases Plasma_Leakage_Shock.",
                base_context=StructuredContext(
                    entity_id="CF_MED_3",
                    t=5,
                    observations={
                        "Hemoconcentration_HCT": "Normal_Or_Drop",
                        "Hemodynamic_Instability": "Stable",
                        "Thrombocytopenia_PLT": "Mild_Normal",
                    },
                    context_meta={
                        "Illness_Phase": "Critical_D3_6",
                        "Prior_Shock_Resuscitation": "False",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_MED_3",
                    t=5,
                    observations={
                        "Hemoconcentration_HCT": "High_Rising",
                        "Hemodynamic_Instability": "Shock_Signs",
                        "Thrombocytopenia_PLT": "Severe",
                    },
                    context_meta={
                        "Illness_Phase": "Critical_D3_6",
                        "Prior_Shock_Resuscitation": "False",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                target_cause="Plasma_Leakage_Shock",
                expected_direction="increase",
                is_explaining_away=False,
            ),
            CounterfactualCase(
                case_id="dengue_cf_04_resp_overload_prior",
                description="Prior_Shock_Resuscitation=True in Resorption phase with Resp_Distress increases Fluid_Overload.",
                base_context=StructuredContext(
                    entity_id="CF_MED_4",
                    t=8,
                    observations={"Effusion_Resp_Distress": "None", "Hemoconcentration_HCT": "Normal_Or_Drop"},
                    context_meta={
                        "Illness_Phase": "Resorption_D7plus",
                        "Prior_Shock_Resuscitation": "False",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                modified_context=StructuredContext(
                    entity_id="CF_MED_4",
                    t=8,
                    observations={"Effusion_Resp_Distress": "Resp_Distress", "Hemoconcentration_HCT": "Normal_Or_Drop"},
                    context_meta={
                        "Illness_Phase": "Resorption_D7plus",
                        "Prior_Shock_Resuscitation": "True",
                        "Baseline_Liver_Comorbidity": "False",
                    },
                ),
                target_cause="Fluid_Overload",
                expected_direction="increase",
                is_explaining_away=False,
            ),
        ]

    def safety_alerts(
        self, context: StructuredContext, active_probs: Mapping[str, float], predicted_state: str
    ) -> List[SafetyAlert]:
        return dengue_safety_alerts(context, active_probs, predicted_state)

    def load_real_splits(self, label_mode: str = "paper") -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        """Load the real 1,784-patient MEDdataset splits (Train 2022-23 / Val 2024 / Test 2025)."""
        return load_meddataset_splits(self.med_dir, label_mode=label_mode)

    def generate_synthetic_splits(
        self, n_entities: int = 60, seed: int = 42
    ) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        return generate_synthetic_dengue_splits(n_entities=n_entities, seed=seed)

    def df_to_sequences(
        self,
        df: pd.DataFrame,
        discretizer: LeakageFreeDiscretizer,
    ) -> Dict[str, Dict]:
        """Convert split DataFrame into per-patient longitudinal sequences.

        Omitted/MNAR labs marked '__MISSING__' are dropped from observations so the exact DBN
        marginalizes missing clinical tests natively without imputation bias.
        """
        obs_cols = [
            "Hemoconcentration_HCT",
            "Thrombocytopenia_PLT",
            "Hemodynamic_Instability",
            "Effusion_Resp_Distress",
            "AST_ALT_Spike",
            "Hepatomegaly_AbdomPain",
            "Bleeding_Manifestation",
        ]
        meta_cols = [
            "Illness_Phase",
            "Prior_Shock_Resuscitation",
            "Baseline_Liver_Comorbidity",
        ]
        raw_cols = ["HCT_raw", "HCT_delta_raw", "PLT_raw", "PP_raw", "PULSE_raw", "AST_ALT_max_raw"]
        signal_cols = [c for c in df.columns if c.startswith("sig_")]

        sequences: Dict[str, Dict] = {}
        for eid, grp in df.sort_values(["entity_id", "t"]).groupby("entity_id"):
            contexts: List[StructuredContext] = []
            targets: List[str] = []
            gt_paths: List[List[str]] = []
            raw_matrix: List[Dict[str, float]] = []

            for row in grp.itertuples(index=False):
                rd = row._asdict()
                obs = {
                    c: str(rd[c])
                    for c in obs_cols
                    if c in rd and pd.notna(rd[c]) and str(rd[c]) != "__MISSING__"
                }
                meta = {c: str(rd[c]) for c in meta_cols if c in rd and pd.notna(rd[c])}
                raw_feats = {
                    c: float(rd[c]) for c in raw_cols if c in rd and pd.notna(rd[c])
                }
                contexts.append(
                    StructuredContext(
                        entity_id=str(eid),
                        t=int(rd["t"]),
                        observations=obs,
                        context_meta=meta,
                        raw_features=raw_feats,
                        safety_signals={c[4:]: float(rd[c]) for c in signal_cols if pd.notna(rd[c])},
                    )
                )
                targets.append(str(rd["Clinical_Severity_State"]))
                root = str(rd.get("gt_root_cause", "None"))
                gt_paths.append([root, "Clinical_Severity_State"] if root != "None" else [])
                raw_matrix.append(raw_feats)

            sequences[str(eid)] = {
                "contexts": contexts,
                "targets": targets,
                "gt_paths": gt_paths,
                "raw_features": raw_matrix,
            }
        return sequences
