"""Combine the 60-case LLM reports into one table: E2E-Proxy with bootstrap CI and exact McNemar tests against CAG-DBN.

Run after run_llm_axis5_eval.py, run_b4_b8_llm_eval.py and run_b6_tog_eval.py. Retrieval of the CAG-DBN and B2 cases is
repeated to get Rec@3 per case, and must match the stored averages. Needs Ollama (query embeddings, and 10
verbalizations to measure their time); takes about two minutes.
"""

from __future__ import annotations

import json
import sys
import time
from pathlib import Path

import numpy as np
from scipy.stats import binomtest

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.metrics import ground_truth_evidence_metrics
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.retriever import build_domain_retriever

OUT = Path("outputs")


def load(name: str) -> dict:
    return json.loads((OUT / f"med_dengue_{name}.json").read_text(encoding="utf-8"))


def row(m: dict) -> dict:
    """The reports name some metrics differently."""
    names = {
        "accuracy": ("accuracy",), "macro_f1": ("macro_f1",), "brier": ("brier_score", "brier"), "ece": ("ece",),
        "gold_at_1": ("gold_ev_prec_at_1", "gold_ev_at_1"), "rec_at_3": ("gold_ev_recall_at_k", "gold_rec_at_3"),
        "fidelity": ("trace_to_text_fidelity", "fidelity"), "hallucination_rate": ("hallucination_rate",),
    }
    return {k: next(m[n] for n in options if n in m) for k, options in names.items()}


def main() -> None:
    base_cfg = load_config()
    base_cfg.ollama.offline_fallback = False
    cfg = base_cfg.for_domain("med_dengue")
    plugin = MedDenguePlugin(med_dir="MEDdataset")
    train, _, test = plugin.load_real_splits()
    disc = LeakageFreeDiscretizer().fit(train, plugin.continuous_feature_specs)
    dbn = plugin.build_base_dbn().fit_parameters(
        train, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
    )
    ollama = OllamaClient(cfg.ollama)
    retriever = build_domain_retriever(plugin, dbn, cfg, ollama=ollama)
    seqs = plugin.df_to_sequences(test, disc)
    doc_nodes = {d.doc_id: list(d.nodes) for d in retriever.corpus.documents}
    roots = [n for n in dbn.latent_nodes if n != plugin.target_node]

    axis5, b4_b8 = load("llm_axis5_report"), load("b4_b8_llm_n60")
    b6 = load("supplemental")["b6_tog_llm_graph_agent_n60"]
    cases = axis5["cases"]
    recall = {"CAG_DBN": [], "B2": []}
    seconds = []
    for i, case in enumerate(cases):
        seq = seqs[case["entity_id"]]
        pipeline = CAGDBNPipeline(plugin.name, dbn, retriever, ollama, base_cfg)
        for ctx, gt_path in zip(seq["contexts"], seq["gt_paths"]):
            trace = pipeline.process_step(ctx, verbalize=False)
            if ctx.t == case["t"]:
                break
        if i % 6 == 0:
            start = time.perf_counter()
            ollama.verbalize_trace(trace)
            seconds.append(time.perf_counter() - start)
        for name, docs in (("CAG_DBN", trace.evidence), ("B2", retriever.retrieve_standard(ctx))):
            recall[name].append(
                ground_truth_evidence_metrics([docs], [gt_path], doc_nodes, roots)["gold_ev_recall_at_k"]
            )

    reports = {
        "B1": axis5["methods"]["B1_LLMOnly"], "B2": axis5["methods"]["B2_StandardRAG"], "B6": b6,
        "B4": b4_b8["summary"]["B4_StaticBayesianGraphRAG"], "B8": b4_b8["summary"]["B8_GBDT_PredGuidedRAG"],
        "CAG_DBN": axis5["methods"]["Proposed_CAGDBN"],
    }
    valid = {}
    for name, key in (("B2", "B2"), ("CAG_DBN", "Proposed_CAGDBN")):
        if abs(np.mean(recall[name]) - row(reports[name])["rec_at_3"]) > 1e-5:
            raise RuntimeError(f"{name}: repeated retrieval differs from the stored report; rerun run_llm_axis5_eval.py.")
        valid[name] = np.asarray([
            c[key]["pred"] == c["y_true"] and r > 0.5 and c[key]["audit"]["has_hallucination"] == 0
            for c, r in zip(cases, recall[name])
        ])
    for name, key in (("B4", "cases_b4"), ("B8", "cases_b8")):
        by_day = {(c["entity_id"], c["t"]): c for c in b4_b8[key]}
        matched = [by_day[(c["entity_id"], c["t"])] for c in cases]
        valid[name] = np.asarray([
            c["pred"] == c["y_true"] and c["ret"]["gold_r3"] > 0.5 and c["audit"]["has_hallucination"] == 0
            for c in matched
        ])

    rng = np.random.default_rng(42)
    summary = {name: row(m) for name, m in reports.items()}
    for name, v in valid.items():
        boots = v[rng.integers(0, len(v), size=(5000, len(v)))].mean(axis=1)
        summary[name]["e2e_proxy"] = round(float(v.mean()), 4)
        summary[name]["e2e_ci95"] = [round(float(x), 4) for x in np.percentile(boots, [2.5, 97.5])]
        if name != "CAG_DBN":
            wins, losses = int((valid["CAG_DBN"] & ~v).sum()), int((~valid["CAG_DBN"] & v).sum())
            p = binomtest(wins, wins + losses, 0.5).pvalue if wins + losses else 1.0
            summary[name]["mcnemar_vs_cag_dbn"] = {"only_cag_dbn": wins, "only_other": losses, "p": float(f"{p:.3g}")}
    summary["CAG_DBN"]["verbalization_seconds"] = round(float(np.mean(seconds)), 2)
    summary["B6"]["seconds_per_case"] = b6["mean_latency_s_per_case"]
    (OUT / "med_dengue_llm_summary.json").write_text(json.dumps(summary, indent=2), encoding="utf-8")
    print(json.dumps(summary, indent=1))


if __name__ == "__main__":
    main()
