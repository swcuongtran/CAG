"""Run Live Ollama Llama-3.1-8B B6: ToG-Style LLM-on-Graph Agent (N=60 stratified 2025 cases)."""

from __future__ import annotations

import json
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains import MedDenguePlugin
from cadbn.evaluation.supplemental import run_b6_tog_llm_graph_agent
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import build_domain_retriever


def main() -> None:
    cfg = load_config()
    cfg.ollama.offline_fallback = False
    plugin = MedDenguePlugin("MEDdataset")
    tr, _, te = plugin.load_real_splits()
    disc = LeakageFreeDiscretizer().fit(tr, plugin.continuous_feature_specs)
    dbn = plugin.build_base_dbn().fit_parameters(
        tr, entity_col="entity_id", time_col="t", alpha=cfg.dbn.dirichlet_alpha, prior_strength=3.0
    )
    ollama = OllamaClient(cfg.ollama)
    # Same bge-m3 retriever as the other methods; without an embedder it would silently rank by TF-IDF
    ret = build_domain_retriever(plugin, dbn, cfg, ollama=ollama)
    seqs = plugin.df_to_sequences(te, disc)

    b6 = run_b6_tog_llm_graph_agent(
        plugin.name, dbn, ret, ollama, cfg, seqs, n_per_class=15, seed=42, verbose=True
    )
    print("\n=== B6 ToG-Style LLM-on-Graph (N=60, Live Llama-3.1-8B) ===")
    print(json.dumps(b6, indent=2))

    supp_path = Path("outputs/med_dengue_supplemental.json")
    data = json.loads(supp_path.read_text(encoding="utf-8"))
    data["b6_tog_llm_graph_agent_n60"] = b6
    supp_path.write_text(json.dumps(data, indent=2), encoding="utf-8")
    print(f"Updated {supp_path} with B6 results.")


if __name__ == "__main__":
    main()
