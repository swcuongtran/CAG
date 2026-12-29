"""Red alerts from Decision 3848/QĐ-BYT, checked next to the DBN and never fed back into it.

They cover findings that can change the diagnosis within a day. The DBN misses these when it has no node for
them (consciousness, lactate, kidney, clotting) or when yesterday's belief outweighs one new sign.
Page numbers refer to the guideline PDF. The rules need clinical sign-off before any bedside use.
Troponin is recorded in the hospital data but has no rule, because the guideline gives no cut-off for it.
"""

from __future__ import annotations

from typing import List, Mapping

from cadbn.core.schema import SafetyAlert, StructuredContext

# Model probability of shock from which a not-yet-shocked patient is put on watch. Chosen by 5-fold
# cross-validation on 2022-2024: catches 12 of 16 new shocks and flags 9% of no-shock days. The class with the
# highest probability almost never becomes "shock" there, because only 1.6% of such days are shock onsets.
SHOCK_WATCH_PROBABILITY = 0.05


def dengue_safety_alerts(
    context: StructuredContext, active_probs: Mapping[str, float], predicted_state: str
) -> List[SafetyAlert]:
    """Alerts for one patient-day. Values that were not measured never raise an alert."""
    s = context.safety_signals
    stable = predicted_state == "Stable_Recovery"
    alerts: List[SafetyAlert] = []

    def add(code: str, title: str, finding: str, criterion: str, source: str, level: str = "red") -> None:
        alerts.append(
            SafetyAlert(
                code=code, level=level, title=title, finding=finding, criterion=criterion, source=source,
                contradicts_model=stable,
            )
        )

    def below(name: str, limit: float) -> bool:
        return name in s and s[name] < limit

    def at_least(name: str, limit: float) -> bool:
        return name in s and s[name] >= limit

    # --- Circulation ---
    pressures = ", ".join(
        f"{label} {s[key]:g} mmHg"
        for key, label in (("pulse_pressure", "hiệu áp"), ("sbp", "HA tâm thu"))
        if key in s
    )
    narrow = "pulse_pressure" in s and s["pulse_pressure"] <= 20
    hypotension = "sbp" in s and "sbp_cutoff" in s and s["sbp"] < s["sbp_cutoff"]
    if below("sbp", 70) or ("pulse_pressure" in s and s["pulse_pressure"] <= 10):
        add("PROFOUND_SHOCK", "Sốc nặng", pressures, "hiệu áp ≤ 10 hoặc HA tâm thu < 70 mmHg",
            "QĐ 3848 tr. 23, ngưỡng của trẻ em")
    elif narrow or hypotension:
        add("SHOCK_SIGNS", "Dấu hiệu sốc", pressures, "hiệu áp ≤ 20 mmHg hoặc tụt HA theo tuổi", "QĐ 3848 tr. 13, 19")

    # --- Bleeding ---
    if at_least("severe_bleeding", 1):
        add("SEVERE_BLEEDING", "Xuất huyết nặng", "nôn ra máu, tiêu ra máu hoặc tiểu máu",
            "xuất huyết tiêu hóa hoặc nội tạng", "QĐ 3848 tr. 13, 28")
    unstable = context.observations.get("Hemodynamic_Instability") == "Shock_Signs"
    fast_drop = "hct_drop" in s and s["hct_drop"] > 0.20
    if unstable and (fast_drop or below("hct", 35)):
        drop = f", giảm {s['hct_drop']:.0%} so với mức cao nhất trước đó" if fast_drop else ""
        add("OCCULT_BLEEDING", "Nghi xuất huyết nội", f"Hct {s['hct']:g}%{drop}, huyết động không ổn định",
            "Hct giảm > 20% hoặc < 35% khi huyết động không ổn định", "QĐ 3848 tr. 20, 28")

    # --- Liver and clotting ---
    if at_least("ast_alt", 1000):
        add("SEVERE_LIVER_INJURY", "Tổn thương gan nặng", f"AST/ALT {s['ast_alt']:g} U/L", "AST hoặc ALT ≥ 1000 U/L",
            "QĐ 3848 tr. 15, 36")
    if at_least("inr", 1.5) and (at_least("ast_alt", 1000) or at_least("jaundice", 1)):
        add("ACUTE_LIVER_FAILURE", "Nghi suy gan cấp", f"INR {s['inr']:g} kèm men gan rất cao hoặc vàng da",
            "INR ≥ 1,5 kèm tổn thương gan", "QĐ 3848 tr. 36")
    elif "inr" in s and s["inr"] > 1.5:
        add("COAGULOPATHY", "Rối loạn đông máu nặng", f"INR {s['inr']:g}", "INR > 1,5", "QĐ 3848 tr. 29")

    # --- Brain ---
    altered = below("gcs", 15) or at_least("seizure_or_focal", 1)
    neuro = [f"GCS {s['gcs']:g}"] if below("gcs", 15) else []
    neuro += ["co giật hoặc dấu thần kinh khu trú"] if at_least("seizure_or_focal", 1) else []
    if altered:
        add("NEUROLOGICAL", "Tổn thương thần kinh", ", ".join(neuro), "rối loạn tri giác, co giật hoặc dấu khu trú",
            "QĐ 3848 tr. 15, 38")
    elif at_least("restless", 1):
        add("RESTLESSNESS", "Vật vã, bứt rứt", "có bứt rứt", "dấu hiệu cảnh báo", "QĐ 3848 tr. 15", level="watch")

    # --- Kidney, perfusion and metabolism ---
    if at_least("creatinine_rise_48h", 26.5) or at_least("creatinine_ratio_7d", 1.5):
        found = [f"tăng {s['creatinine_rise_48h']:.0f} µmol/L trong 48 giờ"] if at_least("creatinine_rise_48h", 26.5) else []
        found += [f"gấp {s['creatinine_ratio_7d']:.1f} lần mức thấp nhất 7 ngày trước"] if at_least("creatinine_ratio_7d", 1.5) else []
        add("ACUTE_KIDNEY_INJURY", "Tổn thương thận cấp", "creatinin " + ", ".join(found),
            "tăng ≥ 26,5 µmol/L trong 48 giờ hoặc ≥ 1,5 lần nền", "QĐ 3848 tr. 37")
    if at_least("lactate", 4):
        add("HIGH_LACTATE", "Lactat máu cao", f"lactat {s['lactate']:g} mmol/L", "≥ 4 mmol/L", "QĐ 3848 tr. 38")
    if below("ph", 7.35) and below("hco3", 17):
        add("METABOLIC_ACIDOSIS", "Toan chuyển hóa mất bù", f"pH {s['ph']:g}, HCO3 {s['hco3']:g} mmol/L",
            "pH < 7,35 và HCO3 < 17", "QĐ 3848 tr. 38")
    sugar_limit = 40 if at_least("is_child", 1) else 70
    if below("glucose", sugar_limit):
        add("HYPOGLYCEMIA", "Hạ đường huyết", f"đường huyết {s['glucose']:.0f} mg/dL", f"< {sugar_limit} mg/dL", "QĐ 3848 tr. 34")
    if below("sodium", 125) and altered:
        add("SEVERE_HYPONATREMIA", "Hạ natri nặng", f"natri {s['sodium']:g} mmol/L kèm rối loạn thần kinh",
            "< 125 mmol/L kèm rối loạn tri giác", "QĐ 3848 tr. 34, 35")
    if below("ionized_calcium", 1):
        add("LOW_IONIZED_CALCIUM", "Hạ canxi máu", f"canxi ion hóa {s['ionized_calcium']:g} mmol/L", "< 1 mmol/L",
            "QĐ 3848 tr. 34", level="watch")

    # --- Breathing ---
    if at_least("respiratory_failure", 1):
        add("RESPIRATORY_FAILURE", "Suy hô hấp", "bác sĩ ghi nhận suy hô hấp", "biểu hiện suy hô hấp", "QĐ 3848 tr. 15, 30")

    # --- New shock that the model suspects but does not report ---
    p_shock = active_probs.get("Plasma_Leakage_Shock", 0.0)
    first_shock = context.context_meta.get("Prior_Shock_Resuscitation") == "False"
    if first_shock and predicted_state != "Shock_Active" and p_shock >= SHOCK_WATCH_PROBABILITY:
        add("SHOCK_WATCH", "Nguy cơ vào sốc", f"xác suất sốc của mô hình {p_shock:.0%}",
            f"≥ {SHOCK_WATCH_PROBABILITY:.0%} khi chưa từng sốc", "mô hình CAG-DBN", level="watch")
    return alerts
