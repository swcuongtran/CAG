"""Render the 4 core CAG-DBN mathematical equations as crisp 300-DPI PNGs."""

from __future__ import annotations

from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def render_eq(tex: str, out_path: Path, figsize=(7.6, 1.05), fontsize=19, color="#0F172A", bg="#F8FAFC") -> None:
    plt.rcParams.update({
        "mathtext.fontset": "cm",
        "font.family": "serif",
    })
    fig = plt.figure(figsize=figsize, dpi=300)
    fig.patch.set_facecolor(bg)
    ax = fig.add_axes([0, 0, 1, 1])
    ax.set_facecolor(bg)
    ax.axis("off")
    ax.text(0.5, 0.5, tex, ha="center", va="center", fontsize=fontsize, color=color)
    fig.savefig(out_path, dpi=300, facecolor=bg, bbox_inches="tight", pad_inches=0.10)
    plt.close(fig)


def main() -> None:
    out_dir = Path("paper/figures")
    out_dir.mkdir(parents=True, exist_ok=True)

    # Eq 1: Markov Temporal Prediction
    render_eq(
        r"$P_{\mathrm{pred}}(\mathcal{S}_t) \;=\; \sum_{\mathcal{S}_{t-1}} P(\mathcal{S}_t \mid \mathcal{S}_{t-1}, \mathbf{m}_t)\, P(\mathcal{S}_{t-1} \mid C_{1:t-1})$",
        out_dir / "eq1_predict.png",
        figsize=(8.2, 1.05),
        fontsize=19,
        color="#1E3A8A",
        bg="#EFF6FF",
    )

    # Eq 2: KL-Bounded Tempered Bayesian Update (2 lines)
    render_eq(
        r"$P_{\gamma_t}(\mathcal{S}_t \mid C_{1:t}) \;\propto\; P(\mathbf{o}_t \mid \mathcal{S}_t, \mathbf{m}_t)^{\gamma_t}\, P_{\mathrm{pred}}(\mathcal{S}_t)$"
        "\n"
        r"$\gamma_t^* \;=\; \max\{\,\gamma \in (0, \gamma_{\max}] \;:\; D_{\mathrm{KL}}(P_{\gamma} \,\Vert\, P_{\mathrm{pred}}) \leq \epsilon_{\max}\,\}$",
        out_dir / "eq2_kl_update.png",
        figsize=(8.6, 1.55),
        fontsize=18.5,
        color="#134E4A",
        bg="#F0FDFA",
    )

    # Eq 3: Joint Causal Path Scoring (for Path-Guided RAG)
    render_eq(
        r"$\mathrm{Score}(\pi \mid C_{1:t}) \;=\; \frac{1}{L+1}\,\log P_t\!\left(V_{0,t} \in \mathcal{A}_{v_0},\;\dots,\;V_{L,t} \in \mathcal{A}_{v_L}\right)$",
        out_dir / "eq3_path_score.png",
        figsize=(8.4, 0.98),
        fontsize=19,
        color="#134E4A",
        bg="#F0FDFA",
    )

    # Eq 4: ML Disagreement Audit (Jensen-Shannon Divergence)
    render_eq(
        r"$D_{\mathrm{JS}}\!\left(p_{\mathrm{DBN}} \,\Vert\, p_{\mathrm{ML}}\right) \;>\; 0.15 \quad \Rightarrow \quad \mathrm{Disagreement\ Flag}$",
        out_dir / "eq4_js_audit.png",
        figsize=(8.2, 0.95),
        fontsize=19,
        color="#92400E",
        bg="#FFFBEB",
    )
    print("Rendered 4 equation PNGs successfully.")


if __name__ == "__main__":
    main()
