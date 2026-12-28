"""Domain 1: Predictive Maintenance (NASA N-CMAPSS / Classic C-MAPSS)."""

from cadbn.domains.pdm_ncmapss.corpus import build_pdm_corpus
from cadbn.domains.pdm_ncmapss.data_loader import (
    generate_synthetic_pdm_splits,
    load_classic_cmapss,
    load_ncmapss_h5,
)
from cadbn.domains.pdm_ncmapss.plugin import PdMNCMAPSSPlugin

__all__ = [
    "PdMNCMAPSSPlugin",
    "build_pdm_corpus",
    "load_ncmapss_h5",
    "load_classic_cmapss",
    "generate_synthetic_pdm_splits",
]
