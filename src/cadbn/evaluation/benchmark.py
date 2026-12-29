"""Unified Multi-Baseline Benchmark Orchestrator across all 5 Evaluation Axes."""

from __future__ import annotations

from typing import Dict, List, Optional, Tuple

import numpy as np
import pandas as pd

from cadbn.baselines.runners import BaselineSuiteRunner
from cadbn.config import CADBNConfig
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains.base import DomainPlugin
from cadbn.evaluation.metrics import (
    classification_metrics,
    evaluate_counterfactuals,
    evaluate_stability,
    evidence_precision,
    expected_calibration_error,
    ground_truth_evidence_metrics,
    multiclass_brier_score,
    negative_log_likelihood,
    path_metrics,
)
from cadbn.core.schema import NodeRole
from cadbn.evaluation.stats import paired_significance_test
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.retriever import build_domain_retriever


ALL_METHODS = [
    "B1_LLMOnly",
    "B2_StandardRAG",
    "B3_StaticGraphRAG",
    "B4_StaticBayesianGraphRAG",
    "B5_CAGFuzzy",
    "Proposed_CAGDBN",
]


def _prepare_discretized_train(
    plugin: DomainPlugin,
    train_df: pd.DataFrame,
    discretizer: LeakageFreeDiscretizer,
) -> pd.DataFrame:
    """Apply frozen discretizer and rename *_raw columns to DBN observed node names."""
    disc = discretizer.transform_df(train_df)
    rename_map = {col: col[:-4] for col in disc.columns if col.endswith("_raw")}
    return disc.rename(columns=rename_map)


def run_domain_benchmark(
    plugin: DomainPlugin,
    config: CADBNConfig,
    splits: Optional[Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]] = None,
    n_entities: int = 60,
    fit_cpts: bool = True,
    seed: int = 42,
) -> Dict:
    """Run complete 6-method, 5-axis benchmark on a DomainPlugin without data leakage."""
    config = config.for_domain(plugin.name)
    if splits is None:
        train_df, val_df, test_df = plugin.generate_synthetic_splits(n_entities=n_entities, seed=seed)
    else:
        train_df, val_df, test_df = splits

    # 1. Leakage-free discretization fit strictly on train_df
    discretizer = LeakageFreeDiscretizer().fit(train_df, plugin.continuous_feature_specs)

    # 2. Build base DBN G_0 and optionally learn CPTs via Dirichlet MAP strictly on train_df
    base_dbn = plugin.build_base_dbn()
    if fit_cpts:
        train_disc = _prepare_discretized_train(plugin, train_df, discretizer)
        dbn = base_dbn.fit_parameters(
            train_disc,
            entity_col="entity_id",
            time_col="t",
            alpha=config.dbn.dirichlet_alpha,
            prior_strength=3.0,
        )
    else:
        dbn = base_dbn

    ollama = OllamaClient(config.ollama)
    retriever = build_domain_retriever(plugin, dbn, config, ollama=ollama)
    corpus = retriever.corpus
    runner = BaselineSuiteRunner(plugin.name, dbn, retriever, ollama, config)

    # Tune B5_CAGFuzzy strictly on Validation split (eliminating strawman untuned baseline bias)
    val_seqs = plugin.df_to_sequences(val_df, discretizer)
    fuzzy_val_tuning = runner.fuzzy.tune_on_validation(val_seqs)

    test_seqs = plugin.df_to_sequences(test_df, discretizer)
    target_classes = list(dbn.nodes[plugin.target_node].states)
    doc_nodes_lookup = {d.doc_id: list(d.nodes) for d in corpus.documents}
    all_root_nodes = [n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT]

    method_reports: Dict[str, Dict] = {}
    per_entity_brier: Dict[str, List[float]] = {}
    per_entity_mrr: Dict[str, List[float]] = {}

    for method in ALL_METHODS:
        all_y_true: List[str] = []
        all_y_pred: List[str] = []
        all_probs: List[Dict[str, float]] = []
        all_paths: List[List] = []
        all_gt_paths: List[List[str]] = []
        all_ev: List[List] = []

        ent_briers: List[float] = []
        ent_mrrs: List[float] = []

        for eid in sorted(test_seqs.keys()):
            seq = test_seqs[eid]
            res = runner.run_sequence(method, seq["contexts"], verbalize=False)
            y_true = seq["targets"]
            gt_paths = seq["gt_paths"]
            y_pred = [r.target_pred for r in res]
            probs = [r.target_probs for r in res]
            paths = [r.top_k_paths for r in res]
            evs = [r.evidence for r in res]

            all_y_true.extend(y_true)
            all_y_pred.extend(y_pred)
            all_probs.extend(probs)
            all_paths.extend(paths)
            all_gt_paths.extend(gt_paths)
            all_ev.extend(evs)

            ent_briers.append(multiclass_brier_score(y_true, probs, target_classes))
            ent_mrrs.append(path_metrics(paths, gt_paths)["path_mrr"])

        per_entity_brier[method] = ent_briers
        per_entity_mrr[method] = ent_mrrs

        ax1_cls = classification_metrics(all_y_true, all_y_pred)
        ax1_path = path_metrics(all_paths, all_gt_paths)
        ax5_gt_ev = ground_truth_evidence_metrics(
            all_ev, all_gt_paths, doc_nodes_lookup=doc_nodes_lookup, all_root_nodes=all_root_nodes
        )
        method_reports[method] = {
            **ax1_cls,
            **ax1_path,
            "brier_score": multiclass_brier_score(all_y_true, all_probs, target_classes),
            "ece": expected_calibration_error(
                all_y_true, all_probs, target_classes, n_bins=config.evaluation.ece_bins
            ),
            "nll": negative_log_likelihood(all_y_true, all_probs, target_classes),
            "evidence_precision": evidence_precision(all_ev, all_paths),
            **ax5_gt_ev,
        }

    # Axis 3: Stability on first test entity
    first_eid = sorted(test_seqs.keys())[0]
    stability = evaluate_stability(
        dbn,
        test_seqs[first_eid]["contexts"],
        gamma_max=config.dbn.gamma_max,
        kl_max=config.dbn.kl_max,
        top_k=config.dbn.top_k,
    )

    # Axis 4: Counterfactual Responsiveness & Explaining Away
    counterfactual = evaluate_counterfactuals(
        dbn,
        plugin.counterfactual_suite(),
        gamma_max=config.dbn.gamma_max,
        kl_max=config.dbn.kl_max,
    )

    # Paired statistical significance: Proposed_CAGDBN vs key baselines (negative Brier diff = better)
    significance = {
        "brier_vs_B4_StaticBayesian": paired_significance_test(
            [-x for x in per_entity_brier["Proposed_CAGDBN"]],
            [-x for x in per_entity_brier["B4_StaticBayesianGraphRAG"]],
            alpha=config.evaluation.significance_alpha,
            n_bootstrap=config.evaluation.bootstrap_samples,
            seed=seed,
        ),
        "brier_vs_B5_CAGFuzzy": paired_significance_test(
            [-x for x in per_entity_brier["Proposed_CAGDBN"]],
            [-x for x in per_entity_brier["B5_CAGFuzzy"]],
            alpha=config.evaluation.significance_alpha,
            n_bootstrap=config.evaluation.bootstrap_samples,
            seed=seed,
        ),
        "mrr_vs_B5_CAGFuzzy": paired_significance_test(
            per_entity_mrr["Proposed_CAGDBN"],
            per_entity_mrr["B5_CAGFuzzy"],
            alpha=config.evaluation.significance_alpha,
            n_bootstrap=config.evaluation.bootstrap_samples,
            seed=seed,
        ),
    }

    return {
        "domain": plugin.name,
        "n_test_entities": len(test_seqs),
        "n_test_steps": sum(len(v["contexts"]) for v in test_seqs.values()),
        "b5_fuzzy_val_tuning": fuzzy_val_tuning,
        "methods": method_reports,
        "axis3_stability": stability,
        "axis4_counterfactual": counterfactual,
        "statistical_significance": significance,
    }
