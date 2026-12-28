"""Neo4j Persistent Knowledge Graph + Semantic Bridge + Native Vector ANN Retriever.

Upgrades CAG-DBN's Neo4j Primary Knowledge Store with ClinHGAT-RAG's proven graph & vector patterns:
1. Auto-reconnecting Bolt driver (`_run_cypher`) resilient to idle/dropped cloud sessions.
2. Multi-Entity 3-Tier Semantic Bridge in Neo4j:
     (:Symptom {uid, name, embedding}) -[:MAPS_TO]-> (:Concept) -[:ALIGNS_WITH]-> (:DAGNode)
     (:LabTest {uid, name})            -[:MAPS_TO]-> (:Concept) -[:ALIGNS_WITH]-> (:DAGNode)
   Crucially keeping numeric/directional `:LabTest` thresholds separate from free-text
   `:Symptom` embeddings so `AST/ALT >= 400` vs `>= 1000` or `HCT rising` vs `falling` never blur.
3. Dual Neo4j Native Vector Indexes (`cadbn_guideline_vec_idx` on `:Guideline` and
   `cadbn_symptom_vec_idx` on `:Symptom`) queried via Neo4j's native HNSW ANN procedure
   `CALL db.index.vector.queryNodes(...)` with seamless fallback for older Neo4j versions.
"""

from __future__ import annotations

import hashlib
from typing import Any, Dict, List, Optional, Sequence, Set, Tuple

from cadbn.config import Neo4jConfig
from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.schema import (
    EvidenceItem,
    ExplainingAwayEvent,
    NodeRole,
    ReasoningPath,
    StructuredContext,
)
from cadbn.rag.auto_kg_extractor import AutoKGExtractor, HybridDenseEmbedder
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


ROLE_TO_NEO_LABEL: Dict[NodeRole, str] = {
    NodeRole.CONTEXT: "Context",
    NodeRole.LATENT_ROOT: "CausalRoot",
    NodeRole.LATENT_MID: "CausalMid",
    NodeRole.LATENT_TARGET: "TargetState",
    NodeRole.OBSERVED: "Observation",
}


def _short_uid(domain: str, kind: str, name: str) -> str:
    h = hashlib.sha1(f"{domain}::{kind}::{name}".encode("utf-8")).hexdigest()[:14]
    return f"{domain}::{kind}::{h}"


class Neo4jKnowledgeStore:
    """Manages Neo4j constraints, Dual Vector Indexes, Semantic Bridge KG, and resilient Bolt execution."""

    def __init__(self, config: Neo4jConfig) -> None:
        self.config = config
        try:
            from neo4j import GraphDatabase
        except ImportError as exc:
            raise RuntimeError("Missing 'neo4j' Python driver. Install via: pip install neo4j") from exc

        if not config.password:
            raise ValueError(
                "Neo4j password is empty. Set NEO4J_PASSWORD environment variable or pass --password."
            )
        self._graph_db_cls = GraphDatabase
        self._driver = self._graph_db_cls.driver(config.uri, auth=(config.user, config.password))
        try:
            self._driver.verify_connectivity()
        except Exception as exc:
            self._driver.close()
            raise ConnectionError(
                f"Cannot reach Neo4j at '{config.uri}'. Ensure your Neo4j Desktop DBMS / Docker container "
                "is running on that Bolt port (or pass --uri neo4j+s://<ID>.databases.neo4j.io for AuraDB)."
            ) from exc

    def _reconnect(self) -> None:
        try:
            self._driver.close()
        except Exception:
            pass
        self._driver = self._graph_db_cls.driver(
            self.config.uri, auth=(self.config.user, self.config.password)
        )

    def run_cypher(self, query: str, **params: Any) -> List[Dict[str, Any]]:
        """Execute Cypher with automatic Bolt driver reconnection on stale/dropped sessions."""
        try:
            with self._driver.session(database=self.config.database) as session:
                return [dict(rec) for rec in session.run(query, **params)]
        except Exception:
            self._reconnect()
            with self._driver.session(database=self.config.database) as session:
                return [dict(rec) for rec in session.run(query, **params)]

    def close(self) -> None:
        if self._driver is not None:
            self._driver.close()

    def __enter__(self) -> "Neo4jKnowledgeStore":
        return self

    def __exit__(self, exc_type: Any, exc: Any, tb: Any) -> None:
        self.close()

    def init_schema(self, vector_dim: int = 128, reset_vector_indexes: bool = False) -> None:
        """Create uniqueness constraints and Dual Native Cosine Vector Indexes (`Guideline` + `Symptom`)."""
        ddl_statements = [
            "CREATE CONSTRAINT cadbn_dag_uid IF NOT EXISTS FOR (n:DAGNode) REQUIRE n.uid IS UNIQUE",
            "CREATE CONSTRAINT cadbn_guide_uid IF NOT EXISTS FOR (g:Guideline) REQUIRE g.uid IS UNIQUE",
            "CREATE CONSTRAINT cadbn_sig_uid IF NOT EXISTS FOR (s:SignalCondition) REQUIRE s.uid IS UNIQUE",
            "CREATE CONSTRAINT cadbn_concept_uid IF NOT EXISTS FOR (c:Concept) REQUIRE c.uid IS UNIQUE",
            "CREATE CONSTRAINT cadbn_symptom_uid IF NOT EXISTS FOR (sy:Symptom) REQUIRE sy.uid IS UNIQUE",
            "CREATE CONSTRAINT cadbn_labtest_uid IF NOT EXISTS FOR (lt:LabTest) REQUIRE lt.uid IS UNIQUE",
        ]
        for stmt in ddl_statements:
            self.run_cypher(stmt)

        if reset_vector_indexes:
            for idx_name in ("cadbn_guideline_vec_idx", "cadbn_symptom_vec_idx"):
                try:
                    self.run_cypher(f"DROP INDEX {idx_name} IF EXISTS")
                except Exception:
                    pass

        for idx_name, lbl in (
            ("cadbn_guideline_vec_idx", "Guideline"),
            ("cadbn_symptom_vec_idx", "Symptom"),
        ):
            try:
                self.run_cypher(
                    f"CREATE VECTOR INDEX {idx_name} IF NOT EXISTS "
                    f"FOR (x:{lbl}) ON (x.embedding) "
                    "OPTIONS {indexConfig: {`vector.dimensions`: "
                    f"{int(vector_dim)}, `vector.similarity_function`: 'cosine'}}"
                )
            except Exception:
                pass

    def domain_doc_count(self, domain: str) -> int:
        rows = self.run_cypher(
            "MATCH (g:Guideline {domain: $domain}) RETURN count(g) AS cnt",
            domain=domain,
        )
        return int(rows[0]["cnt"]) if rows else 0

    def load_domain_corpus_from_neo4j(self, domain: str) -> EvidenceCorpus:
        """Fetch stored guidelines, semantic bridge entities, and embeddings from Neo4j."""
        cypher = """
        MATCH (g:Guideline {domain: $domain})
        OPTIONAL MATCH (g)-[:GUIDES]->(n:DAGNode {domain: $domain})
        OPTIONAL MATCH (g)-[ge:GUIDES_EDGE]->(:DAGNode {domain: $domain})
        OPTIONAL MATCH (g)-[:REQUIRES_SIGNAL]->(ss:SignalCondition {domain: $domain})
        OPTIONAL MATCH (g)-[:CONTRADICTED_BY_SIGNAL]->(cs:SignalCondition {domain: $domain})
        OPTIONAL MATCH (g)-[:COVERS_CONCEPT]->(c:Concept {domain: $domain})
        OPTIONAL MATCH (g)-[:HAS_SYMPTOM]->(sy:Symptom {domain: $domain})
        OPTIONAL MATCH (g)-[:HAS_LAB_CRITERION]->(lt:LabTest {domain: $domain})
        RETURN g.doc_id AS doc_id,
               g.title AS title,
               g.source AS source,
               g.reference_id AS reference_id,
               g.content AS content,
               g.page_start AS page_start,
               g.page_end AS page_end,
               g.chunk_type AS chunk_type,
               g.phase AS phase,
               g.severity AS severity,
               g.treatments AS treatments,
               g.contraindications AS contraindications,
               g.embedding AS embedding,
               collect(DISTINCT n.name) AS nodes,
               collect(DISTINCT ge.edge) AS edges,
               collect(DISTINCT ss.pattern) AS supporting_signals,
               collect(DISTINCT cs.pattern) AS contradicting_signals,
               collect(DISTINCT c.name) AS concepts,
               collect(DISTINCT sy.name) AS clinical_signs,
               collect(DISTINCT lt.name) AS lab_tests
        ORDER BY g.doc_id
        """
        docs: List[EvidenceDocument] = []
        for row in self.run_cypher(cypher, domain=domain):
            docs.append(
                EvidenceDocument(
                    doc_id=row["doc_id"],
                    title=row["title"] or "",
                    source=row["source"] or "",
                    reference_id=row["reference_id"] or "",
                    content=row["content"] or "",
                    page_start=row["page_start"],
                    page_end=row["page_end"],
                    chunk_type=row["chunk_type"] or "narrative",
                    phase=row["phase"] or "",
                    severity=row["severity"] or "",
                    treatments=list(row["treatments"] or []),
                    contraindications=list(row["contraindications"] or []),
                    embedding=list(row["embedding"] or []),
                    nodes=[x for x in (row["nodes"] or []) if x],
                    edges=[x for x in (row["edges"] or []) if x],
                    supporting_signals=[x for x in (row["supporting_signals"] or []) if x],
                    contradicting_signals=[x for x in (row["contradicting_signals"] or []) if x],
                    concepts=[x for x in (row["concepts"] or []) if x],
                    clinical_signs=[x for x in (row["clinical_signs"] or []) if x],
                    lab_tests=[x for x in (row["lab_tests"] or []) if x],
                )
            )
        return EvidenceCorpus(docs)

    def ingest_domain_knowledge(
        self,
        domain: str,
        dbn: TwoSliceDBN,
        corpus: EvidenceCorpus,
        embedder: Optional[HybridDenseEmbedder] = None,
        clear_domain: bool = True,
    ) -> Dict[str, int]:
        """Batch-upload 2T-DBN DAG, 3-Tier Semantic Bridge (`Symptom`/`LabTest` -> `Concept` -> `DAGNode`),
        Canonical Scenario Cards + Narrative Guidelines, Signal Conditions, and Vector Indexes into Neo4j.
        """
        vec_dim = (
            len(corpus.documents[0].embedding)
            if (corpus.documents and corpus.documents[0].embedding)
            else self.config.vector_dim
        )
        self.init_schema(vector_dim=vec_dim, reset_vector_indexes=clear_domain)

        if clear_domain:
            self.run_cypher("MATCH (n {domain: $domain}) DETACH DELETE n", domain=domain)

        # 1. Batch upsert (:DAGNode) grouped by role label
        for role, neo_lbl in ROLE_TO_NEO_LABEL.items():
            batch = [
                {
                    "uid": f"{domain}::{sp.name}",
                    "domain": domain,
                    "name": sp.name,
                    "role": sp.role.value,
                    "description": sp.description,
                    "states": list(sp.states),
                    "active_states": list(sp.active_states),
                }
                for sp in dbn.nodes.values()
                if sp.role == role
            ]
            if batch:
                self.run_cypher(
                    f"""
                    UNWIND $rows AS r
                    MERGE (n:DAGNode:{neo_lbl} {{uid: r.uid}})
                    SET n.domain = r.domain,
                        n.name = r.name,
                        n.role = r.role,
                        n.description = r.description,
                        n.states = r.states,
                        n.active_states = r.active_states
                    """,
                    rows=batch,
                )

        # 2. Batch upsert intra-slice (:CAUSES) and inter-slice (:TRANSITIONS_TO) edges
        intra_rows = [
            {"u_uid": f"{domain}::{u}", "v_uid": f"{domain}::{v}"} for u, v in dbn.intra_edges
        ]
        if intra_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (u:DAGNode {uid: r.u_uid}), (v:DAGNode {uid: r.v_uid})
                MERGE (u)-[:CAUSES {slice: 'intra'}]->(v)
                """,
                rows=intra_rows,
            )

        inter_rows = [
            {"u_uid": f"{domain}::{u}", "v_uid": f"{domain}::{v}"} for u, v in dbn.inter_edges
        ]
        if inter_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (u:DAGNode {uid: r.u_uid}), (v:DAGNode {uid: r.v_uid})
                MERGE (u)-[:TRANSITIONS_TO {slice: 't-1_to_t'}]->(v)
                """,
                rows=inter_rows,
            )

        # 3. Build 3-Tier Semantic Bridge (:Symptom & :LabTest -> :Concept -> :DAGNode)
        helper_ext = AutoKGExtractor(dbn=dbn, mode="semantic", vector_dim=vec_dim)
        concept_rows = [
            {
                "c_uid": _short_uid(domain, "concept", cname),
                "domain": domain,
                "name": cname,
                "n_uid": f"{domain}::{n_name}",
            }
            for cname, n_name in helper_ext.concept_to_node.items()
        ]
        if concept_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MERGE (c:Concept {uid: r.c_uid})
                SET c.domain = r.domain, c.name = r.name
                WITH c, r
                MATCH (n:DAGNode {uid: r.n_uid})
                MERGE (c)-[:ALIGNS_WITH]->(n)
                """,
                rows=concept_rows,
            )

        # Collect unique (:Symptom) [embedded!] and (:LabTest) [exact threshold, NOT free-text blurred!]
        unique_symptoms = sorted({s for d in corpus.documents for s in d.clinical_signs if s})
        symptom_vecs: Dict[str, List[float]] = {}
        if unique_symptoms and embedder is not None:
            enc = embedder.encode_texts(unique_symptoms)
            for s_txt, vec in zip(unique_symptoms, enc):
                symptom_vecs[s_txt] = vec

        sym_rows = []
        for s_txt in unique_symptoms:
            mapped_c = helper_ext.map_term_to_concept(s_txt, is_lab=False)
            sym_rows.append(
                {
                    "sy_uid": _short_uid(domain, "sym", s_txt),
                    "domain": domain,
                    "name": s_txt,
                    "embedding": symptom_vecs.get(s_txt, []),
                    "c_uid": _short_uid(domain, "concept", mapped_c) if mapped_c else None,
                }
            )
        if sym_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MERGE (sy:Symptom {uid: r.sy_uid})
                SET sy.domain = r.domain,
                    sy.name = r.name,
                    sy.embedding = CASE WHEN size(r.embedding) > 0 THEN r.embedding ELSE sy.embedding END
                FOREACH (_ IN CASE WHEN r.c_uid IS NOT NULL THEN [1] ELSE [] END |
                    MERGE (c:Concept {uid: r.c_uid})
                    MERGE (sy)-[:MAPS_TO]->(c)
                )
                """,
                rows=sym_rows,
            )

        unique_labs = sorted({l for d in corpus.documents for l in d.lab_tests if l})
        lab_rows = []
        for l_txt in unique_labs:
            mapped_c = helper_ext.map_term_to_concept(l_txt, is_lab=True)
            lab_rows.append(
                {
                    "lt_uid": _short_uid(domain, "lab", l_txt),
                    "domain": domain,
                    "name": l_txt,
                    "c_uid": _short_uid(domain, "concept", mapped_c) if mapped_c else None,
                }
            )
        if lab_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MERGE (lt:LabTest {uid: r.lt_uid})
                SET lt.domain = r.domain, lt.name = r.name
                FOREACH (_ IN CASE WHEN r.c_uid IS NOT NULL THEN [1] ELSE [] END |
                    MERGE (c:Concept {uid: r.c_uid})
                    MERGE (lt)-[:MAPS_TO]->(c)
                )
                """,
                rows=lab_rows,
            )

        # 4. Batch upsert (:Guideline) nodes (narrative + sliding_window + canonical_card) with dense embeddings
        guide_rows = [
            {
                "uid": f"{domain}::{d.doc_id}",
                "domain": domain,
                "doc_id": d.doc_id,
                "name": d.reference_id or d.doc_id,
                "title": d.title,
                "source": d.source,
                "reference_id": d.reference_id,
                "content": d.content,
                "page_start": d.page_start,
                "page_end": d.page_end,
                "chunk_type": d.chunk_type,
                "phase": d.phase,
                "severity": d.severity,
                "treatments": list(d.treatments),
                "contraindications": list(d.contraindications),
                "embedding": list(d.embedding),
            }
            for d in corpus.documents
        ]
        if guide_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MERGE (g:Guideline {uid: r.uid})
                SET g.domain = r.domain,
                    g.doc_id = r.doc_id,
                    g.name = r.name,
                    g.title = r.title,
                    g.source = r.source,
                    g.reference_id = r.reference_id,
                    g.content = r.content,
                    g.page_start = r.page_start,
                    g.page_end = r.page_end,
                    g.chunk_type = r.chunk_type,
                    g.phase = r.phase,
                    g.severity = r.severity,
                    g.treatments = r.treatments,
                    g.contraindications = r.contraindications,
                    g.embedding = r.embedding
                """,
                rows=guide_rows,
            )

        # 5. Connect (:Guideline) to (:DAGNode), (:Concept), (:Symptom), (:LabTest)
        g_node_rows = [
            {"g_uid": f"{domain}::{d.doc_id}", "n_uid": f"{domain}::{n}"}
            for d in corpus.documents
            for n in d.nodes
            if n in dbn.nodes
        ]
        if g_node_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (g:Guideline {uid: r.g_uid}), (n:DAGNode {uid: r.n_uid})
                MERGE (g)-[:GUIDES]->(n)
                """,
                rows=g_node_rows,
            )

        g_edge_rows = []
        for d in corpus.documents:
            for e_str in d.edges:
                if "->" in e_str:
                    src_n, _ = e_str.split("->", 1)
                    if src_n in dbn.nodes:
                        g_edge_rows.append(
                            {
                                "g_uid": f"{domain}::{d.doc_id}",
                                "n_uid": f"{domain}::{src_n}",
                                "edge": e_str,
                            }
                        )
        if g_edge_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (g:Guideline {uid: r.g_uid}), (n:DAGNode {uid: r.n_uid})
                MERGE (g)-[:GUIDES_EDGE {edge: r.edge}]->(n)
                """,
                rows=g_edge_rows,
            )

        g_concept_rows = [
            {"g_uid": f"{domain}::{d.doc_id}", "c_uid": _short_uid(domain, "concept", c)}
            for d in corpus.documents
            for c in d.concepts
            if c
        ]
        if g_concept_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (g:Guideline {uid: r.g_uid})
                MERGE (c:Concept {uid: r.c_uid})
                MERGE (g)-[:COVERS_CONCEPT]->(c)
                """,
                rows=g_concept_rows,
            )

        g_sym_rows = [
            {"g_uid": f"{domain}::{d.doc_id}", "sy_uid": _short_uid(domain, "sym", s)}
            for d in corpus.documents
            for s in d.clinical_signs
            if s
        ]
        if g_sym_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (g:Guideline {uid: r.g_uid}), (sy:Symptom {uid: r.sy_uid})
                MERGE (g)-[:HAS_SYMPTOM]->(sy)
                """,
                rows=g_sym_rows,
            )

        g_lab_rows = [
            {"g_uid": f"{domain}::{d.doc_id}", "lt_uid": _short_uid(domain, "lab", l)}
            for d in corpus.documents
            for l in d.lab_tests
            if l
        ]
        if g_lab_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MATCH (g:Guideline {uid: r.g_uid}), (lt:LabTest {uid: r.lt_uid})
                MERGE (g)-[:HAS_LAB_CRITERION]->(lt)
                """,
                rows=g_lab_rows,
            )

        # 6. Batch upsert (:SignalCondition) + [:REQUIRES_SIGNAL] / [:CONTRADICTED_BY_SIGNAL]
        sup_rows = [
            {
                "g_uid": f"{domain}::{d.doc_id}",
                "s_uid": f"{domain}::sig::{pat}",
                "domain": domain,
                "pattern": pat,
            }
            for d in corpus.documents
            for pat in d.supporting_signals
        ]
        if sup_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MERGE (s:SignalCondition {uid: r.s_uid})
                SET s.domain = r.domain, s.pattern = r.pattern
                WITH s, r
                MATCH (g:Guideline {uid: r.g_uid})
                MERGE (g)-[:REQUIRES_SIGNAL]->(s)
                """,
                rows=sup_rows,
            )

        con_rows = [
            {
                "g_uid": f"{domain}::{d.doc_id}",
                "s_uid": f"{domain}::sig::{pat}",
                "domain": domain,
                "pattern": pat,
            }
            for d in corpus.documents
            for pat in d.contradicting_signals
        ]
        if con_rows:
            self.run_cypher(
                """
                UNWIND $rows AS r
                MERGE (s:SignalCondition {uid: r.s_uid})
                SET s.domain = r.domain, s.pattern = r.pattern
                WITH s, r
                MATCH (g:Guideline {uid: r.g_uid})
                MERGE (g)-[:CONTRADICTED_BY_SIGNAL]->(s)
                """,
                rows=con_rows,
            )

        return {
            "dag_nodes": len(dbn.nodes),
            "intra_edges": len(dbn.intra_edges),
            "inter_edges": len(dbn.inter_edges),
            "concepts": len(concept_rows),
            "symptoms_embedded": len(sym_rows),
            "lab_thresholds_exact": len(lab_rows),
            "guidelines_total": len(corpus.documents),
            "canonical_cards": sum(1 for d in corpus.documents if d.chunk_type == "canonical_card"),
            "guide_node_links": len(g_node_rows),
            "signal_links": len(sup_rows) + len(con_rows),
        }


class Neo4jPathGuidedRetriever:
    """Live Neo4j Hybrid Graph + Native Vector Index (`db.index.vector.queryNodes`) Retriever for Step 6."""

    def __init__(
        self,
        store: Neo4jKnowledgeStore,
        domain: str,
        embedder: HybridDenseEmbedder,
        tag_boost: float = 2.0,
    ) -> None:
        self.store = store
        self.domain = domain
        self.embedder = embedder
        self.tag_boost = tag_boost
        self.corpus = store.load_domain_corpus_from_neo4j(domain)

    @staticmethod
    def _context_kv_set(context: StructuredContext) -> Set[str]:
        kvs = {f"{k}={v}" for k, v in context.observations.items()}
        kvs.update(f"{k}={v}" for k, v in context.context_meta.items())
        return kvs

    @staticmethod
    def _signal_matches(pattern: str, kvs: Set[str]) -> bool:
        return all(part.strip() in kvs for part in pattern.split("+"))

    def retrieve_for_paths(
        self,
        top_k_paths: Sequence[ReasoningPath],
        context: StructuredContext,
        explaining_away_events: Sequence[ExplainingAwayEvent] = (),
        top_k_docs: int = 3,
        min_path_prob: float = 0.15,
        target_probs: Optional[Dict[str, float]] = None,
        inactive_target_state: Optional[str] = None,
    ) -> List[EvidenceItem]:
        """Execute LIVE Native Neo4j Vector ANN (`db.index.vector.queryNodes`) + Multi-Dimensional Graph Traversal."""
        kvs = self._context_kv_set(context)
        path_nodes: Set[str] = set()
        path_edges: Set[str] = set()
        root_prob_map: Dict[str, float] = {}
        active_paths = [p for p in top_k_paths if p.joint_posterior_prob >= min_path_prob]
        if target_probs and inactive_target_state and inactive_target_state in target_probs:
            pred_st = max(target_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
            if pred_st == inactive_target_state:
                active_paths = []

        for p in top_k_paths:
            path_nodes.update(p.nodes)
            path_edges.update(f"{u}->{v}" for u, v in p.edges)
            if p.nodes:
                r = p.nodes[0]
                root_prob_map[r] = max(root_prob_map.get(r, 0.0), p.joint_posterior_prob)

        primary_nodes = sorted(active_paths[0].nodes) if active_paths else []
        primary_edges = [f"{u}->{v}" for u, v in active_paths[0].edges] if active_paths else []
        active_obs_nodes = sorted(context.observations.keys())

        query_parts = sorted(path_nodes) + sorted(path_edges)
        query_parts += [f"{k} {v}" for k, v in context.observations.items()]
        query_parts += [f"{k} {v}" for k, v in context.context_meta.items()]
        q_emb = self.embedder.embed_query(" ".join(query_parts))

        params = {
            "domain": self.domain,
            "q_emb": q_emb,
            "cand_k": max(80, int(top_k_docs) * 25),
            "path_nodes": sorted(path_nodes),
            "path_edges": sorted(path_edges),
            "primary_nodes": primary_nodes,
            "primary_edges": primary_edges,
            "active_obs_nodes": active_obs_nodes,
            "has_active": bool(active_paths),
            "tag_boost": float(self.tag_boost),
            "root_names": sorted(root_prob_map.keys()),
            "active_kvs": sorted(kvs),
            "top_k_docs": int(top_k_docs),
        }

        # Primary Query: Native Neo4j Vector Index ANN (`CALL db.index.vector.queryNodes`)
        # unioned with direct causal-graph neighbors + 3-tier Concept/LabTest/Symptom bridge coverage!
        cypher_native_ann = """
        CALL {
            CALL db.index.vector.queryNodes('cadbn_guideline_vec_idx', $cand_k, $q_emb)
            YIELD node AS g, score AS ann_score
            WHERE g.domain = $domain
            RETURN g, ann_score
            UNION
            MATCH (g:Guideline {domain: $domain})-[:GUIDES]->(n:DAGNode {domain: $domain})
            WHERE n.name IN $path_nodes OR NOT $has_active
            WITH DISTINCT g,
                 CASE
                   WHEN g.embedding IS NOT NULL AND size(g.embedding) = size($q_emb)
                   THEN (1.0 + reduce(dot = 0.0, i IN range(0, size($q_emb)-1) | dot + g.embedding[i] * $q_emb[i])) / 2.0
                   ELSE 0.5
                 END AS ann_score
            RETURN g, ann_score
        }
        WITH g, max(ann_score) AS vec_sim
        OPTIONAL MATCH (g)-[:GUIDES]->(n:DAGNode {domain: $domain})
        WITH g, vec_sim, collect(DISTINCT n.name) AS doc_nodes
        OPTIONAL MATCH (g)-[ge:GUIDES_EDGE]->(:DAGNode {domain: $domain})
        WITH g, vec_sim, doc_nodes, collect(DISTINCT ge.edge) AS doc_edges
        OPTIONAL MATCH (g)-[:COVERS_CONCEPT]->(c:Concept {domain: $domain})-[:ALIGNS_WITH]->(cn:DAGNode {domain: $domain})
        WHERE cn.name IN $primary_nodes OR cn.name IN $active_obs_nodes
        WITH g, vec_sim, doc_nodes, doc_edges, count(DISTINCT c) AS bridge_concept_hits
        OPTIONAL MATCH (g)-[:REQUIRES_SIGNAL]->(ss:SignalCondition {domain: $domain})
        WITH g, vec_sim, doc_nodes, doc_edges, bridge_concept_hits, collect(DISTINCT ss.pattern) AS sup_sigs
        OPTIONAL MATCH (g)-[:CONTRADICTED_BY_SIGNAL]->(cs:SignalCondition {domain: $domain})
        WITH g, vec_sim, doc_nodes, doc_edges, bridge_concept_hits, sup_sigs, collect(DISTINCT cs.pattern) AS con_sigs,
             [x IN doc_nodes WHERE x IN $path_nodes] AS m_nodes,
             [x IN doc_edges WHERE x IN $path_edges] AS m_edges,
             size([x IN doc_nodes WHERE x IN $primary_nodes]) AS p_node_hits,
             size([x IN doc_edges WHERE x IN $primary_edges]) AS p_edge_hits,
             size([s IN sup_sigs WHERE all(p IN split(s, '+') WHERE trim(p) IN $active_kvs)]) AS sig_hits,
             CASE WHEN g.chunk_type = 'canonical_card' THEN 0.25 ELSE 0.0 END AS card_bonus
        WITH g, doc_nodes, sup_sigs, con_sigs, vec_sim, m_nodes, m_edges,
             CASE
               WHEN $has_active
               THEN $tag_boost * (
                 1.0 * size(m_nodes) + 1.5 * size(m_edges) + 1.5 * p_node_hits + 2.5 * p_edge_hits
                 + 0.25 * bridge_concept_hits + 0.20 * sig_hits + (CASE WHEN p_node_hits > 0 THEN card_bonus ELSE 0.0 END)
               )
               ELSE $tag_boost * (
                 CASE WHEN size([x IN doc_nodes WHERE x IN $root_names]) = 0 THEN 2.5 ELSE 0.5 END * sig_hits
                 + 0.5 * size(m_nodes)
                 + (CASE WHEN size([x IN doc_nodes WHERE x IN $root_names]) = 0 THEN card_bonus ELSE 0.0 END)
               )
             END AS graph_bonus
        WITH g, doc_nodes, sup_sigs, con_sigs, m_nodes, m_edges, (vec_sim + graph_bonus) AS total_score
        ORDER BY total_score DESC, g.doc_id ASC
        LIMIT $top_k_docs
        RETURN g.doc_id AS doc_id,
               g.title AS title,
               g.source AS source,
               g.reference_id AS reference_id,
               g.content AS content,
               m_nodes,
               m_edges,
               sup_sigs,
               con_sigs,
               total_score
        """

        cypher_fallback_dot = """
        MATCH (g:Guideline {domain: $domain})
        OPTIONAL MATCH (g)-[:GUIDES]->(n:DAGNode {domain: $domain})
        WITH g, collect(DISTINCT n.name) AS doc_nodes
        OPTIONAL MATCH (g)-[ge:GUIDES_EDGE]->(:DAGNode {domain: $domain})
        WITH g, doc_nodes, collect(DISTINCT ge.edge) AS doc_edges
        OPTIONAL MATCH (g)-[:COVERS_CONCEPT]->(c:Concept {domain: $domain})-[:ALIGNS_WITH]->(cn:DAGNode {domain: $domain})
        WHERE cn.name IN $primary_nodes OR cn.name IN $active_obs_nodes
        WITH g, doc_nodes, doc_edges, count(DISTINCT c) AS bridge_concept_hits
        OPTIONAL MATCH (g)-[:REQUIRES_SIGNAL]->(ss:SignalCondition {domain: $domain})
        WITH g, doc_nodes, doc_edges, bridge_concept_hits, collect(DISTINCT ss.pattern) AS sup_sigs
        OPTIONAL MATCH (g)-[:CONTRADICTED_BY_SIGNAL]->(cs:SignalCondition {domain: $domain})
        WITH g, doc_nodes, doc_edges, bridge_concept_hits, sup_sigs, collect(DISTINCT cs.pattern) AS con_sigs,
             CASE
               WHEN g.embedding IS NOT NULL AND size(g.embedding) = size($q_emb)
               THEN reduce(dot = 0.0, i IN range(0, size($q_emb)-1) | dot + g.embedding[i] * $q_emb[i])
               ELSE 0.0
             END AS vec_sim,
             [x IN doc_nodes WHERE x IN $path_nodes] AS m_nodes,
             [x IN doc_edges WHERE x IN $path_edges] AS m_edges,
             size([x IN doc_nodes WHERE x IN $primary_nodes]) AS p_node_hits,
             size([x IN doc_edges WHERE x IN $primary_edges]) AS p_edge_hits,
             size([s IN sup_sigs WHERE all(p IN split(s, '+') WHERE trim(p) IN $active_kvs)]) AS sig_hits,
             CASE WHEN g.chunk_type = 'canonical_card' THEN 0.25 ELSE 0.0 END AS card_bonus
        WITH g, doc_nodes, sup_sigs, con_sigs, vec_sim, m_nodes, m_edges,
             CASE
               WHEN $has_active
               THEN $tag_boost * (
                 1.0 * size(m_nodes) + 1.5 * size(m_edges) + 1.5 * p_node_hits + 2.5 * p_edge_hits
                 + 0.25 * bridge_concept_hits + 0.20 * sig_hits + (CASE WHEN p_node_hits > 0 THEN card_bonus ELSE 0.0 END)
               )
               ELSE $tag_boost * (
                 CASE WHEN size([x IN doc_nodes WHERE x IN $root_names]) = 0 THEN 2.5 ELSE 0.5 END * sig_hits
                 + 0.5 * size(m_nodes)
                 + (CASE WHEN size([x IN doc_nodes WHERE x IN $root_names]) = 0 THEN card_bonus ELSE 0.0 END)
               )
             END AS graph_bonus
        WITH g, doc_nodes, sup_sigs, con_sigs, m_nodes, m_edges, (vec_sim + graph_bonus) AS total_score
        ORDER BY total_score DESC, g.doc_id ASC
        LIMIT $top_k_docs
        RETURN g.doc_id AS doc_id,
               g.title AS title,
               g.source AS source,
               g.reference_id AS reference_id,
               g.content AS content,
               m_nodes,
               m_edges,
               sup_sigs,
               con_sigs,
               total_score
        """

        try:
            rows = self.store.run_cypher(cypher_native_ann, **params)
        except Exception:
            rows = self.store.run_cypher(cypher_fallback_dot, **params)

        suppressed_causes = {e.suppressed_cause for e in explaining_away_events}
        items: List[EvidenceItem] = []

        for row in rows:
            m_nodes = sorted([x for x in (row["m_nodes"] or []) if x])
            m_edges = sorted([x for x in (row["m_edges"] or []) if x])
            sup_sigs = [x for x in (row["sup_sigs"] or []) if x]
            con_sigs = [x for x in (row["con_sigs"] or []) if x]

            verdict, reason = self._verify_row(
                kvs=kvs,
                m_nodes=m_nodes,
                m_edges=m_edges,
                sup_sigs=sup_sigs,
                con_sigs=con_sigs,
                suppressed_causes=suppressed_causes,
                root_prob_map=root_prob_map,
                min_path_prob=min_path_prob,
            )
            items.append(
                EvidenceItem(
                    doc_id=row["doc_id"],
                    title=row["title"] or "",
                    source=row["source"] or "",
                    reference_id=row["reference_id"] or "",
                    snippet=row["content"] or "",
                    matched_nodes=m_nodes,
                    matched_edges=m_edges,
                    retrieval_score=round(float(row["total_score"]), 6),
                    verdict=verdict,  # type: ignore[arg-type]
                    verdict_reason=reason,
                )
            )
        return items

    def _verify_row(
        self,
        kvs: Set[str],
        m_nodes: List[str],
        m_edges: List[str],
        sup_sigs: List[str],
        con_sigs: List[str],
        suppressed_causes: Set[str],
        root_prob_map: Dict[str, float],
        min_path_prob: float,
        dominance_prob: float = 0.45,
    ) -> Tuple[str, str]:
        matched_roots_all = [n for n in m_nodes if n in root_prob_map or n in suppressed_causes]
        matched_roots = [n for n in m_nodes if n in root_prob_map]
        max_root_p = max((root_prob_map[n] for n in matched_roots), default=0.0)
        matched_contra = [s for s in con_sigs if self._signal_matches(s, kvs)]
        is_suppressed_all = bool(matched_roots_all) and all(n in suppressed_causes for n in matched_roots_all)

        if (matched_contra or is_suppressed_all) and (not matched_roots or max_root_p < dominance_prob):
            if matched_contra:
                return ("Contradict", f"Neo4j signal confounder(s) active: {', '.join(matched_contra)}.")
            return (
                "Contradict",
                f"Cause(s) {sorted(set(matched_roots_all) & suppressed_causes)} suppressed by Explaining Away.",
            )
        if matched_roots and max_root_p < min_path_prob:
            return (
                "Unknown",
                f"Associated pathway(s) {matched_roots} inactive (posterior={max_root_p:.3f} < {min_path_prob:.2f}).",
            )
        caution = (
            f" (Note: active posterior={max_root_p:.2f} overrides confounder {', '.join(matched_contra)})"
            if matched_contra
            else ""
        )
        matched_sup = [s for s in sup_sigs if self._signal_matches(s, kvs)]
        if matched_sup and (m_nodes or m_edges):
            return (
                "Support",
                f"Neo4j graph match on {m_nodes or m_edges} + signals {', '.join(matched_sup)}{caution}.",
            )
        if m_edges or m_nodes:
            return ("Support", f"Neo4j graph match on active path entities: {m_edges or m_nodes}{caution}.")
        return ("Unknown", "No direct graph link in Neo4j to active causal path.")

    def retrieve_standard(
        self,
        context: StructuredContext,
        top_k_docs: int = 3,
    ) -> List[EvidenceItem]:
        """Baseline B2: Pure Native Neo4j Vector Index ANN (`db.index.vector.queryNodes`) without causal graph."""
        query = " ".join(
            [f"{k} {v}" for k, v in context.observations.items()]
            + [f"{k} {v}" for k, v in context.context_meta.items()]
        )
        q_emb = self.embedder.embed_query(query)

        cypher_ann = """
        CALL db.index.vector.queryNodes('cadbn_guideline_vec_idx', $cand_k, $q_emb)
        YIELD node AS g, score AS vec_sim
        WHERE g.domain = $domain
        RETURN g.doc_id AS doc_id,
               g.title AS title,
               g.source AS source,
               g.reference_id AS reference_id,
               g.content AS content,
               vec_sim
        ORDER BY vec_sim DESC, g.doc_id ASC
        LIMIT $top_k_docs
        """
        cypher_fallback = """
        MATCH (g:Guideline {domain: $domain})
        WITH g,
             CASE
               WHEN g.embedding IS NOT NULL AND size(g.embedding) = size($q_emb)
               THEN reduce(dot = 0.0, i IN range(0, size($q_emb)-1) | dot + g.embedding[i] * $q_emb[i])
               ELSE 0.0
             END AS vec_sim
        ORDER BY vec_sim DESC, g.doc_id ASC
        LIMIT $top_k_docs
        RETURN g.doc_id AS doc_id,
               g.title AS title,
               g.source AS source,
               g.reference_id AS reference_id,
               g.content AS content,
               vec_sim
        """
        try:
            rows = self.store.run_cypher(
                cypher_ann,
                domain=self.domain,
                q_emb=q_emb,
                cand_k=max(60, int(top_k_docs) * 20),
                top_k_docs=int(top_k_docs),
            )
        except Exception:
            rows = self.store.run_cypher(
                cypher_fallback, domain=self.domain, q_emb=q_emb, top_k_docs=int(top_k_docs)
            )

        items: List[EvidenceItem] = []
        for row in rows:
            items.append(
                EvidenceItem(
                    doc_id=row["doc_id"],
                    title=row["title"] or "",
                    source=row["source"] or "",
                    reference_id=row["reference_id"] or "",
                    snippet=row["content"] or "",
                    matched_nodes=[],
                    matched_edges=[],
                    retrieval_score=round(float(row["vec_sim"]), 6),
                    verdict="Unknown",
                    verdict_reason="Neo4j Native Vector ANN retrieval without causal path verification.",
                )
            )
        return items
