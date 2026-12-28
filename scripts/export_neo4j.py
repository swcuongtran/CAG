"""Export the 15-node Dengue 2T-DBN, 47 official 3848/QD-BYT PDF guideline chunks,
and real 2025 patient longitudinal traces into Neo4j (both .cypher files and direct Bolt push).

Usage:
  1) Generate standalone .cypher scripts (no server required):
       python scripts/export_neo4j.py

  2) Push directly into a running Neo4j Desktop / Docker / AuraDB instance:
       python scripts/export_neo4j.py --push --uri bolt://localhost:7687 --user neo4j --password <YOUR_PASSWORD>
"""

from __future__ import annotations

import argparse
import os
import sys
from pathlib import Path
from typing import Dict, List, Tuple

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.schema import NodeRole
from cadbn.domains import MedDenguePlugin
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import PathGuidedRetriever


ROLE_TO_LABEL: Dict[NodeRole, str] = {
    NodeRole.CONTEXT: "Context",
    NodeRole.LATENT_ROOT: "CausalRoot",
    NodeRole.LATENT_MID: "CausalMid",
    NodeRole.LATENT_TARGET: "TargetState",
    NodeRole.OBSERVED: "Observation",
}


def _cypher_str(s: str) -> str:
    """Safely quote a string literal for Cypher."""
    escaped = (
        s.replace("\\", "\\\\")
        .replace("'", "\\'")
        .replace("\r\n", "\\n")
        .replace("\n", "\\n")
        .replace("\r", "\\n")
    )
    return f"'{escaped}'"


def _cypher_list(items: List[str]) -> str:
    return "[" + ", ".join(_cypher_str(x) for x in items) + "]"


def build_cypher_statements(med_dir: str = "MEDdataset", clear_first: bool = False) -> Tuple[List[str], Dict[str, int]]:
    """Build idempotent Cypher statements for the DAG, 3848/QD-BYT PDF guidelines, and 2 real patient demos."""
    cfg = load_config()
    plugin = MedDenguePlugin(med_dir=med_dir)
    base_dbn = plugin.build_base_dbn()
    corpus = plugin.build_evidence_corpus()

    stmts: List[str] = []
    if clear_first:
        stmts.append("MATCH (n) DETACH DELETE n;")

    # Constraints / indexes for fast MERGE
    stmts.extend([
        "CREATE CONSTRAINT dag_node_name IF NOT EXISTS FOR (n:DAGNode) REQUIRE n.name IS UNIQUE;",
        "CREATE CONSTRAINT guideline_id IF NOT EXISTS FOR (g:Guideline) REQUIRE g.doc_id IS UNIQUE;",
        "CREATE CONSTRAINT patient_day_id IF NOT EXISTS FOR (p:PatientDay) REQUIRE p.case_id IS UNIQUE;",
    ])

    # 1. DAG Nodes (15 nodes, each carrying :DAGNode + role-specific label for Neo4j color coding)
    for nspec in base_dbn.nodes.values():
        role_label = ROLE_TO_LABEL[nspec.role]
        stmts.append(
            f"MERGE (n:DAGNode:{role_label} {{name: {_cypher_str(nspec.name)}}})\n"
            f"SET n.role = {_cypher_str(nspec.role.value)},\n"
            f"    n.states = {_cypher_list(list(nspec.states))},\n"
            f"    n.active_states = {_cypher_list(list(nspec.active_states))};"
        )

    # 2. Intra-slice causal edges (:CAUSES)
    for u, v in base_dbn.intra_edges:
        stmts.append(
            f"MATCH (u:DAGNode {{name: {_cypher_str(u)}}}), (v:DAGNode {{name: {_cypher_str(v)}}})\n"
            f"MERGE (u)-[:CAUSES {{slice: 'intra'}}]->(v);"
        )

    # 3. Inter-slice temporal transition edges (:TRANSITIONS_TO)
    for u, v in base_dbn.inter_edges:
        stmts.append(
            f"MATCH (u:DAGNode {{name: {_cypher_str(u)}}}), (v:DAGNode {{name: {_cypher_str(v)}}})\n"
            f"MERGE (u)-[:TRANSITIONS_TO {{slice: 't-1_to_t'}}]->(v);"
        )

    # 4. Official 3848/QD-BYT PDF Guideline Chunks (:Guideline) + (:GUIDES) edges
    n_guide_edges = 0
    for doc in corpus.documents:
        # Clean short display name for Neo4j Browser node caption
        short_label = doc.reference_id
        stmts.append(
            f"MERGE (g:Guideline {{doc_id: {_cypher_str(doc.doc_id)}}})\n"
            f"SET g.name = {_cypher_str(short_label)},\n"
            f"    g.reference_id = {_cypher_str(doc.reference_id)},\n"
            f"    g.title = {_cypher_str(doc.title)},\n"
            f"    g.source = {_cypher_str(doc.source)},\n"
            f"    g.content = {_cypher_str(doc.content)},\n"
            f"    g.supporting_signals = {_cypher_list(list(doc.supporting_signals))},\n"
            f"    g.contradicting_signals = {_cypher_list(list(doc.contradicting_signals))};"
        )
        for node_name in doc.nodes:
            n_guide_edges += 1
            stmts.append(
                f"MATCH (g:Guideline {{doc_id: {_cypher_str(doc.doc_id)}}}), "
                f"(n:DAGNode {{name: {_cypher_str(node_name)}}})\n"
                f"MERGE (g)-[:GUIDES]->(n);"
            )

    # 5. Export real 2025 patient longitudinal snapshots (PT_04ca3d963e Days 5,7,9 & PT_1d7b040aef Day 15)
    n_patient_days = 0
    try:
        train_df, _, test_df = plugin.load_real_splits()
        disc = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)
        learned_dbn = plugin.build_base_dbn().fit_parameters(
            train_df, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
        )
        pipe = CAGDBNPipeline(
            domain_name=plugin.name,
            dbn=learned_dbn,
            retriever=PathGuidedRetriever(corpus, tag_boost=cfg.rag.tag_boost),
            ollama=OllamaClient(cfg.ollama),
            config=cfg,
        )
        seqs = plugin.df_to_sequences(test_df, disc)

        demo_targets = {
            "PT_04ca3d963e": {5, 7, 9},
            "PT_1d7b040aef": {15},
        }
        for eid, days in demo_targets.items():
            if eid not in seqs:
                continue
            pipe.reset_entity(eid)
            prev_case_id = None
            for ctx, gt in zip(seqs[eid]["contexts"], seqs[eid]["targets"]):
                tr = pipe.process_step(ctx, verbalize=False)
                if ctx.t not in days:
                    continue
                n_patient_days += 1
                case_id = f"{eid}_D{ctx.t}"
                top_path = tr.top_k_paths[0] if tr.top_k_paths else None
                top_path_str = " -> ".join(top_path.nodes) if top_path else "None"
                top_prob = round(float(top_path.joint_posterior_prob), 4) if top_path else 0.0
                obs_summary = "; ".join(f"{k}={v}" for k, v in ctx.observations.items())
                meta_summary = "; ".join(f"{k}={v}" for k, v in ctx.context_meta.items())

                stmts.append(
                    f"MERGE (p:PatientDay {{case_id: {_cypher_str(case_id)}}})\n"
                    f"SET p.name = {_cypher_str(case_id)},\n"
                    f"    p.entity_id = {_cypher_str(eid)},\n"
                    f"    p.day = {int(ctx.t)},\n"
                    f"    p.ground_truth = {_cypher_str(gt)},\n"
                    f"    p.gamma_t = {float(tr.gamma_t)},\n"
                    f"    p.kl_divergence = {float(tr.kl_divergence)},\n"
                    f"    p.top1_path = {_cypher_str(top_path_str)},\n"
                    f"    p.top1_prob = {top_prob},\n"
                    f"    p.observations = {_cypher_str(obs_summary)},\n"
                    f"    p.context_meta = {_cypher_str(meta_summary)};"
                )
                if prev_case_id is not None:
                    stmts.append(
                        f"MATCH (p1:PatientDay {{case_id: {_cypher_str(prev_case_id)}}}), "
                        f"(p2:PatientDay {{case_id: {_cypher_str(case_id)}}})\n"
                        f"MERGE (p1)-[:NEXT_DAY]->(p2);"
                    )
                prev_case_id = case_id

                # Link PatientDay -> Top-1 active causal root
                if top_path and top_path.nodes:
                    root_node = top_path.nodes[0]
                    stmts.append(
                        f"MATCH (p:PatientDay {{case_id: {_cypher_str(case_id)}}}), "
                        f"(r:DAGNode {{name: {_cypher_str(root_node)}}})\n"
                        f"MERGE (p)-[:TOP1_CAUSE {{prob: {top_prob}, score: {round(top_path.length_normalized_log_score, 4)}}}]->(r);"
                    )

                # Link PatientDay -> Retrieved 3848/QD-BYT Guidelines with Support / Contradict / Unknown
                for rank_idx, ev in enumerate(tr.evidence[:3], start=1):
                    rel_type = {
                        "Support": "SUPPORTS_GUIDELINE",
                        "Contradict": "CONTRADICTS_GUIDELINE",
                    }.get(ev.verdict, "UNKNOWN_GUIDELINE")
                    stmts.append(
                        f"MATCH (p:PatientDay {{case_id: {_cypher_str(case_id)}}}), "
                        f"(g:Guideline {{doc_id: {_cypher_str(ev.doc_id)}}})\n"
                        f"MERGE (p)-[:{rel_type} {{rank: {rank_idx}, verdict: {_cypher_str(ev.verdict)}, "
                        f"score: {round(ev.retrieval_score, 2)}, reason: {_cypher_str(ev.verdict_reason)}}}]->(g);"
                    )
    except Exception as exc:
        print(f"[Warning] Skipped real-patient demo snapshots: {exc}")

    stats = {
        "dag_nodes": len(base_dbn.nodes),
        "intra_edges": len(base_dbn.intra_edges),
        "inter_edges": len(base_dbn.inter_edges),
        "guideline_docs": len(corpus.documents),
        "guide_edges": n_guide_edges,
        "patient_day_demos": n_patient_days,
        "total_statements": len(stmts),
    }
    return stmts, stats


DEMO_QUERIES = """// ============================================================================
// CAG-DBN + PHÁC ĐỒ BỘ Y TẾ 3848/QĐ-BYT (2026) — CÁC CÂU TRUY VẤN DEMO NEO4J
// ============================================================================

// 1. Xem toàn bộ 15 nút đồ thị nhân quả 2T-DBN (cả cạnh trong ngày & cạnh chuyển pha t-1 -> t)
MATCH (n:DAGNode)-[r:CAUSES|TRANSITIONS_TO]->(m:DAGNode)
RETURN n, r, m;

// 2. Xem riêng cấu trúc Collider "Sốc Dengue vs. Quá tải dịch" nối thẳng tới phác đồ 3848/QĐ-BYT
MATCH (c:DAGNode)-[r1:CAUSES|TRANSITIONS_TO*1..2]-(e:Observation {name: 'Effusion_Resp_Distress'})
OPTIONAL MATCH (g:Guideline)-[r2:GUIDES]->(c)
RETURN c, r1, e, g, r2;

// 3. Demo trực quan bệnh nhân thật PT_04ca3d963e (Ngày 5 Support -> Ngày 7 Contradict -> Ngày 9 Xuất viện)
MATCH (p:PatientDay {entity_id: 'PT_04ca3d963e'})-[r]-(target)
RETURN p, r, target;

// 4. Demo bệnh nhân thật PT_1d7b040aef (Ngày 15: Quá tải dịch -> kéo đúng Mục 4.3 Tr. 33-34)
MATCH (p:PatientDay {case_id: 'PT_1d7b040aef_D15'})-[r]-(target)
RETURN p, r, target;

// 5. Xem toàn bộ 47 đoạn phác đồ 3848/QĐ-BYT đang gắn với 4 nguyên nhân gốc
MATCH (g:Guideline)-[r:GUIDES]->(root:CausalRoot)
RETURN g, r, root;
"""


def build_single_statement_cypher(med_dir: str = "MEDdataset") -> str:
    """Build ONE single valid Cypher statement (no semicolons) for Neo4j Aura Query / Browser v5+."""
    cfg = load_config()
    plugin = MedDenguePlugin(med_dir=med_dir)
    base_dbn = plugin.build_base_dbn()
    corpus = plugin.build_evidence_corpus()

    lines: List[str] = []
    node_var: Dict[str, str] = {}
    doc_var: Dict[str, str] = {}

    # 1. DAG Nodes
    for i, nspec in enumerate(base_dbn.nodes.values()):
        v = f"n{i}"
        node_var[nspec.name] = v
        role_label = ROLE_TO_LABEL[nspec.role]
        lines.append(
            f"MERGE ({v}:DAGNode:{role_label} {{name: {_cypher_str(nspec.name)}}}) "
            f"SET {v}.role = {_cypher_str(nspec.role.value)}, "
            f"{v}.states = {_cypher_list(list(nspec.states))}, "
            f"{v}.active_states = {_cypher_list(list(nspec.active_states))}"
        )

    # 2. Guideline Nodes (47 chunks from 3848/QD-BYT PDF)
    for i, doc in enumerate(corpus.documents):
        v = f"g{i}"
        doc_var[doc.doc_id] = v
        lines.append(
            f"MERGE ({v}:Guideline {{doc_id: {_cypher_str(doc.doc_id)}}}) "
            f"SET {v}.name = {_cypher_str(doc.reference_id)}, "
            f"{v}.reference_id = {_cypher_str(doc.reference_id)}, "
            f"{v}.title = {_cypher_str(doc.title)}, "
            f"{v}.source = {_cypher_str(doc.source)}, "
            f"{v}.content = {_cypher_str(doc.content)}, "
            f"{v}.supporting_signals = {_cypher_list(list(doc.supporting_signals))}, "
            f"{v}.contradicting_signals = {_cypher_list(list(doc.contradicting_signals))}"
        )

    # 3. Intra-slice & Inter-slice DAG edges
    for u, v in base_dbn.intra_edges:
        lines.append(f"MERGE ({node_var[u]})-[:CAUSES {{slice: 'intra'}}]->({node_var[v]})")
    for u, v in base_dbn.inter_edges:
        lines.append(f"MERGE ({node_var[u]})-[:TRANSITIONS_TO {{slice: 't-1_to_t'}}]->({node_var[v]})")

    # 4. Guideline -> DAGNode edges
    for doc in corpus.documents:
        gv = doc_var[doc.doc_id]
        for node_name in doc.nodes:
            if node_name in node_var:
                lines.append(f"MERGE ({gv})-[:GUIDES]->({node_var[node_name]})")

    # 5. Real 2025 PatientDay demo nodes & edges
    try:
        train_df, _, test_df = plugin.load_real_splits()
        disc = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)
        learned_dbn = plugin.build_base_dbn().fit_parameters(
            train_df, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
        )
        pipe = CAGDBNPipeline(
            domain_name=plugin.name,
            dbn=learned_dbn,
            retriever=PathGuidedRetriever(corpus, tag_boost=cfg.rag.tag_boost),
            ollama=OllamaClient(cfg.ollama),
            config=cfg,
        )
        seqs = plugin.df_to_sequences(test_df, disc)
        demo_targets = {"PT_04ca3d963e": {5, 7, 9}, "PT_1d7b040aef": {15}}

        p_idx = 0
        for eid, days in demo_targets.items():
            if eid not in seqs:
                continue
            pipe.reset_entity(eid)
            prev_pvar = None
            for ctx, gt in zip(seqs[eid]["contexts"], seqs[eid]["targets"]):
                tr = pipe.process_step(ctx, verbalize=False)
                if ctx.t not in days:
                    continue
                pv = f"p{p_idx}"
                p_idx += 1
                case_id = f"{eid}_D{ctx.t}"
                top_path = tr.top_k_paths[0] if tr.top_k_paths else None
                top_path_str = " -> ".join(top_path.nodes) if top_path else "None"
                top_prob = round(float(top_path.joint_posterior_prob), 4) if top_path else 0.0
                obs_summary = "; ".join(f"{k}={v}" for k, v in ctx.observations.items())
                meta_summary = "; ".join(f"{k}={v}" for k, v in ctx.context_meta.items())

                lines.append(
                    f"MERGE ({pv}:PatientDay {{case_id: {_cypher_str(case_id)}}}) "
                    f"SET {pv}.name = {_cypher_str(case_id)}, "
                    f"{pv}.entity_id = {_cypher_str(eid)}, "
                    f"{pv}.day = {int(ctx.t)}, "
                    f"{pv}.ground_truth = {_cypher_str(gt)}, "
                    f"{pv}.gamma_t = {float(tr.gamma_t)}, "
                    f"{pv}.kl_divergence = {float(tr.kl_divergence)}, "
                    f"{pv}.top1_path = {_cypher_str(top_path_str)}, "
                    f"{pv}.top1_prob = {top_prob}, "
                    f"{pv}.observations = {_cypher_str(obs_summary)}, "
                    f"{pv}.context_meta = {_cypher_str(meta_summary)}"
                )
                if prev_pvar is not None:
                    lines.append(f"MERGE ({prev_pvar})-[:NEXT_DAY]->({pv})")
                prev_pvar = pv

                if top_path and top_path.nodes and top_path.nodes[0] in node_var:
                    rv = node_var[top_path.nodes[0]]
                    lines.append(
                        f"MERGE ({pv})-[:TOP1_CAUSE {{prob: {top_prob}, "
                        f"score: {round(top_path.length_normalized_log_score, 4)}}}]->({rv})"
                    )
                for rank_idx, ev in enumerate(tr.evidence[:3], start=1):
                    if ev.doc_id not in doc_var:
                        continue
                    rel_type = {
                        "Support": "SUPPORTS_GUIDELINE",
                        "Contradict": "CONTRADICTS_GUIDELINE",
                    }.get(ev.verdict, "UNKNOWN_GUIDELINE")
                    lines.append(
                        f"MERGE ({pv})-[:{rel_type} {{rank: {rank_idx}, verdict: {_cypher_str(ev.verdict)}, "
                        f"score: {round(ev.retrieval_score, 2)}, reason: {_cypher_str(ev.verdict_reason)}}}]->({doc_var[ev.doc_id]})"
                    )
    except Exception as exc:
        print(f"[Warning] Skipped patient snapshots in single-statement export: {exc}")

    lines.append("RETURN 'CAG-DBN + BYT 3848/2026 loaded successfully!' AS status;")
    return "\n".join(lines) + "\n"


def push_to_neo4j(stmts: List[str], uri: str, user: str, password: str, database: str = "neo4j") -> None:
    try:
        from neo4j import GraphDatabase
    except ImportError as exc:
        raise RuntimeError(
            "Chưa cài gói Python 'neo4j'. Chạy: pip install neo4j"
        ) from exc

    with GraphDatabase.driver(uri, auth=(user, password)) as driver:
        driver.verify_connectivity()
        with driver.session(database=database) as session:
            for stmt in stmts:
                session.run(stmt.rstrip(";"))
    print(f"Pushed {len(stmts)} Cypher statements cleanly to {uri} (database={database}).")


def main() -> None:
    parser = argparse.ArgumentParser(description="Export CAG-DBN DAG & BYT 3848/2026 PDF guidelines to Neo4j.")
    parser.add_argument("--med-dir", default="MEDdataset", help="Path to MEDdataset folder.")
    parser.add_argument("--out-dir", default="outputs/neo4j", help="Output folder for .cypher files.")
    parser.add_argument("--clear", action="store_true", help="Prepend MATCH (n) DETACH DELETE n; before load.")
    parser.add_argument("--push", action="store_true", help="Push directly to a running Neo4j server via Bolt.")
    parser.add_argument("--uri", default=os.getenv("NEO4J_URI", "bolt://localhost:7687"))
    parser.add_argument("--user", default=os.getenv("NEO4J_USER", "neo4j"))
    parser.add_argument("--password", default=os.getenv("NEO4J_PASSWORD", ""))
    parser.add_argument("--database", default=os.getenv("NEO4J_DATABASE", "neo4j"))
    args = parser.parse_args()

    stmts, stats = build_cypher_statements(med_dir=args.med_dir, clear_first=args.clear)

    out_dir = Path(args.out_dir)
    out_dir.mkdir(parents=True, exist_ok=True)
    cypher_file = out_dir / "med_dengue_byt3848.cypher"
    single_file = out_dir / "med_dengue_byt3848_single_query.cypher"
    queries_file = out_dir / "demo_queries.cypher"

    cypher_file.write_text("\n\n".join(stmts) + "\n", encoding="utf-8")
    single_file.write_text(build_single_statement_cypher(med_dir=args.med_dir), encoding="utf-8")
    queries_file.write_text(DEMO_QUERIES.strip() + "\n", encoding="utf-8")

    print("Exported Neo4j Cypher files successfully:")
    print(f"  - Multi-stmt  : {cypher_file.resolve()}")
    print(f"  - Single-stmt : {single_file.resolve()}  (paste directly into Neo4j Browser / Aura Query!)")
    print(f"  - Demo queries: {queries_file.resolve()}")
    print(f"  - Graph stats : {stats}")

    if args.push:
        if not args.password:
            raise ValueError("Missing Neo4j password. Pass --password <pwd> or set NEO4J_PASSWORD env var.")
        push_to_neo4j(stmts, uri=args.uri, user=args.user, password=args.password, database=args.database)


if __name__ == "__main__":
    main()
