"""Abstract base interface for CAG-DBN Domain Plugins."""

from __future__ import annotations

from abc import ABC, abstractmethod
from typing import Dict, List, Literal, Mapping, Tuple

import pandas as pd
from pydantic import BaseModel

from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.schema import SafetyAlert, StructuredContext
from cadbn.rag.corpus import EvidenceCorpus


class CounterfactualCase(BaseModel):
    """Controlled counterfactual intervention test case (Evaluation Axis 4)."""

    case_id: str
    description: str
    base_context: StructuredContext
    modified_context: StructuredContext
    target_cause: str
    expected_direction: Literal["increase", "decrease"]
    is_explaining_away: bool = False


class DomainPlugin(ABC):
    """Domain-specific configuration: schema, DAG G_0, CPT priors, discretizer, and RAG corpus."""

    @property
    @abstractmethod
    def name(self) -> str:
        ...

    @property
    @abstractmethod
    def target_node(self) -> str:
        ...

    @property
    @abstractmethod
    def continuous_feature_specs(self) -> Dict[str, Dict]:
        ...

    @abstractmethod
    def build_base_dbn(self) -> TwoSliceDBN:
        ...

    @abstractmethod
    def build_evidence_corpus(self) -> EvidenceCorpus:
        ...

    @abstractmethod
    def counterfactual_suite(self) -> List[CounterfactualCase]:
        ...

    def safety_alerts(
        self, context: StructuredContext, active_probs: Mapping[str, float], predicted_state: str
    ) -> List[SafetyAlert]:
        """Rule-based alerts for one step, given what the DBN concluded. Domains without rules return none."""
        return []

    @abstractmethod
    def generate_synthetic_splits(
        self, n_entities: int = 60, seed: int = 42
    ) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        """Return (train_df, val_df, test_df) with leakage-free entity/temporal splits."""
        ...

    @abstractmethod
    def df_to_sequences(
        self,
        df: pd.DataFrame,
        discretizer: LeakageFreeDiscretizer,
    ) -> Dict[str, Dict]:
        """Convert split DataFrame into per-entity dicts with contexts, target labels, gt_paths."""
        ...
