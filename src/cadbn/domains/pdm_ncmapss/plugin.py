"""Domain 1 Plugin: 14-Node Predictive Maintenance 2T-DBN (NASA N-CMAPSS)."""

from __future__ import annotations

from typing import Dict, List, Tuple

import numpy as np
import pandas as pd

from cadbn.core.dbn import CPT, TwoSliceDBN
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.schema import NodeRole, NodeSpec, StructuredContext
from cadbn.domains.base import CounterfactualCase, DomainPlugin
from cadbn.domains.pdm_ncmapss.corpus import build_pdm_corpus
from cadbn.domains.pdm_ncmapss.data_loader import generate_synthetic_pdm_splits
from cadbn.rag.corpus import EvidenceCorpus


def _norm_table(arr: list) -> np.ndarray:
    a = np.asarray(arr, dtype=np.float64)
    return a / a.sum(axis=-1, keepdims=True)


class PdMNCMAPSSPlugin(DomainPlugin):
    """14-Node Causal 2T-DBN for Turbofan Engine Predictive Maintenance."""

    @property
    def name(self) -> str:
        return "pdm_ncmapss"

    @property
    def target_node(self) -> str:
        return "Health_Stage"

    @property
    def continuous_feature_specs(self) -> Dict[str, Dict]:
        states = ["Normal", "Elevated", "Critical"]
        return {
            "EGT_Temp_Slope_raw": {"states": states, "method": "quantile", "quantiles": [0.55, 0.85]},
            "Comp_Temp_Slope_raw": {"states": states, "method": "quantile", "quantiles": [0.55, 0.85]},
            "Pressure_Drop_raw": {"states": states, "method": "quantile", "quantiles": [0.55, 0.85]},
            "Fan_Core_Speed_Shift_raw": {"states": states, "method": "quantile", "quantiles": [0.55, 0.85]},
            "Fuel_Flow_Rise_raw": {"states": states, "method": "quantile", "quantiles": [0.55, 0.85]},
        }

    def build_base_dbn(self) -> TwoSliceDBN:
        bool_states = ["False", "True"]
        tri_states = ["Normal", "Elevated", "Critical"]
        regime_states = ["Low", "Medium", "High"]
        health_states = ["Healthy", "Incipient", "Degraded", "Critical"]
        age_states = ["Early", "Mid", "Late"]

        nodes = [
            # Context M_t (2)
            NodeSpec(name="Flight_Stress_Regime", role=NodeRole.CONTEXT, states=regime_states, active_states=["High"]),
            NodeSpec(name="Sensor_Calib_Drift", role=NodeRole.CONTEXT, states=bool_states, active_states=["True"]),
            # Latent Roots S_root (3)
            NodeSpec(name="Fan_Degradation", role=NodeRole.LATENT_ROOT, states=bool_states, active_states=["True"]),
            NodeSpec(name="HPC_Degradation", role=NodeRole.LATENT_ROOT, states=bool_states, active_states=["True"]),
            NodeSpec(name="Turbine_Degradation", role=NodeRole.LATENT_ROOT, states=bool_states, active_states=["True"]),
            # Latent Mid & Target (3)
            NodeSpec(name="Thermal_Efficiency_Loss", role=NodeRole.LATENT_MID, states=bool_states, active_states=["True"]),
            NodeSpec(name="Pressure_Flow_Loss", role=NodeRole.LATENT_MID, states=bool_states, active_states=["True"]),
            NodeSpec(
                name="Health_Stage",
                role=NodeRole.LATENT_TARGET,
                states=health_states,
                active_states=["Incipient", "Degraded", "Critical"],
            ),
            # Observed O_t (6)
            NodeSpec(name="EGT_Temp_Slope", role=NodeRole.OBSERVED, states=tri_states, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Comp_Temp_Slope", role=NodeRole.OBSERVED, states=tri_states, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Pressure_Drop", role=NodeRole.OBSERVED, states=tri_states, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Fan_Core_Speed_Shift", role=NodeRole.OBSERVED, states=tri_states, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Fuel_Flow_Rise", role=NodeRole.OBSERVED, states=tri_states, active_states=["Elevated", "Critical"]),
            NodeSpec(name="Cycle_Age_Phase", role=NodeRole.OBSERVED, states=age_states, active_states=["Late"]),
        ]

        intra_edges = [
            # Causal hierarchy
            ("Turbine_Degradation", "Thermal_Efficiency_Loss"),
            ("HPC_Degradation", "Pressure_Flow_Loss"),
            ("Fan_Degradation", "Pressure_Flow_Loss"),
            ("Thermal_Efficiency_Loss", "Health_Stage"),
            ("Pressure_Flow_Loss", "Health_Stage"),
            # Diagnostic evidence edges + Colliders (Explaining Away)
            ("Turbine_Degradation", "EGT_Temp_Slope"),
            ("Flight_Stress_Regime", "EGT_Temp_Slope"),      # Collider 1
            ("HPC_Degradation", "Comp_Temp_Slope"),
            ("Flight_Stress_Regime", "Comp_Temp_Slope"),     # Collider 2
            ("HPC_Degradation", "Pressure_Drop"),
            ("Fan_Degradation", "Pressure_Drop"),
            ("Sensor_Calib_Drift", "Pressure_Drop"),         # Collider 3
            ("Fan_Degradation", "Fan_Core_Speed_Shift"),
            ("Flight_Stress_Regime", "Fan_Core_Speed_Shift"), # Collider 4
            ("Thermal_Efficiency_Loss", "Fuel_Flow_Rise"),
            ("Pressure_Flow_Loss", "Fuel_Flow_Rise"),
            ("Health_Stage", "Cycle_Age_Phase"),
        ]

        # Monotonic persistence inter-slice edges
        inter_edges = [
            ("Fan_Degradation", "Fan_Degradation"),
            ("HPC_Degradation", "HPC_Degradation"),
            ("Turbine_Degradation", "Turbine_Degradation"),
            ("Health_Stage", "Health_Stage"),
        ]

        # ---- Expert Prior CPTs (B_0) ----
        initial_cpts: Dict[str, CPT] = {
            "Flight_Stress_Regime": CPT("Flight_Stress_Regime", (), tuple(regime_states), (), _norm_table([0.35, 0.40, 0.25])),
            "Sensor_Calib_Drift": CPT("Sensor_Calib_Drift", (), tuple(bool_states), (), _norm_table([0.92, 0.08])),
            "Fan_Degradation": CPT("Fan_Degradation", (), tuple(bool_states), (), _norm_table([0.90, 0.10])),
            "HPC_Degradation": CPT("HPC_Degradation", (), tuple(bool_states), (), _norm_table([0.90, 0.10])),
            "Turbine_Degradation": CPT("Turbine_Degradation", (), tuple(bool_states), (), _norm_table([0.90, 0.10])),
            "Thermal_Efficiency_Loss": CPT(
                "Thermal_Efficiency_Loss",
                ("Turbine_Degradation",),
                tuple(bool_states),
                (tuple(bool_states),),
                _norm_table([[0.95, 0.05], [0.10, 0.90]]),
            ),
            "Pressure_Flow_Loss": CPT(
                "Pressure_Flow_Loss",
                ("HPC_Degradation", "Fan_Degradation"),
                tuple(bool_states),
                (tuple(bool_states), tuple(bool_states)),
                _norm_table([
                    [[0.96, 0.04], [0.12, 0.88]],  # HPC=F, Fan=F/T
                    [[0.10, 0.90], [0.04, 0.96]],  # HPC=T, Fan=F/T
                ]),
            ),
            "Health_Stage": CPT(
                "Health_Stage",
                ("Thermal_Efficiency_Loss", "Pressure_Flow_Loss"),
                tuple(health_states),
                (tuple(bool_states), tuple(bool_states)),
                _norm_table([
                    [[0.88, 0.09, 0.02, 0.01], [0.10, 0.35, 0.35, 0.20]],
                    [[0.10, 0.35, 0.35, 0.20], [0.03, 0.17, 0.40, 0.40]],
                ]),
            ),
            # Collider 1: EGT_Temp_Slope | Turbine_Degradation, Flight_Stress_Regime
            "EGT_Temp_Slope": CPT(
                "EGT_Temp_Slope",
                ("Turbine_Degradation", "Flight_Stress_Regime"),
                tuple(tri_states),
                (tuple(bool_states), tuple(regime_states)),
                _norm_table([
                    # Turbine=False: Low, Med, High stress
                    [[0.90, 0.08, 0.02], [0.72, 0.23, 0.05], [0.22, 0.50, 0.28]],
                    # Turbine=True: Low, Med, High stress
                    [[0.12, 0.43, 0.45], [0.08, 0.32, 0.60], [0.04, 0.20, 0.76]],
                ]),
            ),
            # Collider 2: Comp_Temp_Slope | HPC_Degradation, Flight_Stress_Regime
            "Comp_Temp_Slope": CPT(
                "Comp_Temp_Slope",
                ("HPC_Degradation", "Flight_Stress_Regime"),
                tuple(tri_states),
                (tuple(bool_states), tuple(regime_states)),
                _norm_table([
                    [[0.90, 0.08, 0.02], [0.74, 0.21, 0.05], [0.26, 0.48, 0.26]],
                    [[0.12, 0.44, 0.44], [0.08, 0.34, 0.58], [0.05, 0.22, 0.73]],
                ]),
            ),
            # Collider 3: Pressure_Drop | HPC_Degradation, Fan_Degradation, Sensor_Calib_Drift
            "Pressure_Drop": CPT(
                "Pressure_Drop",
                ("HPC_Degradation", "Fan_Degradation", "Sensor_Calib_Drift"),
                tuple(tri_states),
                (tuple(bool_states), tuple(bool_states), tuple(bool_states)),
                _norm_table([
                    [  # HPC=F
                        [[0.90, 0.08, 0.02], [0.15, 0.45, 0.40]],  # Fan=F, Calib=F/T
                        [[0.30, 0.48, 0.22], [0.10, 0.35, 0.55]],  # Fan=T, Calib=F/T
                    ],
                    [  # HPC=T
                        [[0.10, 0.40, 0.50], [0.05, 0.25, 0.70]],  # Fan=F, Calib=F/T
                        [[0.06, 0.30, 0.64], [0.04, 0.20, 0.76]],  # Fan=T, Calib=F/T
                    ],
                ]),
            ),
            # Collider 4: Fan_Core_Speed_Shift | Fan_Degradation, Flight_Stress_Regime
            "Fan_Core_Speed_Shift": CPT(
                "Fan_Core_Speed_Shift",
                ("Fan_Degradation", "Flight_Stress_Regime"),
                tuple(tri_states),
                (tuple(bool_states), tuple(regime_states)),
                _norm_table([
                    [[0.90, 0.08, 0.02], [0.78, 0.18, 0.04], [0.35, 0.45, 0.20]],
                    [[0.10, 0.42, 0.48], [0.07, 0.33, 0.60], [0.04, 0.22, 0.74]],
                ]),
            ),
            # Fuel_Flow_Rise | Thermal_Efficiency_Loss, Pressure_Flow_Loss
            "Fuel_Flow_Rise": CPT(
                "Fuel_Flow_Rise",
                ("Thermal_Efficiency_Loss", "Pressure_Flow_Loss"),
                tuple(tri_states),
                (tuple(bool_states), tuple(bool_states)),
                _norm_table([
                    [[0.88, 0.10, 0.02], [0.15, 0.45, 0.40]],
                    [[0.15, 0.45, 0.40], [0.05, 0.25, 0.70]],
                ]),
            ),
            # Cycle_Age_Phase | Health_Stage
            "Cycle_Age_Phase": CPT(
                "Cycle_Age_Phase",
                ("Health_Stage",),
                tuple(age_states),
                (tuple(health_states),),
                _norm_table([
                    [0.65, 0.28, 0.07],  # Healthy
                    [0.15, 0.55, 0.30],  # Incipient
                    [0.05, 0.35, 0.60],  # Degraded
                    [0.02, 0.13, 0.85],  # Critical
                ]),
            ),
        }

        # ---- Inter-Slice Transition CPTs (B_->) ----
        # Monotonic wear: low spontaneous onset, high persistence once degraded
        persist_table = _norm_table([[0.96, 0.04], [0.04, 0.96]])
        # Health_Stage | Health_Stage_prev, Thermal_Efficiency_Loss, Pressure_Flow_Loss
        hs_trans = np.zeros((4, 2, 2, 4), dtype=np.float64)
        for prev_i in range(4):
            for th in range(2):
                for pr in range(2):
                    has_fault = (th == 1) or (pr == 1)
                    if not has_fault:
                        row = [0.85, 0.11, 0.03, 0.01] if prev_i == 0 else [0.25, 0.45, 0.20, 0.10]
                    else:
                        if prev_i == 0:
                            row = [0.15, 0.55, 0.22, 0.08]
                        elif prev_i == 1:
                            row = [0.04, 0.48, 0.38, 0.10]
                        elif prev_i == 2:
                            row = [0.02, 0.08, 0.55, 0.35]
                        else:
                            row = [0.01, 0.03, 0.12, 0.84]
                    hs_trans[prev_i, th, pr] = row
        hs_trans = hs_trans / hs_trans.sum(axis=-1, keepdims=True)

        transition_cpts: Dict[str, CPT] = {
            "Fan_Degradation": CPT(
                "Fan_Degradation", ("Fan_Degradation_prev",), tuple(bool_states), (tuple(bool_states),), persist_table
            ),
            "HPC_Degradation": CPT(
                "HPC_Degradation", ("HPC_Degradation_prev",), tuple(bool_states), (tuple(bool_states),), persist_table
            ),
            "Turbine_Degradation": CPT(
                "Turbine_Degradation", ("Turbine_Degradation_prev",), tuple(bool_states), (tuple(bool_states),), persist_table
            ),
            "Health_Stage": CPT(
                "Health_Stage",
                ("Health_Stage_prev", "Thermal_Efficiency_Loss", "Pressure_Flow_Loss"),
                tuple(health_states),
                (tuple(health_states), tuple(bool_states), tuple(bool_states)),
                hs_trans,
            ),
        }

        return TwoSliceDBN(
            nodes=nodes,
            intra_edges=intra_edges,
            inter_edges=inter_edges,
            initial_cpts=initial_cpts,
            transition_cpts=transition_cpts,
        )

    def build_evidence_corpus(self) -> EvidenceCorpus:
        return build_pdm_corpus()

    def counterfactual_suite(self) -> List[CounterfactualCase]:
        """Controlled counterfactual & Explaining Away test suite for Axis 4."""
        return [
            CounterfactualCase(
                case_id="pdm_cf_01_ea_regime_egt",
                description="High Flight_Stress_Regime explains away Critical EGT_Temp_Slope, suppressing Turbine_Degradation.",
                base_context=StructuredContext(
                    entity_id="CF_PDM_1",
                    t=1,
                    observations={
                        "EGT_Temp_Slope": "Critical",
                        "Comp_Temp_Slope": "Normal",
                        "Pressure_Drop": "Normal",
                        "Fan_Core_Speed_Shift": "Normal",
                        "Fuel_Flow_Rise": "Normal",
                    },
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
                ),
                modified_context=StructuredContext(
                    entity_id="CF_PDM_1",
                    t=1,
                    observations={
                        "EGT_Temp_Slope": "Critical",
                        "Comp_Temp_Slope": "Normal",
                        "Pressure_Drop": "Normal",
                        "Fan_Core_Speed_Shift": "Normal",
                        "Fuel_Flow_Rise": "Normal",
                    },
                    context_meta={"Flight_Stress_Regime": "High", "Sensor_Calib_Drift": "False"},
                ),
                target_cause="Turbine_Degradation",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="pdm_cf_02_ea_calib_pdrop",
                description="Sensor_Calib_Drift=True explains away Critical Pressure_Drop, suppressing HPC_Degradation.",
                base_context=StructuredContext(
                    entity_id="CF_PDM_2",
                    t=1,
                    observations={
                        "EGT_Temp_Slope": "Normal",
                        "Comp_Temp_Slope": "Normal",
                        "Pressure_Drop": "Critical",
                        "Fan_Core_Speed_Shift": "Normal",
                        "Fuel_Flow_Rise": "Normal",
                    },
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
                ),
                modified_context=StructuredContext(
                    entity_id="CF_PDM_2",
                    t=1,
                    observations={
                        "EGT_Temp_Slope": "Normal",
                        "Comp_Temp_Slope": "Normal",
                        "Pressure_Drop": "Critical",
                        "Fan_Core_Speed_Shift": "Normal",
                        "Fuel_Flow_Rise": "Normal",
                    },
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "True"},
                ),
                target_cause="HPC_Degradation",
                expected_direction="decrease",
                is_explaining_away=True,
            ),
            CounterfactualCase(
                case_id="pdm_cf_03_resp_hpc_temp",
                description="Rising Comp_Temp_Slope + Pressure_Drop in Low stress increases HPC_Degradation.",
                base_context=StructuredContext(
                    entity_id="CF_PDM_3",
                    t=1,
                    observations={
                        "Comp_Temp_Slope": "Normal",
                        "Pressure_Drop": "Normal",
                        "Fuel_Flow_Rise": "Normal",
                    },
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
                ),
                modified_context=StructuredContext(
                    entity_id="CF_PDM_3",
                    t=1,
                    observations={
                        "Comp_Temp_Slope": "Critical",
                        "Pressure_Drop": "Critical",
                        "Fuel_Flow_Rise": "Elevated",
                    },
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
                ),
                target_cause="HPC_Degradation",
                expected_direction="increase",
                is_explaining_away=False,
            ),
            CounterfactualCase(
                case_id="pdm_cf_04_resp_fan_speed",
                description="Rising Fan_Core_Speed_Shift increases Fan_Degradation.",
                base_context=StructuredContext(
                    entity_id="CF_PDM_4",
                    t=1,
                    observations={"Fan_Core_Speed_Shift": "Normal", "Pressure_Drop": "Normal"},
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
                ),
                modified_context=StructuredContext(
                    entity_id="CF_PDM_4",
                    t=1,
                    observations={"Fan_Core_Speed_Shift": "Critical", "Pressure_Drop": "Elevated"},
                    context_meta={"Flight_Stress_Regime": "Low", "Sensor_Calib_Drift": "False"},
                ),
                target_cause="Fan_Degradation",
                expected_direction="increase",
                is_explaining_away=False,
            ),
        ]

    def generate_synthetic_splits(
        self, n_entities: int = 60, seed: int = 42
    ) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        return generate_synthetic_pdm_splits(n_entities=n_entities, seed=seed)

    def df_to_sequences(
        self,
        df: pd.DataFrame,
        discretizer: LeakageFreeDiscretizer,
    ) -> Dict[str, Dict]:
        """Convert split DataFrame into per-entity longitudinal StructuredContext sequences."""
        disc_df = discretizer.transform_df(df)
        raw_to_obs = {
            "EGT_Temp_Slope_raw": "EGT_Temp_Slope",
            "Comp_Temp_Slope_raw": "Comp_Temp_Slope",
            "Pressure_Drop_raw": "Pressure_Drop",
            "Fan_Core_Speed_Shift_raw": "Fan_Core_Speed_Shift",
            "Fuel_Flow_Rise_raw": "Fuel_Flow_Rise",
        }
        gt_path_map = {
            "Fan": ["Fan_Degradation", "Pressure_Flow_Loss", "Health_Stage"],
            "HPC": ["HPC_Degradation", "Pressure_Flow_Loss", "Health_Stage"],
            "Turbine": ["Turbine_Degradation", "Thermal_Efficiency_Loss", "Health_Stage"],
        }

        sequences: Dict[str, Dict] = {}
        for eid, grp in disc_df.sort_values(["entity_id", "t"]).groupby("entity_id"):
            contexts: List[StructuredContext] = []
            targets: List[str] = []
            gt_paths: List[List[str]] = []
            raw_matrix: List[Dict[str, float]] = []

            for row in grp.itertuples(index=False):
                row_dict = row._asdict()
                obs = {obs_name: str(row_dict[raw_col]) for raw_col, obs_name in raw_to_obs.items()}
                obs["Cycle_Age_Phase"] = str(row_dict["Cycle_Age_Phase"])
                meta = {
                    "Flight_Stress_Regime": str(row_dict["Flight_Stress_Regime"]),
                    "Sensor_Calib_Drift": str(row_dict["Sensor_Calib_Drift"]),
                }
                raw_feats = {
                    k: float(df.loc[grp.index[len(contexts)], k])
                    for k in raw_to_obs.keys()
                    if k in df.columns
                }
                contexts.append(
                    StructuredContext(
                        entity_id=str(eid),
                        t=int(row_dict["t"]),
                        observations=obs,
                        context_meta=meta,
                        raw_features=raw_feats,
                    )
                )
                targets.append(str(row_dict["Health_Stage"]))
                mode = str(row_dict.get("gt_fault_mode", "HPC"))
                gt_paths.append(gt_path_map.get(mode, gt_path_map["HPC"]))
                raw_matrix.append(raw_feats)

            sequences[str(eid)] = {
                "contexts": contexts,
                "targets": targets,
                "gt_paths": gt_paths,
                "raw_features": raw_matrix,
            }
        return sequences
