"""Domain plugin architecture (Domain-Agnostic Core vs. Domain Plugin)."""

from cadbn.domains.base import CounterfactualCase, DomainPlugin
from cadbn.domains.cyber_ait_ads.plugin import CyberAITADSPlugin
from cadbn.domains.cyber_ait_ads.plugin_stream import CyberAITStreamPlugin
from cadbn.domains.cyber_cicids.plugin import CyberCICIDSPlugin
from cadbn.domains.med_dengue.plugin import MedDenguePlugin
from cadbn.domains.pdm_ncmapss.plugin import PdMNCMAPSSPlugin

__all__ = [
    "CounterfactualCase",
    "DomainPlugin",
    "PdMNCMAPSSPlugin",
    "CyberCICIDSPlugin",
    "CyberAITADSPlugin",
    "CyberAITStreamPlugin",
    "MedDenguePlugin",
]
