"""Evidence corpus data models and loaders (JSONL & MITRE ATT&CK STIX 2.1)."""

from __future__ import annotations

import json
from pathlib import Path
from typing import Dict, List, Optional

from pydantic import BaseModel, Field


class EvidenceDocument(BaseModel):
    """Canonical unit in the domain Evidence Corpus."""

    doc_id: str
    title: str
    source: str
    reference_id: str = ""
    content: str
    nodes: List[str] = Field(default_factory=list)
    edges: List[str] = Field(
        default_factory=list,
        description="Edge tags formatted as 'Source->Target'.",
    )
    supporting_signals: List[str] = Field(
        default_factory=list,
        description="Context/observation patterns 'Var=Val' that support this evidence.",
    )
    contradicting_signals: List[str] = Field(
        default_factory=list,
        description="Context/confounder patterns 'Var=Val' that contradict or explain away this claim.",
    )
    page_start: Optional[int] = None
    page_end: Optional[int] = None
    chunk_type: str = Field(
        default="narrative",
        description="Unit type: 'narrative' | 'sliding_window' | 'canonical_card'.",
    )
    phase: str = ""
    severity: str = ""
    clinical_signs: List[str] = Field(
        default_factory=list,
        description="Extracted textual clinical symptom phrases (:Symptom -> :Concept).",
    )
    lab_tests: List[str] = Field(
        default_factory=list,
        description="Extracted numeric/directional lab thresholds (:LabTest -> :Concept, not free-text blurred).",
    )
    treatments: List[str] = Field(default_factory=list)
    contraindications: List[str] = Field(
        default_factory=list,
        description="Safety guardrails / contraindications / differential exclusion rules.",
    )
    concepts: List[str] = Field(
        default_factory=list,
        description="Canonical clinical concepts bridging Symptoms/LabTests to DAGNodes.",
    )
    embedding: List[float] = Field(
        default_factory=list,
        description="L2-normalized dense vector embedding stored in Neo4j Vector Index.",
    )


class EvidenceCorpus:
    """In-memory collection of structured domain reference documents."""

    def __init__(self, documents: Optional[List[EvidenceDocument]] = None) -> None:
        self.documents: List[EvidenceDocument] = list(documents or [])

    def add(self, doc: EvidenceDocument) -> None:
        self.documents.append(doc)

    def __len__(self) -> int:
        return len(self.documents)

    def save_jsonl(self, path: str | Path) -> None:
        Path(path).parent.mkdir(parents=True, exist_ok=True)
        with open(path, "w", encoding="utf-8") as f:
            for doc in self.documents:
                f.write(doc.model_dump_json() + "\n")

    @classmethod
    def load_jsonl(cls, path: str | Path) -> "EvidenceCorpus":
        docs: List[EvidenceDocument] = []
        with open(path, "r", encoding="utf-8") as f:
            for line in f:
                line = line.strip()
                if line:
                    docs.append(EvidenceDocument.model_validate_json(line))
        return cls(docs)

    @classmethod
    def from_mitre_stix_json(
        cls,
        stix_path: str | Path,
        tactic_node_map: Optional[Dict[str, str]] = None,
    ) -> "EvidenceCorpus":
        """Load official MITRE ATT&CK Enterprise STIX 2.1 bundle into EvidenceCorpus."""
        tactic_map = tactic_node_map or {
            "reconnaissance": "Recon_TA0043",
            "credential-access": "CredAccess_TA0006",
            "initial-access": "InitialAccess_TA0001",
            "command-and-control": "C2_TA0011",
            "impact": "Impact_DoS_TA0040",
        }
        with open(stix_path, "r", encoding="utf-8") as f:
            bundle = json.load(f)

        docs: List[EvidenceDocument] = []
        for obj in bundle.get("objects", []):
            if obj.get("type") != "attack-pattern" or obj.get("revoked") or obj.get("x_mitre_deprecated"):
                continue
            ext_refs = obj.get("external_references", [])
            mitre_id = next(
                (r.get("external_id", "") for r in ext_refs if r.get("source_name") == "mitre-attack"),
                "",
            )
            phases = [p.get("phase_name", "") for p in obj.get("kill_chain_phases", [])]
            matched_nodes = sorted({tactic_map[p] for p in phases if p in tactic_map})
            if not matched_nodes:
                continue
            edges = [f"{n}->Threat_State" for n in matched_nodes]
            desc = (obj.get("description") or "").strip()
            snippet = desc[:600] + ("..." if len(desc) > 600 else "")
            docs.append(
                EvidenceDocument(
                    doc_id=f"mitre_{mitre_id or obj.get('id', 'unknown')}",
                    title=f"{mitre_id}: {obj.get('name', 'Technique')}",
                    source="MITRE ATT&CK Enterprise STIX 2.1",
                    reference_id=mitre_id,
                    content=snippet,
                    nodes=matched_nodes,
                    edges=edges,
                )
            )
        return cls(docs)
