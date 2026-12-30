"""Embed full MITRE ATT&CK Enterprise STIX 2.1 + CWE + NIST SP 800-61/800-94 SOC Playbooks
with 1024-d `BAAI/bge-m3` via Ollama, export idempotent Neo4j `.cypher` bundles, and optionally
push directly into a running Neo4j instance (Bolt + Dual HNSW Vector Indexes).

Usage:
  1) Build `bge-m3` vector caches + `.cypher` scripts (works offline from Neo4j, uses live Ollama):
       python scripts/ingest_cyber_to_neo4j.py

  2) Push live to Neo4j Desktop / Docker / AuraDB:
       $env:NEO4J_PASSWORD="your_password"
       python scripts/ingest_cyber_to_neo4j.py --push --uri bolt://localhost:7687 --user neo4j
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path
from typing import Dict, List

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.schema import NodeRole
from cadbn.domains import CyberAITADSPlugin, CyberCICIDSPlugin
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.neo4j_store import Neo4jKnowledgeStore


ROLE_TO_LABEL: Dict[NodeRole, str] = {
    NodeRole.CONTEXT: "Context",
    NodeRole.LATENT_ROOT: "CausalRoot",
    NodeRole.LATENT_MID: "CausalMid",
    NodeRole.LATENT_TARGET: "TargetState",
    NodeRole.OBSERVED: "Observation",
}


def _cstr(s: str) -> str:
    esc = (
        s.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("\r\n", "\\n")
        .replace("\n", "\\n")
        .replace("\r", "\\n")
    )
    return f"'{esc}'"


def _clist(items: List[str]) -> str:
    return "[" + ", ".join(_cstr(x) for x in items) + "]"


def export_domain_cypher(plugin, corpus, out_path: Path) -> None:
    dbn = plugin.build_base_dbn()
    stmts: List[str] = [
        "CREATE CONSTRAINT cadbn_dag_uid IF NOT EXISTS FOR (n:DAGNode) REQUIRE n.uid IS UNIQUE;",
        "CREATE CONSTRAINT cadbn_guide_uid IF NOT EXISTS FOR (g:Guideline) REQUIRE g.uid IS UNIQUE;",
    ]
    for nspec in dbn.nodes.values():
        rlabel = ROLE_TO_LABEL[nspec.role]
        uid = f"{plugin.name}::{nspec.name}"
        stmts.append(
            f"MERGE (n:DAGNode:{rlabel} {{uid: {_cstr(uid)}}})\n"
            f"SET n.domain = {_cstr(plugin.name)}, n.name = {_cstr(nspec.name)}, "
            f"n.role = {_cstr(nspec.role.value)}, n.states = {_clist(list(nspec.states))};"
        )
    for u, v in dbn.intra_edges:
        stmts.append(
            f"MATCH (u:DAGNode {{uid: {_cstr(f'{plugin.name}::{u}')}}}), "
            f"(v:DAGNode {{uid: {_cstr(f'{plugin.name}::{v}')}}})\n"
            f"MERGE (u)-[:CAUSES {{slice: 'intra'}}]->(v);"
        )
    for u, v in dbn.inter_edges:
        stmts.append(
            f"MATCH (u:DAGNode {{uid: {_cstr(f'{plugin.name}::{u}')}}}), "
            f"(v:DAGNode {{uid: {_cstr(f'{plugin.name}::{v}')}}})\n"
            f"MERGE (u)-[:TRANSITIONS_TO {{slice: 'inter'}}]->(v);"
        )
    # Export canonical playbooks + top MITRE techniques into standalone .cypher script
    for doc in corpus.documents:
        guid = f"{plugin.name}::{doc.doc_id}"
        stmts.append(
            f"MERGE (g:Guideline {{uid: {_cstr(guid)}}})\n"
            f"SET g.domain = {_cstr(plugin.name)}, g.doc_id = {_cstr(doc.doc_id)}, "
            f"g.title = {_cstr(doc.title)}, g.reference_id = {_cstr(doc.reference_id)}, "
            f"g.chunk_type = {_cstr(doc.chunk_type)}, g.phase = {_cstr(doc.phase)}, "
            f"g.content = {_cstr(doc.content)}, "
            f"g.supporting_signals = {_clist(list(doc.supporting_signals))}, "
            f"g.contradicting_signals = {_clist(list(doc.contradicting_signals))};"
        )
        for node_name in doc.nodes:
            stmts.append(
                f"MATCH (g:Guideline {{uid: {_cstr(guid)}}}), "
                f"(n:DAGNode {{uid: {_cstr(f'{plugin.name}::{node_name}')}}})\n"
                f"MERGE (g)-[:GROUNDS_NODE]->(n);"
            )
    out_path.parent.mkdir(parents=True, exist_ok=True)
    out_path.write_text("\n\n".join(stmts) + "\n", encoding="utf-8")


def main() -> None:
    parser = argparse.ArgumentParser(description="Build & push MITRE ATT&CK STIX 2.1 KG for Cybersecurity")
    parser.add_argument("--push", action="store_true", help="Push directly to running Neo4j server")
    parser.add_argument("--uri", type=str, default=None)
    parser.add_argument("--user", type=str, default=None)
    parser.add_argument("--password", type=str, default=None)
    args = parser.parse_args()

    cfg = load_config()
    if args.uri:
        cfg.neo4j.uri = args.uri
    if args.user:
        cfg.neo4j.user = args.user
    if args.password or os.environ.get("NEO4J_PASSWORD"):
        cfg.neo4j.password = args.password or os.environ.get("NEO4J_PASSWORD", "")

    ollama = OllamaClient(cfg.ollama)
    print(f"[1/3] Connecting to Ollama ({cfg.ollama.base_url}) for `bge-m3` 1024-d embeddings...")
    print("      Available Ollama models:", ollama.list_models())

    plugins = [
        CyberAITADSPlugin(ollama=ollama),
        CyberCICIDSPlugin(ollama=ollama),
    ]

    corpora = {}
    for pl in plugins:
        print(f"[2/3] Building MITRE ATT&CK STIX 2.1 + CWE + NIST Playbooks for `{pl.name}`...")
        corp = pl.build_evidence_corpus()
        corpora[pl.name] = corp
        emb_dim = len(corp.documents[0].embedding) if corp.documents and corp.documents[0].embedding else 0
        n_cards = sum(1 for d in corp.documents if d.chunk_type == "canonical_card")
        n_stix = sum(1 for d in corp.documents if d.chunk_type != "canonical_card")
        cypher_out = Path("outputs/neo4j") / f"{pl.name}_mitre_kg.cypher"
        export_domain_cypher(pl, corp, cypher_out)
        print(
            f"      -> {len(corp)} units ({n_cards} SOC canonical playbooks + {n_stix} MITRE STIX techniques) "
            f"| emb_dim={emb_dim} | exported {cypher_out}"
        )

    if args.push:
        print(f"[3/3] Pushing Knowledge Graph + 1024-d HNSW Vector Index to Neo4j ({cfg.neo4j.uri})...")
        with Neo4jKnowledgeStore(cfg.neo4j) as store:
            for pl in plugins:
                corp = corpora[pl.name]
                dim = len(corp.documents[0].embedding) if corp.documents and corp.documents[0].embedding else 1024
                store.init_schema(vector_dim=dim)
                from cadbn.rag.auto_kg_extractor import HybridDenseEmbedder

                embedder = HybridDenseEmbedder(vector_dim=dim, ollama=ollama, embed_model=cfg.neo4j.embed_model)
                embedder.bind_precomputed_ollama(dim)
                stats = store.ingest_domain_knowledge(
                    domain=pl.name,
                    dbn=pl.build_base_dbn(),
                    corpus=corp,
                    embedder=embedder,
                    clear_domain=True,
                )
                print(f"      -> Neo4j live ingested `{pl.name}`: {stats}")
    else:
        print("[3/3] Standalone `.cypher` + `bge-m3` vector caches ready! Pass `--push` anytime Neo4j is running.")


if __name__ == "__main__":
    main()
