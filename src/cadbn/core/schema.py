"""Core Pydantic schemas for Context C_t, DBN Graph View G_t, and Reasoning Trace."""

from __future__ import annotations

from enum import Enum
from typing import Any, Dict, List, Literal, Optional, Tuple

from pydantic import BaseModel, ConfigDict, Field


class StrictModel(BaseModel):
    """Rejects unknown fields, so a misspelled name fails instead of silently dropping data."""

    model_config = ConfigDict(extra="forbid")


class NodeRole(str, Enum):
    LATENT_ROOT = "latent_root"
    LATENT_MID = "latent_mid"
    LATENT_TARGET = "latent_target"
    OBSERVED = "observed"
    CONTEXT = "context"

    @property
    def is_latent(self) -> bool:
        return self in (
            NodeRole.LATENT_ROOT,
            NodeRole.LATENT_MID,
            NodeRole.LATENT_TARGET,
        )


class NodeSpec(StrictModel):
    """Specification of a discrete random variable in the 2T-DBN."""

    name: str
    role: NodeRole
    states: List[str]
    active_states: List[str] = Field(
        default_factory=list,
        description="States considered 'active/anomalous' for path scoring & edge weights.",
    )
    inactive_state: Optional[str] = Field(
        default=None,
        description="Reference baseline/inactive state (defaults to states[0]).",
    )
    description: str = ""

    def model_post_init(self, __context: Any) -> None:
        if not self.states:
            raise ValueError(f"Node '{self.name}' must define at least one state.")
        if self.inactive_state is None:
            self.inactive_state = self.states[0]
        if not self.active_states:
            self.active_states = self.states[1:] if len(self.states) > 1 else [self.states[0]]
        for s in self.active_states:
            if s not in self.states:
                raise ValueError(f"Active state '{s}' not in states of node '{self.name}'.")

    @property
    def state_to_idx(self) -> Dict[str, int]:
        return {s: i for i, s in enumerate(self.states)}

    @property
    def active_indices(self) -> List[int]:
        mapping = self.state_to_idx
        return [mapping[s] for s in self.active_states]


class StructuredContext(StrictModel):
    """Structured longitudinal context C_t = (o_t, m_t) at time step t."""

    entity_id: str
    t: int = Field(ge=0)
    observations: Dict[str, str] = Field(default_factory=dict)
    context_meta: Dict[str, str] = Field(default_factory=dict)
    raw_features: Dict[str, float] = Field(default_factory=dict)
    safety_signals: Dict[str, float] = Field(
        default_factory=dict,
        description="Inputs of the guideline red alerts only; the DBN, the baselines and the LLM never see them.",
    )
    irrelevant_metadata: Dict[str, Any] = Field(
        default_factory=dict,
        description="Non-DBN metadata used for Stability / Perturbation tests.",
    )


class NodeBelief(StrictModel):
    node: str
    role: NodeRole
    prior_active_prob: float
    pred_active_prob: float
    posterior_active_prob: float
    delta_from_prior: float
    state_probs: Dict[str, float]


class EdgeWeight(StrictModel):
    source: str
    target: str
    edge_type: Literal["latent_causal", "diagnostic_evidence", "context_modulation"]
    prior_weight: float
    posterior_weight: float
    delta: float


class ReasoningPath(StrictModel):
    rank: int
    nodes: List[str]
    edges: List[Tuple[str, str]]
    active_states: Dict[str, List[str]]
    joint_posterior_prob: float
    length_normalized_log_score: float


class AttributionItem(StrictModel):
    variable: str
    value: str
    target_node: str
    log_odds_delta: float
    prob_with: float
    prob_without: float
    direction: Literal["support", "refute", "neutral"]


class ExplainingAwayEvent(StrictModel):
    symptom_node: str
    symptom_value: str
    suppressed_cause: str
    competing_cause: str
    competing_value: str
    prob_without_competitor: float
    prob_with_competitor: float
    prob_drop: float


class EvidenceItem(StrictModel):
    doc_id: str
    title: str
    source: str
    reference_id: str = ""
    snippet: str
    matched_nodes: List[str] = Field(default_factory=list)
    matched_edges: List[str] = Field(default_factory=list)
    retrieval_score: float = 0.0
    verdict: Literal["Support", "Contradict", "Unknown"] = "Unknown"
    verdict_reason: str = ""


class DisagreementResult(StrictModel):
    target_node: str
    dbn_probs: Dict[str, float]
    ml_probs: Dict[str, float]
    dbn_pred: str
    ml_pred: str
    js_divergence: float
    class_mismatch: bool
    disagreement_flag: bool


class SafetyAlert(StrictModel):
    """A guideline criterion met today. Alerts sit next to the DBN result and never change it."""

    code: str
    level: Literal["red", "watch"]
    title: str
    finding: str
    criterion: str
    source: str
    contradicts_model: bool = Field(description="True when the model calls this day stable.")
    is_new: bool = False


class StructuredReasoningTrace(StrictModel):
    """Canonical auditable trace produced before LLM verbalization (Step 7)."""

    domain: str
    entity_id: str
    t: int
    context: StructuredContext
    gamma_t: float
    kl_divergence: float
    node_beliefs: List[NodeBelief]
    edge_weights: List[EdgeWeight]
    top_k_paths: List[ReasoningPath]
    attributions: List[AttributionItem]
    explaining_away_events: List[ExplainingAwayEvent]
    evidence: List[EvidenceItem] = Field(default_factory=list)
    disagreement: Optional[DisagreementResult] = None
    safety_alerts: List[SafetyAlert] = Field(default_factory=list)
    explanation: Optional[str] = None
    verbalizer_model: Optional[str] = None
