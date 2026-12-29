"""How do the model and the red alerts react when a patient changes suddenly?

Average scores hide this: most dengue shock patients are already in shock on their first recorded day, and most
days look like the day before. These helpers look only at the change itself.
"""

from __future__ import annotations

from dataclasses import dataclass, field
from typing import Dict, List

import pandas as pd

from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.schema import StructuredContext
from cadbn.domains.base import DomainPlugin


@dataclass(frozen=True)
class SuddenCase:
    """Two quiet days, then `observations` and `signals` appear on day 5 and stay."""

    name: str
    expected_alert: str
    signals: Dict[str, float]
    observations: Dict[str, str] = field(default_factory=dict)


QUIET_OBSERVATIONS = {
    "Hemoconcentration_HCT": "Normal_Or_Drop",
    "Thrombocytopenia_PLT": "Moderate",
    "Hemodynamic_Instability": "Stable",
    "Effusion_Resp_Distress": "None",
    "AST_ALT_Spike": "Normal_Mild_lt400",
    "Hepatomegaly_AbdomPain": "None",
    "Bleeding_Manifestation": "None",
}
QUIET_SIGNALS = {
    "pulse_pressure": 40.0, "sbp": 115.0, "sbp_cutoff": 90.0, "hct": 40.0, "hct_drop": 0.0, "severe_bleeding": 0.0,
    "ast_alt": 80.0, "inr": 1.1, "gcs": 15.0, "seizure_or_focal": 0.0, "restless": 0.0, "lactate": 1.5, "ph": 7.4,
    "hco3": 23.0, "glucose": 100.0, "is_child": 0.0, "sodium": 135.0, "respiratory_failure": 0.0,
}
_SHOCK = {"Hemodynamic_Instability": "Shock_Signs"}

SUDDEN_CASES = (
    SuddenCase("shock, blood pressure only", "SHOCK_SIGNS", {"pulse_pressure": 15.0}, _SHOCK),
    SuddenCase(
        "shock, full picture", "SHOCK_SIGNS", {"pulse_pressure": 15.0, "hct": 50.0},
        {**_SHOCK, "Hemoconcentration_HCT": "High_Rising", "Thrombocytopenia_PLT": "Severe",
         "Effusion_Resp_Distress": "Effusion_Only", "Hepatomegaly_AbdomPain": "Severe_Both"},
    ),
    SuddenCase("profound shock", "PROFOUND_SHOCK", {"pulse_pressure": 8.0, "sbp": 65.0}, _SHOCK),
    SuddenCase("severe bleeding", "SEVERE_BLEEDING", {"severe_bleeding": 1.0}, {"Bleeding_Manifestation": "Severe_Bleeding"}),
    SuddenCase("hidden bleeding, Hct falls", "OCCULT_BLEEDING", {"hct": 30.0, "hct_drop": 0.25}, _SHOCK),
    SuddenCase("liver enzymes jump", "SEVERE_LIVER_INJURY", {"ast_alt": 1500.0}, {"AST_ALT_Spike": "Severe_ge1000"}),
    SuddenCase("acute liver failure", "ACUTE_LIVER_FAILURE", {"ast_alt": 3000.0, "inr": 2.5}, {"AST_ALT_Spike": "Severe_ge1000"}),
    SuddenCase("clotting disorder", "COAGULOPATHY", {"inr": 2.0}),
    SuddenCase("consciousness drops", "NEUROLOGICAL", {"gcs": 10.0}),
    SuddenCase("acute kidney injury", "ACUTE_KIDNEY_INJURY", {"creatinine_rise_48h": 60.0, "creatinine_ratio_7d": 1.8}),
    SuddenCase("lactate rises", "HIGH_LACTATE", {"lactate": 6.0}),
    SuddenCase("metabolic acidosis", "METABOLIC_ACIDOSIS", {"ph": 7.2, "hco3": 12.0}),
    SuddenCase("low blood sugar", "HYPOGLYCEMIA", {"glucose": 45.0}),
    SuddenCase("respiratory failure", "RESPIRATORY_FAILURE", {"respiratory_failure": 1.0}, {"Effusion_Resp_Distress": "Resp_Distress"}),
)
FIRST_DAY, ONSET_INDEX, N_DAYS = 3, 2, 4


def _case_contexts(case: SuddenCase) -> List[StructuredContext]:
    out = []
    for i in range(N_DAYS):
        on = i >= ONSET_INDEX
        out.append(
            StructuredContext(
                entity_id=case.name,
                t=FIRST_DAY + i,
                observations={**QUIET_OBSERVATIONS, **(case.observations if on else {})},
                context_meta={
                    "Illness_Phase": "Critical_D3_6",
                    "Prior_Shock_Resuscitation": "False",
                    "Baseline_Liver_Comorbidity": "False",
                },
                safety_signals={**QUIET_SIGNALS, **(case.signals if on else {})},
            )
        )
    return out


def daily_outputs(
    dbn: TwoSliceDBN, plugin: DomainPlugin, contexts: List[StructuredContext], gamma_max: float, kl_max: float
) -> List[Dict]:
    """Model state, active probabilities of the latent nodes and alerts for each day of one patient."""
    days = []
    for ctx, step in zip(contexts, dbn.filter_sequence(contexts, gamma_max=gamma_max, kl_max=kl_max)):
        probs = dbn.marginal_probs(step.posterior_belief, plugin.target_node)
        state = max(probs, key=probs.get)
        active = {n: dbn.active_prob(step.posterior_belief, n) for n in dbn.latent_nodes}
        days.append({"state": state, "active": active, "alerts": plugin.safety_alerts(ctx, active, state)})
    return days


def run_sudden_cases(dbn: TwoSliceDBN, plugin: DomainPlugin, gamma_max: float, kl_max: float) -> List[Dict]:
    """Synthetic dengue cases: what the model says and what the alerts say on the day of the change."""
    stable = dbn.nodes[plugin.target_node].inactive_state
    rows = []
    for case in SUDDEN_CASES:
        days = daily_outputs(dbn, plugin, _case_contexts(case), gamma_max, kl_max)
        rows.append(
            {
                "case": case.name,
                "expected_alert": case.expected_alert,
                "red_alerts_before": sum(a.level == "red" for d in days[:ONSET_INDEX] for a in d["alerts"]),
                "alert_on_first_day": case.expected_alert in {a.code for a in days[ONSET_INDEX]["alerts"]},
                "model_state_on_first_day": days[ONSET_INDEX]["state"],
                "model_not_stable_on_first_day": days[ONSET_INDEX]["state"] != stable,
                "model_not_stable_on_second_day": days[ONSET_INDEX + 1]["state"] != stable,
            }
        )
    return rows


def new_shock_report(entity: pd.Series, shock: pd.Series, flag: pd.Series) -> Dict[str, int]:
    """Count shocks that start after a patient's first recorded day, and how `flag` did on them.

    Rows must be in day order per patient. `flagged_first_that_day` leaves out shocks that were already flagged
    the day before: with the model's own shock prediction as the flag, those are earlier false alarms carried
    over, not detections. False alarms are counted on later days of patients who have not had shock so far.
    """
    shock, flag = shock.astype(bool), flag.astype(bool)
    later = entity.groupby(entity).cumcount() > 0
    shocks_so_far = shock.astype(int).groupby(entity).cumsum()
    onset = shock & (shocks_so_far == 1) & later
    no_shock = (shocks_so_far == 0) & later
    flag_before = flag.astype(int).groupby(entity).shift(1, fill_value=0).astype(bool)
    return {
        "onsets": int(onset.sum()),
        "flagged": int((onset & flag).sum()),
        "flagged_first_that_day": int((onset & flag & ~flag_before).sum()),
        "no_shock_days": int(no_shock.sum()),
        "false_alarm_days": int((no_shock & flag).sum()),
    }
