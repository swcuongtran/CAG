"""Comprehensive verification test suite for CAG-DBN Core, RAG, Baselines, and Domains."""

from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.config import load_config
from cadbn.core.disagreement import check_disagreement
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import StructuredContext
from cadbn.domains import CyberCICIDSPlugin, MedDenguePlugin, PdMNCMAPSSPlugin
from cadbn.evaluation.benchmark import run_domain_benchmark
from cadbn.evaluation.metrics import evaluate_counterfactuals, evaluate_stability
from cadbn.llm.ollama_client import OllamaClient
from cadbn.pipeline import CAGDBNPipeline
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
                doc_id="DOC_SHOCK", title="Shock", source="MOH-3848", snippet="...", score=1.0,
                matched_nodes=["Plasma_Leakage_Shock"], verdict="Support", verdict_reason="ok",
            )
        ]
        ev_contra = [
            EvidenceItem(
                doc_id="DOC_SHOCK", title="Shock", source="MOH-3848", snippet="...", score=1.0,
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


if __name__ == "__main__":
    unittest.main(verbosity=2)
