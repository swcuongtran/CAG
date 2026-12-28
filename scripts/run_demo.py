"""End-to-end interactive CLI demo for CAG-DBN on both domains (with Ollama or offline fallback)."""

from __future__ import annotations

import argparse
import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.schema import StructuredContext
from cadbn.domains import CyberCICIDSPlugin, PdMNCMAPSSPlugin
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import PathGuidedRetriever


def run_pdm_demo(cfg) -> None:
    plugin = PdMNCMAPSSPlugin()
    pipeline = CAGDBNPipeline(
        domain_name=plugin.name,
        dbn=plugin.build_base_dbn(),
        retriever=PathGuidedRetriever(plugin.build_evidence_corpus(), tag_boost=cfg.rag.tag_boost),
        ollama=OllamaClient(cfg.ollama),
        config=cfg,
    )

    print("=" * 80)
    print("DOMAIN 1 DEMO: Predictive Maintenance (NASA N-CMAPSS) — Explaining Away & Disagreement")
    print("=" * 80)

    # Case A: Genuine Turbine Degradation in Low flight stress
    ctx_fault = StructuredContext(
        entity_id="ENG_DEMO_01",
        t=1,
        observations={
            "EGT_Temp_Slope": "Critical",
            "Comp_Temp_Slope": "Normal",
            "Pressure_Drop": "Normal",
            "Fan_Core_Speed_Shift": "Normal",
            "Fuel_Flow_Rise": "Critical",
            "Cycle_Age_Phase": "Late",
        },
        context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
    )
    # Simulated black-box ML predictor agreeing
    ml_agree = {"Healthy": 0.05, "Incipient": 0.15, "Degraded": 0.45, "Critical": 0.35}
    trace_a = pipeline.process_step(ctx_fault, external_ml_probs=ml_agree, verbalize=True)
    print("\n[Case A: Genuine Turbine Fault in Low Stress]")
    print(trace_a.explanation)

    # Case B: Explaining Away — High Flight Stress explains away isolated Critical EGT
    pipeline.reset_all()
    ctx_ea = StructuredContext(
        entity_id="ENG_DEMO_02",
        t=1,
        observations={
            "EGT_Temp_Slope": "Critical",
            "Comp_Temp_Slope": "Normal",
            "Pressure_Drop": "Normal",
            "Fan_Core_Speed_Shift": "Normal",
            "Fuel_Flow_Rise": "Normal",
            "Cycle_Age_Phase": "Early",
        },
        context_meta={"Flight_Stress_Regime": "High", "Sensor_Calib_Drift": "False"},
    )
    # External black-box ML mistakenly raises Critical alarm (Disagreement Check triggers!)
    ml_false_alarm = {"Healthy": 0.05, "Incipient": 0.10, "Degraded": 0.25, "Critical": 0.60}
    trace_b = pipeline.process_step(ctx_ea, external_ml_probs=ml_false_alarm, verbalize=True)
    print("\n[Case B: Explaining Away (High Flight Stress) + ML Disagreement Flag]")
    print(trace_b.explanation)


def run_cyber_demo(cfg) -> None:
    plugin = CyberCICIDSPlugin()
    pipeline = CAGDBNPipeline(
        domain_name=plugin.name,
        dbn=plugin.build_base_dbn(),
        retriever=PathGuidedRetriever(plugin.build_evidence_corpus(), tag_boost=cfg.rag.tag_boost),
        ollama=OllamaClient(cfg.ollama),
        config=cfg,
    )

    print("\n" + "=" * 80)
    print("DOMAIN 2 DEMO: Cybersecurity / SOC (CIC-IDS2017 + MITRE ATT&CK)")
    print("=" * 80)

    # Multi-step Kill Chain: t=1 Recon -> t=2 Credential Access
    ctx_t1 = StructuredContext(
        entity_id="HOST_FIN_09",
        t=1,
        observations={
            "Unique_DstPorts_Spike": "Critical",
            "SYN_Incomplete_Ratio": "Elevated",
            "Flow_Rate_Burst": "Normal",
            "Auth_Short_Flow_Burst": "Normal",
            "HTTP_Payload_Anomaly": "Normal",
            "Periodic_Beacon_Score": "Normal",
        },
        context_meta={
            "Time_Regime": "Off_Hours",
            "Target_Service_Type": "Auth_SSH_FTP",
            "Scheduled_Admin_Activity": "False",
        },
    )
    ctx_t2 = StructuredContext(
        entity_id="HOST_FIN_09",
        t=2,
        observations={
            "Unique_DstPorts_Spike": "Normal",
            "SYN_Incomplete_Ratio": "Normal",
            "Flow_Rate_Burst": "Normal",
            "Auth_Short_Flow_Burst": "Critical",
            "HTTP_Payload_Anomaly": "Normal",
            "Periodic_Beacon_Score": "Normal",
        },
        context_meta={
            "Time_Regime": "Off_Hours",
            "Target_Service_Type": "Auth_SSH_FTP",
            "Scheduled_Admin_Activity": "False",
        },
    )
    t1 = pipeline.process_step(ctx_t1, verbalize=True)
    t2 = pipeline.process_step(ctx_t2, verbalize=True)
    print("\n[Step t=1: Reconnaissance]")
    print(t1.explanation)
    print("\n[Step t=2: Kill-Chain Escalation -> Credential Access (TA0006)]")
    print(t2.explanation)

    # Explaining Away: Scheduled Admin Scan
    pipeline.reset_all()
    ctx_admin = StructuredContext(
        entity_id="HOST_SCAN_01",
        t=1,
        observations={
            "Unique_DstPorts_Spike": "Critical",
            "SYN_Incomplete_Ratio": "Normal",
            "Flow_Rate_Burst": "Normal",
            "Auth_Short_Flow_Burst": "Normal",
            "HTTP_Payload_Anomaly": "Normal",
            "Periodic_Beacon_Score": "Normal",
        },
        context_meta={
            "Time_Regime": "Off_Hours",
            "Target_Service_Type": "General",
            "Scheduled_Admin_Activity": "True",
        },
    )
    t_admin = pipeline.process_step(ctx_admin, verbalize=True)
    print("\n[Case C: Scheduled Admin Scan — Explaining Away + Contradict Verdict]")
    print(t_admin.explanation)


def main() -> None:
    parser = argparse.ArgumentParser(description="Run CAG-DBN 2-domain demo.")
    parser.add_argument("--model", type=str, default=None, help="Ollama model override (e.g. qwen2.5:7b)")
    parser.add_argument("--no-fallback", action="store_true", help="Require live Ollama server")
    args = parser.parse_args()

    cfg = load_config()
    if args.model:
        cfg.ollama.model = args.model
    if args.no_fallback:
        cfg.ollama.offline_fallback = False

    client = OllamaClient(cfg.ollama)
    print(f"Ollama URL: {cfg.ollama.base_url} | Configured Model: {cfg.ollama.model}")
    print(f"Available Ollama Models: {client.list_models()}")

    run_pdm_demo(cfg)
    run_cyber_demo(cfg)


if __name__ == "__main__":
    main()
