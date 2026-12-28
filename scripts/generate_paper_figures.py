"""Generate publication-quality Reliability Diagram & Patient Trajectory vector PDF/PNG figures."""

from __future__ import annotations

import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    supp_path = root / "outputs" / "med_dengue_supplemental.json"
    llm_path = root / "outputs" / "med_dengue_llm_axis5_report.json"
    fig_dir = root / "paper" / "figures"
    fig_dir.mkdir(parents=True, exist_ok=True)

    with open(supp_path, "r", encoding="utf-8") as f:
        supp = json.load(f)
    with open(llm_path, "r", encoding="utf-8") as f:
        llm_rep = json.load(f)

    # Compute B2_StandardRAG reliability bins from N=60 cases
    classes = ["Stable_Recovery", "Shock_Active", "Fluid_Overload_State", "Severe_Organ_Hemorrhage"]
    c_map = {c: i for i, c in enumerate(classes)}
    b2_confs, b2_corrs = [], []
    for case in llm_rep["cases"]:
        probs = [float(case["B2"]["probs"].get(c, 0.0)) for c in classes]
        s = sum(probs)
        probs = [p / s for p in probs] if s > 0 else [0.25] * 4
        b2_confs.append(max(probs))
        b2_corrs.append(1.0 if int(np.argmax(probs)) == c_map[case["y_true"]] else 0.0)
    b2_confs_a = np.array(b2_confs)
    b2_corrs_a = np.array(b2_corrs)
    b2_x, b2_y = [], []
    edges = np.linspace(0.0, 1.0, 6)  # 5 bins for N=60
    for i in range(5):
        m = (b2_confs_a >= edges[i]) & (b2_confs_a <= edges[i + 1] if i == 4 else b2_confs_a < edges[i + 1])
        if m.sum() >= 2:
            b2_x.append(float(b2_confs_a[m].mean()))
            b2_y.append(float(b2_corrs_a[m].mean()))

    plt.rcParams.update({
        "font.family": "serif",
        "font.size": 9,
        "axes.labelsize": 9.5,
        "axes.titlesize": 10,
        "legend.fontsize": 7.8,
    })

    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(9.2, 3.55), dpi=300)

    # ---- Panel (a): Reliability Diagram (2025 Held-Out Clinical Test Set) ----
    ax1.plot([0, 1], [0, 1], "--", color="#555555", linewidth=1.1, label="Perfect Calibration")

    series_cfg = [
        ("Proposed_CAGDBN", "Proposed CAG-DBN (ECE=0.047)", "#0b6e4f", "o", "-", 2.0),
        ("B4_StaticBayesianGraphRAG", "B4: Static BN (ECE=0.100)", "#1f77b4", "s", "-.", 1.5),
        ("B5_CAGFuzzy", "B5: CAG-Fuzzy (ECE=0.137)", "#ff7f0e", "^", ":", 1.5),
    ]
    rbins = supp["reliability_diagram_bins"]
    for key, label, color, marker, ls, lw in series_cfg:
        pts = [b for b in rbins[key] if b["count"] >= 8]
        xs = [b["mean_conf"] for b in pts]
        ys = [b["emp_acc"] for b in pts]
        ax1.plot(xs, ys, marker=marker, linestyle=ls, color=color, linewidth=lw, markersize=4.8, label=label)

    ax1.plot(b2_x, b2_y, marker="x", linestyle="--", color="#d62728", linewidth=1.4, markersize=5.5, label="B2: Std RAG LLM (ECE=0.375)")

    ax1.set_xlim(0.22, 1.02)
    ax1.set_ylim(0.0, 1.03)
    ax1.set_xlabel("Mean Predicted Confidence")
    ax1.set_ylabel("Empirical Accuracy")
    ax1.set_title("(a) Reliability Diagram (2025 Held-Out Cohort)")
    ax1.grid(True, linestyle=":", alpha=0.45)
    ax1.legend(loc="upper left", frameon=True, framealpha=0.92)

    # ---- Panel (b): Longitudinal Causal Belief Trajectory (PT_04ca3d963e) ----
    traj = supp["sample_patient_trajectory"]["days"]
    ts = [d["t"] for d in traj]
    p_shock = [d["root_probs"]["Plasma_Leakage_Shock"] for d in traj]
    p_ov = [d["root_probs"]["Fluid_Overload"] for d in traj]
    p_hem = [d["root_probs"]["Hemorrhagic_Risk"] for d in traj]
    p_rec = [d["state_probs"]["Stable_Recovery"] for d in traj]

    ax2.axvspan(3.8, 6.5, color="#fde2e2", alpha=0.45, label="Critical Phase (D4-6)")
    ax2.axvspan(6.5, 10.2, color="#e2f3ea", alpha=0.45, label="Resorption Phase (D7-10)")
    ax2.axhline(0.15, color="#777777", linestyle=":", linewidth=1.0, label=r"Activation Floor $\tau_{\mathrm{act}}=0.15$")

    ax2.plot(ts, p_shock, "-o", color="#d62728", linewidth=2.0, markersize=4.8, label="Plasma Leakage Shock")
    ax2.plot(ts, p_ov, "-s", color="#1f77b4", linewidth=1.7, markersize=4.5, label="Fluid Overload")
    ax2.plot(ts, p_hem, "-^", color="#9467bd", linewidth=1.5, markersize=4.5, label="Hemorrhagic Risk")
    ax2.plot(ts, p_rec, "--d", color="#0b6e4f", linewidth=1.8, markersize=4.5, label="Stable Recovery State")

    ax2.annotate(
        "Explaining Away\n(Shock -0.323)",
        xy=(7, p_shock[ts.index(7)]),
        xytext=(4.85, 0.54),
        fontsize=7.8,
        fontweight="bold",
        color="#222222",
        arrowprops=dict(arrowstyle="->", color="#222222", lw=1.0),
    )

    ax2.set_xlim(3.8, 10.2)
    ax2.set_ylim(-0.03, 1.08)
    ax2.set_xticks(ts)
    ax2.set_xlabel("Illness Day $t$")
    ax2.set_ylabel("Posterior Belief $P_t(\\cdot \\mid C_{1:t})$")
    ax2.set_title("(b) Longitudinal Belief Adaptation (PT_04ca3d963e)")
    ax2.grid(True, linestyle=":", alpha=0.45)
    ax2.legend(
        loc="upper right",
        bbox_to_anchor=(0.99, 0.80),
        fontsize=6.7,
        frameon=True,
        framealpha=0.93,
        borderpad=0.35,
    )

    plt.tight_layout()
    pdf_out = fig_dir / "calibration_and_trajectory.pdf"
    png_out = fig_dir / "calibration_and_trajectory.png"
    fig.savefig(pdf_out, bbox_inches="tight")
    fig.savefig(png_out, bbox_inches="tight")
    print("Saved figures:", pdf_out, "and", png_out)


if __name__ == "__main__":
    main()
