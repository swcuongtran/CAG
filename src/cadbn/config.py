"""Configuration management for CAG-DBN."""

from __future__ import annotations

import os
from pathlib import Path
from typing import Dict, Optional

import yaml
from pydantic import BaseModel, Field


class OllamaConfig(BaseModel):
    base_url: str = "http://localhost:11434"
    model: str = "llama3.1:8b"
    temperature: float = 0.0
    top_p: float = 1.0
    seed: int = 42
    num_predict: int = 1200
    num_ctx: int = 8192
    timeout_seconds: int = 120
    offline_fallback: bool = True


class DBNConfig(BaseModel):
    gamma_max: float = Field(default=0.85, gt=0.0, le=1.0)
    kl_max: float = Field(default=1.5, gt=0.0)
    dirichlet_alpha: float = Field(default=1.0, gt=0.0)
    eps: float = Field(default=1e-6, gt=0.0)
    top_k: int = Field(default=3, ge=1)
    explaining_away_threshold: float = Field(default=0.05, ge=0.0)
    domain_overrides: Dict[str, Dict[str, float]] = Field(default_factory=dict)


class DisagreementConfig(BaseModel):
    js_threshold: float = Field(default=0.15, ge=0.0)


class RAGConfig(BaseModel):
    top_k_docs: int = Field(default=3, ge=1)
    tag_boost: float = Field(default=2.0, ge=0.0)


class Neo4jConfig(BaseModel):
    enabled: bool = False
    uri: str = "bolt://localhost:7687"
    user: str = "neo4j"
    password: str = ""
    database: str = "neo4j"
    embed_model: str = "bge-m3"
    extractor_mode: str = "auto"  # "auto" | "llm" | "semantic"
    vector_dim: int = Field(default=1024, ge=16)


class EvaluationConfig(BaseModel):
    ece_bins: int = Field(default=10, ge=2)
    bootstrap_samples: int = Field(default=1000, ge=100)
    significance_alpha: float = Field(default=0.05, gt=0.0, lt=1.0)
    random_seed: int = 42


class CADBNConfig(BaseModel):
    ollama: OllamaConfig = Field(default_factory=OllamaConfig)
    dbn: DBNConfig = Field(default_factory=DBNConfig)
    disagreement: DisagreementConfig = Field(default_factory=DisagreementConfig)
    rag: RAGConfig = Field(default_factory=RAGConfig)
    neo4j: Neo4jConfig = Field(default_factory=Neo4jConfig)
    evaluation: EvaluationConfig = Field(default_factory=EvaluationConfig)

    def for_domain(self, domain: str) -> "CADBNConfig":
        """Copy of this config with `dbn.domain_overrides[domain]` applied and validated."""
        overrides = self.dbn.domain_overrides.get(domain, {})
        unknown = set(overrides) - (set(DBNConfig.model_fields) - {"domain_overrides"})
        if unknown:
            raise ValueError(f"Unknown DBN settings for domain '{domain}': {sorted(unknown)}")
        cfg = self.model_copy(deep=True)
        cfg.dbn = DBNConfig.model_validate({**self.dbn.model_dump(), **overrides})
        return cfg


def load_config(config_path: Optional[str | Path] = None) -> CADBNConfig:
    """Load YAML config with environment overrides for Ollama settings."""
    data: dict = {}
    if config_path is None:
        default_path = Path(__file__).resolve().parents[2] / "config" / "default.yaml"
        if default_path.exists():
            config_path = default_path

    if config_path is not None and Path(config_path).exists():
        with open(config_path, "r", encoding="utf-8") as f:
            data = yaml.safe_load(f) or {}

    cfg = CADBNConfig.model_validate(data)

    # Environment overrides for seamless Ollama model switching
    if env_model := os.getenv("CADBN_OLLAMA_MODEL"):
        cfg.ollama.model = env_model
    if env_url := os.getenv("CADBN_OLLAMA_URL"):
        cfg.ollama.base_url = env_url
    if env_neo_uri := os.getenv("NEO4J_URI"):
        cfg.neo4j.uri = env_neo_uri
    if env_neo_user := os.getenv("NEO4J_USER"):
        cfg.neo4j.user = env_neo_user
    if env_neo_pwd := os.getenv("NEO4J_PASSWORD"):
        cfg.neo4j.password = env_neo_pwd
    if env_neo_db := os.getenv("NEO4J_DATABASE"):
        cfg.neo4j.database = env_neo_db
    if os.getenv("CADBN_USE_NEO4J", "").lower() in {"1", "true", "yes"}:
        cfg.neo4j.enabled = True
    return cfg
