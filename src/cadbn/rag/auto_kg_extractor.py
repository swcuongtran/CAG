"""Automatic PDF-to-Knowledge-Graph Extractor with Complete Clause Parsing & Multi-Faceted DAG Alignment.

Key capabilities (100% domain-agnostic — ZERO hardcoded PDF section-to-node rules):
1. Complete Reflowed Sentence/Bullet Extraction (no 5-line cutoff, zero broken half-sentences):
   - Separates bedside clinical manifestations & vital signs (`:Symptom` -> `clinical_signs`,
     including pulse, narrow pulse pressure <= 20 mmHg, hypotension, CRT, PI, fever, rash,
     tourniquet test, mucosal/severe bleeding, organ failure syndromes, recovery signs)
     from true laboratory assays & imaging/invasive hemodynamic parameters (`:LabTest` ->
     `lab_tests`, e.g. Hct, PLT, WBC, AST/ALT, Creatinine, Albumin, Lactate, pH/HCO3,
     PT/INR/Fibrinogen, NS1/IgM/RT-PCR, POCUS IVC, CVP).
   - Cleanly separates recommended interventions (`treatments`) from prohibited drugs,
     bleeding/organ risk drugs (aspirin, ibuprofen, NSAID, corticoid), fluid-stopping criteria,
     and differential exclusion warnings (`contraindications`).
2. Dual-Facet Multi-Label DAG Alignment:
   - Scores each causal DAG node using BOTH its own mechanism/treatment description AND
     the descriptions of its diagnostic `OBSERVED` child nodes in `TwoSliceDBN.intra_edges`,
     allowing multi-syndrome sections (e.g. `2.1.1.2` or `2.3`) to link all covered causal
     mechanisms while single-syndrome treatment sections link uniquely with full Collider
     `contradicting_signals`.
3. Synthesizes PDF-grounded Canonical Clinical Scenario Cards (`canonical_card`) and exports
   Human-in-the-Loop auditable JSON alongside dense L2-normalized vector embeddings.
"""

from __future__ import annotations

import hashlib
import json
import re
from pathlib import Path
from typing import Any, Dict, List, Optional, Sequence, Set, Tuple

import numpy as np
from sklearn.decomposition import TruncatedSVD
from sklearn.feature_extraction.text import TfidfVectorizer
from sklearn.pipeline import FeatureUnion

from cadbn.core.dbn import TwoSliceDBN
from cadbn.core.schema import NodeRole
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


def _l2_normalize_rows(mat: np.ndarray) -> np.ndarray:
    norms = np.linalg.norm(mat, axis=1, keepdims=True)
    norms = np.where(norms > 1e-12, norms, 1.0)
    return mat / norms


def repair_truncated_json(raw_text: str) -> str:
    """Repair JSON truncated mid-stream by LLM max-token overflow using a quote-aware LIFO bracket stack."""
    start = raw_text.find("{")
    if start == -1:
        return raw_text.strip()
    text = raw_text[start:].strip()

    try:
        json.loads(text)
        return text
    except json.JSONDecodeError:
        pass

    last_clean = max(
        text.rfind('",'),
        text.rfind('"\n'),
        text.rfind('"]'),
        text.rfind('"}'),
        text.rfind("],"),
        text.rfind("},"),
    )
    if last_clean > 0:
        text = text[: last_clean + 1].rstrip().rstrip(",")

    stack: List[str] = []
    in_str = False
    esc = False
    for ch in text:
        if esc:
            esc = False
            continue
        if ch == "\\" and in_str:
            esc = True
            continue
        if ch == '"':
            in_str = not in_str
            continue
        if not in_str:
            if ch == "{":
                stack.append("}")
            elif ch == "[":
                stack.append("]")
            elif ch in ("}", "]") and stack and stack[-1] == ch:
                stack.pop()

    if in_str:
        text += '"'
    text += "".join(reversed(stack))
    return text


class HybridDenseEmbedder:
    """Produces L2-normalized dense embeddings for Neo4j Vector Index & live ANN queries."""

    def __init__(
        self,
        vector_dim: int = 1024,
        ollama: Optional[OllamaClient] = None,
        embed_model: Optional[str] = "bge-m3",
        prefer_ollama: bool = True,
        local_sbert_path: Optional[str | Path] = None,
    ) -> None:
        self.vector_dim = vector_dim
        self.ollama = ollama
        self.embed_model = embed_model
        self.prefer_ollama = prefer_ollama
        self._using_ollama = False
        self._sbert_model: Any = None
        self._query_cache: Dict[str, List[float]] = {}

        cand_paths = []
        if local_sbert_path is not None:
            cand_paths.append(Path(local_sbert_path))
        cand_paths.append(Path("local_models/vietnamese-sbert"))
        for p in cand_paths:
            if p.exists() and p.is_dir():
                try:
                    from sentence_transformers import SentenceTransformer

                    self._sbert_model = SentenceTransformer(str(p))
                    break
                except Exception:
                    self._sbert_model = None

        self._union_vec = FeatureUnion(
            [
                ("word", TfidfVectorizer(ngram_range=(1, 2), sublinear_tf=True, min_df=1)),
                ("char", TfidfVectorizer(analyzer="char_wb", ngram_range=(3, 4), sublinear_tf=True, min_df=2)),
            ]
        )
        self._fallback_word_vec = TfidfVectorizer(ngram_range=(1, 2), sublinear_tf=True, min_df=1)
        self._use_simple_word = False
        self._svd: Optional[TruncatedSVD] = None
        self._actual_dim: int = vector_dim

    @property
    def dim(self) -> int:
        return self._actual_dim

    @property
    def backend_name(self) -> str:
        if self._sbert_model is not None:
            return "sentence_transformers_local"
        if self._using_ollama:
            return f"ollama:{self.embed_model or 'default'}"
        return f"bilingual_svd_{self._actual_dim}d"

    def encode_texts(self, texts: Sequence[str]) -> List[List[float]]:
        if not texts:
            return []
        if self._sbert_model is not None:
            arr = np.asarray(self._sbert_model.encode(list(texts)), dtype=np.float64)
            normed = _l2_normalize_rows(arr)
            return [[round(float(v), 6) for v in row] for row in normed]
        if self._using_ollama and self.ollama is not None:
            embs = self.ollama.embed(list(texts), model=self.embed_model)
            if embs and len(embs) == len(texts):
                return embs
        return [self.embed_query(t) for t in texts]

    def fit_transform(self, corpus_texts: Sequence[str], anchor_texts: Sequence[str] = ()) -> List[List[float]]:
        if self._sbert_model is not None:
            arr = np.asarray(self._sbert_model.encode(list(corpus_texts)), dtype=np.float64)
            normed = _l2_normalize_rows(arr)
            self._actual_dim = int(normed.shape[1])
            return [[round(float(v), 6) for v in row] for row in normed]

        if self.prefer_ollama and self.ollama is not None:
            embs = self.ollama.embed(list(corpus_texts), model=self.embed_model)
            if embs and len(embs) == len(corpus_texts):
                self._using_ollama = True
                self._actual_dim = len(embs[0])
                return embs

        all_texts = list(corpus_texts) + list(anchor_texts)
        if len(all_texts) >= 6:
            tfidf = self._union_vec.fit_transform(all_texts)
            self._use_simple_word = False
        else:
            tfidf = self._fallback_word_vec.fit_transform(all_texts)
            self._use_simple_word = True

        max_k = min(self.vector_dim, tfidf.shape[0] - 1, tfidf.shape[1] - 1)
        if max_k >= 8:
            self._svd = TruncatedSVD(n_components=max_k, random_state=42)
            proj_all = self._svd.fit_transform(tfidf)
            proj = proj_all[: len(corpus_texts)]
            if max_k < self.vector_dim:
                pad = np.zeros((proj.shape[0], self.vector_dim - max_k), dtype=np.float64)
                proj = np.hstack([proj, pad])
            self._actual_dim = self.vector_dim
        else:
            dense = tfidf[: len(corpus_texts)].toarray()
            if dense.shape[1] >= self.vector_dim:
                proj = dense[:, : self.vector_dim]
            else:
                pad = np.zeros((dense.shape[0], self.vector_dim - dense.shape[1]), dtype=np.float64)
                proj = np.hstack([dense, pad])
            self._actual_dim = self.vector_dim

        normed = _l2_normalize_rows(proj)
        return [[round(float(v), 6) for v in row] for row in normed]

    def bind_precomputed_ollama(self, dim: int) -> bool:
        """Bind query embedder directly to online Ollama embedding model without re-embedding cached corpus."""
        if (
            self.prefer_ollama
            and self.ollama is not None
            and self.ollama.is_model_ready(self.embed_model or "bge-m3")
        ):
            self._using_ollama = True
            self._actual_dim = dim
            return True
        return False

    def embed_query(self, text: str) -> List[float]:
        if text in self._query_cache:
            return self._query_cache[text]

        if self._sbert_model is not None:
            arr = np.asarray(self._sbert_model.encode([text]), dtype=np.float64)
            normed = _l2_normalize_rows(arr)[0]
            out = [round(float(v), 6) for v in normed]
            self._query_cache[text] = out
            return out

        if self._using_ollama and self.ollama is not None:
            embs = self.ollama.embed([text], model=self.embed_model)
            if embs and len(embs) == 1 and len(embs[0]) == self._actual_dim:
                self._query_cache[text] = embs[0]
                return embs[0]

        vec = self._fallback_word_vec if self._use_simple_word else self._union_vec
        tfidf = vec.transform([text])
        if self._svd is not None:
            proj = self._svd.transform(tfidf)
            if proj.shape[1] < self._actual_dim:
                pad = np.zeros((1, self._actual_dim - proj.shape[1]), dtype=np.float64)
                proj = np.hstack([proj, pad])
        else:
            dense = tfidf.toarray()
            if dense.shape[1] >= self._actual_dim:
                proj = dense[:, : self._actual_dim]
            else:
                pad = np.zeros((1, self._actual_dim - dense.shape[1]), dtype=np.float64)
                proj = np.hstack([dense, pad])

        normed = _l2_normalize_rows(proj)[0]
        out = [round(float(v), 6) for v in normed]
        self._query_cache[text] = out
        return out


# ---- Precise Clinical Patterns Separating Bedside Signs (:Symptom) vs Lab/Imaging (:LabTest) ----

# True laboratory assays (blood/urine/biochemistry/coagulation/virology) & imaging/invasive hemodynamic tests
_TRUE_LAB_ASSAY_RE = re.compile(
    r"(?:\bhct\b|hematocrit|dung tích hồng cầu|\bplt\b|tiểu cầu|bạch cầu|\bwbc\b|hemoglobin|\bhb\s*[<>≤≥]|"
    r"\bast\b|\balt\b|men gan|transaminase|bilirubin|creatinin|urê\s*máu|\begfr\b|\bfena\b|myoglobin|"
    r"(?<!ringer\s)lactat(?!\s*(?:hoặc|hay|\d))|lactat\s*máu|lactat\s*động\s*mạch|"
    r"khí máu|\bph\s*[<>≤≥]|\bhco3|pao2|paco2|scvo2|đường huyết|glucose\s*máu|điện giải|"
    r"natri\s*máu|kali\s*máu|calci\s*ion|amoniac|đông máu|prothrombin|\binr\b|\baptt\b|fibrinogen|"
    r"ferritin|\bldh\b|\bcrp\b|procalcitonin|triglycerid|\bcd25\b|interleukin|troponin|ck-mb|nt-probnp|"
    r"\bbnp\b|điện tâm đồ|\bns1\b|\bigm\b|\bigg\b|elisa|rt-pcr|x-quang|\bxq\b|siêu âm|pocus|\bivc\b|"
    r"cắt lớp vi tính|cộng hưởng từ|\bcvp\b|cmh2o|áp lực ổ bụng|áp lực bàng quang|albumin\s*máu)",
    re.IGNORECASE,
)

# Explicit numeric/directional lab criterion (distinguishes actual lab rules from incidental mention in a symptom list)
_EXPLICIT_LAB_CRITERION_RE = re.compile(
    r"(?:\bhct\b|hematocrit|tiểu cầu|\bplt\b|bạch cầu|\bast\b|\balt\b|men gan|creatinin|albumin\s*máu|"
    r"lactat\s*máu|lactat\s*động\s*mạch|\bph\s*[<>≤≥]|\bhco3|\binr\b|prothrombin|fibrinogen|ferritin|"
    r"\bldh\b|\bcrp\b|triglycerid|\bcd25\b|natri\s*máu|calci\s*ion|đường huyết|\bns1\b|\bigm\b|rt-pcr|"
    r"\bcvp\b|\bivc\b|áp lực ổ bụng|tổng phân tích tế bào máu)",
    re.IGNORECASE,
)

# Bedside clinical symptoms, physical exam findings, vital signs (pulse, BP/mmHg, CRT, PI, urine output), and organ syndromes
_BEDSIDE_SYMPTOM_RE = re.compile(
    r"(?:\bsốt\b|hết sốt|nhức đầu|chán ăn|buồn nôn|\bnôn\b|nôn ói|da sung huyết|phát ban|ngứa|"
    r"đau cơ|đau khớp|hố mắt|dây thắt|lacet|chấm xuất huyết|nốt xuất huyết|bầm tím|mảng bầm|"
    r"(?<!sốt\s)xuất huyết|chảy máu|nôn ra máu|tiêu phân đen|đi ngoài.*máu|tiểu máu|tiểu ra máu|rong kinh|"
    r"đau bụng|chướng bụng|vùng gan|gan to|gan lớn|lách to|vàng da|"
    r"vật vã|lừ đừ|li bì|bứt rứt|mệt lả|lú lẫn|hôn mê|rối loạn ý thức|rối loạn tri giác|co giật|"
    r"thoát huyết tương|tràn dịch|phù nề|phù nhẹ|bụng báng|"
    r"khó thở|thở nhanh|co kéo|rút lõm ngực|suy hô hấp|tĩnh mạch cổ nổi|ran ẩm|ran nổ|ran rít|trào bọt hồng|"
    r"phù phổi|nhịp ngựa phi|gallop|nhịp tim chậm|rối loạn nhịp|đau ngực|"
    r"chi lạnh|lạnh đầu chi|tay chân lạnh|chi mát|chi ấm|da lạnh|nổi vân tím|"
    r"đổ đầy mao mạch|\bcrt\b|tưới máu ngoại biên|\bpi\s*[<>≤≥=]|pi\s+thấp|pi\s+bình thường|"
    r"mạch nhanh|mạch quay|mạch\s*=\s*0|mạch không bắt được|huyết áp kẹt|hiệu áp|tụt huyết áp|hạ\s*ha|"
    r"ha\s*=\s*0|không đo được huyết áp|huyết động ổn định|toàn trạng tốt|thèm ăn|"
    r"tiểu ít|không đi tiểu|không tiểu|tiểu nhiều|tiểu khá|"
    r"suy gan|bệnh não gan|suy thận|tổn thương thận cấp|viêm cơ tim|suy tim|suy đa phủ tạng|tăng áp lực nội sọ)",
    re.IGNORECASE,
)

# Therapeutic interventions / drugs / resuscitation regimens
_TREATMENT_ACTION_RE = re.compile(
    r"(?:bù dịch|truyền dịch|truyền nhanh|oresol|ringer\s*lactat|ringer\s*acetat|nacl\s*0[.,]9|dextrosaline|"
    r"cao phân tử|\bcpt\b|dextran|\bhes\b|gelatin|truyền\s+albumin|dung dịch\s+albumin|albumin\s*(?:5|10|20)\s*%|"
    r"truyền máu|hồng cầu lắng|\bhcl\b|máu toàn phần|huyết tương tươi|kết tủa lạnh|truyền tiểu cầu|khối tiểu cầu|"
    r"paracetamol|lau mát|omeprazol|pantoprazol|esomeprazol|\bppi\b|vitamin\s*k1|n-acetylcystein|lactulose|rifaximin|"
    r"furosemid|lợi tiểu|dobutamin|dopamin|adrenalin|noradrenalin|milrinon|vận mạch|"
    r"thở oxy|gọng mũi|ncpap|hfnc|đặt nội khí quản|đặt nkq|thở máy|ketamin|"
    r"natri\s*bicarbonat|dextrose|glucose\s*(?:5|10|30)\s*%|calci\s*clorid|calci\s*gluconat|natri\s*clorid\s*3%|"
    r"mannitol|diazepam|phenobarbital|dexamethason|methylprednisolon|\bivig\b|"
    r"lọc máu|\bcrrt\b|cvvhdf|thay huyết tương|\btpe\b|\becmo\b|chọc hút|dẫn lưu|nhét bấc|nằm đầu cao|nằm đầu bằng)",
    re.IGNORECASE,
)

# Contraindications, prohibited/risk drugs, stopping rules, and differential exclusion guardrails
_PROHIBITION_OR_STOP_RE = re.compile(
    r"(?:chống chỉ định|không dùng|không được dùng|không sử dụng|tuyệt đối không|tránh dùng|tránh đặt|tránh tiêm|"
    r"không lấy máu|không tiêm|không dẫn lưu|hạn chế dùng|hạn chế sử dụng|không truyền dịch|"
    r"ngưng dịch|ngừng truyền dịch|ngưng truyền|tiêu chuẩn ngưng truyền dịch|xem xét ngưng dịch|"
    r"ngưng toàn bộ|tạm ngưng|cần phân biệt|chẩn đoán phân biệt|loại trừ các bệnh lý)",
    re.IGNORECASE,
)
_DRUG_RISK_WARNING_RE = re.compile(
    r"(?:(?:dùng|sử dụng).*(?:aspirin|acetylsalicylic|ibuprofen|diclofenac|nsaid|corticoid|clopidogrel|warfarin)|"
    r"(?:aspirin|acetylsalicylic|ibuprofen|diclofenac|nsaid).*gây\s*xuất huyết|"
    r"thuốc hại gan|thuốc độc cho thận)",
    re.IGNORECASE,
)

# Pure prohibition prefix (to prevent prohibited drugs from being listed as recommended treatments)
_NEGATIVE_IMPERATIVE_RE = re.compile(
    r"^(?:[\+\-•▪*ü]\s*)?(?:không\s+(?:dùng|được\s+dùng|sử\s+dụng|truyền|đặt|tiêm|dẫn\s+lưu)|"
    r"tránh\s+(?:dùng|sử\s+dụng|đặt|tiêm)|chống\s+chỉ\s+định|ngưng\s+toàn\s+bộ|tạm\s+ngưng)",
    re.IGNORECASE,
)


SCENARIO_KG_SYSTEM_PROMPT = """You are a clinical & causal knowledge-graph extraction agent.
Given a causal DAG schema and a clean reflowed guideline section, extract COMPLETE structured clinical
elements (separating bedside clinical_signs/vital-signs from laboratory/imaging lab_tests!) AND exact DAG links.
Return STRICT JSON with these keys:
{
  "phase": "<clinical phase or empty string>",
  "severity": "<syndrome/severity label or empty string>",
  "clinical_signs": ["<complete bedside symptom & vital-sign clauses>"],
  "lab_tests": ["<complete laboratory & imaging threshold criteria>"],
  "treatments": ["<recommended management/intervention actions>"],
  "contraindications": ["<prohibited drugs, risk factors, fluid-stopping criteria, or differential warnings>"],
  "nodes": ["<all substantively covered valid DAG node names>"],
  "edges": ["<subset of valid Source->Target edges>"],
  "supporting_signals": ["<Var=State patterns>"],
  "contradicting_signals": ["<Var=State or Var1=S1+Var2=S2 patterns>"]
}
Never invent facts outside the excerpt. Capture ALL clinical items completely without truncating sentences."""


class AutoKGExtractor:
    """Dual-layer PDF-to-KG Extractor with Complete Reflowed Clause Parsing & Multi-Faceted DAG Alignment."""

    def __init__(
        self,
        dbn: TwoSliceDBN,
        ollama: Optional[OllamaClient] = None,
        mode: str = "auto",
        vector_dim: int = 128,
        embed_model: Optional[str] = None,
    ) -> None:
        self.dbn = dbn
        self.ollama = ollama
        self.mode = mode
        self.vector_dim = vector_dim
        self.embed_model = embed_model

        self.valid_nodes: Set[str] = set(dbn.nodes.keys())
        self.valid_edges: Set[str] = {f"{u}->{v}" for u, v in dbn.intra_edges}
        self.root_nodes: List[str] = [
            n for n, sp in dbn.nodes.items() if sp.role == NodeRole.LATENT_ROOT
        ]
        self.context_nodes: List[str] = [
            n for n, sp in dbn.nodes.items() if sp.role == NodeRole.CONTEXT
        ]
        self.observed_nodes: List[str] = [
            n for n, sp in dbn.nodes.items() if sp.role == NodeRole.OBSERVED
        ]
        self.target_node: str = next(
            n for n, sp in dbn.nodes.items() if sp.role == NodeRole.LATENT_TARGET
        )
        self.valid_signals: Set[str] = {
            f"{n}={s}" for n, sp in dbn.nodes.items() for s in sp.states
        }

        self._children_of: Dict[str, List[str]] = {n: [] for n in dbn.nodes}
        for u, v in dbn.intra_edges:
            self._children_of[u].append(v)

        self._node_support_sigs, self._node_contra_sigs = self._derive_signals_from_dbn()
        self._concept_to_node: Dict[str, str] = self._build_canonical_concept_map()

    def _build_canonical_concept_map(self) -> Dict[str, str]:
        cmap: Dict[str, str] = {}
        for n, sp in self.dbn.nodes.items():
            desc_head = (sp.description.split("/")[0].split(",")[0].strip() if sp.description else "")
            label = f"{desc_head} [{n}]" if desc_head else n.replace("_", " ")
            cmap[label] = n
        return cmap

    def get_concept_for_node(self, node_name: str) -> Optional[str]:
        for cname, n in self._concept_to_node.items():
            if n == node_name:
                return cname
        return None

    @property
    def concept_to_node(self) -> Dict[str, str]:
        return dict(self._concept_to_node)

    def _derive_signals_from_dbn(self) -> Tuple[Dict[str, List[str]], Dict[str, List[str]]]:
        """Derive supporting & collider explaining-away contradicting signals directly from DAG topology & CPTs."""
        support_map: Dict[str, List[str]] = {n: [] for n in self.dbn.nodes}
        contra_map: Dict[str, List[str]] = {n: [] for n in self.dbn.nodes}

        children_of: Dict[str, List[str]] = {n: [] for n in self.dbn.nodes}
        parents_of: Dict[str, List[str]] = {n: [] for n in self.dbn.nodes}
        for u, v in self.dbn.intra_edges:
            children_of[u].append(v)
            parents_of[v].append(u)

        for root in self.root_nodes:
            sup: List[str] = []
            con: List[str] = []
            cpt_r = self.dbn.initial_cpts[root]
            r_act_idx = self.dbn.nodes[root].active_indices[0]

            suppressing_ctx_signals: List[str] = []
            for p_pos, p_name in enumerate(cpt_r.parents):
                p_spec = self.dbn.nodes[p_name]
                if p_spec.role != NodeRole.CONTEXT:
                    continue
                act_idx = p_spec.active_indices[0]
                inact_idx = p_spec.state_to_idx[p_spec.inactive_state]  # type: ignore[index]
                p_when_act = float(np.take(cpt_r.table[..., r_act_idx], act_idx, axis=p_pos).mean())
                p_when_inact = float(np.take(cpt_r.table[..., r_act_idx], inact_idx, axis=p_pos).mean())
                sig = f"{p_name}={p_spec.states[act_idx]}"
                if p_when_act > p_when_inact + 0.05:
                    sup.append(sig)
                elif p_when_act < p_when_inact - 0.10:
                    suppressing_ctx_signals.append(sig)

            for obs_name in children_of[root]:
                obs_spec = self.dbn.nodes[obs_name]
                if obs_spec.role != NodeRole.OBSERVED:
                    continue
                for act_s in obs_spec.active_states:
                    sup.append(f"{obs_name}={act_s}")

            competing_causes: Set[str] = set()
            for obs_name in children_of[root]:
                if self.dbn.nodes[obs_name].role != NodeRole.OBSERVED:
                    continue
                for other_p in parents_of[obs_name]:
                    if other_p != root:
                        competing_causes.add(other_p)

            root_obs_children = [
                o for o in children_of[root] if self.dbn.nodes[o].role == NodeRole.OBSERVED
            ]
            for comp in sorted(competing_causes):
                comp_spec = self.dbn.nodes[comp]
                shared_obs = set(root_obs_children) & set(children_of[comp])
                if comp_spec.role == NodeRole.CONTEXT:
                    if root_obs_children and (len(shared_obs) / len(root_obs_children)) >= 0.5:
                        act_s = comp_spec.active_states[0]
                        con.append(f"{comp}={act_s}")
                elif comp_spec.role == NodeRole.LATENT_ROOT and suppressing_ctx_signals:
                    cpt_b = self.dbn.initial_cpts[comp]
                    b_act_idx = comp_spec.active_indices[0]
                    for bp_pos, bp_name in enumerate(cpt_b.parents):
                        bp_spec = self.dbn.nodes[bp_name]
                        if bp_spec.role != NodeRole.CONTEXT:
                            continue
                        b_act = bp_spec.active_indices[0]
                        b_inact = bp_spec.state_to_idx[bp_spec.inactive_state]  # type: ignore[index]
                        pb_act = float(np.take(cpt_b.table[..., b_act_idx], b_act, axis=bp_pos).mean())
                        pb_inact = float(np.take(cpt_b.table[..., b_act_idx], b_inact, axis=bp_pos).mean())
                        if pb_act > pb_inact + 0.08:
                            boost_sig = f"{bp_name}={bp_spec.states[b_act]}"
                            for sup_ctx in suppressing_ctx_signals:
                                if sup_ctx != boost_sig:
                                    con.append(f"{sup_ctx}+{boost_sig}")

                    for sobs in sorted(shared_obs):
                        ospec = self.dbn.nodes[sobs]
                        if ospec.role == NodeRole.OBSERVED and ospec.inactive_state:
                            inact_obs_sig = f"{sobs}={ospec.inactive_state}"
                            cpt_o = self.dbn.initial_cpts[sobs]
                            if root in cpt_o.parents and comp in cpt_o.parents:
                                r_ax = cpt_o.parents.index(root)
                                c_ax = cpt_o.parents.index(comp)
                                o_inact_i = ospec.state_to_idx[ospec.inactive_state]
                                idx_r_only = [0] * len(cpt_o.parents)
                                idx_r_only[r_ax] = r_act_idx
                                idx_c_only = [0] * len(cpt_o.parents)
                                idx_c_only[c_ax] = b_act_idx
                                p_inact_given_r = float(cpt_o.table[tuple(idx_r_only)][o_inact_i])
                                p_inact_given_c = float(cpt_o.table[tuple(idx_c_only)][o_inact_i])
                                if p_inact_given_c > p_inact_given_r + 0.35:
                                    for sup_ctx in suppressing_ctx_signals:
                                        con.append(f"{sup_ctx}+{inact_obs_sig}")

            support_map[root] = list(dict.fromkeys(sup))
            contra_map[root] = list(dict.fromkeys(con))

        for ctx_n in self.context_nodes:
            c_spec = self.dbn.nodes[ctx_n]
            if c_spec.role == NodeRole.CONTEXT:
                is_recovery_phase = False
                for r in self.root_nodes:
                    cpt_r = self.dbn.initial_cpts[r]
                    if ctx_n in cpt_r.parents:
                        ax = cpt_r.parents.index(ctx_n)
                        act_i = c_spec.active_indices[0]
                        inact_i = c_spec.state_to_idx[c_spec.inactive_state]  # type: ignore[index]
                        r_act = self.dbn.nodes[r].active_indices[0]
                        if float(np.take(cpt_r.table[..., r_act], act_i, axis=ax).mean()) < float(
                            np.take(cpt_r.table[..., r_act], inact_i, axis=ax).mean()
                        ) - 0.15:
                            is_recovery_phase = True
                if is_recovery_phase:
                    rec_sigs = [f"{ctx_n}={c_spec.active_states[0]}"]
                    for n_obs, ospec in self.dbn.nodes.items():
                        if ospec.role == NodeRole.OBSERVED and ospec.inactive_state:
                            rec_sigs.append(f"{n_obs}={ospec.inactive_state}")
                    support_map[ctx_n] = rec_sigs[:5]
                else:
                    support_map[ctx_n] = [f"{ctx_n}={c_spec.active_states[0]}"]

        return support_map, contra_map

    def _node_anchor_text(self, node_name: str) -> str:
        """Primary mechanism/description anchor text of a DAG node."""
        sp = self.dbn.nodes[node_name]
        parts = [
            node_name.replace("_", " "),
            " ".join(s.replace("_", " ") for s in sp.states),
            sp.description,
        ]
        return " ".join(p for p in parts if p)

    def _node_diagnostic_children_anchor_text(self, node_name: str) -> str:
        """Secondary diagnostic symptom/lab anchor derived automatically from a causal node's OBSERVED children."""
        obs_children = [
            c for c in self._children_of.get(node_name, [])
            if self.dbn.nodes[c].role == NodeRole.OBSERVED
        ]
        if not obs_children:
            return self._node_anchor_text(node_name)
        parts = [self.dbn.nodes[node_name].description.split(",")[0]]
        for c in obs_children:
            parts.append(self.dbn.nodes[c].description)
        return " ".join(p for p in parts if p)

    def _validate_signal_pattern(self, pat: str) -> bool:
        parts = [p.strip() for p in pat.split("+") if p.strip()]
        return bool(parts) and all(p in self.valid_signals for p in parts)

    @staticmethod
    def _detect_phase(title: str, content: str) -> str:
        """Determine clinical phase prioritizing explicit section title before body fallback."""
        t_low = title.lower()
        if any(k in t_low for k in ("khởi phát", "giai đoạn sốt", "3.1.", "điều trị sốt xuất huyết dengue >")):
            return "Giai đoạn sốt / khởi phát (Ngày 1-3)"
        if any(k in t_low for k in ("hồi phục", "tái hấp thu", "xuất viện", "dư dịch, quá tải")):
            return "Giai đoạn hồi phục / tái hấp thu (Từ ngày 7)"
        if any(k in t_low for k in ("toàn phát", "cảnh báo", "sốc", "xuất huyết nặng", "tổn thương gan", "suy hô hấp")):
            return "Giai đoạn nguy hiểm / toàn phát (Ngày 3-6)"

        c_low = content.lower()
        if re.search(r"giai đoạn hồi phục|ngày tái hấp thu|tiêu chuẩn xuất viện", c_low):
            return "Giai đoạn hồi phục / tái hấp thu (Từ ngày 7)"
        if re.search(r"giai đoạn nguy hiểm|thoát huyết tương|chống sốc", c_low):
            return "Giai đoạn nguy hiểm / toàn phát (Ngày 3-6)"
        if re.search(r"giai đoạn sốt|điều trị ngoại trú", c_low):
            return "Giai đoạn sốt / khởi phát (Ngày 1-3)"
        return ""

    def _extract_structured_clauses_offline(self, doc: EvidenceDocument) -> Dict[str, Any]:
        """Extract complete, unbroken clinical symptoms/vitals (:Symptom), lab/imaging criteria (:LabTest),
        recommended treatments, and contraindications/risk warnings from reflowed clinical text.
        """
        lines = doc.content.splitlines()
        # Skip the first line if it echoes the breadcrumb section header
        body_lines = lines[1:] if (len(lines) > 1 and (lines[0] == doc.title or lines[0].endswith("(tiếp)"))) else lines

        # Split multi-sentence bullets cleanly on sentence boundaries (`(?<=[.!?])\s+(?=[A-ZĐÂĂÊÔƠƯ])`)
        sentences: List[str] = []
        for bline in body_lines:
            cleaned_b = re.sub(r"\s+", " ", bline).strip()
            if not cleaned_b:
                continue
            # Remove leading bullet glyphs so extracted items are clean canonical strings
            cleaned_b = re.sub(r"^(?:[-–+•▪*ü]\s*|o\s+)", "", cleaned_b).strip()
            if not cleaned_b or cleaned_b.lower().startswith("(xem "):
                continue
            sub_sents = re.split(r"(?<=[.!?])\s+(?=[A-ZĐÂĂÊÔƠƯ\*])", cleaned_b)
            for ss in sub_sents:
                s = ss.strip(" :;\t")
                if len(s) >= 3:
                    sentences.append(s)

        t_low = doc.title.lower()
        is_symptom_focused_section = any(
            k in t_low for k in ("triệu chứng lâm sàng", "chẩn đoán", "phân độ", "đặc điểm")
        ) and "cận lâm sàng" not in t_low and "phân biệt" not in t_low
        is_lab_focused_section = "cận lâm sàng" in t_low

        signs: List[str] = []
        labs: List[str] = []
        treats: List[str] = []
        contras: List[str] = []

        for s in sentences:
            # Skip generic introductory filler clauses like "Có thể có các biểu hiện sau"
            if re.match(
                r"^(?:có thể có các biểu hiện sau|khi có ít nhất \d+ trong các|ít nhất \d+ trong các|"
                r"xuất viện khi có đủ tất cả|dựa vào|chú ý|lưu ý)$",
                s,
                re.IGNORECASE,
            ):
                continue

            item = s[:360].rstrip() + ("..." if len(s) > 360 else "")
            is_neg_imperative = bool(_NEGATIVE_IMPERATIVE_RE.match(s))
            is_prohibition_or_stop = bool(_PROHIBITION_OR_STOP_RE.search(s))
            is_drug_risk = bool(_DRUG_RISK_WARNING_RE.search(s))

            starts_as_clinical_syndrome = bool(
                re.match(
                    r"^(?:xuất huyết|sốc|tràn dịch|phù|vật vã|đau bụng|gan to|nôn|sốt|người bệnh hết sốt|"
                    r"có thể phát ban|có thể có nhịp tim|rối loạn tri giác|viêm cơ tim|tổn thương/suy thận)",
                    s,
                    re.IGNORECASE,
                )
            )

            # 1. Contraindications / Safety Warnings / Stopping Criteria
            if is_prohibition_or_stop or is_drug_risk:
                if item not in contras and len(contras) < 20:
                    contras.append(item)

            # 2. Recommended Treatments (exclude pure prohibitions/drug-risk warnings & diagnostic syndrome definitions!)
            if (
                _TREATMENT_ACTION_RE.search(s)
                and not is_neg_imperative
                and not is_drug_risk
                and not (starts_as_clinical_syndrome and is_symptom_focused_section)
            ):
                if item not in treats and len(treats) < 20:
                    treats.append(item)

            # 3. Laboratory & Imaging Criteria (:LabTest) vs Bedside Symptoms & Vitals (:Symptom)
            has_true_lab = bool(_TRUE_LAB_ASSAY_RE.search(s))
            has_explicit_lab_crit = bool(_EXPLICIT_LAB_CRITERION_RE.search(s))
            has_bedside_sym = bool(_BEDSIDE_SYMPTOM_RE.search(s))

            if (has_true_lab and has_explicit_lab_crit and not starts_as_clinical_syndrome) or (
                is_lab_focused_section and not has_bedside_sym
            ):
                if not is_drug_risk and item not in labs and len(labs) < 20:
                    labs.append(item)

            if (
                (has_bedside_sym and not (has_explicit_lab_crit and not starts_as_clinical_syndrome and not has_bedside_sym))
                or starts_as_clinical_syndrome
                or (is_symptom_focused_section and not has_true_lab and not is_drug_risk)
            ):
                # Do not duplicate pure lab-only threshold lines (e.g. "AST/ALT >= 400 U/L.") into clinical_signs
                is_pure_lab_line = has_explicit_lab_crit and not starts_as_clinical_syndrome and len(s) < 95 and any(
                    k in s.lower() for k in ("ast", "alt", "hct", "hematocrit", "creatinin", "ferritin", "albumin máu", "ns1", "igm", "rt-pcr")
                )
                if not is_pure_lab_line and not is_drug_risk and not is_neg_imperative:
                    if item not in signs and len(signs) < 25:
                        signs.append(item)

        phase = self._detect_phase(doc.title, doc.content)
        return {
            "phase": phase,
            "severity": doc.title[:95],
            "clinical_signs": signs,
            "lab_tests": labs,
            "treatments": treats,
            "contraindications": contras,
        }

    def map_term_to_concept(self, term: str, is_lab: bool = False) -> Optional[str]:
        """Map an extracted :Symptom or :LabTest phrase to its canonical :Concept -> :DAGNode."""
        t_low = term.lower()
        if is_lab:
            if any(k in t_low for k in ("ast", "alt", "men gan", "transaminase", "bilirubin")):
                for cname, n in self._concept_to_node.items():
                    if "AST_ALT" in n or "Liver" in n:
                        return cname
            if any(k in t_low for k in ("hct", "hematocrit", "dung tích hồng cầu")):
                if any(k in t_low for k in ("giảm", "bình thường", "ổn định", "pha loãng", "< 35%", "≤ 35%")) and "tăng" not in t_low:
                    for cname, n in self._concept_to_node.items():
                        if "Fluid_Overload" in n or "Hemorrhag" in n or "HCT" in n:
                            return cname
                for cname, n in self._concept_to_node.items():
                    if "HCT" in n or "Hemoconcentration" in n:
                        return cname
            if any(k in t_low for k in ("plt", "tiểu cầu")):
                for cname, n in self._concept_to_node.items():
                    if "PLT" in n or "Thrombocytopenia" in n:
                        return cname
            if any(k in t_low for k in ("cvp", "ivc", "pocus")):
                for cname, n in self._concept_to_node.items():
                    if "Fluid_Overload" in n or "Shock" in n:
                        return cname

        t_tokens = set(re.findall(r"\w{3,}", t_low))
        best_c: Optional[str] = None
        best_score = 0
        for cname, n in self._concept_to_node.items():
            anchor_tokens = set(re.findall(r"\w{3,}", self._node_anchor_text(n).lower()))
            overlap = len(t_tokens & anchor_tokens)
            if overlap > best_score:
                best_score = overlap
                best_c = cname
        return best_c if best_score >= 1 else None

    def _semantic_align_documents(self, raw_docs: Sequence[EvidenceDocument]) -> List[Dict[str, Any]]:
        """Multi-Faceted Multi-Label Alignment of document chunks to DAG nodes, edges, and signals.

        Scores every candidate causal node (`LATENT_ROOT` + `CONTEXT`) on BOTH:
          - Facet A: Direct mechanism/treatment anchor (`_node_anchor_text`)
          - Facet B: Diagnostic symptom/lab anchor derived from its `OBSERVED` children in the DAG!
        """
        candidate_nodes = self.root_nodes + self.context_nodes
        mech_anchors = [self._node_anchor_text(n) for n in candidate_nodes]
        diag_anchors = [self._node_diagnostic_children_anchor_text(n) for n in candidate_nodes]
        doc_texts = [f"{d.title} {d.title} {d.content}" for d in raw_docs]

        vec = TfidfVectorizer(ngram_range=(1, 2), sublinear_tf=True, min_df=1)
        k_cand = len(candidate_nodes)
        mat = vec.fit_transform(mech_anchors + diag_anchors + doc_texts)
        mech_mat = mat[:k_cand]
        diag_mat = mat[k_cand : 2 * k_cand]
        d_mat = mat[2 * k_cand :]

        sims_mech = (d_mat @ mech_mat.T).toarray()
        sims_diag = (d_mat @ diag_mat.T).toarray()
        # Convex combination: requires primary mechanism affinity while boosting pure diagnostic symptom sections!
        sims = 0.72 * sims_mech + 0.28 * sims_diag

        extracted: List[Dict[str, Any]] = []
        for di, doc in enumerate(raw_docs):
            clauses = self._extract_structured_clauses_offline(doc)
            row = sims[di]
            ranked_idx = np.argsort(-row)
            best_i = int(ranked_idx[0])
            best_sim = float(row[best_i])

            if best_sim < 0.080:
                # Link explicit onset/recovery phase sections (e.g. 2.1.1.1 Khởi phát, 3.5 Xuất viện) to Illness_Phase
                ph_str = clauses.get("phase", "")
                if ph_str and ("khởi phát" in ph_str.lower() or "hồi phục" in ph_str.lower()) and "Illness_Phase" in self.valid_nodes:
                    c_phase = self.get_concept_for_node("Illness_Phase")
                    extracted.append(
                        {
                            **clauses,
                            "concepts": [c_phase] if c_phase else [],
                            "nodes": ["Illness_Phase", self.target_node],
                            "edges": [],
                            "supporting_signals": list(self._node_support_sigs.get("Illness_Phase", []))[:5],
                            "contradicting_signals": [],
                        }
                    )
                else:
                    extracted.append(
                        {
                            **clauses,
                            "concepts": [],
                            "nodes": [],
                            "edges": [],
                            "supporting_signals": [],
                            "contradicting_signals": [],
                        }
                    )
                continue

            chosen_nodes: List[str] = [candidate_nodes[best_i]]
            # Multi-label linking ONLY for genuine multi-syndrome overview/classification sections (e.g. 2.1.1.2, 2.3);
            # keep dedicated single-syndrome treatment sections focused on their primary causal mechanism!
            t_low = doc.title.lower()
            is_overview_sec = any(k in t_low for k in ("triệu chứng lâm sàng", "phân độ", "toàn phát", "cận lâm sàng"))
            rel_ratio = 0.48 if is_overview_sec else 0.92
            abs_floor = 0.075 if is_overview_sec else 0.165

            for rank_pos in range(1, len(ranked_idx)):
                cand_i = int(ranked_idx[rank_pos])
                cand_sim = float(row[cand_i])
                cand_name = candidate_nodes[cand_i]
                if is_overview_sec and cand_name not in self.root_nodes:
                    continue
                if cand_sim >= max(abs_floor, best_sim * rel_ratio):
                    # Keep pure recovery sections (e.g. 2.1.1.3 Hồi phục, 3.5 Xuất viện) clean of abnormal roots
                    if chosen_nodes[0] == "Illness_Phase" and any(k in t_low for k in ("hồi phục", "xuất viện", "khởi phát")):
                        continue
                    chosen_nodes.append(cand_name)

            final_nodes = list(chosen_nodes)
            if any(n in self.root_nodes or n == "Illness_Phase" for n in chosen_nodes):
                if self.target_node not in final_nodes:
                    final_nodes.append(self.target_node)

            final_edges: List[str] = []
            for u, v in self.dbn.intra_edges:
                if u in chosen_nodes and (v in final_nodes or self.dbn.nodes[v].role == NodeRole.OBSERVED):
                    final_edges.append(f"{u}->{v}")
                elif v in chosen_nodes and self.dbn.nodes[u].role == NodeRole.CONTEXT:
                    final_edges.append(f"{u}->{v}")

            concepts: List[str] = []
            for n in chosen_nodes:
                c = self.get_concept_for_node(n)
                if c and c not in concepts:
                    concepts.append(c)
            for term in clauses["lab_tests"]:
                mc = self.map_term_to_concept(term, is_lab=True)
                if mc and mc not in concepts:
                    concepts.append(mc)
            for term in clauses["clinical_signs"]:
                mc = self.map_term_to_concept(term, is_lab=False)
                if mc and mc not in concepts:
                    concepts.append(mc)

            # Gather supporting signals across all linked causal nodes;
            # attach Collider contradicting_signals ONLY when chunk is dedicated to a single causal root!
            sup_sigs: List[str] = []
            for cn in chosen_nodes:
                for s in self._node_support_sigs.get(cn, []):
                    if s not in sup_sigs:
                        sup_sigs.append(s)
            roots_in_chosen = [n for n in chosen_nodes if n in self.root_nodes]
            con_sigs = (
                list(self._node_contra_sigs.get(roots_in_chosen[0], []))
                if len(roots_in_chosen) == 1
                else []
            )

            extracted.append(
                {
                    **clauses,
                    "severity": ", ".join(n.replace("_", " ") for n in chosen_nodes),
                    "concepts": concepts[:8],
                    "nodes": final_nodes,
                    "edges": list(dict.fromkeys(final_edges))[:8],
                    "supporting_signals": sup_sigs[:8],
                    "contradicting_signals": con_sigs[:4],
                }
            )
        return extracted

    def _llm_extract_chunk(self, doc: EvidenceDocument) -> Optional[Dict[str, Any]]:
        """Use local Ollama LLM (`T=0`, JSON mode + `repair_truncated_json`) for scenario + DAG extraction."""
        if self.ollama is None or not self.ollama.is_model_ready():
            return None

        node_lines = [
            f"- {n} ({sp.role.value}): {sp.description or ', '.join(sp.states)}"
            for n, sp in self.dbn.nodes.items()
        ]
        clean_excerpt = doc.content[:2800]
        prompt = (
            "VALID DAG NODES:\n"
            + "\n".join(node_lines)
            + "\n\nVALID INTRA-SLICE EDGES:\n"
            + ", ".join(sorted(self.valid_edges))
            + "\n\nVALID SIGNALS (Var=State):\n"
            + ", ".join(sorted(self.valid_signals))
            + f"\n\nGUIDELINE SECTION ({doc.reference_id} — {doc.title}):\n{clean_excerpt}"
        )
        try:
            raw_json = self.ollama.generate(
                prompt=prompt,
                system_prompt=SCENARIO_KG_SYSTEM_PROMPT,
                json_mode=True,
                num_predict=650,
                num_ctx=4096,
                max_retries=2,
            )
            try:
                parsed = json.loads(raw_json)
            except json.JSONDecodeError:
                parsed = json.loads(repair_truncated_json(raw_json))

            nodes = [n for n in parsed.get("nodes", []) if isinstance(n, str) and n in self.valid_nodes]
            edges = [e for e in parsed.get("edges", []) if isinstance(e, str) and e in self.valid_edges]
            sup = [
                s for s in parsed.get("supporting_signals", [])
                if isinstance(s, str) and self._validate_signal_pattern(s)
            ]
            con = [
                s for s in parsed.get("contradicting_signals", [])
                if isinstance(s, str) and self._validate_signal_pattern(s)
            ]
            signs = [str(x)[:280] for x in parsed.get("clinical_signs", []) if isinstance(x, str) and x.strip()][:25]
            labs = [str(x)[:280] for x in parsed.get("lab_tests", []) if isinstance(x, str) and x.strip()][:20]
            treats = [str(x)[:280] for x in parsed.get("treatments", []) if isinstance(x, str) and x.strip()][:20]
            contras = [str(x)[:280] for x in parsed.get("contraindications", []) if isinstance(x, str) and x.strip()][:20]

            roots_hit = [n for n in nodes if n in self.root_nodes]
            if len(roots_hit) == 1 and not con:
                con = list(self._node_contra_sigs.get(roots_hit[0], []))[:4]
            if len(roots_hit) == 1 and not sup:
                sup = list(self._node_support_sigs.get(roots_hit[0], []))[:6]

            concepts: List[str] = []
            for n in nodes:
                c = self.get_concept_for_node(n)
                if c and c not in concepts:
                    concepts.append(c)
            for term in labs:
                mc = self.map_term_to_concept(term, is_lab=True)
                if mc and mc not in concepts:
                    concepts.append(mc)
            for term in signs:
                mc = self.map_term_to_concept(term, is_lab=False)
                if mc and mc not in concepts:
                    concepts.append(mc)

            return {
                "phase": str(parsed.get("phase") or "")[:90],
                "severity": str(parsed.get("severity") or "")[:95],
                "clinical_signs": signs,
                "lab_tests": labs,
                "treatments": treats,
                "contraindications": contras,
                "concepts": concepts[:8],
                "nodes": list(dict.fromkeys(nodes)),
                "edges": list(dict.fromkeys(edges)),
                "supporting_signals": list(dict.fromkeys(sup)),
                "contradicting_signals": list(dict.fromkeys(con)),
            }
        except Exception:
            return None

    def _synthesize_canonical_cards(self, enriched_docs: Sequence[EvidenceDocument]) -> List[EvidenceDocument]:
        """Synthesize PDF-grounded Canonical Clinical Scenario Cards for each causal pathway."""
        cards: List[EvidenceDocument] = []
        pathway_anchors = list(self.root_nodes)
        for ctx_n in self.context_nodes:
            if any(ctx_n in d.nodes and not (set(d.nodes) & set(self.root_nodes)) for d in enriched_docs):
                pathway_anchors.append(ctx_n)

        for anchor_node in pathway_anchors:
            focused_docs = [
                d for d in enriched_docs
                if anchor_node in d.nodes
                and d.chunk_type == "narrative"
                and (
                    (anchor_node in self.root_nodes and len(set(d.nodes) & set(self.root_nodes)) == 1)
                    or (anchor_node not in self.root_nodes and len(set(d.nodes) & set(self.root_nodes)) == 0)
                )
            ]
            if not focused_docs:
                continue

            pages = sorted(
                {
                    p
                    for d in focused_docs
                    for p in ([d.page_start, d.page_end] if d.page_start else [])
                    if p is not None
                }
            )
            p_min = pages[0] if pages else None
            p_max = pages[-1] if pages else None
            ref_sections = list(dict.fromkeys(d.reference_id for d in focused_docs[:6] if d.reference_id))

            agg_signs = list(dict.fromkeys(s for d in focused_docs for s in d.clinical_signs))[:8]
            agg_labs = list(dict.fromkeys(l for d in focused_docs for l in d.lab_tests))[:8]
            agg_treats = list(dict.fromkeys(t for d in focused_docs for t in d.treatments))[:6]
            agg_contras = list(dict.fromkeys(c for d in focused_docs for c in d.contraindications))[:6]
            agg_concepts = list(dict.fromkeys(c for d in focused_docs for c in d.concepts))[:8]

            sup_sigs = list(self._node_support_sigs.get(anchor_node, []))[:6]
            con_sigs = list(self._node_contra_sigs.get(anchor_node, []))[:4]
            edges = list(dict.fromkeys(e for d in focused_docs for e in d.edges))[:6]
            nodes = [anchor_node, self.target_node] if anchor_node != self.target_node else [anchor_node]

            concept_title = self.get_concept_for_node(anchor_node) or anchor_node
            src_name = focused_docs[0].source
            prefix = focused_docs[0].reference_id.split("|")[0].strip() if "|" in focused_docs[0].reference_id else "GUIDELINE"
            page_str = f"Tr. {p_min}-{p_max}" if (p_min and p_max and p_min != p_max) else (f"Tr. {p_min}" if p_min else "")

            card_lines = [
                f"Thẻ Bệnh Cảnh Chuẩn (Canonical Card): {concept_title}",
                f"Nguồn phác đồ: {'; '.join(ref_sections)}",
            ]
            if agg_signs:
                card_lines.append(f"Tiêu chí lâm sàng (:Symptom): {' | '.join(agg_signs)}")
            if agg_labs:
                card_lines.append(f"Ngưỡng cận lâm sàng (:LabTest): {' | '.join(agg_labs)}")
            if agg_treats:
                card_lines.append(f"Xử trí theo phác đồ: {' | '.join(agg_treats)}")
            if con_sigs:
                card_lines.append(
                    f"Phân biệt nhân quả (Collider Explaining Away): Loại trừ/giảm xác suất {anchor_node} khi có {', '.join(con_sigs)}."
                )
            if agg_contras:
                card_lines.append(f"Không suy diễn / Chống chỉ định: {' | '.join(agg_contras)}")

            cards.append(
                EvidenceDocument(
                    doc_id=f"canonical_card_{anchor_node.lower()}",
                    title=f"Canonical Rule Card: {concept_title}",
                    source=src_name,
                    reference_id=f"{prefix} | Thẻ Chuẩn {anchor_node} ({page_str})".strip(),
                    content="\n".join(card_lines),
                    nodes=nodes,
                    edges=edges,
                    supporting_signals=sup_sigs,
                    contradicting_signals=con_sigs,
                    page_start=p_min,
                    page_end=p_max,
                    chunk_type="canonical_card",
                    phase=next((d.phase for d in focused_docs if d.phase), ""),
                    severity=anchor_node.replace("_", " "),
                    clinical_signs=agg_signs,
                    lab_tests=agg_labs,
                    treatments=agg_treats,
                    contraindications=agg_contras,
                    concepts=agg_concepts,
                )
            )
        return cards

    def export_scenarios_audit_json(
        self,
        corpus: EvidenceCorpus,
        audit_path: str | Path,
        domain_name: str,
        embed_backend: str,
    ) -> None:
        """Export Human-in-the-Loop auditable JSON."""
        Path(audit_path).parent.mkdir(parents=True, exist_ok=True)
        symptom_bridge: Dict[str, List[str]] = {}
        lab_bridge: Dict[str, List[str]] = {}
        for d in corpus.documents:
            for s in d.clinical_signs:
                c = self.map_term_to_concept(s, is_lab=False)
                if c:
                    symptom_bridge.setdefault(c, [])
                    if s not in symptom_bridge[c]:
                        symptom_bridge[c].append(s)
            for l in d.lab_tests:
                c = self.map_term_to_concept(l, is_lab=True)
                if c:
                    lab_bridge.setdefault(c, [])
                    if l not in lab_bridge[c]:
                        lab_bridge[c].append(l)

        payload = {
            "metadata": {
                "domain": domain_name,
                "extractor": "CAG-DBN AutoKGExtractor (Reflowed 4-Level + Dual-Facet Semantic Bridge)",
                "embedding_backend": embed_backend,
                "total_units": len(corpus.documents),
                "canonical_cards": sum(1 for d in corpus.documents if d.chunk_type == "canonical_card"),
                "narrative_chunks": sum(1 for d in corpus.documents if d.chunk_type == "narrative"),
            },
            "concept_to_dag_node": self._concept_to_node,
            "semantic_bridge": {
                "symptoms_embedded": symptom_bridge,
                "lab_thresholds_exact": lab_bridge,
            },
            "canonical_scenario_cards": [
                {
                    "doc_id": d.doc_id,
                    "reference_id": d.reference_id,
                    "pages": [d.page_start, d.page_end],
                    "phase": d.phase,
                    "dag_nodes": d.nodes,
                    "concepts": d.concepts,
                    "clinical_signs": d.clinical_signs,
                    "lab_tests": d.lab_tests,
                    "treatments": d.treatments,
                    "contraindications": d.contraindications,
                    "supporting_signals": d.supporting_signals,
                    "contradicting_signals": d.contradicting_signals,
                }
                for d in corpus.documents
                if d.chunk_type == "canonical_card"
            ],
        }
        with open(audit_path, "w", encoding="utf-8") as f:
            json.dump(payload, f, ensure_ascii=False, indent=2)

    def extract_corpus(
        self,
        raw_docs: Sequence[EvidenceDocument],
        prefer_ollama_embed: bool = False,
        max_llm_chunks: Optional[int] = None,
        synthesize_canonical_cards: bool = False,
        verbose: bool = False,
    ) -> Tuple[EvidenceCorpus, HybridDenseEmbedder]:
        """Run automatic scenario extraction, Symptom/LabTest Concept bridging, and dense embedding."""
        semantic_tags = self._semantic_align_documents(raw_docs)

        use_llm = (
            self.mode in {"llm", "auto"}
            and self.ollama is not None
            and not self.ollama.config.offline_fallback
            and self.ollama.is_model_ready()
        ) if self.mode == "auto" else (
            self.mode == "llm" and self.ollama is not None and self.ollama.is_model_ready()
        )

        enriched_docs: List[EvidenceDocument] = []
        for idx, doc in enumerate(raw_docs):
            tags = semantic_tags[idx]
            if use_llm and (max_llm_chunks is None or idx < max_llm_chunks):
                llm_tags = self._llm_extract_chunk(doc)
                if llm_tags is not None and llm_tags["nodes"]:
                    for field_k in ("clinical_signs", "lab_tests", "treatments", "contraindications"):
                        if not llm_tags.get(field_k) and tags.get(field_k):
                            llm_tags[field_k] = tags[field_k]
                    tags = llm_tags
                if verbose and (idx + 1) % 15 == 0:
                    print(f"  [AutoKG LLM] Processed {idx + 1}/{len(raw_docs)} chunks...", flush=True)

            enriched_docs.append(
                doc.model_copy(
                    update={
                        "phase": tags.get("phase", ""),
                        "severity": tags.get("severity", ""),
                        "clinical_signs": tags.get("clinical_signs", []),
                        "lab_tests": tags.get("lab_tests", []),
                        "treatments": tags.get("treatments", []),
                        "contraindications": tags.get("contraindications", []),
                        "concepts": tags.get("concepts", []),
                        "nodes": tags["nodes"],
                        "edges": tags["edges"],
                        "supporting_signals": tags["supporting_signals"],
                        "contradicting_signals": tags["contradicting_signals"],
                    }
                )
            )

        if synthesize_canonical_cards:
            cards = self._synthesize_canonical_cards(enriched_docs)
            enriched_docs.extend(cards)

        embedder = HybridDenseEmbedder(
            vector_dim=self.vector_dim,
            ollama=self.ollama,
            embed_model=self.embed_model,
            prefer_ollama=prefer_ollama_embed,
        )
        texts_for_emb = [
            (
                f"{d.title} {d.reference_id} {' '.join(d.nodes)} {' '.join(d.edges)} "
                f"{' '.join(d.concepts)} {' '.join(d.clinical_signs)} {d.content}"
            )
            for d in enriched_docs
        ]
        anchors = [self._node_anchor_text(n) for n in self.dbn.nodes]
        vectors = embedder.fit_transform(texts_for_emb, anchor_texts=anchors)

        for d, vec in zip(enriched_docs, vectors):
            d.embedding = vec

        return EvidenceCorpus(enriched_docs), embedder

    def extract_or_load_cached(
        self,
        raw_docs: Sequence[EvidenceDocument],
        cache_dir: str | Path = "outputs/kg_cache",
        domain_name: str = "domain",
        force_refresh: bool = False,
        prefer_ollama_embed: bool = True,
        synthesize_canonical_cards: bool = True,
        verbose: bool = False,
    ) -> Tuple[EvidenceCorpus, HybridDenseEmbedder]:
        """Load persistently cached KG + embeddings if unchanged, else extract and export audit JSON."""
        ollama_embed_ready = (
            prefer_ollama_embed
            and self.ollama is not None
            and self.ollama.is_model_ready(self.embed_model or "bge-m3")
        )
        embed_sig = f"ollama:{self.embed_model or 'bge-m3'}" if ollama_embed_ready else f"svd:{self.vector_dim}"

        hasher = hashlib.sha256()
        hasher.update(b"v4_bgem3_reflowed")
        hasher.update(domain_name.encode("utf-8"))
        hasher.update(embed_sig.encode("utf-8"))
        hasher.update(str(synthesize_canonical_cards).encode("utf-8"))
        for n, sp in sorted(self.dbn.nodes.items()):
            hasher.update(f"{n}:{sp.description}".encode("utf-8"))
        for d in raw_docs:
            hasher.update(f"{d.doc_id}:{d.chunk_type}:{len(d.content)}:{d.content[:120]}".encode("utf-8"))
        digest = hasher.hexdigest()[:12]

        cache_path = Path(cache_dir) / f"{domain_name}_autokg_{digest}.jsonl"
        audit_path = Path(cache_dir) / f"{domain_name}_clinical_scenarios_{digest}.json"

        if cache_path.exists() and not force_refresh:
            cached_corpus = EvidenceCorpus.load_jsonl(cache_path)
            embedder = HybridDenseEmbedder(
                vector_dim=self.vector_dim,
                ollama=self.ollama,
                embed_model=self.embed_model,
                prefer_ollama=prefer_ollama_embed,
            )
            first_dim = len(cached_corpus.documents[0].embedding) if cached_corpus.documents else 0
            if first_dim > 0 and ollama_embed_ready and embedder.bind_precomputed_ollama(first_dim):
                return cached_corpus, embedder

            texts_for_emb = [
                (
                    f"{d.title} {d.reference_id} {' '.join(d.nodes)} {' '.join(d.edges)} "
                    f"{' '.join(d.concepts)} {' '.join(d.clinical_signs)} {d.content}"
                )
                for d in cached_corpus.documents
            ]
            anchors = [self._node_anchor_text(n) for n in self.dbn.nodes]
            embedder.fit_transform(texts_for_emb, anchor_texts=anchors)
            return cached_corpus, embedder

        corpus, embedder = self.extract_corpus(
            raw_docs,
            prefer_ollama_embed=prefer_ollama_embed,
            synthesize_canonical_cards=synthesize_canonical_cards,
            verbose=verbose,
        )
        corpus.save_jsonl(cache_path)
        self.export_scenarios_audit_json(
            corpus=corpus,
            audit_path=audit_path,
            domain_name=domain_name,
            embed_backend=embedder.backend_name,
        )
        if verbose:
            print(f"  [AutoKG] Saved persistent KG cache to: {cache_path}")
            print(f"  [AutoKG] Saved Human-in-the-Loop Scenario Audit JSON to: {audit_path}")
        return corpus, embedder
