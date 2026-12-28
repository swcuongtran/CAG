"""Automatic PDF-to-Knowledge-Graph Ingestion & Live Neo4j Graph+Vector Loader.

Drops ANY clinical/technical PDF into CAG-DBN without manual section rules:
1. Segments raw PDF chunks with page provenance (`extract_raw_pdf_chunks`).
2. Automatically extracts DAG node/edge links, supporting/contradicting signals,
   and dense vector embeddings (`AutoKGExtractor` via Ollama LLM + semantic alignment).
3. Saves a persistent content-hashed KG cache (`outputs/kg_cache/*.jsonl`).
4. Pushes the full Knowledge Graph + Neo4j Vector Index into Neo4j (`--push`) and
   runs a live Cypher + Dense-Vector retrieval test directly from Neo4j!

Usage examples:
  # 1) Auto-extract KG + embeddings from ANY PDF and push to Neo4j:
  python scripts/ingest_pdf_to_neo4j.py --pdf MEDdataset/3848-qd-byt-110158.pdf --push --uri neo4j+s://<ID>.databases.neo4j.io --user neo4j --password <PWD>

  # 2) Force LLM-based extraction via local Ollama (e.g. llama3.1:8b):
  python scripts/ingest_pdf_to_neo4j.py --pdf MEDdataset/3848-qd-byt-110158.pdf --mode llm --refresh --push --password <PWD>
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.schema import StructuredContext
from cadbn.domains import MedDenguePlugin
from cadbn.domains.med_dengue.pdf_ingestor import load_auto_kg_pdf_corpus
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.neo4j_store import Neo4jKnowledgeStore, Neo4jPathGuidedRetriever


def main() -> None:
    parser = argparse.ArgumentParser(description="Auto-extract KG + Dense Embeddings from ANY PDF into Neo4j.")
    parser.add_argument("--pdf", type=str, default="MEDdataset/3848-qd-byt-110158.pdf", help="Path to any guideline PDF.")
    parser.add_argument("--mode", choices=["auto", "llm", "semantic"], default="auto", help="KG extraction mode.")
    parser.add_argument("--no-ollama-embed", action="store_true", help="Disable Ollama neural embedding (force offline SVD).")
    parser.add_argument("--refresh", action="store_true", help="Re-run KG extraction ignoring disk cache.")
    parser.add_argument("--push", action="store_true", help="Upload KG + Vector Index to live Neo4j and test retrieval.")
    parser.add_argument("--uri", type=str, default=os.getenv("NEO4J_URI", "bolt://localhost:7687"))
    parser.add_argument("--user", type=str, default=os.getenv("NEO4J_USER", "neo4j"))
    parser.add_argument("--password", type=str, default=os.getenv("NEO4J_PASSWORD", ""))
    parser.add_argument("--database", type=str, default=os.getenv("NEO4J_DATABASE", "neo4j"))
    args = parser.parse_args()

    cfg = load_config()
    if args.mode == "llm":
        cfg.ollama.offline_fallback = False

    plugin = MedDenguePlugin()
    dbn = plugin.build_base_dbn()
    ollama = OllamaClient(cfg.ollama)

    print(f"[1/3] Running Auto-KG + Dense Embedding extraction on PDF: {args.pdf} (mode={args.mode})...")
    corpus, embedder = load_auto_kg_pdf_corpus(
        dbn=dbn,
        pdf_path=args.pdf,
        ollama=ollama,
        mode=args.mode,
        vector_dim=cfg.neo4j.vector_dim,
        embed_model=cfg.neo4j.embed_model,
        domain_name=plugin.name,
        force_refresh=args.refresh,
        prefer_ollama_embed=not args.no_ollama_embed,
        verbose=True,
    )

    linked_docs = [d for d in corpus.documents if d.nodes]
    n_cards = sum(1 for d in corpus.documents if d.chunk_type == "canonical_card")
    n_wins = sum(1 for d in corpus.documents if d.chunk_type == "sliding_window")
    print(
        f"  -> Extracted {len(corpus.documents)} total units "
        f"(narrative={len(corpus.documents) - n_cards - n_wins}, sliding_windows={n_wins}, canonical_cards={n_cards}) | "
        f"{len(linked_docs)} auto-linked to DAG | embedder={embedder.backend_name} ({embedder.dim}d)"
    )
    for sample in linked_docs[:6]:
        print(
            f"     * {sample.reference_id:<38} -> nodes={sample.nodes}, "
            f"contra={sample.contradicting_signals[:2]}"
        )

    if not args.push:
        print("\n[Info] KG cache & embeddings ready. Add --push --uri <URI> --password <PWD> to upload & query live Neo4j.")
        return

    cfg.neo4j.enabled = True
    cfg.neo4j.uri = args.uri
    cfg.neo4j.user = args.user
    cfg.neo4j.password = args.password
    cfg.neo4j.database = args.database

    print(f"\n[2/3] Connecting & uploading Knowledge Graph + Vector Index to Neo4j ({cfg.neo4j.uri})...")
    store = Neo4jKnowledgeStore(cfg.neo4j)
    try:
        stats = store.ingest_domain_knowledge(
            domain=plugin.name,
            dbn=dbn,
            corpus=corpus,
            embedder=embedder,
            clear_domain=True,
        )
        print(f"  -> Uploaded to Neo4j: {stats}")

        print("\n[3/3] Running LIVE Step-6 Hybrid Cypher + Vector query directly from Neo4j...")
        neo_ret = Neo4jPathGuidedRetriever(
            store=store, domain=plugin.name, embedder=embedder, tag_boost=cfg.rag.tag_boost
        )
        pipe = CAGDBNPipeline(plugin.name, dbn, neo_ret, ollama, cfg)

        # Test Case: Day 7 Resorption Fluid Overload (Explaining Away Shock!)
        test_ctx = StructuredContext(
            entity_id="DEMO_NEO4J_LIVE",
            t=7,
            observations={
                "Effusion_Resp_Distress": "Resp_Distress",
                "Hemoconcentration_HCT": "Normal_Or_Drop",
                "Hemodynamic_Instability": "Stable",
            },
            context_meta={
                "Illness_Phase": "Resorption_D7plus",
                "Prior_Shock_Resuscitation": "True",
                "Baseline_Liver_Comorbidity": "False",
            },
        )
        trace = pipe.process_step(test_ctx, verbalize=False)
        print(f"  Top-1 DBN Path: {' -> '.join(trace.top_k_paths[0].nodes)} (P={trace.top_k_paths[0].joint_posterior_prob:.3f})")
        for ev in trace.evidence:
            print(f"  [Neo4j Live -> {ev.verdict:10s}] {ev.reference_id} (score={ev.retrieval_score:.2f})")
            print(f"     Reason: {ev.verdict_reason}")
    finally:
        store.close()


if __name__ == "__main__":
    main()
