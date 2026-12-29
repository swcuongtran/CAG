"""How do CAG-DBN and the red alerts react to sudden changes? (real MEDdataset, no LLM, ~15 s)

- New shock: shock orders that start after a patient's first recorded day, scored for the model's own prediction,
  for the earlier model without temporal memory, and for the shock-related alerts.
- Alert load: how often each alert fires, how often it is new, and how often it contradicts a "stable" model.
- Synthetic cases: two quiet days, then one sudden change.
The report holds aggregates only.
"""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path
from typing import Dict

import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.sudden_change import daily_outputs, new_shock_report, run_sudden_cases

SHOCK_ALERTS = {"SHOCK_SIGNS", "PROFOUND_SHOCK", "SHOCK_WATCH"}


def _daily_table(plugin, dbn, df: pd.DataFrame, disc, gamma_max: float, kl_max: float) -> pd.DataFrame:
    rows = []
    for eid, seq in plugin.df_to_sequences(df, disc).items():
        before: set = set()
        days = daily_outputs(dbn, plugin, seq["contexts"], gamma_max, kl_max)
        for label, day in zip(seq["targets"], days):
            codes = {a.code: a.level for a in day["alerts"]}
            rows.append(
                {
                    "entity_id": eid, "label": label, "state": day["state"], "codes": codes,
                    "new": set(codes) - before, "red": any(level == "red" for level in codes.values()),
                }
            )
            before = set(codes)
    return pd.DataFrame(rows)


def _alert_load(days: pd.DataFrame, stable: str) -> Dict:
    levels = {code: level for codes in days["codes"] for code, level in codes.items()}
    model_stable, label_stable = days["state"] == stable, days["label"] == stable
    red_new = days.apply(lambda r: any(r["codes"][c] == "red" for c in r["new"]), axis=1)
    per_alert = {}
    for code in sorted(levels, key=lambda c: (levels[c] != "red", c)):
        on = days["codes"].map(lambda codes: code in codes)
        per_alert[code] = {
            "level": levels[code],
            "days": int(on.sum()),
            "patients": int(days.loc[on, "entity_id"].nunique()),
            "new_days": int(days["new"].map(lambda new: code in new).sum()),
            "days_model_stable": int((on & model_stable).sum()),
        }
    clash = days["red"] & model_stable
    return {
        "patient_days": len(days),
        "patients": int(days["entity_id"].nunique()),
        "days_with_red_alert": int(days["red"].sum()),
        "days_with_new_red_alert": int(red_new.sum()),
        "red_alert_while_model_stable": {
            "days": int(clash.sum()),
            "patients": int(days.loc[clash, "entity_id"].nunique()),
            "label_also_stable_days": int((clash & label_stable).sum()),
        },
        "per_alert": per_alert,
    }


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--med-dir", type=str, default="MEDdataset")
    parser.add_argument("--out", type=str, default="outputs/med_dengue_sudden_change.json")
    args = parser.parse_args()

    base = load_config()
    plugin = MedDenguePlugin(med_dir=args.med_dir)
    old_plugin = MedDenguePlugin(med_dir=args.med_dir, temporal_memory=False)
    tuned = base.for_domain(plugin.name).dbn
    splits = dict(zip(("train", "val", "test"), plugin.load_real_splits()))
    disc = LeakageFreeDiscretizer().fit(splits["train"], plugin.continuous_feature_specs)
    fit = lambda p: p.build_base_dbn().fit_parameters(splits["train"], alpha=base.dbn.dirichlet_alpha, prior_strength=3.0)
    dbn, old_dbn = fit(plugin), fit(old_plugin)
    stable = dbn.nodes[plugin.target_node].inactive_state

    report: Dict = {"new_shock": {}, "alert_load": {}}
    for name, df in splits.items():
        days = _daily_table(plugin, dbn, df, disc, tuned.gamma_max, tuned.kl_max)
        old_days = _daily_table(old_plugin, old_dbn, df, disc, base.dbn.gamma_max, base.dbn.kl_max)
        flags = {
            "model": days["state"] == "Shock_Active",
            "model_without_memory": old_days["state"] == "Shock_Active",
            "shock_alerts": days["codes"].map(lambda codes: bool(SHOCK_ALERTS & set(codes))),
        }
        flags["model_or_alerts"] = flags["model"] | flags["shock_alerts"]
        shock = days["label"] == "Shock_Active"
        report["new_shock"][name] = {k: new_shock_report(days["entity_id"], shock, f) for k, f in flags.items()}
        report["alert_load"][name] = _alert_load(days, stable)
    report["synthetic_cases"] = run_sudden_cases(dbn, plugin, tuned.gamma_max, tuned.kl_max)

    for name, rows in report["new_shock"].items():
        print(f"\nNew shock in {name}")
        for flag, r in rows.items():
            print(
                f"  {flag:22s} flagged {r['flagged']}/{r['onsets']} (first flagged that day {r['flagged_first_that_day']})"
                f" | false alarms {r['false_alarm_days']}/{r['no_shock_days']} days"
            )
    for name, load in report["alert_load"].items():
        clash = load["red_alert_while_model_stable"]
        print(
            f"\nAlerts in {name}: red on {load['days_with_red_alert']}/{load['patient_days']} days,"
            f" new red on {load['days_with_new_red_alert']}; red while the model says stable: {clash['days']} days,"
            f" {clash['patients']} patients (label also stable on {clash['label_also_stable_days']})"
        )
    for code, r in report["alert_load"]["test"]["per_alert"].items():
        print(f"  {code:22s} {r['level']:5s} days {r['days']:4d}, patients {r['patients']:3d}, new {r['new_days']:3d}, model stable {r['days_model_stable']}")
    print("\nSynthetic cases (first day of the change)")
    for r in report["synthetic_cases"]:
        print(f"  {r['case']:28s} alert {r['alert_on_first_day']!s:5s} | model {r['model_state_on_first_day']}")

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(report, indent=2), encoding="utf-8")
    print(f"\nSaved {out}")


if __name__ == "__main__":
    main()
