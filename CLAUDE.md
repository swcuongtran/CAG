# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

CAG-DBN is a research framework: exact inference over a two-slice Dynamic Bayesian Network (2T-DBN), then path-guided evidence retrieval, then an Ollama LLM that only verbalizes the result. README and docs are in Vietnamese. `docs/TECHNICAL_SPEC.md` is the authority for the math, each domain's DAG, and reported results.

## Commands

Run everything from the repo root: `MEDdataset/`, `outputs/` and `outputs/kg_cache/` are cwd-relative paths in the code. No install is needed; scripts and tests add `src/` to `sys.path` themselves.

```bash
pip install -r requirements.txt        # figure/slide scripts also need matplotlib, python-pptx, Pillow

# Tests (single file, ~20s, no Ollama or Neo4j required)
python -m unittest discover -s tests -v
python -m unittest tests.test_cadbn_suite.TestCoreDBNProperties.test_determinism_and_kl_bound
python -m pytest tests/test_cadbn_suite.py -k kl_bound

# PdM (synthetic) + CICIDS (real if data/cyber/ is present, otherwise synthetic with a warning)
python scripts/run_demo.py             # add --no-fallback to require live Ollama
python scripts/run_benchmark.py --entities 60 --out outputs/benchmark_report.json

# Dengue domain (real .xls if present in MEDdataset/, otherwise synthetic)
python scripts/run_med_dengue.py [--use-neo4j --no-fallback]

# Strict-Rx label audit + logistic/GBDT baselines (needs the real dataset, no Ollama, ~20s)
python scripts/run_strict_rx_and_baselines.py

# KL cap under injected measurement noise (needs the real dataset, no Ollama, ~40s; --ablation = earlier model)
python scripts/run_kl_noise_test.py

# Reaction to sudden changes: new shocks, red-alert load, synthetic cases (needs the real dataset, no Ollama, ~15s)
python scripts/run_sudden_change_eval.py

# Retrieval, confusion matrix, disagreement, risk-coverage, case study and run times for the paper (needs the real dataset, ~90s)
python scripts/run_paper_tables.py

# Real cyber data (~4 GB, public) and its benchmark; see docs/CYBER_DATA_GUIDE.md
python scripts/download_cyber_data.py && python scripts/prepare_cyber_splits.py
python -u scripts/run_cyber_full_benchmark.py   # skips every part already in outputs/cyber_full_benchmark.json
python -u scripts/run_cyber_extended_baselines.py  # every baseline on 8 leave-one-org-out folds + CICIDS, 3 seeds, CPU, ~25 min; cached, --refresh to redo
python -u scripts/run_cyber_llm_eval.py            # 60 windows x 5 methods, needs Ollama, ~35 min

# Continuous AIT-ADS timelines, the experiments of the cyber paper (paper/cyber_12p.tex)
python -u scripts/run_ait_stream_benchmark.py      # trains every method on 8 folds, cached in data/cyber/stream_cache/; --jobs classic:42 mc:1, --refresh
python scripts/run_ait_stream_report.py            # tables -> outputs/ait_stream_benchmark.json, ~80s, needs Ollama (bge-m3)
python -u scripts/run_ait_stream_llm_eval.py       # 80 windows x 4 systems, needs Ollama, ~20 min; resumes after an interruption

# Rebuild the guideline knowledge graph from the PDF, optionally pushing to Neo4j
python scripts/ingest_pdf_to_neo4j.py --refresh [--push]
```

No linter or build step is configured. Live runs need `ollama pull bge-m3` (embeddings) and `ollama pull llama3.1:8b` (verbalizer).

Settings live in `config/default.yaml`, parsed by `src/cadbn/config.py`. Environment overrides: `CADBN_OLLAMA_MODEL`, `CADBN_OLLAMA_URL`, `CADBN_USE_NEO4J`, `NEO4J_URI`, `NEO4J_USER`, `NEO4J_PASSWORD`, `NEO4J_DATABASE`.

Paper experiments depend on each other's output and need the real dataset: `run_llm_axis5_eval.py` writes the report that `run_b4_b8_llm_eval.py` reads; `run_supplemental_experiments.py` writes the JSON that `run_b6_tog_eval.py` uses; `generate_paper_figures.py` needs both JSONs. `run_llm_summary.py` comes after the three LLM scripts and writes the E2E-Proxy intervals and McNemar tests of the paper's LLM table.

## Architecture

**Flow.** A `DomainPlugin` supplies the DAG and CPTs, evidence corpus, discretizer specs, data splits and counterfactual cases. `CAGDBNPipeline.process_step` (`src/cadbn/pipeline.py`) turns one `StructuredContext` into a `StructuredReasoningTrace`: KL-bounded filter, contextual graph view, top-K paths, attribution and explaining-away, retrieval, disagreement check, verbalization. The types that link the stages are in `core/schema.py`.

**Core (`core/dbn.py`).** Beliefs are vectors over the full joint latent state space, and the transition matrix is quadratic in its size. The constructor allows 65536 states, but practical DAGs must be far smaller (dengue has 128). CPT parents from the previous slice use the `_prev` suffix; `_prev2` (two slices back) makes the DBN carry that node's previous value inside the belief vector, without adding a graph node. Optional `first_slice_cpts` replace the prior on an entity's first step only, and `context_transition_cpts` turn a change in a context node into evidence about yesterday. A DBN with the latter needs `prev_context` on every `filter_step` after the first and raises without it; `filter_sequence` handles this. Each DAG needs one `LATENT_TARGET` node. `fit_parameters` returns a new DBN.

**Temporal memory (dengue).** `MedDenguePlugin()` uses all three; `MedDenguePlugin(temporal_memory=False)` is the earlier model, kept as an ablation. Filter settings tuned for one domain are in `dbn.domain_overrides` of the config. Scripts that read `cfg.dbn` directly must call `cfg.for_domain(name)` first; the pipeline and runner do it themselves.

**Red alerts (dengue).** `DomainPlugin.safety_alerts` checks guideline thresholds (`med_dengue/alerts.py`) on `StructuredContext.safety_signals`, which `dengue_safety_signals` in the loader computes from hospital columns that the DBN does not use. Pass `safety_rules=plugin.safety_alerts` to `CAGDBNPipeline` to get `trace.safety_alerts`. The DBN alone rarely reports a shock that starts after the first recorded day, so the `SHOCK_WATCH` alert uses a low shock probability instead.

**Cyber domains.** `cyber_ait_ads` splits by organization and needs the downloaded data; `cyber_cicids` splits by time without a buffer gap. Their benchmark uses `core/mc_cd_dbn.py` (`MonotonicContinuousDiscreteDBN`), a trained model that differs from the dengue DBN: its transitions also read current observations, so the KL cap bounds only the emission update. `core/__init__.py` imports it, so every script needs torch.

**Classifier-guided graph (`cyber_ait_stream`).** `CyberAITStreamPlugin` uses uncut timelines per organization, without the exfiltration stage. A classifier chosen on the validation organization gives the stage; `core/predictor_guidance.py` (`guide_belief`) imposes it on the DBN's joint belief by Jeffrey's rule. This is a read-out only: the guided belief is never carried to the next step. The count-fitted DBN supplies the steps and evidence, `MonotonicContinuousDiscreteDBN` is used for detection only.

**Two inference paths.** `BaselineSuiteRunner._run_cag_dbn` (`baselines/runners.py`) reimplements the pipeline steps for benchmarking instead of calling `CAGDBNPipeline`. Changes to step logic usually belong in both. B1–B5 are in `runners.py`; B6 and B7 are in `evaluation/supplemental.py`; B8 is in `scripts/run_b4_b8_llm_eval.py`.

**Retrieval.** `build_domain_retriever` (`rag/retriever.py`) returns either the in-memory `PathGuidedRetriever` or `Neo4jPathGuidedRetriever` (`rag/neo4j_store.py`). They implement the same interface separately, so ranking or verdict changes need making in both. Constructing `PathGuidedRetriever` directly without an `embedder` silently falls back to TF-IDF, so experiments must go through the builder.

**Dengue corpus.** The guideline PDF is chunked by `pdf_ingestor.py`, aligned to DAG nodes by `rag/auto_kg_extractor.py`, and cached in `outputs/kg_cache/`. Without the PDF, a curated corpus in `med_dengue/corpus.py` is used.

**Adding a domain.** Subclass `DomainPlugin` (`domains/base.py`), export it from `domains/__init__.py`, and add it to the plugin loops in the tests and the relevant scripts.

## Invariants (most are enforced by tests)

- The base graph G_0 is immutable during inference: CPT arrays are read-only and per-entity beliefs live in the pipeline.
- External ML predictions never enter the DBN. They are only compared in the disagreement check.
- Red alerts are one-way: they read the DBN result, and the DBN, retrieval, baselines and LLM prompts never see them or `safety_signals`.
- Discretizers, CPTs and tuning never see test data. The fuzzy baseline B5 is tuned on validation only.
- Metadata that is not a DBN node must have exactly zero effect on results.
- Gold evidence metrics must not depend on the model's own Support/Contradict verdict.
- Every plugin's counterfactual suite must score 1.0 on direction and explaining-away, so CPT edits can break tests.

## Gotchas

- **Stale KG cache:** the cache key covers node names and descriptions, chunk text and the embedding backend. It does not cover CPTs, edges or extraction mode, although contradiction signals are derived from the CPTs. After changing those, run the ingest script with `--refresh`.
- **Stale Neo4j data:** automatic re-ingest happens only when the document count differs. Use `--push` after content changes.
- **AIT-ADS window position leaks the label:** every benign episode has exactly 30 windows, so 93% of windows with t >= 30 are attacks. Compare AIT results with `Floor_WindowPosition` in `outputs/cyber_extended_baselines.json`.
- **AIT-ADS `dnsteal` label:** it covers the time after exfiltration has stopped, not exfiltration in progress. The stream loader leaves these windows out of training and scoring.
- **GBDT on rare stages:** without an L2 penalty, attack AP on the timelines drops from 0.758 to 0.467. Keep `l2_regularization >= 1`.
- **Windowed cyber data:** the splits are cached as `.parquet` next to the raw files. Delete those after changing a cyber loader.
- **Missing values:** dengue marks missing labs `__MISSING__` and drops them so the DBN marginalizes them. `LeakageFreeDiscretizer` instead maps NaN to the first state.
- **Column naming:** continuous columns end in `_raw`; the benchmark strips that suffix to match DBN node names.
- **Silent fallback:** with `offline_fallback: true`, an unavailable Ollama yields template text. Check `trace.verbalizer_model` or use `--no-fallback` before reporting LLM results.

## Patient data

`MEDdataset/` holds real hospital records. Everything in it except the public `3848-qd-byt-110158.pdf` is gitignored and must stay out of commits. The ignore rule matches that exact folder name, so PDFs in a copy such as `MEDdataset (1)/` are not ignored. Treat the `.xls` files as read-only and load them through `med_dengue/data_loader.py`, which drops direct identifiers and hashes patient IDs.

`scripts/export_neo4j.py` writes real patient-day records into `outputs/neo4j/*.cypher` when the `.xls` files are present, and those files are tracked by git. Review the diff before committing them.
