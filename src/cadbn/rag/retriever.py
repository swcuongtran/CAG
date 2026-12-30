"""Path-Guided Evidence Retriever and Support/Contradict/Unknown Verifier."""

from __future__ import annotations

from typing import TYPE_CHECKING, Any, Dict, List, Optional, Sequence, Set, Tuple

import numpy as np
from sklearn.feature_extraction.text import TfidfVectorizer

from cadbn.core.schema import (
    EvidenceItem,
    ExplainingAwayEvent,
    ReasoningPath,
    StructuredContext,
)
from cadbn.rag.auto_kg_extractor import AutoKGExtractor, HybridDenseEmbedder
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument

if TYPE_CHECKING:
    from cadbn.config import CADBNConfig
    from cadbn.core.dbn import TwoSliceDBN
    from cadbn.domains.base import DomainPlugin
    from cadbn.llm.ollama_client import OllamaClient


class PathGuidedRetriever:
    """Hybrid lexical (TF-IDF) + Causal Graph Path-Guided Retriever.

    Implements:
    - D_t = Retrieve(q, C_t, P_t*) for Proposed CAG-DBN & GraphRAG
    - Standard flat RAG Retrieve(q, C_t) for Baseline B2
    - Deterministic evidence verification (Support / Contradict / Unknown)
    """

    def __init__(
        self,
        corpus: EvidenceCorpus,
        tag_boost: float = 2.0,
        embedder: Optional[HybridDenseEmbedder] = None,
    ) -> None:
        self.corpus = corpus
        self.tag_boost = tag_boost
        self.embedder = embedder
        self._query_vec_cache: Dict[str, np.ndarray] = {}
        self._dense_matrix: Optional[np.ndarray] = None
        self._vectorizer = TfidfVectorizer(stop_words="english", ngram_range=(1, 2))
        self._doc_matrix = None
        if self.corpus.documents:
            has_embs = all(bool(d.embedding) for d in self.corpus.documents)
            if has_embs and self.embedder is not None:
                self._dense_matrix = np.asarray(
                    [d.embedding for d in self.corpus.documents], dtype=np.float64
                )
            texts = [
                (
                    f"{d.title} {d.reference_id} {' '.join(d.nodes)} {' '.join(d.edges)} "
                    f"{' '.join(d.concepts)} {' '.join(d.clinical_signs)} {d.content}"
                )
                for d in self.corpus.documents
            ]
            self._doc_matrix = self._vectorizer.fit_transform(texts)

    @staticmethod
    def build_path_query_string(top_k_paths: Sequence[ReasoningPath], context: StructuredContext) -> str:
        p_nodes = sorted({n for p in top_k_paths for n in p.nodes})
        p_edges = sorted({f"{u}->{v}" for p in top_k_paths for u, v in p.edges})
        obs_parts = [f"{k} {context.observations[k]}" for k in sorted(context.observations)]
        meta_parts = [f"{k} {context.context_meta[k]}" for k in sorted(context.context_meta)]
        return " ".join(p_nodes + p_edges + obs_parts + meta_parts)

    def prewarm_queries(self, queries: Sequence[str]) -> None:
        """Batch-embed all unique unseen query strings via Ollama /api/embed (batch_size=64)."""
        if self._dense_matrix is None or self.embedder is None:
            return
        unseen = sorted({q for q in queries if q and q not in self._query_vec_cache})
        if not unseen:
            return
        vecs = self.embedder.encode_texts(unseen)
        if vecs and len(vecs) == len(unseen):
            for q, v in zip(unseen, vecs):
                self._query_vec_cache[q] = np.asarray(v, dtype=np.float64)

    def _lexical_scores(self, query: str) -> np.ndarray:
        if len(self.corpus.documents) == 0:
            return np.zeros(0, dtype=np.float64)
        if self._dense_matrix is not None and self.embedder is not None:
            q_emb = self._query_vec_cache.get(query)
            if q_emb is None:
                q_emb = np.asarray(self.embedder.embed_query(query), dtype=np.float64)
                self._query_vec_cache[query] = q_emb
            if q_emb.shape[0] == self._dense_matrix.shape[1]:
                return (self._dense_matrix @ q_emb).astype(np.float64)
        if self._doc_matrix is None:
            return np.zeros(0, dtype=np.float64)
        q_vec = self._vectorizer.transform([query])
        scores = (self._doc_matrix @ q_vec.T).toarray().ravel()
        return scores.astype(np.float64)

    @staticmethod
    def _context_kv_set(context: StructuredContext) -> Set[str]:
        kvs = {f"{k}={v}" for k, v in context.observations.items()}
        kvs.update(f"{k}={v}" for k, v in context.context_meta.items())
        return kvs

    @staticmethod
    def _signal_matches(pattern: str, kvs: Set[str]) -> bool:
        """Support single ('A=1') and compound AND ('A=1+B=2') signal rules."""
        return all(part.strip() in kvs for part in pattern.split("+"))

    def _verify_document(
        self,
        doc: EvidenceDocument,
        context: StructuredContext,
        matched_nodes: List[str],
        matched_edges: List[str],
        explaining_away_events: Sequence[ExplainingAwayEvent],
        root_prob_map: Dict[str, float],
        min_path_prob: float = 0.15,
        dominance_prob: float = 0.45,
    ) -> Tuple[str, str]:
        kvs = self._context_kv_set(context)
        suppressed_causes = {e.suppressed_cause for e in explaining_away_events}
        matched_roots_all = [n for n in doc.nodes if n in root_prob_map or n in suppressed_causes]
        matched_roots = [n for n in doc.nodes if n in root_prob_map]
        max_root_p = max((root_prob_map[n] for n in matched_roots), default=0.0)

        # 1. Check explicit contradiction or explaining-away suppression when cause is defeated/sub-dominant
        matched_contra = [s for s in doc.contradicting_signals if self._signal_matches(s, kvs)]
        is_suppressed_all = bool(matched_roots_all) and all(n in suppressed_causes for n in matched_roots_all)

        if (matched_contra or is_suppressed_all) and (not matched_roots or max_root_p < dominance_prob):
            if matched_contra:
                return (
                    "Contradict",
                    f"Contextual confounder(s) active: {', '.join(matched_contra)}.",
                )
            return (
                "Contradict",
                f"Cause(s) {sorted(set(matched_roots_all) & suppressed_causes)} suppressed by Explaining Away.",
            )

        # 2. Check posterior activation floor for causal-root documents
        if matched_roots and max_root_p < min_path_prob:
            return (
                "Unknown",
                f"Associated pathway(s) {matched_roots} inactive (posterior={max_root_p:.3f} < {min_path_prob:.2f}).",
            )

        # 3. Supporting signals + path alignment (with caution note if overriding a confounder)
        caution = (
            f" (Note: active posterior={max_root_p:.2f} overrides confounder {', '.join(matched_contra)})"
            if matched_contra
            else ""
        )
        matched_support = [s for s in doc.supporting_signals if self._signal_matches(s, kvs)]
        if matched_support and (matched_nodes or matched_edges):
            return (
                "Support",
                f"Matches path entities {matched_nodes or matched_edges} and signals {', '.join(matched_support)}{caution}.",
            )

        if matched_edges or matched_nodes:
            return (
                "Support",
                f"Aligned with active reasoning path entities: {matched_edges or matched_nodes}{caution}.",
            )

        return ("Unknown", "No direct alignment with active path entities or context signals.")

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
        """Outcome-consistent, hypothesis-diversified Path-Guided Evidence Retrieval D_t."""
        if not self.corpus.documents:
            return []

        kvs = self._context_kv_set(context)
        path_nodes: Set[str] = set()
        path_edges: Set[str] = set()
        root_prob_map: Dict[str, float] = {}

        for p in top_k_paths:
            path_nodes.update(p.nodes)
            path_edges.update(f"{u}->{v}" for u, v in p.edges)
            if p.nodes:
                r = p.nodes[0]
                root_prob_map[r] = max(root_prob_map.get(r, 0.0), p.joint_posterior_prob)

        # Also recognize any latent root mentioned across the corpus (not just top-K subset)
        known_roots: Set[str] = set(root_prob_map.keys())
        for e in explaining_away_events:
            known_roots.add(e.suppressed_cause)
            root_prob_map.setdefault(e.suppressed_cause, e.prob_with_competitor)
        for d in self.corpus.documents:
            for e_str in d.edges:
                if "->" in e_str:
                    src_n, dst_n = e_str.split("->", 1)
                    if dst_n in path_nodes and src_n not in context.context_meta:
                        known_roots.add(src_n)
                        root_prob_map.setdefault(src_n, 0.0)

        has_ctx_docs = any(
            len(d.nodes) > 0 and not any(n in known_roots for n in d.nodes)
            for d in self.corpus.documents
        )

        # Determine whether benign/recovery state is MAP-dominant
        is_recov_dominant = False
        p_recov = 0.0
        if target_probs and inactive_target_state and inactive_target_state in target_probs:
            pred_state = max(target_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
            p_recov = float(target_probs.get(inactive_target_state, 0.0))
            is_recov_dominant = (pred_state == inactive_target_state)
        else:
            max_pp = max((p.joint_posterior_prob for p in top_k_paths), default=0.0)
            p_recov = max(0.0, 1.0 - sum(p.joint_posterior_prob for p in top_k_paths))
            is_recov_dominant = (max_pp < min_path_prob)

        # Ordered plausible hypothesis buckets for submodular slot diversification
        hyp_order: List[Tuple[str, float]] = []
        if is_recov_dominant and has_ctx_docs:
            hyp_order.append(("__RECOVERY__", p_recov))
            for p in top_k_paths:
                if p.nodes and p.joint_posterior_prob >= 0.10:
                    hyp_order.append((p.nodes[0], p.joint_posterior_prob))
        else:
            for p in top_k_paths:
                if p.nodes and p.joint_posterior_prob >= min_path_prob:
                    hyp_order.append((p.nodes[0], p.joint_posterior_prob))
            if not hyp_order:
                if has_ctx_docs:
                    hyp_order.append(("__RECOVERY__", max(p_recov, 0.5)))
                elif top_k_paths and top_k_paths[0].nodes:
                    hyp_order.append((top_k_paths[0].nodes[0], top_k_paths[0].joint_posterior_prob))
            else:
                # Include runner-up causal paths >= 0.10 and recovery differential >= 0.12 for Slots 2..K
                existing_h = {h for h, _ in hyp_order}
                for p in top_k_paths:
                    if p.nodes and p.nodes[0] not in existing_h and p.joint_posterior_prob >= 0.10:
                        hyp_order.append((p.nodes[0], p.joint_posterior_prob))
                        existing_h.add(p.nodes[0])
                if has_ctx_docs and p_recov >= 0.12 and "__RECOVERY__" not in existing_h:
                    hyp_order.append(("__RECOVERY__", p_recov))

        lex_scores = self._lexical_scores(self.build_path_query_string(top_k_paths, context))

        doc_features: List[Tuple[int, EvidenceDocument, List[str], List[str], List[str], int, float, float, float]] = []
        for idx, doc in enumerate(self.corpus.documents):
            m_nodes = sorted(set(doc.nodes) & path_nodes)
            m_edges = sorted(set(doc.edges) & path_edges)
            d_roots = [n for n in doc.nodes if n in known_roots]
            sig_hits = sum(1 for s in doc.supporting_signals if self._signal_matches(s, kvs))
            card_bonus = 0.25 if doc.chunk_type == "canonical_card" else 0.0
            n_doc_roots = max(1, len(d_roots))
            specificity = 1.0 if len(d_roots) <= 1 else (1.0 / (n_doc_roots ** 0.65))
            doc_features.append(
                (idx, doc, m_nodes, m_edges, d_roots, sig_hits, card_bonus, specificity, float(lex_scores[idx]))
            )

        items: List[EvidenceItem] = []
        used_doc_ids: Set[str] = set()
        covered_hyps: Set[str] = set()

        for _ in range(top_k_docs):
            uncovered = [h for h, _ in hyp_order if h not in covered_hyps]
            target_hyp = uncovered[0] if uncovered else (hyp_order[0][0] if hyp_order else "__RECOVERY__")

            best_tuple: Optional[Tuple[float, EvidenceDocument, List[str], List[str]]] = None
            for _, doc, m_nodes, m_edges, d_roots, sig_hits, card_bonus, specificity, l_sc in doc_features:
                if doc.doc_id in used_doc_ids:
                    continue
                is_ctx_doc = (len(d_roots) == 0 and len(doc.nodes) > 0)
                if target_hyp == "__RECOVERY__" and has_ctx_docs:
                    h_match = 1.0 if is_ctx_doc else 0.0
                    graph_bonus = self.tag_boost * (
                        3.0 * h_match
                        + (1.5 if is_ctx_doc else 0.25) * sig_hits
                        + 0.4 * len(m_nodes)
                        + (card_bonus if is_ctx_doc else 0.0)
                    )
                else:
                    h_match = 1.0 if target_hyp in d_roots else 0.0
                    r_p = max((root_prob_map.get(r, 0.0) for r in d_roots), default=0.0)
                    graph_bonus = self.tag_boost * specificity * (
                        4.2 * h_match
                        + 1.4 * r_p
                        + 0.8 * len(m_nodes)
                        + 1.2 * len(m_edges)
                        + 0.25 * sig_hits
                        + (card_bonus if h_match > 0 else 0.0)
                    )
                total_sc = l_sc + graph_bonus
                if best_tuple is None or (total_sc, -1, doc.doc_id) > (best_tuple[0], -1, best_tuple[1].doc_id):
                    if best_tuple is None or total_sc > best_tuple[0] + 1e-12 or (
                        abs(total_sc - best_tuple[0]) <= 1e-12 and doc.doc_id < best_tuple[1].doc_id
                    ):
                        best_tuple = (total_sc, doc, m_nodes, m_edges)

            if best_tuple is None:
                break
            score, doc, m_nodes, m_edges = best_tuple
            used_doc_ids.add(doc.doc_id)
            covered_hyps.add(target_hyp)

            verdict, reason = self._verify_document(
                doc=doc,
                context=context,
                matched_nodes=m_nodes,
                matched_edges=m_edges,
                explaining_away_events=explaining_away_events,
                root_prob_map=root_prob_map,
                min_path_prob=min_path_prob,
            )
            items.append(
                EvidenceItem(
                    doc_id=doc.doc_id,
                    title=doc.title,
                    source=doc.source,
                    reference_id=doc.reference_id,
                    snippet=doc.content,
                    matched_nodes=m_nodes,
                    matched_edges=m_edges,
                    retrieval_score=round(score, 6),
                    verdict=verdict,  # type: ignore[arg-type]
                    verdict_reason=reason,
                )
            )
        return items

    def retrieve_standard(
        self,
        context: StructuredContext,
        top_k_docs: int = 3,
    ) -> List[EvidenceItem]:
        """Flat context-only RAG retrieval (Baseline B2 — no graph path guidance)."""
        if not self.corpus.documents:
            return []
        query = " ".join(
            [f"{k} {context.observations[k]}" for k in sorted(context.observations)]
            + [f"{k} {context.context_meta[k]}" for k in sorted(context.context_meta)]
        )
        lex_scores = self._lexical_scores(query)
        order = np.argsort(-lex_scores)
        items: List[EvidenceItem] = []
        for idx in order[:top_k_docs]:
            doc = self.corpus.documents[int(idx)]
            items.append(
                EvidenceItem(
                    doc_id=doc.doc_id,
                    title=doc.title,
                    source=doc.source,
                    reference_id=doc.reference_id,
                    snippet=doc.content,
                    matched_nodes=[],
                    matched_edges=[],
                    retrieval_score=round(float(lex_scores[int(idx)]), 6),
                    verdict="Unknown",
                    verdict_reason="Flat RAG retrieval without causal path verification.",
                )
            )
        return items


def build_domain_retriever(
    plugin: "DomainPlugin",
    dbn: "TwoSliceDBN",
    config: "CADBNConfig",
    ollama: Optional["OllamaClient"] = None,
) -> Any:
    """Build either a live Neo4jPathGuidedRetriever (when config.neo4j.enabled=True)
    or a Dense-Embedding PathGuidedRetriever backed by persistent Auto-KG cache.
    """
    corpus = plugin.build_evidence_corpus()

    # Ensure every document has dense vector embeddings in a shared embedder space (bge-m3 1024d default)
    embedder = HybridDenseEmbedder(
        vector_dim=config.neo4j.vector_dim,
        ollama=ollama,
        embed_model=config.neo4j.embed_model,
        prefer_ollama=True,
    )
    first_dim = len(corpus.documents[0].embedding) if (corpus.documents and corpus.documents[0].embedding) else 0
    same_dims = first_dim > 0 and all(len(d.embedding) == first_dim for d in corpus.documents)
    if not (same_dims and embedder.bind_precomputed_ollama(first_dim)):
        texts = [
            (
                f"{d.title} {d.reference_id} {' '.join(d.nodes)} {' '.join(d.edges)} "
                f"{' '.join(d.concepts)} {' '.join(d.clinical_signs)} {d.content}"
            )
            for d in corpus.documents
        ]
        anchors = [
            f"{n.replace('_', ' ')} {' '.join(sp.states)} {sp.description}"
            for n, sp in dbn.nodes.items()
        ]
        if texts:
            vecs = embedder.fit_transform(texts, anchor_texts=anchors)
            for d, v in zip(corpus.documents, vecs):
                d.embedding = v

    if config.neo4j.enabled:
        from cadbn.rag.neo4j_store import Neo4jKnowledgeStore, Neo4jPathGuidedRetriever

        store = Neo4jKnowledgeStore(config.neo4j)
        if store.domain_doc_count(plugin.name) != len(corpus.documents):
            store.ingest_domain_knowledge(
                domain=plugin.name,
                dbn=dbn,
                corpus=corpus,
                embedder=embedder,
                clear_domain=True,
            )
        return Neo4jPathGuidedRetriever(
            store=store,
            domain=plugin.name,
            embedder=embedder,
            tag_boost=config.rag.tag_boost,
        )

    return PathGuidedRetriever(
        corpus=corpus,
        tag_boost=config.rag.tag_boost,
        embedder=embedder,
    )
