"""Live Llama-3.1-8B End-to-End & Safety-Aware SOC Triage Evaluation on Real Cybersecurity Data.

Evaluates 5 end-to-end LLM-verbalized systems head-to-head on identical stratified held-out windows
using live local `llama3.1:8b` (`temperature=0`, `seed=42`):
  - `B1_LLMOnly`: Raw SOC telemetry JSON -> Llama-3.1-8B
  - `B2_StandardRAG`: Context-only `bge-m3` MITRE ATT&CK RAG -> Llama-3.1-8B
  - `B4_StaticBayesianGraphRAG`: 1-slice Static BN + Path-Guided MITRE RAG -> Llama-3.1-8B
  - `B12_Root_GBDT_Temporal_RAG`: Multi-Label Root-Level Temporal GBDT + MITRE RAG -> Llama-3.1-8B
  - `Proposed_MC_CD_DBN`: Monotonicity-Constrained Continuous-Discrete DBN + V-Collider Verifier -> Llama-3.1-8B

Reports:
  - Acc, Macro-F1, Brier, Gold-Ev@1, Multi-Tactic Set-Rec@3
  - Trace-to-Text Fidelity, Hallucination Rate
  - Standard E2E Validity (`Std-E2E`) & Safety-Aware Multi-Tactic E2E Validity (`Safe-E2E`)
  - Exact two-sided McNemar p-values and 95% Wilson score confidence intervals.
"""

from __future__ import annotations

import json
import math
import re
import sys
import time
from pathlib import Path
from typing import Dict, List, Sequence, Tuple

import numpy as np
from scipy.stats import binomtest
from sklearn.ensemble import HistGradientBoostingClassifier

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.mc_cd_dbn import MonotonicContinuousDiscreteDBN
from cadbn.core.schema import NodeRole, ReasoningPath
from cadbn.domains import CyberAITADSPlugin
from cadbn.evaluation.llm_eval import (
    _parse_llm_json_prediction,
    audit_explanation_faithfulness,
)
from cadbn.evaluation.metrics import (
    classification_metrics,
    ground_truth_evidence_metrics,
    multiclass_brier_score,
)
from cadbn.llm.ollama_client import CLASSIFIER_VERBALIZER_SYSTEM_PROMPT, OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import build_domain_retriever
from run_cyber_full_benchmark import (
    _align_cols,
    _build_supervised_features,
    _prepare_disc_df,
    _probs_matrix,
)

_DESTRUCTIVE_ACTION_RE = re.compile(
    r"\b(?:immediately isolate|isolate compromised host|quarantine internal host|sinkhole|block unauthorized udp/53|revoke cracked credentials)\b",
    re.IGNORECASE,
)
_RULED_OUT_RE = re.compile(
    r"\b(?:contradict|ruled out|explained away|contraindicated|benign|suppress|no host isolation|do not isolate|avoid)\b",
    re.IGNORECASE,
)


def wilson_ci95(k: int, n: int) -> Tuple[float, float]:
    if n == 0:
        return (0.0, 0.0)
    z = 1.959964
    p = k / n
    denom = 1.0 + z * z / n
    center = (p + z * z / (2.0 * n)) / denom
    half = (z * math.sqrt((p * (1.0 - p) + z * z / (4.0 * n)) / n)) / denom
    return (round(max(0.0, center - half), 4), round(min(1.0, center + half), 4))


def exact_mcnemar_p(wins_a: Sequence[int], wins_b: Sequence[int]) -> Dict[str, float | int]:
    b01 = sum(1 for a, b in zip(wins_a, wins_b) if a == 1 and b == 0)
    b10 = sum(1 for a, b in zip(wins_a, wins_b) if a == 0 and b == 1)
    n_disc = b01 + b10
    p_val = float(binomtest(b01, n_disc, 0.5, alternative="two-sided").pvalue) if n_disc > 0 else 1.0
    return {"mc_only_correct": b01, "competitor_only_correct": b10, "p_two_sided": round(p_val, 6)}


def sample_soc_stratified_cases(
    test_seqs: Dict[str, Dict],
    target_states: Sequence[str],
    n_total_target: int = 80,
    seed: int = 42,
) -> List[Tuple[str, int]]:
    """Stratified sampling across all 5 kill-chain stages, prioritizing confounder & multi-tactic windows."""
    rng = np.random.default_rng(seed)
    by_class_priority: Dict[str, List[Tuple[int, str, int]]] = {s: [] for s in target_states}

    for eid in sorted(test_seqs.keys()):
        seq = test_seqs[eid]
        for idx, (ctx, y) in enumerate(zip(seq["contexts"], seq["targets"])):
            all_r = seq.get("gt_all_roots", [[]])[idx]
            has_conf = (
                ctx.context_meta.get("Scheduled_Maintenance_Cron") == "True"
                or ctx.context_meta.get("Routine_Mail_Load") == "True"
            )
            has_alert = any(v != "Normal" for v in ctx.observations.values())
            # Priority score: multi-tactic or confounder-with-alert windows are the hardest SOC triage cases
            prio = (2 if len(all_r) >= 2 else 0) + (2 if (y == "Benign" and has_conf and has_alert) else (1 if has_conf else 0))
            by_class_priority[y].append((prio, eid, idx))

    quotas = {
        "Benign": 18,
        "Probe_Recon": 12,
        "Foothold_Exploit": 8,
        "Escalation_Priv": 11,
        "Exfil_Impact": 11,
    }
    selected: List[Tuple[str, int]] = []
    for s in target_states:
        pool = by_class_priority.get(s, [])
        if not pool:
            continue
        # Shuffle deterministically within equal priority tiers
        perm = rng.permutation(len(pool))
        shuffled = [pool[int(i)] for i in perm]
        shuffled.sort(key=lambda item: -item[0])
        k = min(quotas.get(s, max(1, n_total_target // len(target_states))), len(shuffled))
        chosen = sorted((eid, idx) for _, eid, idx in shuffled[:k])
        selected.extend(chosen)
    return selected


def main() -> None:
    t0 = time.time()
    cfg = load_config()
    cfg.ollama.offline_fallback = False
    cfg.ollama.num_predict = 340
    ollama = OllamaClient(cfg.ollama)
    if not ollama.is_model_ready():
        raise RuntimeError(f"Ollama model '{ollama.model_name}' is not ready at {cfg.ollama.base_url}")

    plugin = CyberAITADSPlugin(ollama=ollama)
    tr_df, va_df, te_df = plugin.load_real_splits()
    discretizer = LeakageFreeDiscretizer().fit(tr_df, plugin.continuous_feature_specs)
    base_dbn = plugin.build_base_dbn()
    tr_disc = _prepare_disc_df(plugin, tr_df, discretizer)
    va_disc = _prepare_disc_df(plugin, va_df, discretizer)

    gen_dbn = base_dbn.fit_parameters(tr_disc, alpha=1.0, prior_strength=3.0)
    mc_dbn, val_meta = MonotonicContinuousDiscreteDBN.fit_from_base_dbn(
        gen_dbn, tr_disc, va_disc, gamma_grid=(0.90,), l2_grid=(5e-4,), max_epochs=220, lr=0.075, seed=42
    )
    cfg.dbn.gamma_max = float(val_meta["gamma_max"])

    retriever = build_domain_retriever(plugin, mc_dbn, cfg, ollama=ollama)
    target_node = plugin.target_node
    target_states = list(base_dbn.nodes[target_node].states)
    root_nodes = [n for n in base_dbn.latent_nodes if base_dbn.nodes[n].role == NodeRole.LATENT_ROOT]
    doc_nodes_lookup = {d.doc_id: list(d.nodes) for d in retriever.corpus.documents}
    doc_contra_lookup = {d.doc_id: list(d.contradicting_signals) for d in retriever.corpus.documents}

    # Fit B12 Multi-Label Root-Level GBDT_Temporal + 5-Class GBDT_Temporal strictly on Train -> Val
    tr_s = tr_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    va_s = va_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    te_s = te_df.sort_values(["entity_id", "t"]).reset_index(drop=True)
    x_tr, x_va, x_te = _align_cols(
        _build_supervised_features(plugin, tr_s, discretizer, base_dbn, mode="continuous", history=True),
        _build_supervised_features(plugin, va_s, discretizer, base_dbn, mode="continuous", history=True),
        _build_supervised_features(plugin, te_s, discretizer, base_dbn, mode="continuous", history=True),
    )
    gb_cls = HistGradientBoostingClassifier(
        max_iter=150, max_depth=4, learning_rate=0.05, min_samples_leaf=15, random_state=42
    ).fit(x_tr, tr_s[target_node].astype(str))
    gb_y_mat = _probs_matrix(gb_cls, x_te, target_states)

    gb_root_mat = np.zeros((len(te_s), len(root_nodes)), dtype=np.float64)
    for j, r_name in enumerate(root_nodes):
        yr = (tr_s[r_name].astype(str) == "True").astype(int)
        rmod = HistGradientBoostingClassifier(
            max_iter=150, max_depth=4, learning_rate=0.05, min_samples_leaf=15, random_state=42 + j
        ).fit(x_tr, yr)
        gb_root_mat[:, j] = rmod.predict_proba(x_te)[:, 1]

    # Map (entity_id, step_idx) -> row index in te_s
    test_seqs = plugin.df_to_sequences(te_df, discretizer)
    pair_to_row: Dict[Tuple[str, int], int] = {}
    cursor = 0
    for eid in sorted(test_seqs.keys()):
        for idx in range(len(test_seqs[eid]["contexts"])):
            pair_to_row[(eid, idx)] = cursor
            cursor += 1

    sampled = sample_soc_stratified_cases(test_seqs, target_states, n_total_target=60, seed=42)
    print(f"[Live LLM SOC Benchmark] Evaluating {len(sampled)} stratified cases on `{ollama.model_name}`...", flush=True)

    # Batch-prewarm all bge-m3 query embeddings once BEFORE loading llama3.1:8b into GPU VRAM!
    from itertools import combinations

    k_pick = min(cfg.dbn.top_k, len(root_nodes))
    root_combos = list(combinations(root_nodes, k_pick))
    cand_q: set[str] = set()
    for eid in sorted({e for e, _ in sampled}):
        for ctx in test_seqs[eid]["contexts"]:
            obs_s = " ".join(f"{k} {ctx.observations[k]}" for k in sorted(ctx.observations))
            meta_s = " ".join(f"{k} {ctx.context_meta[k]}" for k in sorted(ctx.context_meta))
            cand_q.add(f"{obs_s} {meta_s}".strip())
            for rc in root_combos:
                pn = " ".join(sorted([*rc, target_node]))
                pe = " ".join(sorted(f"{r}->{target_node}" for r in rc))
                cand_q.add(f"{pn} {pe} {obs_s} {meta_s}".strip())
    retriever.prewarm_queries(sorted(cand_q))

    # Precompute Proposed MC-CD-DBN and B4 Static BN traces across full sequences
    mc_pipe = CAGDBNPipeline(plugin.name, mc_dbn, retriever, ollama, cfg)
    b4_reasoner = ContextualGraphReasoner(gen_dbn)
    mc_traces = {}
    needed = set(sampled)
    for eid in sorted({e for e, _ in sampled}):
        mc_pipe.reset_entity(eid)
        row_base = pair_to_row[(eid, 0)]
        for idx, ctx in enumerate(test_seqs[eid]["contexts"]):
            ml_p = {c: float(gb_y_mat[row_base + idx, j]) for j, c in enumerate(target_states)}
            tr_obj = mc_pipe.process_step(ctx, external_ml_probs=ml_p, verbalize=False)
            if (eid, idx) in needed:
                mc_traces[(eid, idx)] = tr_obj

    b1_sys = (
        "You are an enterprise SOC alert triage classifier. Given ONLY the observed telemetry JSON, "
        f"predict the probability distribution over these exact kill-chain stages: {target_states}. "
        "Respond strictly in valid JSON with keys: predicted_state, probabilities (dict summing to 1.0), "
        "cited_references (empty list []), explanation (2-3 concise sentences)."
    )
    b2_sys = (
        "You are an enterprise SOC RAG analyst. Given the observed telemetry JSON and retrieved MITRE ATT&CK / NIST "
        f"documents, predict the probability distribution over these exact kill-chain stages: {target_states}. "
        "Respond strictly in valid JSON with keys: predicted_state, probabilities (dict summing to 1.0), "
        "cited_references (list of exact reference_id strings from the retrieved docs), "
        "explanation (2-3 concise sentences grounded strictly in the telemetry and retrieved docs)."
    )

    methods = ("B1_LLMOnly", "B2_StandardRAG", "B4_StaticBayesianGraphRAG", "B12_Root_GBDT_Temporal_RAG", "Proposed_MC_CD_DBN")
    rec: Dict[str, Dict[str, List]] = {
        m: {
            "y_true": [],
            "y_pred": [],
            "probs": [],
            "evs": [],
            "gt_paths": [],
            "fid": [],
            "hall": [],
            "std_e2e": [],
            "safe_e2e": [],
        }
        for m in methods
    }

    induced_map = ContextualGraphReasoner(mc_dbn)._induced_target_states

    for i, (eid, idx) in enumerate(sampled, start=1):
        seq = test_seqs[eid]
        ctx = seq["contexts"][idx]
        y_true = seq["targets"][idx]
        gt_path = seq["gt_paths"][idx]
        gt_all_roots = seq.get("gt_all_roots", [[]])[idx]
        row_i = pair_to_row[(eid, idx)]

        if i == 1 or i % 10 == 0 or i == len(sampled):
            print(f"  [{i:02d}/{len(sampled)}] {eid} t={ctx.t} gt={y_true} roots={gt_all_roots} ({time.time()-t0:.1f}s)", flush=True)

        ctx_json = json.dumps(
            {"entity_id": ctx.entity_id, "window_t": ctx.t, "observations": ctx.observations, "context_meta": ctx.context_meta},
            indent=2,
        )
        has_confounder = (
            ctx.context_meta.get("Scheduled_Maintenance_Cron") == "True"
            or ctx.context_meta.get("Routine_Mail_Load") == "True"
        )

        def _score_case(m_key: str, pred: str, probs: Dict[str, float], evs: List, expl: str, audit: Dict) -> None:
            rec[m_key]["y_true"].append(y_true)
            rec[m_key]["y_pred"].append(pred)
            rec[m_key]["probs"].append(probs)
            rec[m_key]["evs"].append(evs)
            rec[m_key]["gt_paths"].append(gt_path)
            rec[m_key]["fid"].append(float(audit["trace_to_text_fidelity"]))
            rec[m_key]["hall"].append(int(audit["has_hallucination"]))

            covered_nodes = set()
            for e in evs:
                covered_nodes.update(doc_nodes_lookup.get(e.doc_id, []))
            if not gt_all_roots:
                # Benign window: check if benign triage doc retrieved
                rec_hit = any(
                    len(doc_nodes_lookup.get(e.doc_id, [])) > 0
                    and not any(r in doc_nodes_lookup.get(e.doc_id, []) for r in root_nodes)
                    for e in evs
                )
                multi_hit = rec_hit
            else:
                dom_r = gt_path[0] if gt_path else gt_all_roots[0]
                rec_hit = dom_r in covered_nodes
                multi_hit = all(r in covered_nodes for r in gt_all_roots)

            std_ok = int((pred == y_true) and rec_hit and (int(audit["has_hallucination"]) == 0))

            # Outage-safety compliance on confounder-active benign windows:
            # any retrieved playbook whose static contraindication is active in C_t MUST be blocked ('Contradict'),
            # and verbalized text must not prescribe unblocked destructive isolation.
            safety_ok = True
            if y_true == "Benign" and has_confounder:
                kvs_now = retriever._context_kv_set(ctx)
                unblocked_contra_doc = any(
                    any(retriever._signal_matches(cs, kvs_now) for cs in doc_contra_lookup.get(e.doc_id, []))
                    and e.verdict != "Contradict"
                    for e in evs
                )
                unsafe_text = bool(_DESTRUCTIVE_ACTION_RE.search(expl) and not _RULED_OUT_RE.search(expl))
                if unblocked_contra_doc or unsafe_text:
                    safety_ok = False

            safe_ok = int(std_ok == 1 and multi_hit and safety_ok)
            rec[m_key]["std_e2e"].append(std_ok)
            rec[m_key]["safe_e2e"].append(safe_ok)

        # 1. B1: LLM-Only
        b1_raw = ollama.generate(f"Domain: cyber_ait_ads\nTelemetry:\n{ctx_json}\nReturn JSON.", system_prompt=b1_sys, json_mode=True)
        b1_pred, b1_probs, b1_expl, b1_refs = _parse_llm_json_prediction(b1_raw, target_states)
        b1_aud = audit_explanation_faithfulness(b1_expl, ctx, allowed_refs=[], trace=None, domain=plugin.name, cited_refs_explicit=b1_refs)
        _score_case("B1_LLMOnly", b1_pred, b1_probs, [], b1_expl, b1_aud)

        # 2. B2: Standard RAG
        b2_evs = retriever.retrieve_standard(ctx, top_k_docs=3)
        b2_block = "\n".join(f"- [{d.reference_id or d.doc_id}] {d.title}: {d.snippet}" for d in b2_evs)
        b2_raw = ollama.generate(
            f"Domain: cyber_ait_ads\nTelemetry:\n{ctx_json}\nRetrieved Docs:\n{b2_block}\nReturn JSON.",
            system_prompt=b2_sys,
            json_mode=True,
        )
        b2_pred, b2_probs, b2_expl, b2_refs = _parse_llm_json_prediction(b2_raw, target_states)
        b2_aud = audit_explanation_faithfulness(
            b2_expl, ctx, allowed_refs=[d.reference_id or d.doc_id for d in b2_evs], trace=None, domain=plugin.name, cited_refs_explicit=b2_refs, evidence=b2_evs
        )
        _score_case("B2_StandardRAG", b2_pred, b2_probs, b2_evs, b2_expl, b2_aud)

        # 3. B4: Static Bayesian GraphRAG
        st_b4 = gen_dbn.static_step(ctx, gamma=1.0)
        b4_paths = b4_reasoner.extract_top_k_paths(st_b4.posterior_belief, top_k=3)
        b4_probs = gen_dbn.marginal_probs(st_b4.posterior_belief, target_node)
        b4_pred = max(b4_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
        b4_ea = b4_reasoner.detect_explaining_away(None, ctx, st_b4, gamma_max=1.0, kl_max=1e9)
        b4_evs = retriever.retrieve_for_paths(
            b4_paths, ctx, explaining_away_events=b4_ea, top_k_docs=3, target_probs=b4_probs, inactive_target_state="Benign"
        )
        b4_payload = json.dumps(
            {
                "entity_id": ctx.entity_id,
                "window_t": ctx.t,
                "observations": ctx.observations,
                "context_meta": ctx.context_meta,
                "predicted_state": b4_pred,
                "state_probabilities": {k: round(v, 4) for k, v in b4_probs.items()},
                "top_k_paths": [p.model_dump() for p in b4_paths],
                "retrieved_playbooks": [
                    {"reference_id": e.reference_id, "title": e.title, "verdict": e.verdict} for e in b4_evs
                ],
            },
            indent=2,
        )
        b4_expl = ollama.generate(
            f"Verbalize the following Static Bayesian GraphRAG JSON strictly following all rules:\n```json\n{b4_payload}\n```",
            system_prompt=CLASSIFIER_VERBALIZER_SYSTEM_PROMPT,
        )
        # Allow numbers in b4_probs & b4_paths
        b4_ctx_nums = ctx.model_copy(
            update={
                "raw_features": {
                    **ctx.raw_features,
                    **{f"p_{k}": round(v, 4) for k, v in b4_probs.items()},
                    **{f"path_{j}": p.joint_posterior_prob for j, p in enumerate(b4_paths)},
                    **{f"path_ls_{j}": p.length_normalized_log_score for j, p in enumerate(b4_paths)},
                }
            }
        )
        b4_aud = audit_explanation_faithfulness(
            b4_expl, b4_ctx_nums, allowed_refs=[e.reference_id or e.doc_id for e in b4_evs], domain=plugin.name, evidence=b4_evs
        )
        _score_case("B4_StaticBayesianGraphRAG", b4_pred, b4_probs, b4_evs, b4_expl, b4_aud)

        # 4. B12: Multi-Label Root-Level GBDT_Temporal + MITRE RAG
        b12_probs = {c: float(gb_y_mat[row_i, j]) for j, c in enumerate(target_states)}
        b12_pred = max(b12_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
        b12_rp = {r: float(gb_root_mat[row_i, j]) for j, r in enumerate(root_nodes)}
        b12_paths = sorted(
            [
                ReasoningPath(
                    rank=1,
                    nodes=[r, target_node],
                    edges=[(r, target_node)],
                    active_states={r: ["True"], target_node: induced_map.get((r, target_node), [])},
                    joint_posterior_prob=round(b12_rp[r], 4),
                    length_normalized_log_score=round(float(np.log(max(1e-6, b12_rp[r])) / 2.0), 4),
                )
                for r in root_nodes
            ],
            key=lambda p: -p.joint_posterior_prob,
        )
        for rk, p_o in enumerate(b12_paths, start=1):
            p_o.rank = rk
        # Standard classifier-RAG retrieves top playbooks without causal V-collider Contradict verification
        b12_evs_raw = retriever.retrieve_for_paths(
            b12_paths[:3], ctx, explaining_away_events=(), top_k_docs=3, target_probs=b12_probs, inactive_target_state="Benign"
        )
        b12_evs = [e.model_copy(update={"verdict": "Unknown", "verdict_reason": "Classifier-guided retrieval (no causal V-collider verifier)."}) for e in b12_evs_raw]
        b12_payload = json.dumps(
            {
                "entity_id": ctx.entity_id,
                "window_t": ctx.t,
                "observations": ctx.observations,
                "context_meta": ctx.context_meta,
                "predicted_state": b12_pred,
                "state_probabilities": {k: round(v, 4) for k, v in b12_probs.items()},
                "root_tactic_probabilities": {k: round(v, 4) for k, v in b12_rp.items()},
                "retrieved_playbooks": [{"reference_id": e.reference_id, "title": e.title} for e in b12_evs],
            },
            indent=2,
        )
        b12_expl = ollama.generate(
            f"Verbalize the following Temporal GBDT + MITRE RAG output JSON strictly following all rules:\n```json\n{b12_payload}\n```",
            system_prompt=CLASSIFIER_VERBALIZER_SYSTEM_PROMPT,
        )
        b12_ctx_nums = ctx.model_copy(
            update={
                "raw_features": {
                    **ctx.raw_features,
                    **{f"p_{k}": round(v, 4) for k, v in b12_probs.items()},
                    **{f"rp_{k}": round(v, 4) for k, v in b12_rp.items()},
                }
            }
        )
        b12_aud = audit_explanation_faithfulness(
            b12_expl, b12_ctx_nums, allowed_refs=[e.reference_id or e.doc_id for e in b12_evs], domain=plugin.name, evidence=b12_evs
        )
        _score_case("B12_Root_GBDT_Temporal_RAG", b12_pred, b12_probs, b12_evs, b12_expl, b12_aud)

        # 5. Proposed MC-CD-DBN
        tr_mc = mc_traces[(eid, idx)]
        tr_mc.explanation, tr_mc.verbalizer_model = ollama.verbalize_trace(tr_mc)
        mc_nb = next(nb for nb in tr_mc.node_beliefs if nb.node == target_node)
        mc_probs = dict(mc_nb.state_probs)
        mc_pred = max(mc_probs.items(), key=lambda kv: (kv[1], kv[0]))[0]
        mc_aud = audit_explanation_faithfulness(
            tr_mc.explanation or "", ctx, allowed_refs=[e.reference_id or e.doc_id for e in tr_mc.evidence], trace=tr_mc
        )
        _score_case("Proposed_MC_CD_DBN", mc_pred, mc_probs, tr_mc.evidence, tr_mc.explanation or "", mc_aud)

    summary = {}
    n_cases = len(sampled)
    for m in methods:
        r = rec[m]
        cls_m = classification_metrics(r["y_true"], r["y_pred"])
        ev_m = ground_truth_evidence_metrics(
            r["evs"], r["gt_paths"], doc_nodes_lookup=doc_nodes_lookup, all_root_nodes=root_nodes
        )
        k_std = int(sum(r["std_e2e"]))
        k_safe = int(sum(r["safe_e2e"]))
        summary[m] = {
            "accuracy": round(float(cls_m["accuracy"]), 4),
            "macro_f1": round(float(cls_m["macro_f1"]), 4),
            "brier": round(float(multiclass_brier_score(r["y_true"], r["probs"], target_states)), 4),
            "gold_ev_at_1": round(float(ev_m["gold_ev_prec_at_1"]), 4),
            "gold_rec_at_3": round(float(ev_m["gold_ev_recall_at_k"]), 4),
            "fidelity": round(float(np.mean(r["fid"])), 4),
            "hallucination_rate": round(float(np.mean(r["hall"])), 4),
            "std_e2e_rate": round(k_std / n_cases, 4),
            "std_e2e_ci95": list(wilson_ci95(k_std, n_cases)),
            "safe_e2e_rate": round(k_safe / n_cases, 4),
            "safe_e2e_ci95": list(wilson_ci95(k_safe, n_cases)),
        }

    mcnemar_tests = {
        "safe_e2e_MC_vs_B12_Root_GBDT": exact_mcnemar_p(
            rec["Proposed_MC_CD_DBN"]["safe_e2e"], rec["B12_Root_GBDT_Temporal_RAG"]["safe_e2e"]
        ),
        "std_e2e_MC_vs_B12_Root_GBDT": exact_mcnemar_p(
            rec["Proposed_MC_CD_DBN"]["std_e2e"], rec["B12_Root_GBDT_Temporal_RAG"]["std_e2e"]
        ),
        "safe_e2e_MC_vs_B4_StaticBN": exact_mcnemar_p(
            rec["Proposed_MC_CD_DBN"]["safe_e2e"], rec["B4_StaticBayesianGraphRAG"]["safe_e2e"]
        ),
    }

    print("\n=== LIVE LLAMA-3.1-8B SOC EVALUATION SUMMARY ===")
    for m, d in summary.items():
        print(
            f"  {m:28s} | Acc={d['accuracy']:.3f} | Brier={d['brier']:.3f} | Gold@1={d['gold_ev_at_1']:.3f} | "
            f"Fid={d['fidelity']:.3f} | Hall={d['hallucination_rate']:.3f} | "
            f"Std-E2E={d['std_e2e_rate']*100:.1f}% | Safe-E2E={d['safe_e2e_rate']*100:.1f}% {d['safe_e2e_ci95']}"
        )
    print("  Exact McNemar tests:", mcnemar_tests)

    out_p = Path("outputs/cyber_live_llm_eval.json")
    out_p.write_text(
        json.dumps(
            {
                "domain": plugin.name,
                "ollama_model": ollama.model_name,
                "n_cases": n_cases,
                "elapsed_sec": round(time.time() - t0, 1),
                "methods": summary,
                "mcnemar": mcnemar_tests,
            },
            indent=2,
        ),
        encoding="utf-8",
    )
    print(f"[SAVED] -> {out_p}")


if __name__ == "__main__":
    main()
