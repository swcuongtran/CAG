"""Generate crisp high-DPI visual diagrams specifically for the CAG-DBN PowerPoint slides."""

from __future__ import annotations

import json
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.patches as patches
import numpy as np


def make_car_collider_figure(out_path: Path) -> None:
    """Visual diagram explaining DAG Collider & Explaining Away using the Hot/Cold Car Engine analogy."""
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 10})
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.2, 4.4), dpi=300)
    fig.patch.set_facecolor("#F8FAFC")

    def draw_box(ax, xy, w, h, text, fc, ec, tc="#0F172A", bold=False, fs=9.5):
        box = patches.FancyBboxPatch(
            xy, w, h, boxstyle="round,pad=0.04,rounding_size=0.08",
            facecolor=fc, edgecolor=ec, linewidth=2.0
        )
        ax.add_patch(box)
        ax.text(
            xy[0] + w / 2, xy[1] + h / 2, text,
            ha="center", va="center", color=tc,
            fontsize=fs, fontweight="bold" if bold else "normal"
        )

    # ---- Left: Scenario A (Cold 15C, Flat Road -> High Engine Fault Prob) ----
    ax1.set_xlim(0, 10)
    ax1.set_ylim(0, 7.2)
    ax1.axis("off")
    ax1.set_title("Kịch bản A: Trời lạnh 15°C, đường bằng", fontsize=11.5, fontweight="bold", color="#0F172A", pad=8)

    draw_box(ax1, (0.4, 4.7), 4.0, 1.5, "Hỏng két nước\n(Nguyên nhân A)\nP(A | C) = 85%", "#FEE2E2", "#DC2626", "#991B1B", bold=True)
    draw_box(ax1, (5.6, 4.7), 4.0, 1.5, "Trời nóng / Leo đèo\n(Bối cảnh B = KHÔNG)\n15°C, đường bằng", "#E0F2FE", "#0284C7", "#075985", bold=False)
    draw_box(ax1, (1.6, 1.4), 6.8, 1.5, "Triệu chứng quan sát (Collider E):\nĐỘNG CƠ NÓNG 105°C", "#FEF3C7", "#D97706", "#92400E", bold=True, fs=9.5)

    ax1.annotate("", xy=(4.0, 2.95), xytext=(2.4, 4.65), arrowprops=dict(arrowstyle="-|>", lw=2.8, color="#DC2626"))
    ax1.annotate("", xy=(6.0, 2.95), xytext=(7.6, 4.65), arrowprops=dict(arrowstyle="-|>", lw=1.6, ls="--", color="#94A3B8"))
    ax1.text(5.0, 0.45, "→ Không có yếu tố ngoài giải thích: BẮT BUỘC DỪNG XE SỬA!", ha="center", va="center",
             fontsize=9.2, fontweight="bold", color="#B91C1C",
             bbox=dict(boxstyle="round,pad=0.35", fc="#FEF2F2", ec="#FCA5A5"))

    # ---- Right: Scenario B (Hot 40C + Uphill -> Explaining Away!) ----
    ax2.set_xlim(0, 10)
    ax2.set_ylim(0, 7.2)
    ax2.axis("off")
    ax2.set_title("Kịch bản B: Trời nóng 40°C + đang leo đèo", fontsize=11.5, fontweight="bold", color="#0F172A", pad=8)

    draw_box(ax2, (0.4, 4.7), 4.0, 1.5, "Hỏng két nước\n(Nguyên nhân A)\nP(A | C) tụt → 18%", "#F1F5F9", "#64748B", "#334155", bold=True)
    draw_box(ax2, (5.6, 4.7), 4.0, 1.5, "Trời nóng / Leo đèo\n(Bối cảnh B = CÓ!)\n40°C + tải leo dốc", "#FFEDD5", "#EA580C", "#9A3412", bold=True)
    draw_box(ax2, (1.6, 1.4), 6.8, 1.5, "CÙNG triệu chứng (Collider E):\nĐỘNG CƠ NÓNG 105°C", "#FEF3C7", "#D97706", "#92400E", bold=True, fs=9.5)

    ax2.annotate("", xy=(4.0, 2.95), xytext=(2.4, 4.65), arrowprops=dict(arrowstyle="-|>", lw=1.6, ls="--", color="#94A3B8"))
    ax2.annotate("", xy=(6.0, 2.95), xytext=(7.6, 4.65), arrowprops=dict(arrowstyle="-|>", lw=2.8, color="#EA580C"))
    # Explaining away curved arc between B and A
    ax2.annotate(
        "Explaining Away\n(Giải thích thay thế!)",
        xy=(4.45, 5.55), xytext=(4.95, 6.65), ha="center",
        fontsize=8.6, fontweight="bold", color="#0F766E",
        arrowprops=dict(arrowstyle="-|>", lw=1.8, color="#0F766E", connectionstyle="arc3,rad=0.2")
    )
    ax2.text(5.0, 0.45, "→ Bối cảnh B giải thích thay thế: Giảm ga/nghỉ máy, theo dõi tiếp bước t+1!", ha="center", va="center",
             fontsize=9.0, fontweight="bold", color="#0F766E",
             bbox=dict(boxstyle="round,pad=0.35", fc="#F0FDFA", ec="#5EEAD4"))

    plt.tight_layout(pad=1.0)
    fig.savefig(out_path, dpi=300, facecolor=fig.get_facecolor(), bbox_inches="tight")
    plt.close(fig)


def make_benchmark_chart(supp_path: Path, llm_path: Path, out_path: Path) -> None:
    """Clean 2-panel comparison chart: (a) Full 2025 Cohort Calibration & F1, (b) Live Llama-3.1-8B N=60."""
    with open(supp_path, "r", encoding="utf-8") as f:
        supp = json.load(f)
    with open(llm_path, "r", encoding="utf-8") as f:
        llm_rep = json.load(f)

    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9.5})
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.2, 4.1), dpi=300)
    fig.patch.set_facecolor("#FFFFFF")

    # Panel (a): Full 2025 Cohort (N=1,227) — Macro-F1 (higher better) & ECE (lower better)
    methods_a = ["B3:\nStatic\nGraphRAG", "B5:\nCAG-Fuzzy\n(Val-tuned)", "B4:\nStatic BN", "CAG-DBN\n(Default)", "CAG-DBN\n(Val-opt)"]
    f1_a = [0.124, 0.492, 0.665, 0.705, 0.723]
    ece_a = [0.064, 0.137, 0.100, 0.047, 0.031]
    x = np.arange(len(methods_a))
    w = 0.36

    b1 = ax1.bar(x - w / 2, f1_a, w, label="Macro-F1 (cao hơn tốt hơn ↑)", color="#0F766E")
    b2 = ax1.bar(x + w / 2, ece_a, w, label="Sai số hiệu chuẩn ECE (thấp hơn tốt hơn ↓)", color="#E11D48")
    for bar in b1:
        h = bar.get_height()
        ax1.text(bar.get_x() + bar.get_width() / 2, h + 0.018, f"{h:.3f}", ha="center", va="bottom", fontsize=8, fontweight="bold", color="#0F766E")
    for bar in b2:
        h = bar.get_height()
        ax1.text(bar.get_x() + bar.get_width() / 2, h + 0.018, f"{h:.3f}", ha="center", va="bottom", fontsize=8, fontweight="bold", color="#BE123C")

    ax1.set_xticks(x)
    ax1.set_xticklabels(methods_a, fontsize=8.5)
    ax1.set_ylim(0, 0.88)
    ax1.set_title("(a) Toàn tập Test 2025 (284 BN, 1.227 ngày-BN)", fontsize=10.5, fontweight="bold", color="#0F172A")
    ax1.grid(axis="y", linestyle=":", alpha=0.5)
    ax1.legend(loc="upper left", fontsize=8, frameon=True)
    ax1.spines["top"].set_visible(False)
    ax1.spines["right"].set_visible(False)

    # Panel (b): Live Llama-3.1-8B (N=60) — Macro-F1 & Hallucination Rate
    b6 = supp["b6_tog_llm_graph_agent_n60"]
    methods_b = ["B1:\nLLM-Only", "B2:\nStandard\nRAG", "B6: ToG\nLLM-on-Graph\n(có DAG)", "Proposed\nCAG-DBN\n(DBN+LLM)"]
    f1_b = [
        llm_rep["methods"]["B1_LLMOnly"]["macro_f1"],
        llm_rep["methods"]["B2_StandardRAG"]["macro_f1"],
        b6["macro_f1"],
        llm_rep["methods"]["Proposed_CAGDBN"]["macro_f1"],
    ]
    hall_b = [
        llm_rep["methods"]["B1_LLMOnly"]["hallucination_rate"],
        llm_rep["methods"]["B2_StandardRAG"]["hallucination_rate"],
        b6["hallucination_rate"],
        llm_rep["methods"]["Proposed_CAGDBN"]["hallucination_rate"],
    ]
    x2 = np.arange(len(methods_b))
    c1 = ax2.bar(x2 - w / 2, f1_b, w, label="Macro-F1 (cao hơn tốt hơn ↑)", color="#1D4ED8")
    c2 = ax2.bar(x2 + w / 2, hall_b, w, label="Tỷ lệ ảo giác Halluc% (thấp hơn tốt hơn ↓)", color="#F59E0B")
    for bar in c1:
        h = bar.get_height()
        ax2.text(bar.get_x() + bar.get_width() / 2, h + 0.018, f"{h:.3f}", ha="center", va="bottom", fontsize=8, fontweight="bold", color="#1E40AF")
    for i, bar in enumerate(c2):
        h = bar.get_height()
        lbl = f"{h*100:.1f}%" + ("*" if i == 0 else "")
        ax2.text(bar.get_x() + bar.get_width() / 2, h + 0.018, lbl, ha="center", va="bottom", fontsize=8, fontweight="bold", color="#B45309")

    ax2.set_xticks(x2)
    ax2.set_xticklabels(methods_b, fontsize=8.5)
    ax2.set_ylim(0, 0.90)
    ax2.set_title("(b) Chạy thật Llama-3.1-8B (60 ca phân tầng 2025)", fontsize=10.5, fontweight="bold", color="#0F172A")
    ax2.grid(axis="y", linestyle=":", alpha=0.5)
    ax2.legend(loc="upper left", fontsize=8, frameon=True)
    ax2.spines["top"].set_visible(False)
    ax2.spines["right"].set_visible(False)

    plt.tight_layout(pad=1.2)
    fig.savefig(out_path, dpi=300, facecolor="#FFFFFF", bbox_inches="tight")
    plt.close(fig)


def make_kl_brake_figure(out_path: Path) -> None:
    """Intuitive 2-panel visual for KL-Bounded Tempered Filtering using the Car Pothole Glitch analogy."""
    plt.rcParams.update({"font.family": "DejaVu Sans", "font.size": 9.5})
    fig, (ax1, ax2) = plt.subplots(1, 2, figsize=(11.2, 3.55), dpi=300, gridspec_kw={"width_ratios": [1.15, 1.0]})
    fig.patch.set_facecolor("#FFFFFF")

    # Exact Bernoulli tempered update: prior p0=0.10, strong 1-sec glitch likelihood ratio L=100
    p0 = 0.10
    lr = 100.0
    eps_max = 0.35

    gammas = np.linspace(0.0, 1.0, 400)
    # p(gamma) = p0 * lr^gamma / (p0 * lr^gamma + (1 - p0))
    num = p0 * (lr ** gammas)
    p_post = num / (num + (1.0 - p0))
    kl = p_post * np.log(np.clip(p_post / p0, 1e-12, None)) + (1.0 - p_post) * np.log(
        np.clip((1.0 - p_post) / (1.0 - p0), 1e-12, None)
    )

    # Exact intersection gamma*
    idx_star = int(np.argmin(np.abs(kl - eps_max)))
    g_star = float(gammas[idx_star])
    p_star = float(p_post[idx_star])
    p_unbounded = float(p_post[-1])

    # ---- Panel (a): Monotonic KL curve & unique brake intersection gamma* ----
    ax1.plot(gammas, kl, color="#0F766E", lw=2.8, label="Độ 'giật mình' $D_{\\mathrm{KL}}(\\gamma)$ (chỉ tăng đều)")
    ax1.axhline(eps_max, color="#DC2626", ls="--", lw=1.8, label="Ngưỡng phanh an toàn $\\epsilon_{\\max}$")
    ax1.fill_between(gammas, 0, np.minimum(kl, eps_max), where=(gammas <= g_star), color="#CCFBF1", alpha=0.55)
    ax1.axvline(g_star, color="#0F766E", ls=":", lw=1.6)
    ax1.scatter([g_star], [eps_max], color="#DC2626", s=70, zorder=5)
    ax1.scatter([1.0], [kl[-1]], color="#94A3B8", s=55, zorder=5)

    ax1.annotate(
        f"Nghiệm duy nhất $\\gamma_t^* \\approx {g_star:.2f}$\n(Tìm nhị phân: 3.86 ms)",
        xy=(g_star + 0.01, eps_max - 0.01),
        xytext=(0.56, 0.09),
        fontsize=8.6,
        fontweight="bold",
        color="#0F766E",
        bbox=dict(boxstyle="round,pad=0.32", fc="#F0FDFA", ec="#5EEAD4"),
        arrowprops=dict(arrowstyle="-|>", color="#0F766E", lw=1.6, connectionstyle="arc3,rad=-0.12"),
    )
    ax1.annotate(
        "DBN thường ($\\gamma=1$)\nKhông phanh → giật mạnh!",
        xy=(0.985, kl[-1]),
        xytext=(0.35, 1.28),
        fontsize=8.3,
        fontweight="bold",
        color="#B91C1C",
        bbox=dict(boxstyle="round,pad=0.28", fc="#FEF2F2", ec="#FCA5A5"),
        arrowprops=dict(arrowstyle="-|>", color="#B91C1C", lw=1.5, connectionstyle="arc3,rad=-0.12"),
    )

    ax1.set_xlim(0, 1.03)
    ax1.set_ylim(0, 2.02)
    ax1.set_xlabel("Mức tin vào cảm biến mới  $\\gamma \\in [0, 1]$  (0 = bỏ qua, 1 = tin 100%)", fontsize=9.0, fontweight="bold", color="#334155")
    ax1.set_ylabel("Độ lệch niềm tin  $D_{\\mathrm{KL}}$", fontsize=9.0, fontweight="bold", color="#334155")
    ax1.set_title("(a) Phanh KL bóp $\\gamma$ về đúng 1 điểm duy nhất $\\gamma_t^*$", fontsize=10.2, fontweight="bold", color="#0F172A")
    ax1.grid(linestyle=":", alpha=0.5)
    ax1.legend(loc="upper left", fontsize=8.0, frameon=True)
    ax1.spines["top"].set_visible(False)
    ax1.spines["right"].set_visible(False)

    # ---- Panel (b): Car Pothole 1-Second Glitch Comparison ----
    labels = ["Trước đó\n(Xe chạy êm)", "DBN thường\n(Không phanh, γ=1)", f"CAG-DBN\n(Có Phanh KL, γ*={g_star:.2f})"]
    vals = [p0 * 100, p_unbounded * 100, p_star * 100]
    colors = ["#64748B", "#DC2626", "#0F766E"]
    bars = ax2.bar(labels, vals, width=0.52, color=colors, edgecolor="#0F172A", linewidth=0.8)

    notes = ["An toàn", "Báo hỏng GIẢ!", "Cảnh giác, chờ t+1"]
    note_colors = ["#475569", "#B91C1C", "#0F766E"]
    for bar, v, note, nc in zip(bars, vals, notes, note_colors):
        ax2.text(
            bar.get_x() + bar.get_width() / 2, v + 3.0,
            f"{v:.0f}%\n({note})", ha="center", va="bottom",
            fontsize=8.6, fontweight="bold", color=nc
        )

    ax2.axhline(50, color="#D97706", ls="--", lw=1.4, alpha=0.85)
    ax2.text(-0.36, 52.8, "Ngưỡng báo hỏng (50%)", ha="left", va="bottom", fontsize=7.9, fontweight="bold", color="#B45309")
    ax2.set_ylim(0, 114)
    ax2.set_ylabel("Xác suất Hỏng két nước (%)", fontsize=9.0, fontweight="bold", color="#334155")
    ax2.set_title("(b) Xe qua ổ gà: cảm biến nháy 120°C đúng 1 giây!", fontsize=10.2, fontweight="bold", color="#0F172A")
    ax2.grid(axis="y", linestyle=":", alpha=0.5)
    ax2.spines["top"].set_visible(False)
    ax2.spines["right"].set_visible(False)

    plt.tight_layout(pad=1.1)
    fig.savefig(out_path, dpi=300, facecolor="#FFFFFF", bbox_inches="tight")
    plt.close(fig)


def main() -> None:
    root = Path(__file__).resolve().parents[1]
    out_dir = root / "paper" / "figures"
    out_dir.mkdir(parents=True, exist_ok=True)
    make_car_collider_figure(out_dir / "slide_car_collider.png")
    make_kl_brake_figure(out_dir / "slide_kl_brake.png")
    make_benchmark_chart(
        root / "outputs" / "med_dengue_supplemental.json",
        root / "outputs" / "med_dengue_llm_axis5_report.json",
        out_dir / "slide_benchmark_bars.png",
    )
    print("Generated slide visuals successfully in", out_dir)


if __name__ == "__main__":
    main()
