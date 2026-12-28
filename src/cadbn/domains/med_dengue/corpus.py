"""Clinical Evidence Corpus loader via Automatic PDF-to-KG Extractor (with WHO/BYT fallback)."""

from __future__ import annotations

from pathlib import Path
from typing import Optional

from cadbn.core.dbn import TwoSliceDBN
from cadbn.domains.med_dengue.pdf_ingestor import find_byt_3848_pdf, load_auto_kg_pdf_corpus
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


def build_dengue_corpus(
    dbn: Optional[TwoSliceDBN] = None,
    pdf_path: Optional[str | Path] = None,
    ollama: Optional[OllamaClient] = None,
    extractor_mode: str = "auto",
    vector_dim: int = 1024,
    embed_model: str = "bge-m3",
    prefer_ollama_embed: bool = True,
    prefer_pdf: bool = True,
) -> EvidenceCorpus:
    """Build clinical guideline corpus aligned to the 15-node Dengue 2T-DBN.

    Uses `AutoKGExtractor` (zero hardcoded section rules!) to automatically link
    chunks from any clinical PDF (default: Decision 3848/QD-BYT) to the DAG and
    generate dense `bge-m3` (1024d) vector embeddings cached in `outputs/kg_cache/`.
    """
    if prefer_pdf and dbn is not None:
        resolved = find_byt_3848_pdf(pdf_path)
        if resolved is not None:
            client = ollama
            if client is None and prefer_ollama_embed:
                from cadbn.config import load_config

                client = OllamaClient(load_config().ollama)
            corpus, _ = load_auto_kg_pdf_corpus(
                dbn=dbn,
                pdf_path=resolved,
                ollama=client,
                mode=extractor_mode,
                vector_dim=vector_dim,
                embed_model=embed_model,
                domain_name="med_dengue",
                prefer_ollama_embed=prefer_ollama_embed,
            )
            return corpus

    return _build_curated_fallback_corpus()


def _build_curated_fallback_corpus() -> EvidenceCorpus:
    """Fallback curated guideline corpus (WHO 2009 & BYT 2760/2023) when PDF is absent."""
    docs = [
        EvidenceDocument(
            doc_id="who_dengue_shock_01",
            title="Dengue Shock Syndrome (DSS) & Critical Phase Plasma Leakage",
            source="WHO Dengue Guidelines (2009) & Vietnam MOH QD 2760/QD-BYT (2023)",
            reference_id="WHO-2009-DSS / BYT-2760-SHOCK",
            content=(
                "During the Critical Phase (typically Illness Days 3-6), progressive plasma leakage causes "
                "hemoconcentration (elevated or rising HCT >= 20% above baseline), severe thrombocytopenia "
                "(PLT < 50 K/uL), pleural effusion (TDMP) or ascites (TDMB), and hemodynamic compromise "
                "(narrow pulse pressure SBP-DBP <= 20-25 mmHg, tachycardia, or hypotension). Immediate "
                "crystalloid/colloid resuscitation is indicated."
            ),
            nodes=["Plasma_Leakage_Shock", "Clinical_Severity_State"],
            edges=[
                "Plasma_Leakage_Shock->Clinical_Severity_State",
                "Plasma_Leakage_Shock->Hemoconcentration_HCT",
                "Plasma_Leakage_Shock->Hemodynamic_Instability",
                "Plasma_Leakage_Shock->Effusion_Resp_Distress",
            ],
            supporting_signals=[
                "Illness_Phase=Critical_D3_6",
                "Hemoconcentration_HCT=Elevated",
                "Hemoconcentration_HCT=High_Rising",
                "Hemodynamic_Instability=Shock_Signs",
                "Thrombocytopenia_PLT=Severe",
            ],
            contradicting_signals=[
                "Illness_Phase=Resorption_D7plus+Prior_Shock_Resuscitation=True",
                "Illness_Phase=Resorption_D7plus+Hemoconcentration_HCT=Normal_Or_Drop",
            ],
        ),
        EvidenceDocument(
            doc_id="who_dengue_overload_01",
            title="Fluid Overload vs. Active Plasma Leakage in Resorption Phase",
            source="WHO Dengue Guidelines (2009, Ch. 2 Fluid Overload) & BYT QD 2760/2023",
            reference_id="WHO-2009-OVERLOAD / BYT-2760-QTD",
            content=(
                "In patients who previously received heavy IV fluid resuscitation for shock and enter the "
                "convalescent/resorption phase (Day >= 7), extravascular fluid reabsorption causes "
                "respiratory distress, pleural effusion (TDMP), and ascites (TDMB) alongside a falling or "
                "normalizing HCT and stable pulse pressure. This represents Fluid Overload rather than "
                "ongoing plasma leakage; further IV fluids are contraindicated and diuretics/respiratory "
                "support are required."
            ),
            nodes=["Fluid_Overload", "Clinical_Severity_State"],
            edges=[
                "Fluid_Overload->Clinical_Severity_State",
                "Fluid_Overload->Effusion_Resp_Distress",
                "Prior_Shock_Resuscitation->Fluid_Overload",
            ],
            supporting_signals=[
                "Prior_Shock_Resuscitation=True",
                "Illness_Phase=Resorption_D7plus",
                "Effusion_Resp_Distress=Resp_Distress",
                "Hemoconcentration_HCT=Normal_Or_Drop",
            ],
            contradicting_signals=[],
        ),
        EvidenceDocument(
            doc_id="who_dengue_liver_01",
            title="Severe Dengue Hepatic Impairment (Acute Dengue Hepatitis)",
            source="WHO Dengue Guidelines (2009) & Vietnam MOH QD 2760/2023 — Organ Impairment",
            reference_id="WHO-2009-LIVER / BYT-2760-GAN",
            content=(
                "Severe organ involvement in Dengue includes acute liver injury characterized by "
                "transaminase elevation (AST or ALT >= 400-1000 U/L), tender hepatomegaly (Gan to), "
                "abdominal pain, or jaundice. Clinicians must distinguish acute dengue hepatitis from "
                "pre-existing chronic liver disease (fatty liver, cirrhosis, chronic viral hepatitis)."
            ),
            nodes=["Severe_Liver_Injury", "Clinical_Severity_State"],
            edges=[
                "Severe_Liver_Injury->Clinical_Severity_State",
                "Severe_Liver_Injury->AST_ALT_Spike",
                "Severe_Liver_Injury->Hepatomegaly_AbdomPain",
            ],
            supporting_signals=[
                "AST_ALT_Spike=Warning_400_999",
                "AST_ALT_Spike=Severe_ge1000",
                "Hepatomegaly_AbdomPain=Severe_Both",
            ],
            contradicting_signals=["Baseline_Liver_Comorbidity=True"],
        ),
        EvidenceDocument(
            doc_id="byt_dengue_comorbid_liver_01",
            title="Baseline Chronic Liver Disease as Diagnostic Confounder",
            source="Vietnam MOH QD 2760/2023 — High-Risk & Comorbidity Assessment",
            reference_id="BYT-2760-COMORBID-LIVER",
            content=(
                "Patients with pre-existing liver comorbidity (fatty liver disease, chronic hepatitis, "
                "cirrhosis) frequently present with baseline hepatomegaly and mild-to-moderate "
                "transaminase elevation. In the absence of severe transaminase surge or jaundice, "
                "baseline liver comorbidity partially explains away hepatomegaly without confirming "
                "acute severe dengue hepatic failure."
            ),
            nodes=["Baseline_Liver_Comorbidity", "Severe_Liver_Injury"],
            edges=[
                "Baseline_Liver_Comorbidity->Hepatomegaly_AbdomPain",
                "Baseline_Liver_Comorbidity->AST_ALT_Spike",
            ],
            supporting_signals=["Baseline_Liver_Comorbidity=True"],
            contradicting_signals=[],
        ),
        EvidenceDocument(
            doc_id="who_dengue_bleed_01",
            title="Severe Hemorrhage & Concealed Bleeding with Falling Hematocrit",
            source="WHO Dengue Guidelines (2009) & Vietnam MOH QD 2760/2023",
            reference_id="WHO-2009-HEMORRHAGE / BYT-2760-XH",
            content=(
                "Sudden drop in HCT accompanied by persistent tachycardia, narrow pulse pressure or "
                "hypotension, severe thrombocytopenia (PLT < 20 K/uL), and overt mucosal or "
                "gastrointestinal bleeding (hematemesis, melena) signals severe dengue hemorrhage "
                "requiring urgent blood product transfusion rather than routine crystalloid boluses."
            ),
            nodes=["Hemorrhagic_Risk", "Clinical_Severity_State"],
            edges=[
                "Hemorrhagic_Risk->Clinical_Severity_State",
                "Hemorrhagic_Risk->Bleeding_Manifestation",
                "Hemorrhagic_Risk->Hemodynamic_Instability",
            ],
            supporting_signals=[
                "Bleeding_Manifestation=Mucosal_Mild",
                "Bleeding_Manifestation=Severe_Bleeding",
                "Thrombocytopenia_PLT=Severe",
                "Hemodynamic_Instability=Shock_Signs",
            ],
            contradicting_signals=[],
        ),
        EvidenceDocument(
            doc_id="who_dengue_recovery_01",
            title="Convalescent Phase Recovery & Hemodynamic Stabilization",
            source="WHO Dengue Guidelines (2009) — Recovery Phase Criteria",
            reference_id="WHO-2009-RECOVERY",
            content=(
                "After Illness Day 6-7, gradual reabsorption of extravascular fluid occurs over 48-72h. "
                "HCT stabilizes or declines slightly due to hemodilution while platelet count trends "
                "upward and hemodynamics remain stable (pulse pressure > 25 mmHg, no respiratory distress)."
            ),
            nodes=["Illness_Phase", "Clinical_Severity_State"],
            edges=["Illness_Phase->Plasma_Leakage_Shock"],
            supporting_signals=[
                "Illness_Phase=Resorption_D7plus",
                "Hemodynamic_Instability=Stable",
                "Effusion_Resp_Distress=None",
            ],
            contradicting_signals=[],
        ),
    ]
    return EvidenceCorpus(docs)
