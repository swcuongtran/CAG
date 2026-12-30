"""Build and verify the longitudinal parquet splits of AIT-ADS (30s windows) and DistriNet CIC-IDS2017 (20s)."""

from __future__ import annotations

import sys
import time
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))

from cadbn.domains import CyberAITADSPlugin, CyberCICIDSPlugin


def main() -> None:
    t0 = time.time()
    p_ait = CyberAITADSPlugin()
    tr1, va1, te1 = p_ait.load_real_splits()
    print(
        f"[1] AIT-ADS ({time.time() - t0:.1f}s): "
        f"Train={len(tr1)} rows ({tr1['entity_id'].nunique()} episodes, orgs={sorted(tr1['scenario'].unique())}), "
        f"Val={len(va1)} rows ({va1['entity_id'].nunique()} episodes, orgs={sorted(va1['scenario'].unique())}), "
        f"Test={len(te1)} rows ({te1['entity_id'].nunique()} episodes, orgs={sorted(te1['scenario'].unique())})"
    )
    print("    AIT-ADS Train stages:", tr1["KillChain_Stage"].value_counts().to_dict())
    print("    AIT-ADS Val   stages:", va1["KillChain_Stage"].value_counts().to_dict())
    print("    AIT-ADS Test  stages:", te1["KillChain_Stage"].value_counts().to_dict())

    t1 = time.time()
    p_cic = CyberCICIDSPlugin()
    tr2, va2, te2 = p_cic.load_real_splits()
    print(
        f"\n[2] DistriNet CIC-IDS2017 ({time.time() - t1:.1f}s): "
        f"Train={len(tr2)} rows ({tr2['entity_id'].nunique()} episodes), "
        f"Val={len(va2)} rows ({va2['entity_id'].nunique()} episodes), "
        f"Test={len(te2)} rows ({te2['entity_id'].nunique()} episodes)"
    )
    print("    CIC-IDS2017 Train states:", tr2["Threat_State"].value_counts().to_dict())
    print("    CIC-IDS2017 Val   states:", va2["Threat_State"].value_counts().to_dict())
    print("    CIC-IDS2017 Test  states:", te2["Threat_State"].value_counts().to_dict())
    print("    CIC-IDS2017 Test  tactics:", te2["gt_tactic"].value_counts().to_dict())


if __name__ == "__main__":
    main()
