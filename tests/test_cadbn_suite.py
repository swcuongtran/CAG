"""Comprehensive verification test suite for CAG-DBN Core, RAG, Baselines, and Domains."""

from __future__ import annotations

import itertools
import sys
import unittest
from pathlib import Path

import numpy as np
import pandas as pd

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.baselines.runners import BaselineSuiteRunner
from cadbn.config import load_config
from cadbn.core.dbn import CPT, TwoSliceDBN
from cadbn.core.disagreement import check_disagreement
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import NodeRole, NodeSpec, StructuredContext
from cadbn.domains import CyberCICIDSPlugin, MedDenguePlugin, PdMNCMAPSSPlugin
from cadbn.evaluation.benchmark import run_domain_benchmark
from cadbn.evaluation.metrics import evaluate_counterfactuals, evaluate_stability
from cadbn.evaluation.noise_robustness import NOISE_KINDS, corrupt_sequences
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument
from cadbn.rag.retriever import PathGuidedRetriever


class TestCoreDBNProperties(unittest.TestCase):
    def setUp(self) -> None:
        self.cfg = load_config()
        self.pdm = PdMNCMAPSSPlugin()
        self.cyber = CyberCICIDSPlugin()
        self.dengue = MedDenguePlugin()

    def test_determinism_and_kl_bound(self) -> None:
        dbn = self.pdm.build_base_dbn()
        ctx = self.pdm.counterfactual_suite()[2].modified_context
        kl_cap = 0.25

        res1 = dbn.filter_step(None, ctx, gamma_max=1.0, kl_max=kl_cap)
        res2 = dbn.filter_step(None, ctx, gamma_max=1.0, kl_max=kl_cap)

        # 100% deterministic
        np.testing.assert_array_equal(res1.posterior_belief, res2.posterior_belief)
        self.assertEqual(res1.gamma_t, res2.gamma_t)
        self.assertAlmostEqual(float(res1.posterior_belief.sum()), 1.0, places=9)
        # Strict KL trust-region guarantee
        self.assertLessEqual(res1.kl_divergence, kl_cap + 1e-6)

    def test_isolation_base_graph_immutable(self) -> None:
        dbn = self.cyber.build_base_dbn()
        # Verify CPT tables are read-only
        first_cpt = next(iter(dbn.initial_cpts.values()))
        with self.assertRaises(ValueError):
            first_cpt.table[0] = 0.5

        prior_before = dbn.prior_belief.copy()
        ctx = self.cyber.counterfactual_suite()[2].modified_context
        _ = dbn.filter_step(None, ctx, gamma_max=0.85, kl_max=1.5)
        np.testing.assert_array_equal(prior_before, dbn.prior_belief)

    def test_stability_irrelevant_perturbation_zero_delta(self) -> None:
        for plugin in (self.pdm, self.cyber, self.dengue):
            dbn = plugin.build_base_dbn()
            contexts = [c.base_context for c in plugin.counterfactual_suite()]
            stab = evaluate_stability(dbn, contexts, gamma_max=0.85, kl_max=1.5, top_k=3)
            self.assertEqual(stab["mean_weight_delta"], 0.0)
            self.assertEqual(stab["topk_path_jaccard"], 1.0)

    def test_counterfactual_responsiveness_and_explaining_away_both_domains(self) -> None:
        for plugin in (self.pdm, self.cyber, self.dengue):
            dbn = plugin.build_base_dbn()
            cf = evaluate_counterfactuals(dbn, plugin.counterfactual_suite(), gamma_max=0.85, kl_max=1.5)
            self.assertEqual(cf["directional_flip_rate"], 1.0, msg=f"Failed CF flip on {plugin.name}")
            self.assertEqual(cf["explaining_away_accuracy"], 1.0, msg=f"Failed Explaining Away on {plugin.name}")

    def test_loo_attribution_and_explaining_away_trace_events(self) -> None:
        dbn = self.cyber.build_base_dbn()
        reasoner = ContextualGraphReasoner(dbn)
        # PortScan spike WITH Scheduled_Admin_Activity=True
        ctx_ea = self.cyber.counterfactual_suite()[0].modified_context
        step = dbn.filter_step(None, ctx_ea, gamma_max=0.85, kl_max=1.5)
        attrs = reasoner.compute_loo_attributions(None, ctx_ea, step, target_node="Recon_TA0043")
        ea_events = reasoner.detect_explaining_away(None, ctx_ea, step, threshold=0.05)

        admin_attr = next(a for a in attrs if a.variable == "Scheduled_Admin_Activity")
        self.assertEqual(admin_attr.direction, "refute")
        self.assertLess(admin_attr.log_odds_delta, 0.0)
        self.assertGreaterEqual(len(ea_events), 1)
        self.assertEqual(ea_events[0].suppressed_cause, "Recon_TA0043")

    def test_disagreement_check_anti_confirmation_bias(self) -> None:
        dbn_p = {"Healthy": 0.80, "Incipient": 0.12, "Degraded": 0.05, "Critical": 0.03}
        ml_p = {"Healthy": 0.05, "Incipient": 0.10, "Degraded": 0.25, "Critical": 0.60}
        res = check_disagreement("Health_Stage", dbn_p, ml_p, js_threshold=0.15)
        self.assertTrue(res.disagreement_flag)
        self.assertTrue(res.class_mismatch)
        self.assertGreater(res.js_divergence, 0.15)

        res_same = check_disagreement("Health_Stage", dbn_p, dbn_p, js_threshold=0.15)
        self.assertFalse(res_same.disagreement_flag)
        self.assertAlmostEqual(res_same.js_divergence, 0.0, places=6)

    def test_dirichlet_map_learning_no_leakage(self) -> None:
        tr, _, _ = self.pdm.generate_synthetic_splits(n_entities=24, seed=7)
        disc = LeakageFreeDiscretizer().fit(tr, self.pdm.continuous_feature_specs)
        tr_disc = disc.transform_df(tr)
        tr_disc = tr_disc.rename(columns={c: c[:-4] for c in tr_disc.columns if c.endswith("_raw")})
        base = self.pdm.build_base_dbn()
        learned = base.fit_parameters(tr_disc, alpha=1.0, prior_strength=2.0)
        # Ensure base was not mutated and learned produces valid posteriors
        self.assertIsNot(base, learned)
        ctx = self.pdm.counterfactual_suite()[2].modified_context
        step = learned.filter_step(None, ctx)
        self.assertAlmostEqual(float(step.posterior_belief.sum()), 1.0, places=9)

    def test_pipeline_e2e_and_rag_contradict_verdict(self) -> None:
        cfg = load_config()
        cfg.ollama.offline_fallback = True
        pipeline = CAGDBNPipeline(
            domain_name=self.cyber.name,
            dbn=self.cyber.build_base_dbn(),
            retriever=PathGuidedRetriever(self.cyber.build_evidence_corpus()),
            ollama=OllamaClient(cfg.ollama),
            config=cfg,
        )
        ctx_ea = self.cyber.counterfactual_suite()[0].modified_context
        trace = pipeline.process_step(
            ctx_ea,
            external_ml_probs={"Benign": 0.1, "Probe_Recon": 0.8, "Active_Intrusion": 0.05, "Service_Impact": 0.05},
            verbalize=True,
        )
        self.assertIsNotNone(trace.explanation)
        self.assertGreater(len(trace.top_k_paths), 0)
        self.assertGreater(len(trace.evidence), 0)
        # Because Scheduled_Admin_Activity=True explains away Recon, MITRE Recon doc should be Contradict
        recon_docs = [e for e in trace.evidence if "Recon_TA0043" in e.matched_nodes and e.doc_id.startswith("mitre_ta0043")]
        if recon_docs:
            self.assertEqual(recon_docs[0].verdict, "Contradict")

    def test_full_6_baseline_benchmark_both_domains(self) -> None:
        cfg = load_config()
        cfg.ollama.offline_fallback = True
        cfg.evaluation.bootstrap_samples = 200
        for plugin in (self.pdm, self.cyber, self.dengue):
            rep = run_domain_benchmark(plugin, cfg, n_entities=25, fit_cpts=True, seed=42)
            self.assertEqual(rep["axis3_stability"]["mean_weight_delta"], 0.0)
            self.assertEqual(rep["axis4_counterfactual"]["directional_flip_rate"], 1.0)
            # Proposed CAG-DBN must beat Fuzzy baseline on calibration (lower Brier score)
            brier_dbn = rep["methods"]["Proposed_CAGDBN"]["brier_score"]
            brier_fuzzy = rep["methods"]["B5_CAGFuzzy"]["brier_score"]
            self.assertLess(
                brier_dbn,
                brier_fuzzy,
                msg=f"Expected CAG-DBN Brier ({brier_dbn}) < CAG-Fuzzy ({brier_fuzzy}) on {plugin.name}",
            )

    def test_med_dengue_mnar_missing_labs_marginalization(self) -> None:
        """Verify DBN runs cleanly when MNAR clinical labs (AST/ALT) are omitted."""
        dbn = self.dengue.build_base_dbn()
        ctx_no_ast = StructuredContext(
            entity_id="PT_MNAR",
            t=6,
            observations={
                "Hemoconcentration_HCT": "High_Rising",
                "Hemodynamic_Instability": "Shock_Signs",
                "Effusion_Resp_Distress": "Effusion_Only",
            },
            context_meta={
                "Illness_Phase": "Critical_D3_6",
                "Prior_Shock_Resuscitation": "False",
                "Baseline_Liver_Comorbidity": "False",
            },
        )
        res = dbn.filter_step(None, ctx_no_ast)
        self.assertAlmostEqual(float(res.posterior_belief.sum()), 1.0, places=9)
        self.assertGreater(dbn.active_prob(res.posterior_belief, "Plasma_Leakage_Shock"), 0.7)

    def test_auto_kg_extractor_zero_manual_rules_and_dense_embeddings(self) -> None:
        """Verify AutoKGExtractor aligns raw untagged chunks to DAG nodes, signals, and unit embeddings."""
        from cadbn.rag.auto_kg_extractor import AutoKGExtractor
        from cadbn.rag.corpus import EvidenceDocument

        dbn = self.dengue.build_base_dbn()
        raw_chunks = [
            EvidenceDocument(
                doc_id="raw_overload",
                title="Xử trí quá tải dịch truyền",
                source="Arbitrary PDF",
                content="Quá tải dịch truyền phù phổi cấp giai đoạn tái hấp thu: ngưng dịch truyền ngay, dùng lợi tiểu furosemid.",
            ),
            EvidenceDocument(
                doc_id="raw_shock",
                title="Xử trí sốc thoát huyết tương",
                source="Arbitrary PDF",
                content="Sốc sốt xuất huyết Dengue thoát huyết tương Hct tăng cao huyết áp kẹt: bù dịch truyền Ringer lactat cao phân tử.",
            ),
            EvidenceDocument(
                doc_id="raw_admin",
                title="Thủ tục hành chính",
                source="Arbitrary PDF",
                content="Lưu trữ văn thư hành chính phòng kế hoạch tổng hợp bệnh viện.",
            ),
        ]
        extractor = AutoKGExtractor(dbn=dbn, mode="semantic", vector_dim=64)
        corpus, embedder = extractor.extract_corpus(raw_chunks)
        self.assertEqual(len(corpus.documents), 3)

        d_over, d_shock, d_admin = corpus.documents
        self.assertIn("Fluid_Overload", d_over.nodes)
        self.assertIn("Plasma_Leakage_Shock", d_shock.nodes)
        # Collider-derived contradicting signals must be discovered automatically from DAG CPTs!
        self.assertTrue(
            any("Resorption_D7plus" in s for s in d_shock.contradicting_signals),
            msg=f"Expected resorption collider contradiction on shock doc, got {d_shock.contradicting_signals}",
        )
        # Administrative distractor must remain unlinked
        self.assertEqual(d_admin.nodes, [])
        # Dense vectors must be unit-normalized
        q_vec = embedder.embed_query("ngưng dịch truyền lợi tiểu furosemid quá tải dịch")
        self.assertEqual(len(q_vec), 64)
        norm = sum(x * x for x in d_over.embedding) ** 0.5
        self.assertAlmostEqual(norm, 1.0, places=3)

    def test_clinhgat_inspired_json_repair_bridge_and_canonical_cards(self) -> None:
        """Verify truncated JSON auto-repair, LabTest vs Symptom separation, and Canonical Card synthesis."""
        import json
        from cadbn.rag.auto_kg_extractor import AutoKGExtractor, repair_truncated_json
        from cadbn.rag.corpus import EvidenceDocument

        truncated = (
            '{"phase": "Giai đoạn nguy hiểm", "clinical_signs": ["Mạch nhanh nhỏ", "Chi lạnh"], '
            '"lab_tests": ["Hct tăng >= 20%", "Tiểu cầu < 50'
        )
        repaired = repair_truncated_json(truncated)
        parsed = json.loads(repaired)
        self.assertEqual(parsed["phase"], "Giai đoạn nguy hiểm")
        self.assertIn("Hct tăng >= 20%", parsed["lab_tests"])

        dbn = self.dengue.build_base_dbn()
        raw_chunks = [
            EvidenceDocument(
                doc_id="byt_shock_sec",
                title="3.3: Điều trị sốc sốt xuất huyết Dengue",
                source="3848/QĐ-BYT",
                reference_id="BYT-3848-2026 | Mục 3.3 (Tr. 19-22)",
                content=(
                    "Sốc sốt xuất huyết Dengue giai đoạn nguy hiểm ngày 3-6.\n"
                    "Lâm sàng: mạch nhanh nhỏ, vật vã lừ đừ, chi lạnh ẩm.\n"
                    "Cận lâm sàng: Hct tăng >= 20%, tiểu cầu giảm nhanh < 50 G/L, huyết áp kẹt <= 20 mmHg.\n"
                    "Xử trí: Truyền dịch Ringer lactat 15-20 ml/kg/giờ hoặc cao phân tử.\n"
                    "Không dùng Aspirin, Ibuprofen; cần phân biệt với quá tải dịch."
                ),
                page_start=19,
                page_end=22,
            ),
        ]
        extractor = AutoKGExtractor(dbn=dbn, mode="semantic", vector_dim=64)
        corpus, _ = extractor.extract_corpus(raw_chunks, synthesize_canonical_cards=True)
        self.assertEqual(len(corpus.documents), 2)  # 1 narrative + 1 canonical_card

        narrative_doc = corpus.documents[0]
        card_doc = corpus.documents[1]
        self.assertEqual(card_doc.chunk_type, "canonical_card")
        self.assertGreater(len(narrative_doc.lab_tests), 0)
        self.assertGreater(len(narrative_doc.clinical_signs), 0)
        self.assertGreater(len(narrative_doc.concepts), 0)
        # Ensure numeric HCT/PLT threshold went to lab_tests, not clinical_signs
        self.assertTrue(any("hct" in l.lower() for l in narrative_doc.lab_tests))
        self.assertFalse(any("hct" in s.lower() for s in narrative_doc.clinical_signs))

    def test_rubin_mar_marginalization_vs_selection_missingness_indicator(self) -> None:
        """Verify exact MAR marginalization sum_o P(O=o|Pa)=1 and optional Rubin R_t selection factor."""
        import numpy as np
        from cadbn.core.schema import StructuredContext

        tr, _, _ = self.dengue.generate_synthetic_splits(n_entities=30, seed=7)
        # Inject state-dependent missingness: AST_ALT_Spike missing much more often when Severe_Liver_Injury == False
        tr_mod = tr.copy()
        mask_no_liver = tr_mod["Severe_Liver_Injury"] == "False"
        tr_mod.loc[mask_no_liver, "AST_ALT_Spike"] = "__MISSING__"
        dbn = self.dengue.build_base_dbn().fit_parameters(tr_mod, alpha=1.0, prior_strength=2.0)
        self.assertIn("AST_ALT_Spike", dbn.missingness_cpts)

        ctx_unobs = StructuredContext(
            entity_id="PT_TEST",
            t=5,
            context_meta={
                "Illness_Phase": "Critical_D3_6",
                "Prior_Shock_Resuscitation": "False",
                "Baseline_Liver_Comorbidity": "False",
            },
            observations={"Hemoconcentration_HCT": "Normal_Or_Drop"},  # AST_ALT_Spike omitted (R_t = 0)
        )
        # 1. Under MAR marginalization (use_missingness_indicators=False), omitting AST_ALT_Spike adds zero log-lik
        ll_mar = dbn.observation_log_likelihood(
            ctx_unobs.observations, ctx_unobs.context_meta, use_missingness_indicators=False
        )
        # Sum over all possible AST_ALT_Spike values explicitly must equal 1.0 per latent state
        ast_cpt = dbn.initial_cpts["AST_ALT_Spike"]
        ctx_idx = dbn._context_indices(ctx_unobs.context_meta)
        marginal_sum = sum(dbn._eval_obs_cpt(ast_cpt, i, ctx_idx) for i in range(len(ast_cpt.child_states)))
        np.testing.assert_allclose(marginal_sum, np.ones(dbn.n_latent_states), atol=1e-6)

        # 2. Under explicit Rubin selection model P(R_t=0 | S_t, m_t), missing AST/ALT reduces P(Severe_Liver_Injury=True)
        res_mar = dbn.filter_step(None, ctx_unobs, use_missingness_indicators=False)
        res_sel = dbn.filter_step(None, ctx_unobs, use_missingness_indicators=True)
        p_liv_mar = dbn.active_prob(res_mar.posterior_belief, "Severe_Liver_Injury")
        p_liv_sel = dbn.active_prob(res_sel.posterior_belief, "Severe_Liver_Injury")
        self.assertNotEqual(float(ll_mar[0]), float(res_sel.log_likelihood[0]))
        self.assertLess(p_liv_sel, p_liv_mar)

    def test_gold_evidence_independent_of_model_verdict(self) -> None:
        """Verify Gold-Ev@1/Gold-Rec@K are strictly invariant to model-predicted verdicts (no circular eval)."""
        from cadbn.core.schema import EvidenceItem
        from cadbn.evaluation.metrics import ground_truth_evidence_metrics

        doc_nodes = {"DOC_SHOCK": ["Plasma_Leakage_Shock", "Clinical_Severity_State"]}
        roots = ["Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk"]
        gt_paths = [["Plasma_Leakage_Shock", "Clinical_Severity_State"]]

        ev_support = [
            EvidenceItem(
                doc_id="DOC_SHOCK", title="Shock", source="MOH-3848", snippet="...", retrieval_score=1.0,
                matched_nodes=["Plasma_Leakage_Shock"], verdict="Support", verdict_reason="ok",
            )
        ]
        ev_contra = [
            EvidenceItem(
                doc_id="DOC_SHOCK", title="Shock", source="MOH-3848", snippet="...", retrieval_score=1.0,
                matched_nodes=["Plasma_Leakage_Shock"], verdict="Contradict", verdict_reason="flipped",
            )
        ]
        m_sup = ground_truth_evidence_metrics([ev_support], gt_paths, doc_nodes, roots)
        m_con = ground_truth_evidence_metrics([ev_contra], gt_paths, doc_nodes, roots)
        # Gold retrieval metrics MUST be identical regardless of model verdict
        self.assertEqual(m_sup["gold_ev_prec_at_1"], 1.0)
        self.assertEqual(m_con["gold_ev_prec_at_1"], 1.0)
        self.assertEqual(m_sup["gold_ev_recall_at_k"], 1.0)
        self.assertEqual(m_con["gold_ev_recall_at_k"], 1.0)
        # Verification-aware metric separates out the erroneous Contradict verdict
        self.assertEqual(m_sup["ver_ev_prec_at_1"], 1.0)
        self.assertEqual(m_con["ver_ev_prec_at_1"], 0.0)

    def test_trace_schema_rejects_unknown_fields(self) -> None:
        """A misspelled trace field must fail loudly instead of silently dropping its data."""
        from pydantic import ValidationError

        from cadbn.core.schema import StructuredReasoningTrace

        fields = dict(
            domain="med_dengue", entity_id="P", t=1, context=StructuredContext(entity_id="P", t=1),
            gamma_t=1.0, kl_divergence=0.0, node_beliefs=[], edge_weights=[], top_k_paths=[],
            attributions=[], explaining_away_events=[],
        )
        StructuredReasoningTrace(**fields, evidence=[])
        with self.assertRaises(ValidationError):
            StructuredReasoningTrace(**fields, retrieved_evidence=[])


class TestDengueSensorNoise(unittest.TestCase):
    """Axis 3b must measure the injected noise only, never a change of clinical thresholds."""

    LAB_NODES = ["Hemoconcentration_HCT", "Thrombocytopenia_PLT", "Hemodynamic_Instability", "AST_ALT_Spike"]

    def setUp(self) -> None:
        self.plugin = MedDenguePlugin()
        self.df = self.plugin.generate_synthetic_splits(n_entities=60, seed=42)[0]
        raw_cols = ["HCT_raw", "HCT_delta_raw", "PLT_raw", "PP_raw", "PULSE_raw", "AST_ALT_max_raw"]
        self.stds = {c: float(np.nanstd(self.df[c])) for c in raw_cols}

    def _perturb(self, df, scale):
        from cadbn.evaluation.supplemental import _reclassify_perturbed_dengue_df

        return _reclassify_perturbed_dengue_df(df, self.stds, scale, np.random.default_rng(0))

    def test_zero_noise_changes_no_discretized_value(self) -> None:
        out = self._perturb(self.df, 0.0)
        for node in self.LAB_NODES:
            self.assertEqual(out[node].tolist(), self.df[node].tolist(), node)

    def test_zero_noise_keeps_age_sex_and_blood_pressure_rules(self) -> None:
        df = self.df.head(4).copy()
        df["HCT_raw"], df["HCT_delta_raw"] = 45.5, 0.0
        df["HCT_baseline"] = [38.0, 43.0, 43.0, 43.0]
        df["PP_raw"], df["PULSE_raw"] = [40.0, 40.0, 22.0, 40.0], 80.0
        df["SBP_raw"], df["SBP_hypotension_cutoff"] = [120.0, 85.0, 120.0, 92.0], 90.0
        out = self._perturb(df, 0.0)
        self.assertEqual(out["Hemoconcentration_HCT"].tolist(), ["High_Rising"] + ["Elevated"] * 3)
        self.assertEqual(
            out["Hemodynamic_Instability"].tolist(), ["Stable", "Shock_Signs", "Borderline", "Borderline"]
        )

    def test_noise_yields_only_dbn_states_and_keeps_missingness(self) -> None:
        nodes = self.plugin.build_base_dbn().nodes
        out = self._perturb(self.df, 1.0)
        for node in self.LAB_NODES:
            missing = self.df[node] == "__MISSING__"
            self.assertEqual((out[node] == "__MISSING__").tolist(), missing.tolist(), node)
            self.assertLessEqual(set(out.loc[~missing, node]), set(nodes[node].states), node)
        self.assertNotEqual(out[self.LAB_NODES].values.tolist(), self.df[self.LAB_NODES].values.tolist())



class TestFaithfulnessAuditor(unittest.TestCase):
    """The auditor checks numbers, guideline citations and unmeasured labs against what the LLM was given."""

    REF = "BYT-3848-2026 | Mục 2.1.1.2 (Tr. 12-13)"

    def _evidence(self, ref=REF, title="Giai đoạn nguy hiểm", snippet="Hiệu áp hẹp; truyền NaCl 0,9% và Lactate 2.5"):
        from cadbn.core.schema import EvidenceItem

        return EvidenceItem(doc_id="d1", title=title, source="BYT", reference_id=ref, snippet=snippet)

    def _audit(self, text, ast_measured=True, evidence=None, **kwargs):
        from cadbn.core.schema import NodeBelief, StructuredReasoningTrace
        from cadbn.evaluation.llm_eval import audit_explanation_faithfulness

        ctx = StructuredContext(
            entity_id="P", t=6, observations={"AST_ALT_Spike": "Normal_Mild_lt400"} if ast_measured else {}
        )
        evidence = [self._evidence()] if evidence is None else evidence
        belief = NodeBelief(
            node="Clinical_Severity_State", role="latent_target", prior_active_prob=0.0, pred_active_prob=0.0,
            posterior_active_prob=0.9, delta_from_prior=0.0,
            state_probs={"Fluid_Overload_State": 0.521, "Shock_Active": 0.379, "Stable_Recovery": 0.1},
        )
        trace = StructuredReasoningTrace(
            domain="med_dengue", entity_id="P", t=6, context=ctx, gamma_t=1.0, kl_divergence=0.0,
            node_beliefs=[belief], edge_weights=[], top_k_paths=[], attributions=[],
            explaining_away_events=[], evidence=evidence,
        )
        refs = [e.reference_id for e in evidence]
        return audit_explanation_faithfulness(text, ctx, refs, trace=trace, **kwargs)["hallucinated_items"]

    def test_invented_probabilities_are_flagged(self) -> None:
        self.assertEqual(self._audit("HCT (attributed 0.35 probability) and PLT (attributed 0.25 probability)"), 2)

    def test_trace_probability_is_supported_as_decimal_or_percentage(self) -> None:
        self.assertEqual(self._audit("Overload has probability 0.521, i.e. 52.1%."), 0)

    def test_numbers_quoted_from_retrieved_guidelines_are_supported(self) -> None:
        self.assertEqual(self._audit("Use NaCl 0.9% when lactate exceeds 2.5."), 0)

    def test_faithful_section_citation_is_supported(self) -> None:
        self.assertEqual(self._audit(f"Supported by [{self.REF}]."), 0)
        self.assertEqual(self._audit("See BYT-3848-2026, Section 2.1.1.2."), 0)

    def test_invented_section_or_guideline_is_flagged(self) -> None:
        self.assertEqual(self._audit("Supported by BYT-3848-2026 | Mục 9.9.9."), 1)
        self.assertEqual(self._audit("Supported by BYT-9999-2020."), 1)
        self.assertEqual(self._audit("Overload.", cited_refs_explicit=["Dengue Handbook"]), 1)

    def test_every_corpus_reference_format_is_recognized(self) -> None:
        from cadbn.domains.cyber_cicids.corpus import build_cyber_corpus
        from cadbn.domains.pdm_ncmapss.corpus import build_pdm_corpus

        refs = [d.reference_id for c in (build_cyber_corpus(), build_pdm_corpus()) for d in c.documents]
        refs += [self.REF, "BYT-3848-2026 | Phụ lục 3 (Tr. 60-61)", "WHO-2009-DSS / BYT-2760-SHOCK"]
        other = [self._evidence(ref="BYT-1111-1999")]
        for ref in refs:
            self.assertEqual(self._audit(f"See [{ref}].", evidence=[self._evidence(ref=ref)]), 0, ref)
            self.assertGreater(self._audit(f"See [{ref}].", evidence=other), 0, ref)

    def test_only_unsupported_claims_are_penalized_not_omissions(self) -> None:
        from cadbn.core.schema import ReasoningPath, StructuredReasoningTrace
        from cadbn.evaluation.llm_eval import audit_explanation_faithfulness

        ctx = StructuredContext(entity_id="P", t=6, observations={"AST_ALT_Spike": "Normal_Mild_lt400"})
        path = ReasoningPath(
            rank=1, nodes=["Fluid_Overload", "Clinical_Severity_State"],
            edges=[("Fluid_Overload", "Clinical_Severity_State")], active_states={},
            joint_posterior_prob=0.5, length_normalized_log_score=-0.3,
        )
        trace = StructuredReasoningTrace(
            domain="med_dengue", entity_id="P", t=6, context=ctx, gamma_t=1.0, kl_divergence=0.0, node_beliefs=[],
            edge_weights=[], top_k_paths=[path], attributions=[], explaining_away_events=[],
        )
        for tr in (trace, None):
            res = audit_explanation_faithfulness("The patient needs close monitoring.", ctx, [], trace=tr)
            self.assertEqual(res["has_hallucination"], 0)

    def test_unmeasured_ast_claims(self) -> None:
        flagged = ["AST is elevated. Evidence verdict: Unknown.", "Elevated AST suggests liver injury.",
                   "AST_ALT_Spike=Severe_ge1000 drives this."]
        clean = ["AST/ALT was not ordered, so severe injury cannot be excluded.", "AST_ALT_Spike is missing.",
                 "Liver function is stable."]
        for text in flagged:
            self.assertEqual(self._audit(text, ast_measured=False), 1, text)
        for text in clean:
            self.assertEqual(self._audit(text, ast_measured=False), 0, text)
        title = "AST/ALT severe elevation criteria"
        self.assertEqual(
            self._audit(f"Retrieved: {title}.", ast_measured=False, evidence=[self._evidence(title=title)]), 0
        )

    def test_unmeasured_ast_is_checked_without_a_trace_but_only_for_dengue(self) -> None:
        from cadbn.evaluation.llm_eval import audit_explanation_faithfulness

        ctx = StructuredContext(entity_id="P", t=6, observations={})
        for domain, expected in (("med_dengue", 1), ("cyber_ait_ads", 0)):
            res = audit_explanation_faithfulness("Elevated AST suggests liver injury.", ctx, [], domain=domain)
            self.assertEqual(res["hallucinated_items"], expected, domain)


class TestOllamaClientRequests(unittest.TestCase):
    def _generate(self, prompt_tokens, done_reason="stop", **cfg_updates):
        from unittest import mock

        cfg = load_config().ollama.model_copy(update=cfg_updates)
        resp = mock.Mock(status_code=200)
        resp.json.return_value = {
            "response": "ok", "prompt_eval_count": prompt_tokens, "eval_count": 5, "done_reason": done_reason,
        }
        with mock.patch("cadbn.llm.ollama_client.requests.Session.post", return_value=resp) as post:
            OllamaClient(cfg).generate("hi")
        return post.call_args.kwargs["json"]["options"]

    def test_context_window_comes_from_config(self) -> None:
        self.assertEqual(self._generate(100, num_ctx=6000)["num_ctx"], 6000)

    def test_default_window_fits_the_longest_measured_prompt_and_answer(self) -> None:
        cfg = load_config().ollama
        self.assertGreaterEqual(cfg.num_ctx, 4300 + cfg.num_predict)

    def test_warns_when_prompt_leaves_no_room_for_the_answer(self) -> None:
        with self.assertWarns(RuntimeWarning):
            self._generate(1900, num_ctx=2048, num_predict=420)

    def test_warns_when_the_answer_is_cut_off(self) -> None:
        with self.assertWarns(RuntimeWarning):
            self._generate(100, done_reason="length")

    def test_trace_json_keeps_vietnamese_references_readable(self) -> None:
        from cadbn.core.schema import EvidenceItem, StructuredReasoningTrace

        ref = "BYT-3848-2026 | Mục 2.1"
        trace = StructuredReasoningTrace(
            domain="d", entity_id="P", t=1, context=StructuredContext(entity_id="P", t=1), gamma_t=1.0,
            kl_divergence=0.0, node_beliefs=[], edge_weights=[], top_k_paths=[], attributions=[],
            explaining_away_events=[],
            evidence=[EvidenceItem(doc_id="d", title="t", source="s", reference_id=ref, snippet="x")],
        )
        self.assertIn(ref, OllamaClient._build_compact_trace_json(trace))



class TestDengueReferenceLabels(unittest.TestCase):
    """Label modes: 'paper', 'strict_rx_discharge_liver' and 'strict_rx' (current-day orders only)."""

    def _signals(self, **overrides):
        import pandas as pd

        base = dict(
            day=5, shock_rx=False, diuretic_rx=False, bleed_rx=False, discharge_overload=False,
            discharge_liver=False, liver_onset=np.nan, discharge_bleed=False, bleed_onset=np.nan,
            resp_distress=False, bleeding_sign=False,
        )
        return pd.DataFrame([{**base, **overrides}])

    def _state(self, mode, **overrides):
        from cadbn.domains.med_dengue.data_loader import dengue_reference_labels

        return dengue_reference_labels(self._signals(**overrides), mode)["Clinical_Severity_State"].iloc[0]

    def _all_modes(self, **overrides):
        return [self._state(m, **overrides) for m in ("paper", "strict_rx_discharge_liver", "strict_rx")]

    def test_current_day_orders_define_the_label_in_every_mode(self) -> None:
        self.assertEqual(self._all_modes(shock_rx=True, diuretic_rx=True), ["Shock_Active"] * 3)
        self.assertEqual(self._all_modes(diuretic_rx=True), ["Fluid_Overload_State"] * 3)
        self.assertEqual(self._all_modes(bleed_rx=True), ["Severe_Organ_Hemorrhage"] * 3)
        self.assertEqual(self._all_modes(), ["Stable_Recovery"] * 3)

    def test_bedside_fallback_clauses_apply_only_to_paper_labels(self) -> None:
        self.assertEqual(
            self._all_modes(discharge_overload=True, resp_distress=True),
            ["Fluid_Overload_State", "Stable_Recovery", "Stable_Recovery"],
        )
        self.assertEqual(
            self._all_modes(discharge_bleed=True, bleeding_sign=True),
            ["Severe_Organ_Hemorrhage", "Stable_Recovery", "Stable_Recovery"],
        )

    def test_discharge_liver_diagnosis_is_excluded_only_in_strict_rx(self) -> None:
        organ, stable = "Severe_Organ_Hemorrhage", "Stable_Recovery"
        self.assertEqual(self._all_modes(discharge_liver=True, liver_onset=6), [organ, organ, stable])
        self.assertEqual(self._all_modes(discharge_liver=True, liver_onset=7), [stable, stable, stable])

    def test_unknown_label_mode_is_rejected(self) -> None:
        with self.assertRaises(ValueError):
            self._state("strict")

    def test_prior_flag_uses_only_earlier_days_of_the_same_patient(self) -> None:
        import pandas as pd

        from cadbn.domains.med_dengue.data_loader import any_previous_day

        flag = pd.Series([False, True, False, True, False])
        subject = pd.Series(["a", "a", "a", "b", "b"])
        self.assertEqual(any_previous_day(flag, subject).tolist(), ["False", "False", "True", "False", "True"])


class TestSimpleBaselines(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.plugin = MedDenguePlugin()
        cls.train, cls.val, cls.test = cls.plugin.generate_synthetic_splits(n_entities=60, seed=42)
        cls.classes = list(cls.plugin.build_base_dbn().nodes["Clinical_Severity_State"].states)

    def _predict(self, train=None, test=None):
        from cadbn.evaluation.simple_baselines import predict_simple_baselines

        return predict_simple_baselines(
            self.train if train is None else train, self.val, self.test if test is None else test,
            "Clinical_Severity_State", self.classes,
        )

    def test_every_baseline_returns_a_distribution_over_all_classes(self) -> None:
        # One class is absent from training, as liver-only organ failure can be under strict labels
        train = self.train[self.train["Clinical_Severity_State"] != "Severe_Organ_Hemorrhage"]
        preds = self._predict(train=train)
        self.assertEqual(
            set(preds),
            {"Logistic_1Day", "Logistic_1Day_NoMissingFlag", "Logistic_Temporal", "GBDT_1Day", "GBDT_Temporal"},
        )
        for name, probs in preds.items():
            self.assertEqual(probs.shape, (len(self.test), 4), name)
            np.testing.assert_allclose(probs.sum(axis=1), 1.0, atol=1e-9, err_msg=name)

    def test_predictions_do_not_use_future_days_other_patients_or_labels(self) -> None:
        full = self._predict()
        first = self.test["entity_id"].iloc[0]
        keep = ((self.test["entity_id"] == first) & (self.test["t"] <= 5)).to_numpy()
        part = self.test[keep].reset_index(drop=True)
        label_cols = ["Clinical_Severity_State", "gt_root_cause", "Plasma_Leakage_Shock", "Fluid_Overload",
                      "Severe_Liver_Injury", "Hemorrhagic_Risk"]
        alone = self._predict(test=part.drop(columns=label_cols))
        for name in full:
            np.testing.assert_allclose(alone[name], full[name][keep], atol=1e-9, err_msg=name)

    def test_predictions_follow_the_row_order_of_the_input(self) -> None:
        order = np.random.default_rng(0).permutation(len(self.test))
        full, shuffled = self._predict(), self._predict(test=self.test.iloc[order])
        for name in full:
            np.testing.assert_allclose(shuffled[name], full[name][order], atol=1e-9, err_msg=name)

    def test_paired_cluster_bootstrap(self) -> None:
        from cadbn.evaluation.simple_baselines import paired_cluster_bootstrap

        entity = np.repeat(np.arange(30), 4)
        loss = np.random.default_rng(0).random(120)
        same = paired_cluster_bootstrap(entity, loss, loss, n_boot=200)
        self.assertEqual((same["diff"], same["ci95"]), (0.0, [0.0, 0.0]))
        noise = np.random.default_rng(1).normal(0, 0.05, 120)
        better = paired_cluster_bootstrap(entity, loss - 0.1 + noise, loss, n_boot=500)
        self.assertLess(better["ci95"][1], 0.0)
        # Rows of one patient are not independent: repeating them must not shrink the interval
        rep = paired_cluster_bootstrap(np.tile(entity, 5), np.tile(loss + noise, 5), np.tile(loss, 5), n_boot=500)
        once = paired_cluster_bootstrap(entity, loss + noise, loss, n_boot=500)
        np.testing.assert_allclose(rep["ci95"], once["ci95"], atol=1e-6)


class TestTemporalMemory(unittest.TestCase):
    """Second-order transitions, the first-day prior, and context changes used as evidence about yesterday."""

    B = ("False", "True")

    def _toy(self, **overrides):
        b = self.B
        nodes = [
            NodeSpec(name="M", role=NodeRole.CONTEXT, states=list(b)),
            NodeSpec(name="X", role=NodeRole.LATENT_ROOT, states=list(b)),
            NodeSpec(name="Y", role=NodeRole.LATENT_TARGET, states=list(b)),
            NodeSpec(name="O", role=NodeRole.OBSERVED, states=list(b)),
        ]
        parts = dict(
            nodes=nodes,
            intra_edges=[("X", "Y"), ("Y", "O")],
            inter_edges=[("X", "X"), ("X", "M")],
            initial_cpts={
                "M": CPT("M", (), b, (), np.array([0.6, 0.4])),
                "X": CPT("X", (), b, (), np.array([0.7, 0.3])),
                "Y": CPT("Y", ("X",), b, (b,), np.array([[0.9, 0.1], [0.2, 0.8]])),
                "O": CPT("O", ("Y",), b, (b,), np.array([[0.75, 0.25], [0.35, 0.65]])),
            },
            transition_cpts={
                # Axes: X two days ago, X yesterday, X today
                "X": CPT("X", ("X_prev2", "X_prev"), b, (b, b), np.array([[[0.8, 0.2], [0.3, 0.7]], [[0.85, 0.15], [0.9, 0.1]]])),
            },
            first_slice_cpts={"X": CPT("X", (), b, (), np.array([0.25, 0.75]))},
            context_transition_cpts={
                "M": CPT("M", ("X_prev", "M_prev"), b, (b, b), np.array([[[0.95, 0.05], [0.1, 0.9]], [[0.15, 0.85], [0.1, 0.9]]])),
            },
        )
        parts.update(overrides)
        return TwoSliceDBN(**parts)

    @staticmethod
    def _ctx(t, m, o):
        return StructuredContext(entity_id="E", t=t, observations={"O": o}, context_meta={"M": m})

    def _filter(self, dbn, contexts):
        belief, prev, out = None, None, []
        for ctx in contexts:
            belief = dbn.filter_step(belief, ctx, gamma_max=1.0, kl_max=1e9, prev_context=prev).posterior_belief
            prev = ctx
            out.append(belief)
        return out

    def test_filter_matches_brute_force_enumeration_of_all_histories(self) -> None:
        dbn = self._toy()
        ms, os_ = ["False", "False", "True", "True"], ["True", "False", "True", "False"]
        beliefs = self._filter(dbn, [self._ctx(i + 1, m, o) for i, (m, o) in enumerate(zip(ms, os_))])

        ix = {s: i for i, s in enumerate(self.B)}
        first = dbn.first_slice_cpts["X"].table
        trans, ctx_trans = dbn.transition_cpts["X"].table, dbn.context_transition_cpts["M"].table
        y_given_x, o_given_y = dbn.initial_cpts["Y"].table, dbn.initial_cpts["O"].table
        for n in range(1, 5):
            post = np.zeros(2)
            for xs in itertools.product(range(2), repeat=n):
                p = 1.0
                for i, x in enumerate(xs):
                    if i == 0:
                        p *= first[x]
                    else:
                        p *= trans[xs[i - 2] if i >= 2 else 0, xs[i - 1], x]
                        p *= ctx_trans[xs[i - 1], ix[ms[i - 1]], ix[ms[i]]]
                    p *= y_given_x[x] @ o_given_y[:, ix[os_[i]]]
                post[xs[-1]] += p
            self.assertAlmostEqual(dbn.active_prob(beliefs[n - 1], "X"), post[1] / post.sum(), places=9, msg=f"day {n}")

    def test_memory_stays_internal_to_the_belief_vector(self) -> None:
        dbn = self._toy()
        self.assertEqual(set(dbn.nodes), {"M", "X", "Y", "O"})
        self.assertEqual(set(dbn.latent_nodes), {"X", "Y"})
        self.assertEqual(dbn.n_latent_states, 8)

    def test_static_step_ignores_the_first_day_prior(self) -> None:
        ctx = self._ctx(1, "False", "True")
        with_first = self._toy().static_step(ctx)
        without = self._toy(first_slice_cpts=None).static_step(ctx)
        np.testing.assert_allclose(with_first.posterior_belief, without.posterior_belief)

    def test_filter_sequence_equals_stepping_by_hand(self) -> None:
        dbn = self._toy()
        contexts = [self._ctx(1, "False", "True"), self._ctx(2, "True", "True"), self._ctx(3, "True", "False")]
        steps = dbn.filter_sequence(contexts, gamma_max=1.0, kl_max=1e9)
        for step, expected in zip(steps, self._filter(dbn, contexts), strict=True):
            np.testing.assert_array_equal(step.posterior_belief, expected)

    def test_missing_previous_context_is_an_error_not_a_silent_loss_of_evidence(self) -> None:
        dbn = self._toy()
        first = dbn.filter_step(None, self._ctx(1, "False", "True"))
        with self.assertRaises(ValueError):
            dbn.filter_step(first.posterior_belief, self._ctx(2, "True", "True"))

    def test_fit_learns_second_order_first_day_and_context_tables_from_counts(self) -> None:
        # Every patient: X is on for exactly the first two days; M turns on the day after X was first on
        rows = [
            {"entity_id": f"E{e}", "t": t, "X": x, "Y": x, "O": x, "M": m}
            for e in range(200)
            for t, (x, m) in enumerate([("True", "False"), ("True", "True"), ("False", "True"), ("False", "True")], start=1)
        ]
        fitted = self._toy().fit_parameters(pd.DataFrame(rows), alpha=1.0, prior_strength=1.0)
        self.assertGreater(fitted.first_slice_cpts["X"].table[1], 0.97)
        self.assertAlmostEqual(fitted.initial_cpts["X"].table[1], 0.5, delta=0.02)
        table = fitted.transition_cpts["X"].table
        self.assertGreater(table[0, 1, 1], 0.97)  # one day so far: continues
        self.assertLess(table[1, 1, 1], 0.03)  # two days so far: stops
        self.assertGreater(fitted.context_transition_cpts["M"].table[1, 0, 1], 0.97)


class TestDengueTemporalMemory(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.cfg = load_config()
        cls.plugin = MedDenguePlugin()
        cls.old_plugin = MedDenguePlugin(temporal_memory=False)
        cls.train, _, cls.test = cls.plugin.generate_synthetic_splits(n_entities=60, seed=3)
        cls.disc = LeakageFreeDiscretizer().fit(cls.train, cls.plugin.continuous_feature_specs)
        cls.dbn = cls.plugin.build_base_dbn().fit_parameters(cls.train, alpha=1.0, prior_strength=3.0)
        cls.seqs = cls.plugin.df_to_sequences(cls.test, cls.disc)
        docs = [
            EvidenceDocument(doc_id=n, title=n, source="test", content=n.replace("_", " "), nodes=[n])
            for n in ("Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk")
        ]
        cls.retriever = PathGuidedRetriever(EvidenceCorpus(docs))

    def test_graph_shown_to_retrieval_and_llm_is_unchanged(self) -> None:
        new, old = self.plugin.build_base_dbn(), self.old_plugin.build_base_dbn()
        self.assertEqual(new.nodes, old.nodes)
        self.assertEqual(new.intra_edges, old.intra_edges)
        self.assertEqual(new.latent_nodes, old.latent_nodes)

    def test_prior_resuscitation_changes_later_days_but_not_in_the_ablation(self) -> None:
        def overload_on_second_day(plugin, prior_resuscitation):
            dbn = plugin.build_base_dbn()
            day7, day8 = (
                StructuredContext(
                    entity_id="E",
                    t=t,
                    observations={"Effusion_Resp_Distress": "Resp_Distress"},
                    context_meta={
                        "Illness_Phase": "Resorption_D7plus",
                        "Prior_Shock_Resuscitation": prior_resuscitation,
                        "Baseline_Liver_Comorbidity": "False",
                    },
                )
                for t in (7, 8)
            )
            yesterday = dbn.initial_prior({})
            step = dbn.filter_step(yesterday, day8, prev_context=day7)
            return dbn.active_prob(step.posterior_belief, "Fluid_Overload")

        gain = {
            p.temporal_memory: overload_on_second_day(p, "True") - overload_on_second_day(p, "False")
            for p in (self.plugin, self.old_plugin)
        }
        self.assertGreater(gain[True], 0.02)
        self.assertEqual(gain[False], 0.0)

    def test_counterfactual_suite_holds_after_fitting(self) -> None:
        cf = evaluate_counterfactuals(self.dbn, self.plugin.counterfactual_suite(), gamma_max=0.85, kl_max=1.5)
        self.assertEqual(cf["directional_flip_rate"], 1.0)
        self.assertEqual(cf["explaining_away_accuracy"], 1.0)

    def test_pipeline_and_benchmark_runner_agree_on_every_day(self) -> None:
        for plugin in (self.plugin, self.old_plugin):
            dbn = plugin.build_base_dbn().fit_parameters(self.train, alpha=1.0, prior_strength=3.0)
            args = (plugin.name, dbn, self.retriever, OllamaClient(self.cfg.ollama), self.cfg)
            pipeline, runner = CAGDBNPipeline(*args), BaselineSuiteRunner(*args)
            for eid in sorted(self.seqs):
                contexts = self.seqs[eid]["contexts"]
                for ctx, res in zip(contexts, runner.run_sequence("Proposed_CAGDBN", contexts)):
                    trace = pipeline.process_step(ctx, verbalize=False)
                    target = next(n for n in trace.node_beliefs if n.node == plugin.target_node)
                    for state, p in res.target_probs.items():
                        self.assertAlmostEqual(target.state_probs[state], p, places=5)
                    self.assertEqual(trace.evidence, res.evidence)

    def test_tuned_filter_settings_apply_to_dengue_only(self) -> None:
        self.assertEqual(self.cfg.for_domain("med_dengue").dbn.gamma_max, 0.65)
        self.assertEqual(self.cfg.for_domain("pdm_ncmapss").dbn, self.cfg.dbn)
        self.assertEqual(self.cfg.dbn.gamma_max, 0.85)  # the shared config is not modified
        args = (self.plugin.name, self.dbn, self.retriever, OllamaClient(self.cfg.ollama), self.cfg)
        self.assertEqual(CAGDBNPipeline(*args).config.dbn.gamma_max, 0.65)
        self.assertEqual(BaselineSuiteRunner(*args).config.dbn.gamma_max, 0.65)
        bad = self.cfg.model_copy(deep=True)
        bad.dbn.domain_overrides["med_dengue"] = {"gamma_max": 1.7}
        with self.assertRaises(ValueError):
            bad.for_domain("med_dengue")
        bad.dbn.domain_overrides["med_dengue"] = {"gama_max": 0.5}
        with self.assertRaises(ValueError):
            bad.for_domain("med_dengue")

    def test_reset_entity_starts_a_new_first_day(self) -> None:
        pipeline = CAGDBNPipeline(self.plugin.name, self.dbn, self.retriever, OllamaClient(self.cfg.ollama), self.cfg)
        contexts = self.seqs[sorted(self.seqs)[0]]["contexts"]
        first = [pipeline.process_step(c, verbalize=False).node_beliefs for c in contexts]
        pipeline.reset_entity(contexts[0].entity_id)
        again = [pipeline.process_step(c, verbalize=False).node_beliefs for c in contexts]
        self.assertEqual(first, again)


class TestNoiseRobustness(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        plugin = MedDenguePlugin()
        train, _, test = plugin.generate_synthetic_splits(n_entities=40, seed=5)
        cls.dbn = plugin.build_base_dbn().fit_parameters(train)
        cls.target = plugin.target_node
        cls.seqs = plugin.df_to_sequences(test, LeakageFreeDiscretizer().fit(train, plugin.continuous_feature_specs))

    def _corrupt(self, kind, rate, seed=0):
        return corrupt_sequences(self.seqs, self.dbn, kind, rate, np.random.default_rng(seed), self.target)

    def test_zero_rate_changes_nothing(self) -> None:
        for kind in NOISE_KINDS:
            noisy, hit = self._corrupt(kind, 0.0)
            self.assertEqual(noisy, self.seqs, msg=kind)
            self.assertFalse(any(any(h) for h in hit.values()), msg=kind)

    def test_only_measurements_change_and_the_mask_marks_exactly_those_days(self) -> None:
        for kind in NOISE_KINDS:
            noisy, hit = self._corrupt(kind, 0.3)
            self.assertTrue(any(any(h) for h in hit.values()), msg=kind)
            for eid, seq in self.seqs.items():
                self.assertEqual(noisy[eid]["targets"], seq["targets"])
                for old, new, h in zip(seq["contexts"], noisy[eid]["contexts"], hit[eid], strict=True):
                    self.assertEqual(new.observations != old.observations, h, msg=kind)
                    self.assertEqual((new.entity_id, new.t, new.context_meta), (old.entity_id, old.t, old.context_meta))
                    for node, state in new.observations.items():
                        self.assertIn(state, self.dbn.nodes[node].states)

    def test_wrong_state_noise_hits_the_requested_share_of_values(self) -> None:
        noisy, _ = self._corrupt("wrong_state", 0.2)
        flags = [
            new.observations[k] != old.observations[k]
            for e in self.seqs
            for old, new in zip(self.seqs[e]["contexts"], noisy[e]["contexts"])
            for k in old.observations
        ]
        self.assertAlmostEqual(float(np.mean(flags)), 0.2, delta=4 * (0.16 / len(flags)) ** 0.5)

    def test_noise_is_reproducible_and_unknown_kinds_are_rejected(self) -> None:
        self.assertEqual(self._corrupt("wrong_patient_day", 0.3)[0], self._corrupt("wrong_patient_day", 0.3)[0])
        with self.assertRaises(ValueError):
            self._corrupt("typo", 0.1)


class TestSafetyAlerts(unittest.TestCase):
    """Guideline red alerts: separate from the DBN, one-way, and explicit when they contradict it."""

    META = {"Illness_Phase": "Critical_D3_6", "Prior_Shock_Resuscitation": "False", "Baseline_Liver_Comorbidity": "False"}
    QUIET = {
        "Hemoconcentration_HCT": "Normal_Or_Drop", "Thrombocytopenia_PLT": "Moderate",
        "Hemodynamic_Instability": "Stable", "Effusion_Resp_Distress": "None",
        "AST_ALT_Spike": "Normal_Mild_lt400", "Hepatomegaly_AbdomPain": "None", "Bleeding_Manifestation": "None",
    }

    @classmethod
    def setUpClass(cls) -> None:
        cls.cfg = load_config()
        cls.plugin = MedDenguePlugin()
        train, _, _ = cls.plugin.generate_synthetic_splits(n_entities=60, seed=3)
        cls.dbn = cls.plugin.build_base_dbn().fit_parameters(train, alpha=1.0, prior_strength=3.0)
        cls.retriever = PathGuidedRetriever(EvidenceCorpus([
            EvidenceDocument(doc_id=n, title=n, source="test", content=n.replace("_", " "), nodes=[n])
            for n in ("Plasma_Leakage_Shock", "Fluid_Overload", "Severe_Liver_Injury", "Hemorrhagic_Risk")
        ]))

    def _ctx(self, t=5, obs=None, meta=None, **signals) -> StructuredContext:
        return StructuredContext(
            entity_id="A", t=t, observations={**self.QUIET, **(obs or {})},
            context_meta={**self.META, **(meta or {})}, safety_signals=signals,
        )

    def _codes(self, ctx, p_shock=0.0, state="Stable_Recovery"):
        return {a.code for a in self.plugin.safety_alerts(ctx, {"Plasma_Leakage_Shock": p_shock}, state)}

    def _pipeline(self, **kwargs) -> CAGDBNPipeline:
        return CAGDBNPipeline(
            self.plugin.name, self.dbn, self.retriever, OllamaClient(self.cfg.ollama), self.cfg, **kwargs
        )

    def test_each_rule_fires_at_its_guideline_threshold_and_not_before(self) -> None:
        bp = dict(sbp=110.0, sbp_cutoff=90.0)
        cases = [
            ("SHOCK_SIGNS", {**bp, "pulse_pressure": 20.0}, {**bp, "pulse_pressure": 21.0}),
            ("SHOCK_SIGNS", dict(pulse_pressure=40.0, sbp=89.0, sbp_cutoff=90.0), dict(pulse_pressure=40.0, sbp=90.0, sbp_cutoff=90.0)),
            ("PROFOUND_SHOCK", {**bp, "pulse_pressure": 10.0}, {**bp, "pulse_pressure": 11.0}),
            ("PROFOUND_SHOCK", dict(pulse_pressure=30.0, sbp=69.0, sbp_cutoff=90.0), dict(pulse_pressure=30.0, sbp=70.0, sbp_cutoff=90.0)),
            ("SEVERE_BLEEDING", dict(severe_bleeding=1.0), dict(severe_bleeding=0.0)),
            ("SEVERE_LIVER_INJURY", dict(ast_alt=1000.0), dict(ast_alt=999.0)),
            ("COAGULOPATHY", dict(inr=1.51), dict(inr=1.5)),
            ("ACUTE_LIVER_FAILURE", dict(ast_alt=1000.0, inr=1.5), dict(ast_alt=1000.0, inr=1.49)),
            ("NEUROLOGICAL", dict(gcs=14.0), dict(gcs=15.0)),
            ("NEUROLOGICAL", dict(seizure_or_focal=1.0), dict(seizure_or_focal=0.0)),
            ("ACUTE_KIDNEY_INJURY", dict(creatinine_rise_48h=26.5), dict(creatinine_rise_48h=26.0)),
            ("ACUTE_KIDNEY_INJURY", dict(creatinine_ratio_7d=1.5), dict(creatinine_ratio_7d=1.49)),
            ("HIGH_LACTATE", dict(lactate=4.0), dict(lactate=3.9)),
            ("METABOLIC_ACIDOSIS", dict(ph=7.34, hco3=16.9), dict(ph=7.34, hco3=17.0)),
            ("HYPOGLYCEMIA", dict(glucose=69.0), dict(glucose=70.0)),
            ("HYPOGLYCEMIA", dict(glucose=39.0, is_child=1.0), dict(glucose=69.0, is_child=1.0)),
            ("SEVERE_HYPONATREMIA", dict(sodium=124.0, gcs=14.0), dict(sodium=124.0, gcs=15.0)),
            ("LOW_IONIZED_CALCIUM", dict(ionized_calcium=0.99), dict(ionized_calcium=1.0)),
            ("RESPIRATORY_FAILURE", dict(respiratory_failure=1.0), dict(respiratory_failure=0.0)),
        ]
        for code, on, off in cases:
            with self.subTest(code=code, on=on):
                self.assertIn(code, self._codes(self._ctx(**on)))
                self.assertNotIn(code, self._codes(self._ctx(**off)))

    def test_falling_hct_is_red_only_when_haemodynamics_are_unstable(self) -> None:
        unstable = {"Hemodynamic_Instability": "Shock_Signs"}
        self.assertIn("OCCULT_BLEEDING", self._codes(self._ctx(obs=unstable, hct=36.0, hct_drop=0.21)))
        self.assertIn("OCCULT_BLEEDING", self._codes(self._ctx(obs=unstable, hct=34.9, hct_drop=0.0)))
        self.assertNotIn("OCCULT_BLEEDING", self._codes(self._ctx(obs=unstable, hct=36.0, hct_drop=0.20)))
        self.assertNotIn("OCCULT_BLEEDING", self._codes(self._ctx(hct=30.0, hct_drop=0.30)))  # recovery

    def test_unmeasured_values_raise_nothing(self) -> None:
        self.assertEqual(self._codes(self._ctx()), set())

    def test_every_alert_cites_a_guideline_page_or_says_it_is_model_based(self) -> None:
        ctx = self._ctx(pulse_pressure=15.0, sbp=100.0, sbp_cutoff=90.0, gcs=13.0, ast_alt=2000.0)
        for a in self.plugin.safety_alerts(ctx, {"Plasma_Leakage_Shock": 0.3}, "Stable_Recovery"):
            self.assertRegex(a.source, r"tr\. \d+|CAG-DBN")

    def test_shock_watch_uses_a_low_model_probability_before_the_first_shock_only(self) -> None:
        quiet = self._ctx()
        self.assertIn("SHOCK_WATCH", self._codes(quiet, p_shock=0.05))
        self.assertNotIn("SHOCK_WATCH", self._codes(quiet, p_shock=0.049))
        self.assertNotIn("SHOCK_WATCH", self._codes(quiet, p_shock=0.9, state="Shock_Active"))
        later = self._ctx(meta={"Prior_Shock_Resuscitation": "True"})
        self.assertNotIn("SHOCK_WATCH", self._codes(later, p_shock=0.3))

    def test_alert_says_when_the_model_calls_the_day_stable(self) -> None:
        ctx = self._ctx(gcs=9.0)
        stable, sick = (self.plugin.safety_alerts(ctx, {}, s)[0] for s in ("Stable_Recovery", "Shock_Active"))
        self.assertTrue(stable.contradicts_model)
        self.assertFalse(sick.contradicts_model)

    def test_alerts_never_change_the_model_output(self) -> None:
        signals = dict(pulse_pressure=8.0, sbp=60.0, sbp_cutoff=90.0, gcs=6.0, lactate=9.0, inr=3.0, ast_alt=5000.0)
        plain, alerting = self._pipeline(), self._pipeline(safety_rules=self.plugin.safety_alerts)
        for t in (4, 5, 6):
            a = plain.process_step(self._ctx(t=t), verbalize=False)
            b = alerting.process_step(self._ctx(t=t, **signals), verbalize=False)
            self.assertEqual(a.safety_alerts, [])
            self.assertGreater(len(b.safety_alerts), 3)
            same = lambda tr: tr.model_dump(exclude={"safety_alerts": True, "context": {"safety_signals"}})
            self.assertEqual(same(a), same(b))

    def test_pipeline_marks_an_alert_as_new_only_on_its_first_day(self) -> None:
        pipe = self._pipeline(safety_rules=self.plugin.safety_alerts)

        def new_flag(t, **signals):
            alerts = pipe.process_step(self._ctx(t=t, **signals), verbalize=False).safety_alerts
            return {a.code: a.is_new for a in alerts}.get("NEUROLOGICAL")

        self.assertIsNone(new_flag(4, gcs=15.0))
        self.assertTrue(new_flag(5, gcs=10.0))
        self.assertFalse(new_flag(6, gcs=10.0))
        self.assertIsNone(new_flag(7, gcs=15.0))
        self.assertTrue(new_flag(8, gcs=10.0))
        pipe.reset_entity("A")
        self.assertTrue(new_flag(5, gcs=10.0))

    def test_rendered_alerts_put_red_first_and_name_the_contradiction(self) -> None:
        from cadbn.core.safety import render_safety_alerts

        alerts = self.plugin.safety_alerts(self._ctx(gcs=9.0), {"Plasma_Leakage_Shock": 0.1}, "Stable_Recovery")
        lines = render_safety_alerts(alerts).splitlines()
        self.assertEqual(len(lines), 2)
        self.assertIn("GCS 9", lines[0])
        self.assertIn("MÂU THUẪN", lines[0])
        self.assertEqual(render_safety_alerts([]), "")

    def test_alert_inputs_do_not_reach_the_llm_only_baseline(self) -> None:
        from unittest import mock

        prompts = []
        client = OllamaClient(self.cfg.ollama)
        with mock.patch.object(client, "is_model_ready", return_value=True), mock.patch.object(
            client, "generate", side_effect=lambda prompt, **_: prompts.append(prompt) or "x"
        ):
            for ctx in (self._ctx(), self._ctx(lactate=9.0)):
                client.generate_llm_only_baseline("med_dengue", ctx, ["a"])
        self.assertEqual(prompts[0], prompts[1])
        self.assertNotIn("safety_signals", prompts[0])

    def _signals(self, **columns) -> pd.DataFrame:
        from cadbn.domains.med_dengue.data_loader import dengue_safety_signals

        n = len(next(iter(columns.values())))
        base = {
            "SUBJID": ["p"] * n, "day": list(range(3, 3 + n)), "HCT_raw": [40.0] * n, "PP_raw": [40.0] * n,
            "SBP_raw": [110.0] * n, "SBP_hypotension_cutoff": [90.0] * n, "AST_ALT_max_raw": [50.0] * n,
            "Bleeding_Manifestation": ["None"] * n,
        }
        return dengue_safety_signals(pd.DataFrame({**base, **columns}))

    def test_signals_compare_with_earlier_days_only(self) -> None:
        s = self._signals(HCT_raw=[40.0, 50.0, 38.0, 60.0], CREATININ=[80.0, 80.0, 110.0, 60.0])
        self.assertTrue(np.isnan(s["sig_hct_drop"].iloc[0]))
        self.assertAlmostEqual(s["sig_hct_drop"].iloc[2], 0.24)
        self.assertAlmostEqual(s["sig_creatinine_rise_48h"].iloc[2], 30.0)
        full = self._signals(HCT_raw=[40.0, 50.0, 38.0], CREATININ=[80.0, 80.0, 110.0])
        pd.testing.assert_frame_equal(s.iloc[:3], full)  # the later day changes nothing before it

    def test_creatinine_windows_follow_the_calendar_and_the_patient(self) -> None:
        s = self._signals(day=[1, 4, 12], CREATININ=[60.0, 95.0, 200.0])
        self.assertTrue(np.isnan(s["sig_creatinine_rise_48h"].iloc[1]))  # three days apart
        self.assertAlmostEqual(s["sig_creatinine_ratio_7d"].iloc[1], 95.0 / 60.0)
        self.assertTrue(np.isnan(s["sig_creatinine_ratio_7d"].iloc[2]))  # eight days apart
        s = self._signals(SUBJID=["p", "q"], HCT_raw=[50.0, 30.0], CREATININ=[60.0, 200.0])
        self.assertTrue(s[["sig_hct_drop", "sig_creatinine_rise_48h", "sig_creatinine_ratio_7d"]].iloc[1].isna().all())

    def test_units_and_impossible_values_are_handled(self) -> None:
        s = self._signals(**{"Duong huyet": [3.0, 100.0], "TQINR": [1.2, 25.0], "PP_raw": [-5.0, 15.0], "HCT_raw": [4.2, 40.0]})
        self.assertAlmostEqual(s["sig_glucose"].iloc[0], 54.0)  # mmol/L entered instead of mg/dL
        self.assertAlmostEqual(s["sig_glucose"].iloc[1], 100.0)
        self.assertTrue(np.isnan(s["sig_inr"].iloc[1]))  # prothrombin seconds typed into the INR column
        self.assertTrue(np.isnan(s["sig_pulse_pressure"].iloc[0]))
        self.assertTrue(np.isnan(s["sig_hct"].iloc[0]))

    def test_signals_reach_the_contexts_of_a_split(self) -> None:
        train, _, _ = self.plugin.generate_synthetic_splits(n_entities=10, seed=1)
        disc = LeakageFreeDiscretizer().fit(train, self.plugin.continuous_feature_specs)
        ctxs = [c for s in self.plugin.df_to_sequences(train, disc).values() for c in s["contexts"]]
        self.assertTrue(all("pulse_pressure" in c.safety_signals for c in ctxs))
        self.assertTrue(any("SHOCK_SIGNS" in self._codes(c) for c in ctxs))
        self.assertFalse(any(k.startswith("sig_") for c in ctxs for k in c.raw_features))


class TestSuddenChange(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.plugin = MedDenguePlugin()
        train, _, _ = cls.plugin.generate_synthetic_splits(n_entities=60, seed=3)
        cls.dbn = cls.plugin.build_base_dbn().fit_parameters(train, alpha=1.0, prior_strength=3.0)

    def test_every_sudden_case_is_quiet_before_and_alerts_on_its_first_day(self) -> None:
        from cadbn.evaluation.sudden_change import SUDDEN_CASES, run_sudden_cases

        rows = run_sudden_cases(self.dbn, self.plugin, gamma_max=0.65, kl_max=1.5)
        self.assertEqual({r["case"] for r in rows}, {c.name for c in SUDDEN_CASES})
        for r in rows:
            with self.subTest(case=r["case"]):
                self.assertEqual(r["red_alerts_before"], 0)
                self.assertTrue(r["alert_on_first_day"])

    def test_carried_over_false_alarm_is_not_counted_as_a_detection(self) -> None:
        from cadbn.evaluation.sudden_change import new_shock_report

        # a: caught on its first day; b: already flagged the day before; c: never shocked, one false alarm;
        # d: shocked on admission, so not a new onset; e: missed
        days = pd.DataFrame(
            [("a", 0, 0), ("a", 1, 1), ("b", 0, 1), ("b", 1, 1), ("c", 0, 0), ("c", 0, 1), ("d", 1, 1), ("d", 1, 1),
             ("e", 0, 0), ("e", 1, 0)],
            columns=["entity_id", "shock", "flag"],
        )
        r = new_shock_report(days["entity_id"], days["shock"] == 1, days["flag"] == 1)
        self.assertEqual((r["onsets"], r["flagged"], r["flagged_first_that_day"]), (3, 2, 1))
        self.assertEqual((r["no_shock_days"], r["false_alarm_days"]), (1, 1))


class TestSelectivePrediction(unittest.TestCase):
    def test_risk_coverage_of_a_known_ranking(self) -> None:
        from cadbn.evaluation.selective import aurc, selective_error

        wrong = [False, False, True, True]
        good, bad = [0.1, 0.2, 0.3, 0.4], [0.4, 0.3, 0.2, 0.1]
        # Errors among the kept days at coverage 1/4, 2/4, 3/4, 4/4: 0, 0, 1/3, 1/2
        self.assertAlmostEqual(aurc(wrong, good), (0 + 0 + 1 / 3 + 1 / 2) / 4)
        self.assertAlmostEqual(aurc(wrong, bad), (1 + 1 + 2 / 3 + 1 / 2) / 4)
        self.assertAlmostEqual(selective_error(wrong, good, 0.5), 0.0)
        self.assertAlmostEqual(selective_error(wrong, bad, 0.5), 1.0)
        self.assertAlmostEqual(selective_error(wrong, bad, 1.0), 0.5)

    def test_tied_scores_do_not_depend_on_row_order(self) -> None:
        from cadbn.evaluation.selective import aurc, selective_error

        wrong, score = np.array([True, False, False, False]), np.zeros(4)
        for order in itertools.permutations(range(4)):
            self.assertAlmostEqual(aurc(wrong[list(order)], score), 0.25)
            self.assertAlmostEqual(selective_error(wrong[list(order)], score, 0.5), 0.25)

    def test_pool_weight_follows_the_better_model(self) -> None:
        from cadbn.evaluation.selective import best_pool_weight

        classes, y = ["a", "b"], ["a", "b", "a", "b"]
        right = np.array([[1.0, 0.0], [0.0, 1.0], [1.0, 0.0], [0.0, 1.0]])
        flat = np.full((4, 2), 0.5)
        self.assertEqual(best_pool_weight(y, right, flat, classes), 1.0)
        self.assertEqual(best_pool_weight(y, flat, right, classes), 0.0)

    def test_case_study_is_chosen_from_labels_only(self) -> None:
        from cadbn.evaluation.selective import pick_case_study

        shock, over, ok = "Shock_Active", "Fluid_Overload_State", "Stable_Recovery"
        seqs = {
            "a": {"targets": [shock, shock, ok]},
            "b": {"targets": [shock, over, ok]},
            "c": {"targets": [shock, over, over, ok]},
            "d": {"targets": [shock, over, over, ok]},
            "e": {"targets": [over, shock, over, over, ok, shock]},
        }
        self.assertEqual(pick_case_study(seqs, [shock, over, ok]), "c")
        self.assertIsNone(pick_case_study({"a": seqs["a"]}, [shock, over, ok]))


class TestMCCDDBNAndCyberDomains(unittest.TestCase):
    def test_missing_cicids_files_warn_before_synthetic_fallback(self) -> None:
        with self.assertWarns(RuntimeWarning):
            CyberCICIDSPlugin(extracted_dir="no/such/dir").generate_synthetic_splits(n_entities=5, seed=1)

    def test_theorem1_monotonicity_and_explaining_away_on_cyber_ait_ads(self) -> None:
        from cadbn.core.mc_cd_dbn import MonotonicContinuousDiscreteDBN
        from cadbn.domains import CyberAITADSPlugin

        plugin = CyberAITADSPlugin()
        base = plugin.build_base_dbn()
        cf = evaluate_counterfactuals(base, plugin.counterfactual_suite(), gamma_max=0.85, kl_max=1.5)
        self.assertEqual(cf["directional_flip_rate"], 1.0)
        self.assertEqual(cf["explaining_away_accuracy"], 1.0)

        if (plugin.ait_dir / "labels.csv").exists():
            tr, va, _ = plugin.load_real_splits()
            disc = LeakageFreeDiscretizer().fit(tr, plugin.continuous_feature_specs)
            tr_d = disc.transform_df(tr)
            va_d = disc.transform_df(va)
            for col in list(tr_d.columns):
                if col.endswith("_raw"):
                    tr_d[col[:-4]] = tr_d[col]
                    tr_d[col] = pd.to_numeric(tr[col], errors="coerce").to_numpy()
                    va_d[col[:-4]] = va_d[col]
                    va_d[col] = pd.to_numeric(va[col], errors="coerce").to_numpy()
            gen = base.fit_parameters(tr_d, alpha=1.0, prior_strength=3.0)
            mc, _ = MonotonicContinuousDiscreteDBN.fit_from_base_dbn(
                gen, tr_d, va_d, gamma_grid=(0.85,), l2_grid=(1e-3,), max_epochs=8, seed=42
            )
            cf_mc = evaluate_counterfactuals(mc, plugin.counterfactual_suite(), gamma_max=0.85, kl_max=1.5)
            self.assertEqual(cf_mc["directional_flip_rate"], 1.0)
            self.assertEqual(cf_mc["explaining_away_accuracy"], 1.0)

    def test_mitre_playbook_contradiction_blocks_outage_under_cron_confounder(self) -> None:
        from cadbn.domains import CyberAITADSPlugin

        plugin = CyberAITADSPlugin()
        dbn = plugin.build_base_dbn()
        corpus = plugin.build_evidence_corpus()
        self.assertGreaterEqual(len(corpus), 5)
        retriever = PathGuidedRetriever(corpus=corpus, tag_boost=2.0)
        reasoner = ContextualGraphReasoner(dbn)

        ctx_cron = plugin.counterfactual_suite()[0].modified_context
        step = dbn.filter_step(None, ctx_cron, gamma_max=0.85, kl_max=1.5)
        ea = reasoner.detect_explaining_away(None, ctx_cron, step, threshold=0.05)
        self.assertGreaterEqual(len(ea), 1)

        privesc_doc = next(d for d in corpus.documents if d.doc_id == "soc_ait_ta0006_ta0004_privesc")
        rp = {r: dbn.active_prob(step.posterior_belief, r) for r in dbn.latent_nodes if dbn.nodes[r].role == NodeRole.LATENT_ROOT}
        verdict, _ = retriever._verify_document(
            privesc_doc, ctx_cron, ["Cred_PrivEsc_TA0006_0004"], ["Cred_PrivEsc_TA0006_0004->KillChain_Stage"], ea, rp
        )
        self.assertEqual(verdict, "Contradict")


class TestSequenceBaselines(unittest.TestCase):
    """HMM and GRU baselines of the cyber benchmark must be causal and must use history."""

    @staticmethod
    def _toy(n_entities: int, seed: int):
        """State B starts after one visible spike and then stays silent, so only history can detect it."""
        rng = np.random.default_rng(seed)
        ent, x, y = [], [], []
        for e in range(n_entities):
            start = int(rng.integers(3, 12)) if e % 2 == 0 else 99
            for t in range(20):
                ent.append(f"e{e:02d}")
                x.append([1.0 if t == start else 0.0, float(rng.normal())])
                y.append("B" if t >= start else "A")
        return np.array(ent), np.array(x), np.array(y)

    def test_hmm_filter_matches_hand_computation_and_restarts_per_entity(self):
        from cadbn.evaluation.sequence_baselines import hmm_filter

        init, trans = np.array([0.5, 0.5]), np.array([[0.9, 0.1], [0.2, 0.8]])
        lik = np.array([[0.6, 0.2], [0.1, 0.7], [0.6, 0.2]])
        post = hmm_filter(np.array(["a", "a", "b"]), lik, init, trans)
        first = np.array([0.75, 0.25])
        second = (first @ trans) * lik[1]
        np.testing.assert_allclose(post, [first, second / second.sum(), first], atol=1e-12)

    def test_gru_uses_history_and_never_reads_the_future(self):
        from cadbn.evaluation.sequence_baselines import fit_gru, gru_predict

        tr, va, te = self._toy(30, 0), self._toy(10, 1), self._toy(10, 2)
        model = fit_gru(tr, va, ["A", "B"], hidden_grid=(16,), max_epochs=80, seed=0)
        ent, x, y = te
        probs = gru_predict(model, ent, x)
        self.assertGreater(float(np.mean(np.array(["A", "B"])[probs.argmax(1)] == y)), 0.9)

        t = np.tile(np.arange(20), 10)
        changed = x.copy()
        changed[t >= 10] = 5.0
        after = gru_predict(model, ent, changed)
        np.testing.assert_allclose(after[t < 10], probs[t < 10], atol=1e-6)
        self.assertGreater(float(np.abs(after[t >= 10] - probs[t >= 10]).max()), 0.01)


class TestAITStream(unittest.TestCase):
    """The continuous AIT-ADS timeline must not be cut around the attacks."""

    def test_stream_covers_every_window_from_first_to_last_alert(self):
        import json
        import tempfile

        from cadbn.domains.cyber_ait_ads.data_loader import parse_scenario_stream

        t0 = 1_642_000_020  # a multiple of 30
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            alerts = [(0, "web_scan"), (95, "sshd"), (3000, "sudo"), (6000, "dovecot")]
            with open(root / "fox_wazuh.json", "w", encoding="utf-8") as f:
                for sec, group in alerts:
                    ts = pd.Timestamp(t0 + sec, unit="s", tz="UTC").isoformat()
                    f.write(json.dumps({"@timestamp": ts, "rule": {"level": 3, "groups": [group]}}) + "\n")
            (root / "fox_aminer.json").write_text("", encoding="utf-8")
            labels = pd.DataFrame(
                [{"scenario": "fox", "attack": "cracking", "start": t0 + 3000, "end": t0 + 3050}]
            )
            df = parse_scenario_stream("fox", root, labels)

        self.assertEqual(df["entity_id"].unique().tolist(), ["fox"])
        self.assertEqual(df["t"].tolist(), list(range(201)))
        self.assertEqual(df.index[df["KillChain_Stage"] != "Benign"].tolist(), [100, 101])
        self.assertEqual(df["Net_Service_Probe_raw"].to_numpy().nonzero()[0].tolist(), [3])
        self.assertEqual(df["Host_Auth_Priv_Anomaly_raw"].to_numpy().nonzero()[0].tolist(), [100])


class TestStatedSteps(unittest.TestCase):
    """Only steps on the 'Active attack steps' line count, not words in stage names or document titles."""

    labels = {"R": "Reconnaissance", "W": "Web foothold", "C": "Credential access and privilege escalation"}

    def test_reads_only_the_steps_line(self):
        from cadbn.evaluation.llm_eval import stated_steps

        titles = "\n\n**Citations:**\n* Web Foothold Playbook\n* Reconnaissance Playbook"
        cases = {
            "The state is Escalation_Priv.\n**Active attack steps:** Web foothold (0.8); credential access and privilege escalation (0.9)": {"W", "C"},
            "Active attack steps: none": set(),
            "**Active attack steps:**\n\n* Web foothold (0.8)\n* Reconnaissance (0.6)": {"W", "R"},
            "Active attack steps:": set(),
            "The predicted state is Benign.": None,
        }
        for text, expected in cases.items():
            self.assertEqual(stated_steps(text + titles, self.labels), expected, text)


class TestPredictorGuidedGraph(unittest.TestCase):
    """The predictor sets the stage probabilities; the graph keeps its own beliefs about the causes."""

    def test_guided_belief_takes_the_stage_from_the_predictor_and_the_causes_from_the_graph(self):
        from cadbn.core.predictor_guidance import guide_belief
        from cadbn.domains import CyberAITStreamPlugin

        plugin = CyberAITStreamPlugin()
        dbn = plugin.build_base_dbn()
        belief = np.random.default_rng(0).dirichlet(np.ones(dbn.n_latent_states))
        before = belief.copy()
        stage = {"Benign": 0.1, "Probe_Recon": 0.0, "Foothold_Exploit": 0.2, "Escalation_Priv": 0.7}
        guided = guide_belief(dbn, belief, plugin.target_node, stage)

        np.testing.assert_array_equal(belief, before)
        for state, p in dbn.marginal_probs(guided, plugin.target_node).items():
            self.assertAlmostEqual(p, stage[state], places=6)
        col = dbn._state_grid[:, dbn.latent_pos[plugin.target_node]]
        rows = col == dbn.nodes[plugin.target_node].state_to_idx["Escalation_Priv"]
        np.testing.assert_allclose(guided[rows] / guided[rows].sum(), belief[rows] / belief[rows].sum(), atol=1e-9)

    def test_stream_plugin_drops_the_exfiltration_stage(self):
        from cadbn.domains import CyberAITStreamPlugin

        plugin = CyberAITStreamPlugin()
        dbn = plugin.build_base_dbn()
        self.assertEqual(dbn.n_latent_states, 32)
        self.assertNotIn("Exfil_Impact", dbn.nodes[plugin.target_node].states)
        res = evaluate_counterfactuals(dbn, plugin.counterfactual_suite())
        self.assertEqual((res["directional_flip_rate"], res["explaining_away_accuracy"]), (1.0, 1.0))

    def test_training_chunks_skip_unscored_windows_and_keep_time_order(self):
        from cadbn.domains.cyber_ait_ads.data_loader import stream_training_chunks

        df = pd.DataFrame({"entity_id": "fox", "t": range(25), "scored": [True] * 10 + [False] * 3 + [True] * 12})
        out = stream_training_chunks(df, length=8)
        self.assertEqual(out.groupby("entity_id", sort=False).size().tolist(), [8, 2, 8, 4])
        self.assertTrue(out["scored"].all())
        self.assertEqual(out["stream_t"].tolist(), [*range(10), *range(13, 25)])
        self.assertTrue((out.groupby("entity_id")["t"].min() == 0).all())


if __name__ == "__main__":
    unittest.main(verbosity=2)
