"""Figure for the cyber paper: one test attack through its silent phase (reads data/cyber/stream_cache/)."""

from __future__ import annotations

import sys
from pathlib import Path

import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt
import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "src"))
sys.path.insert(0, str(Path(__file__).resolve().parent))

from cadbn.core.graph_reasoning import ContextualGraphReasoner
from cadbn.core.schema import NodeRole
from run_ait_stream_report import cause_variants, load_data

ORG = "harrison"  # the organization whose attack AP is closest to the median of the eight
BEFORE, AFTER = 40, 60
STEP_STYLE = {
    "Recon_Discovery_TA0043": ("Reconnaissance", "#257de0", "-"),
    "Web_Foothold_TA0001": ("Web foothold", "#f47230", "--"),
    "Cred_PrivEsc_TA0006_0004": ("Privilege escalation", "#00b894", "-."),
}
STAGE_NAME = {"Probe_Recon": "scan", "Foothold_Exploit": "", "Escalation_Priv": "cracking"}
INK, MUTED = "#0b0b0b", "#52514e"


def main() -> None:
    plugin, dbn, classes, data = load_data()
    d, target = data[ORG], plugin.target_node
    te = d["te"]
    roots = [n for n in dbn.latent_nodes if dbn.nodes[n].role == NodeRole.LATENT_ROOT]
    reasoner = ContextualGraphReasoner(dbn)
    hit = np.flatnonzero(te["scored"] & (te[target] != "Benign"))
    rows = np.arange(hit[0] - BEFORE, hit[-1] + AFTER)
    minute = (rows - hit[0]) / 2
    steps = {r: [] for r in roots}
    for i in rows:
        by_step = cause_variants(d, int(i), dbn, reasoner, classes, roots, target)["Guided_DBN"][2]
        for r in roots:
            steps[r].append(by_step[r])

    plt.rcParams.update({"font.family": "serif", "font.size": 8, "axes.edgecolor": MUTED, "text.color": INK})
    fig, (top, mid, low) = plt.subplots(3, 1, figsize=(4.65, 3.1), sharex=True, height_ratios=(0.9, 1.5, 1.8), layout="constrained")
    names = [c for c in plugin.continuous_feature_specs if c != "Suricata_Proto_Alert_raw"]
    net = te.loc[rows, "Suricata_Proto_Alert_raw"].to_numpy() > 0
    host = te.loc[rows, names].sum(axis=1).to_numpy() > 0
    top.eventplot([minute[net], minute[host]], lineoffsets=[0, 1], linelengths=0.7, linewidths=0.9, colors=[MUTED, INK])
    top.set_yticks([0, 1], ["network", "host and web"])
    top.set_title("Windows with alerts", loc="left", fontsize=8)
    stage = te.loc[rows, target].to_numpy()
    for ax in (mid, low):
        for s, shade in (("Probe_Recon", "#e4e3dd"), ("Foothold_Exploit", "#c9c8c0"), ("Escalation_Priv", "#f2f1ec")):
            pieces = np.split(np.flatnonzero(stage == s), np.flatnonzero(np.diff(np.flatnonzero(stage == s)) > 1) + 1)
            for run in pieces:
                ax.axvspan(minute[run[0]], minute[run[-1]] + 0.5, color=shade, lw=0)
            longest = max(pieces, key=len)
            if ax is mid and STAGE_NAME[s]:
                ax.text(minute[longest].mean(), 1.08, STAGE_NAME[s], ha="center", fontsize=7, color=MUTED)
        ax.set_ylim(-0.03, 1.22 if ax is mid else 1.05)
        ax.set_yticks([0, 0.5, 1])
    for name, text, color, style in (("Selected_Predictor", "classifier", "#257de0", "-"), ("MC_CD_DBN", "DBN", "#f47230", "--")):
        mid.plot(minute, 1 - d["probs"][name][0][1][rows, 0], color=color, ls=style, lw=1.5, label=text)
    mid.set_title("P(attack)", loc="left", fontsize=8)
    for r in ("Recon_Discovery_TA0043", "Web_Foothold_TA0001", "Cred_PrivEsc_TA0006_0004"):
        text, color, style = STEP_STYLE[r]
        low.plot(minute, steps[r], color=color, ls=style, lw=1.5, label=text)
    low.set_title("P(step active), guided network", loc="left", fontsize=8)
    low.set_xlabel("Minutes since the first scan")
    for ax in (mid, low):
        ax.legend(frameon=False, fontsize=7, loc="center left", bbox_to_anchor=(1.0, 0.5))
    for ax in (top, mid, low):
        ax.spines[["top", "right"]].set_visible(False)
        ax.tick_params(colors=MUTED, length=2)
    out = Path("paper/figures/cyber_timeline.pdf")
    out.parent.mkdir(exist_ok=True)
    fig.savefig(out)
    fig.savefig("outputs/cyber_timeline.png", dpi=200)
    print("saved", out, "classifier used:", d["chosen"])


if __name__ == "__main__":
    main()
