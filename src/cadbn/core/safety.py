"""Text rendering of guideline safety alerts, without an LLM so that none can be dropped or reworded."""

from __future__ import annotations

from typing import Sequence

from cadbn.core.schema import SafetyAlert


def render_safety_alerts(alerts: Sequence[SafetyAlert]) -> str:
    """One line per alert, red ones first; an empty string when there is nothing to report."""
    lines = []
    for a in sorted(alerts, key=lambda x: (x.level != "red", not x.is_new)):
        tag = "CẢNH BÁO ĐỎ" if a.level == "red" else "THEO DÕI"
        new = " (mới)" if a.is_new else ""
        clash = " | MÂU THUẪN: mô hình đang báo ổn định" if a.contradicts_model else ""
        lines.append(f"[{tag}{new}] {a.title}: {a.finding} (ngưỡng: {a.criterion}; {a.source}){clash}")
    return "\n".join(lines)
