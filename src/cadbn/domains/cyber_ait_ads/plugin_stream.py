"""AIT-ADS as continuous multi-day timelines: the multi-step attack without the exfiltration case.

Differences from `CyberAITADSPlugin`: one uncut sequence per organization, three attack steps instead of four,
and no DNS channel (its only latent cause was exfiltration). See `load_ait_ads_stream_splits` for the reason.
"""

from __future__ import annotations

from typing import Dict, List, Tuple

import numpy as np
import pandas as pd

from cadbn.core.dbn import CPT, TwoSliceDBN
from cadbn.core.discretizer import LeakageFreeDiscretizer
from cadbn.domains.base import CounterfactualCase
from cadbn.domains.cyber_ait_ads.data_loader import load_ait_ads_stream_splits
from cadbn.domains.cyber_ait_ads.plugin import CyberAITADSPlugin
from cadbn.rag.corpus import EvidenceCorpus

EXFIL = "Exfil_Impact_TA0010_0040"
DNS = "DNS_Exfil_Burst"
EXFIL_STAGE = "Exfil_Impact"


class CyberAITStreamPlugin(CyberAITADSPlugin):
    @property
    def name(self) -> str:
        return "cyber_ait_stream"

    @property
    def continuous_feature_specs(self) -> Dict[str, Dict]:
        return {k: v for k, v in super().continuous_feature_specs.items() if k != f"{DNS}_raw"}

    def build_base_dbn(self) -> TwoSliceDBN:
        full = super().build_base_dbn()
        nodes = []
        for spec in full.nodes.values():
            if spec.name in (EXFIL, DNS):
                continue
            if spec.name == self.target_node:
                keep = [s for s in spec.states if s != EXFIL_STAGE]
                spec = spec.model_copy(update={"states": keep, "active_states": [s for s in spec.active_states if s in keep]})
            nodes.append(spec)

        def reduce(cpt: CPT) -> CPT:
            """Fix exfiltration to inactive and drop its stage."""
            table, parents, parent_states = np.array(cpt.table), list(cpt.parents), list(cpt.parent_states)
            for gone in (EXFIL, f"{EXFIL}_prev"):
                if gone in parents:
                    axis = parents.index(gone)
                    table = np.take(table, parent_states[axis].index("False"), axis=axis)
                    del parents[axis], parent_states[axis]
            states = tuple(cpt.child_states)
            if cpt.child == self.target_node:
                kept = [i for i, s in enumerate(states) if s != EXFIL_STAGE]
                table, states = table[..., kept], tuple(states[i] for i in kept)
            table = table / table.sum(axis=-1, keepdims=True)
            return CPT(cpt.child, tuple(parents), states, tuple(parent_states), table)

        gone = {EXFIL, DNS}
        return TwoSliceDBN(
            nodes=nodes,
            intra_edges=[(u, v) for u, v in full.intra_edges if not {u, v} & gone],
            inter_edges=[(u, v) for u, v in full.inter_edges if not {u, v} & gone],
            initial_cpts={n: reduce(c) for n, c in full.initial_cpts.items() if n not in gone},
            transition_cpts={n: reduce(c) for n, c in full.transition_cpts.items() if n not in gone},
        )

    def build_evidence_corpus(self) -> EvidenceCorpus:
        """The AIT corpus without documents that are only about exfiltration."""
        docs = []
        for d in super().build_evidence_corpus().documents:
            nodes = [n for n in d.nodes if n not in (EXFIL, DNS)]
            if EXFIL in d.nodes and nodes == [self.target_node]:
                continue
            edges = [e for e in d.edges if not {EXFIL, DNS} & set(e.split("->"))]
            docs.append(d.model_copy(update={"nodes": nodes, "edges": edges}))
        return EvidenceCorpus(docs)

    def counterfactual_suite(self) -> List[CounterfactualCase]:
        cases = []
        for case in super().counterfactual_suite():
            if case.target_cause == EXFIL:
                continue
            drop = {
                side: getattr(case, side).model_copy(
                    update={"observations": {k: v for k, v in getattr(case, side).observations.items() if k != DNS}}
                )
                for side in ("base_context", "modified_context")
            }
            cases.append(case.model_copy(update=drop))
        return cases

    def load_real_splits(self) -> Tuple[pd.DataFrame, pd.DataFrame, pd.DataFrame]:
        return load_ait_ads_stream_splits(ait_dir=self.ait_dir)

    def df_to_sequences(self, df: pd.DataFrame, discretizer: LeakageFreeDiscretizer) -> Dict[str, Dict]:
        seqs = super().df_to_sequences(df, discretizer)
        for seq in seqs.values():
            seq["contexts"] = [
                c.model_copy(
                    update={
                        "observations": {k: v for k, v in c.observations.items() if k != DNS},
                        "raw_features": {k: v for k, v in c.raw_features.items() if not k.startswith(DNS)},
                    }
                )
                for c in seq["contexts"]
            ]
        return seqs
