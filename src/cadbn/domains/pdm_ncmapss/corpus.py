"""Open-access NASA Turbofan & FAA Gas-Path Diagnostics Evidence Corpus."""

from __future__ import annotations

from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


def build_pdm_corpus() -> EvidenceCorpus:
    """Build reproducible open-access diagnostic reference corpus for NASA N-CMAPSS/C-MAPSS."""
    docs = [
        EvidenceDocument(
            doc_id="nasa_hpc_01",
            title="High-Pressure Compressor (HPC) Efficiency & Flow Degradation",
            source="NASA/TM-2007-215026 (C-MAPSS User Guide) & Chao et al. (2021) N-CMAPSS",
            reference_id="NASA-TM-215026-HPC",
            content=(
                "HPC degradation reduces compressor discharge pressure (P30) while increasing "
                "compressor outlet temperature (T24, T30) and fuel flow (Wf) to maintain commanded thrust. "
                "Sustained positive T24/T30 slope coupled with P30 pressure drop indicates progressive "
                "pressure-flow loss leading to incipient and critical RUL decline."
            ),
            nodes=["HPC_Degradation", "Pressure_Flow_Loss", "Health_Stage"],
            edges=[
                "HPC_Degradation->Pressure_Flow_Loss",
                "Pressure_Flow_Loss->Health_Stage",
                "HPC_Degradation->Comp_Temp_Slope",
                "HPC_Degradation->Pressure_Drop",
            ],
            supporting_signals=[
                "Comp_Temp_Slope=Elevated",
                "Comp_Temp_Slope=Critical",
                "Pressure_Drop=Elevated",
                "Pressure_Drop=Critical",
                "Fuel_Flow_Rise=Elevated",
                "Fuel_Flow_Rise=Critical",
            ],
            contradicting_signals=["Sensor_Calib_Drift=True"],
        ),
        EvidenceDocument(
            doc_id="nasa_turbine_01",
            title="High/Low-Pressure Turbine (HPT/LPT) Thermal Efficiency Degradation",
            source="Chao et al. (2021) N-CMAPSS Dataset Technical Documentation (DS01/DS02/DS07)",
            reference_id="NASA-NCMAPSS-HPT-LPT",
            content=(
                "Turbine blade erosion and tip-clearance growth reduce HPT/LPT thermal efficiency, "
                "forcing the controller to increase fuel flow (Wf) and elevating exhaust gas temperature "
                "(T48, T50 / EGT). Persistent EGT slope elevation across cruise cycles without high thrust "
                "regime confirms genuine thermal efficiency loss."
            ),
            nodes=["Turbine_Degradation", "Thermal_Efficiency_Loss", "Health_Stage"],
            edges=[
                "Turbine_Degradation->Thermal_Efficiency_Loss",
                "Thermal_Efficiency_Loss->Health_Stage",
                "Turbine_Degradation->EGT_Temp_Slope",
            ],
            supporting_signals=[
                "EGT_Temp_Slope=Elevated",
                "EGT_Temp_Slope=Critical",
                "Fuel_Flow_Rise=Elevated",
                "Fuel_Flow_Rise=Critical",
            ],
            contradicting_signals=["Flight_Stress_Regime=High"],
        ),
        EvidenceDocument(
            doc_id="nasa_fan_01",
            title="Turbofan Fan Module Degradation & Bypass Speed Shift",
            source="Saxena et al. (2008) PHM08 & N-CMAPSS DS04 Technical Report",
            reference_id="NASA-NCMAPSS-FAN-DS04",
            content=(
                "Fan efficiency and flow capacity degradation alters fan rotational speed (Nf) relative to "
                "core speed (Nc), causing measurable bypass ratio shift and pressure-flow loss. "
                "Unlike isolated turbine degradation, EGT rises moderately while Nf/Nc drift dominates."
            ),
            nodes=["Fan_Degradation", "Pressure_Flow_Loss", "Health_Stage"],
            edges=[
                "Fan_Degradation->Pressure_Flow_Loss",
                "Pressure_Flow_Loss->Health_Stage",
                "Fan_Degradation->Fan_Core_Speed_Shift",
            ],
            supporting_signals=[
                "Fan_Core_Speed_Shift=Elevated",
                "Fan_Core_Speed_Shift=Critical",
                "Pressure_Drop=Elevated",
            ],
            contradicting_signals=["Flight_Stress_Regime=High"],
        ),
        EvidenceDocument(
            doc_id="faa_regime_01",
            title="Operating Regime Confounding in Gas-Path Temperature Monitoring",
            source="FAA Aviation Maintenance Technician Handbook — Powerplant (Ch. 1 Gas Path Analysis)",
            reference_id="FAA-H-8083-32B-GPA",
            content=(
                "High-stress flight regimes (takeoff, steep climb, elevated Throttle Resolver Angle TRA, "
                "low altitude / high ambient temperature) naturally elevate EGT (T48/T50) and compressor "
                "outlet temperatures (T24/T30). Diagnostic systems must condition on operating regime to "
                "explain away transient thermal spikes and avoid false maintenance alerts."
            ),
            nodes=["Flight_Stress_Regime", "Turbine_Degradation", "HPC_Degradation"],
            edges=[
                "Flight_Stress_Regime->EGT_Temp_Slope",
                "Flight_Stress_Regime->Comp_Temp_Slope",
            ],
            supporting_signals=["Flight_Stress_Regime=High"],
            contradicting_signals=[],
        ),
        EvidenceDocument(
            doc_id="faa_sensor_calib_01",
            title="Pressure Transducer Calibration Drift vs. True Compressor Fault",
            source="FAA Powerplant Handbook & NASA Prognostics Best Practices",
            reference_id="NASA-PCoE-CALIB-01",
            content=(
                "Isolated static pressure sensor (P30/P50) step shifts concurrent with a known calibration "
                "drift or recent sensor maintenance flag frequently produce false-positive HPC fault "
                "indicators when thermal and fuel-flow trends remain nominal."
            ),
            nodes=["Sensor_Calib_Drift", "HPC_Degradation"],
            edges=["Sensor_Calib_Drift->Pressure_Drop"],
            supporting_signals=["Sensor_Calib_Drift=True"],
            contradicting_signals=[],
        ),
        EvidenceDocument(
            doc_id="nasa_rul_stage_01",
            title="Multi-Stage Run-to-Failure Progression and RUL Thresholds",
            source="Chao et al. (2021) N-CMAPSS Health State (hs) Specification",
            reference_id="NASA-NCMAPSS-HS-RUL",
            content=(
                "Engine life follows a monotonic transition from Healthy (hs=0) through Incipient "
                "degradation onset (hs=1, RUL > 30), Degraded (10 < RUL <= 30), to Critical (RUL <= 10). "
                "Temporal filtering accumulates persistent thermal and pressure drift across consecutive "
                "flight cycles while damping single-cycle sensor noise."
            ),
            nodes=["Thermal_Efficiency_Loss", "Pressure_Flow_Loss", "Health_Stage"],
            edges=[
                "Thermal_Efficiency_Loss->Health_Stage",
                "Pressure_Flow_Loss->Health_Stage",
            ],
            supporting_signals=["Cycle_Age_Phase=Late", "Fuel_Flow_Rise=Critical"],
            contradicting_signals=[],
        ),
    ]
    return EvidenceCorpus(docs)
