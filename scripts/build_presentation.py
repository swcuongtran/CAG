"""Build a clean, ultra-simple 8-slide Vietnamese PowerPoint for the CAG-DBN paper.

Focuses strictly on:
- The intuitive Hot vs. Cold Car Engine analogy
- The simplified 4-step architecture & DAG Explaining Away
- The 4 core mathematical formulas (rendered cleanly in LaTeX)
- The main 1,776-patient Severe Dengue results & case study
All secondary clutter is stripped out for effortless presentation.
"""

from __future__ import annotations

from pathlib import Path
from PIL import Image
from pptx import Presentation
from pptx.dml.color import RGBColor
from pptx.enum.shapes import MSO_SHAPE
from pptx.enum.text import MSO_ANCHOR, PP_ALIGN
from pptx.util import Inches, Pt


# ---------------------------------------------------------------------------
# Design Tokens
# ---------------------------------------------------------------------------
SLIDE_W = Inches(13.333)
SLIDE_H = Inches(7.5)
TOTAL_PAGES = 8

FONT_MAIN = "Segoe UI"

NAVY = RGBColor(0x0F, 0x17, 0x2A)
NAVY_MID = RGBColor(0x1E, 0x29, 0x3B)
SLATE = RGBColor(0x33, 0x41, 0x55)
MUTED = RGBColor(0x64, 0x74, 0x8B)
BORDER = RGBColor(0xCB, 0xD5, 0xE1)
BG_LIGHT = RGBColor(0xF8, 0xFA, 0xFC)
WHITE = RGBColor(0xFF, 0xFF, 0xFF)

TEAL = RGBColor(0x0F, 0x76, 0x6E)
TEAL_BG = RGBColor(0xF0, 0xFD, 0xFA)
TEAL_BORDER = RGBColor(0x5E, 0xEA, 0xD4)

BLUE = RGBColor(0x1D, 0x4E, 0xD8)
BLUE_BG = RGBColor(0xEF, 0xF6, 0xFF)
BLUE_BORDER = RGBColor(0x93, 0xC5, 0xFD)

AMBER = RGBColor(0xB4, 0x53, 0x09)
AMBER_BG = RGBColor(0xFF, 0xFB, 0xEB)
AMBER_BORDER = RGBColor(0xFC, 0xD3, 0x4D)

RED = RGBColor(0xB9, 0x1C, 0x1C)
RED_BG = RGBColor(0xFE, 0xF2, 0xF2)
RED_BORDER = RGBColor(0xFC, 0xA5, 0xA5)


# ---------------------------------------------------------------------------
# Reusable Helpers
# ---------------------------------------------------------------------------
def set_slide_bg(slide, color: RGBColor) -> None:
    fill = slide.background.fill
    fill.solid()
    fill.fore_color.rgb = color


def add_notes(slide, text: str) -> None:
    tf = slide.notes_slide.notes_text_frame
    tf.clear()
    tf.text = text.strip()


def add_rect(
    slide,
    left: float,
    top: float,
    width: float,
    height: float,
    fill_color: RGBColor,
    border_color: RGBColor | None = None,
    border_pt: float = 1.2,
    rounded: bool = True,
):
    shape_type = MSO_SHAPE.ROUNDED_RECTANGLE if rounded else MSO_SHAPE.RECTANGLE
    shp = slide.shapes.add_shape(
        shape_type, Inches(left), Inches(top), Inches(width), Inches(height)
    )
    if rounded and len(shp.adjustments) > 0:
        shp.adjustments[0] = 0.07
    shp.fill.solid()
    shp.fill.fore_color.rgb = fill_color
    if border_color is not None:
        shp.line.color.rgb = border_color
        shp.line.width = Pt(border_pt)
    else:
        shp.line.fill.background()
    return shp


def add_textbox(
    slide,
    left: float,
    top: float,
    width: float,
    height: float,
    text: str = "",
    font_size: float = 14,
    bold: bool = False,
    italic: bool = False,
    color: RGBColor = SLATE,
    align=PP_ALIGN.LEFT,
    valign=MSO_ANCHOR.TOP,
    line_spacing: float = 1.18,
):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.vertical_anchor = valign
    tf.margin_left = Inches(0.05)
    tf.margin_right = Inches(0.05)
    tf.margin_top = Inches(0.03)
    tf.margin_bottom = Inches(0.03)
    for idx, line in enumerate(text.split("\n")):
        p = tf.paragraphs[0] if idx == 0 else tf.add_paragraph()
        p.alignment = align
        p.line_spacing = line_spacing
        r = p.add_run()
        r.text = line
        r.font.name = FONT_MAIN
        r.font.size = Pt(font_size)
        r.font.bold = bold
        r.font.italic = italic
        r.font.color.rgb = color
    return tb


def add_rich_bullets(
    slide,
    left: float,
    top: float,
    width: float,
    height: float,
    items: list[tuple[str, str]],
    font_size: float = 14,
    lead_color: RGBColor = NAVY,
    body_color: RGBColor = SLATE,
    space_after: float = 8,
):
    tb = slide.shapes.add_textbox(Inches(left), Inches(top), Inches(width), Inches(height))
    tf = tb.text_frame
    tf.word_wrap = True
    tf.margin_left = Inches(0.05)
    tf.margin_right = Inches(0.05)
    for idx, (lead, body) in enumerate(items):
        p = tf.paragraphs[0] if idx == 0 else tf.add_paragraph()
        p.space_after = Pt(space_after)
        p.line_spacing = 1.2
        r0 = p.add_run()
        r0.text = "• "
        r0.font.name = FONT_MAIN
        r0.font.size = Pt(font_size)
        r0.font.bold = True
        r0.font.color.rgb = lead_color

        if lead:
            r1 = p.add_run()
            r1.text = lead
            r1.font.name = FONT_MAIN
            r1.font.size = Pt(font_size)
            r1.font.bold = True
            r1.font.color.rgb = lead_color

        if body:
            r2 = p.add_run()
            r2.text = body
            r2.font.name = FONT_MAIN
            r2.font.size = Pt(font_size)
            r2.font.color.rgb = body_color
    return tb


def add_picture_fit(
    slide, img_path: Path, box_left: float, box_top: float, box_w: float, box_h: float
) -> None:
    with Image.open(img_path) as im:
        iw, ih = im.size
    aspect = iw / ih
    box_aspect = box_w / box_h
    if aspect > box_aspect:
        w = box_w
        h = box_w / aspect
        left = box_left
        top = box_top + (box_h - h) / 2
    else:
        h = box_h
        w = box_h * aspect
        left = box_left + (box_w - w) / 2
        top = box_top
    slide.shapes.add_picture(str(img_path), Inches(left), Inches(top), width=Inches(w), height=Inches(h))


def add_header_and_footer(
    slide, tag: str, title: str, subtitle: str, page_num: int
) -> None:
    set_slide_bg(slide, BG_LIGHT)
    add_rect(slide, 0, 0, 13.333, 0.08, TEAL, rounded=False)

    pill = add_rect(slide, 0.55, 0.22, 2.35, 0.30, TEAL_BG, TEAL_BORDER, border_pt=0.9)
    tf = pill.text_frame
    tf.vertical_anchor = MSO_ANCHOR.MIDDLE
    p = tf.paragraphs[0]
    p.alignment = PP_ALIGN.CENTER
    r = p.add_run()
    r.text = tag.upper()
    r.font.name = FONT_MAIN
    r.font.size = Pt(9)
    r.font.bold = True
    r.font.color.rgb = TEAL

    add_textbox(slide, 0.55, 0.54, 12.23, 0.46, text=title, font_size=24, bold=True, color=NAVY)
    add_textbox(slide, 0.55, 0.98, 12.23, 0.28, text=subtitle, font_size=13, color=MUTED)
    add_rect(slide, 0.55, 1.30, 12.23, 0.015, BORDER, rounded=False)

    add_rect(slide, 0.55, 7.06, 12.23, 0.012, BORDER, rounded=False)
    add_textbox(slide, 0.55, 7.12, 9.5, 0.26, text="CAG-DBN | Mạng Bayes Động Thích ứng Ngữ cảnh", font_size=10, color=MUTED)
    add_textbox(slide, 11.2, 7.12, 1.58, 0.26, text=f"{page_num} / {TOTAL_PAGES}", font_size=10, bold=True, color=SLATE, align=PP_ALIGN.RIGHT)


# ---------------------------------------------------------------------------
# 8 Simplified Slides
# ---------------------------------------------------------------------------
def build_slide_1(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    set_slide_bg(slide, NAVY)

    add_rect(slide, 0, 0, 13.333, 0.12, TEAL, rounded=False)
    add_rect(slide, 0.85, 1.35, 0.10, 2.05, TEAL_BORDER, rounded=False)

    add_textbox(
        slide, 1.18, 1.25, 11.2, 1.40,
        text="CAG-DBN: Mạng Bayes Động\nThích ứng Ngữ cảnh",
        font_size=38, bold=True, color=WHITE
    )
    add_textbox(
        slide, 1.18, 2.85, 11.2, 0.48,
        text="Context-Adaptive Dynamic Bayesian Networks for Calibrated, Grounded Reasoning",
        font_size=16, italic=True, color=RGBColor(0x94, 0xA3, 0xB8)
    )

    add_rect(slide, 1.18, 3.72, 11.0, 1.12, NAVY_MID, TEAL, border_pt=1.8)
    add_textbox(
        slide, 1.40, 3.84, 10.56, 0.88,
        text="“Tách suy luận xác suất ra ngoài LLM —\nđể AI hiểu đúng ngữ cảnh và không bịa đặt.”",
        font_size=20, bold=True, color=TEAL_BORDER, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE
    )

    cards = [
        ("Ý tưởng dễ hiểu", "Xe hơi khi Trời nóng vs. Trời lạnh", AMBER_BORDER),
        ("4 Công thức cốt lõi", "Lọc thời gian + Phanh KL (3.86 ms)", TEAL_BORDER),
        ("Dữ liệu bệnh viện thật", "1.776 bệnh nhân Sốt Xuất Huyết", BLUE_BORDER),
    ]
    for i, (head, desc, accent) in enumerate(cards):
        x = 1.18 + i * 3.76
        add_rect(slide, x, 5.28, 3.48, 1.28, NAVY_MID, accent, border_pt=1.4)
        add_textbox(slide, x + 0.16, 5.44, 3.16, 0.38, text=head, font_size=15, bold=True, color=accent, align=PP_ALIGN.CENTER)
        add_textbox(slide, x + 0.16, 5.90, 3.16, 0.50, text=desc, font_size=13, color=RGBColor(0xE2, 0xE8, 0xF0), align=PP_ALIGN.CENTER)

    add_notes(slide, """
Xin chào quý thầy cô và các bạn. Hôm nay tôi trình bày ngắn gọn về mô hình CAG-DBN.
Thông điệp lõi rất đơn giản: thay vì bắt LLM tự đoán xác suất từ chữ, ta tách phần suy luận xác suất ra một Mạng Bayes Động bên ngoài.
Bài trình bày gồm 8 slide gọn nhẹ: bắt đầu từ ví dụ chiếc xe hơi trời nóng/lạnh, qua 4 công thức toán chủ chốt, và kết thúc bằng kết quả trên 1.776 bệnh nhân thật.
""")


def build_slide_2(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="1. Ví dụ trực giác",
        title="Cùng 1 triệu chứng, khác ngữ cảnh → Kết luận khác hẳn!",
        subtitle="Ví dụ quen thuộc: Đèn báo động cơ xe hơi nóng 105°C",
        page_num=2,
    )

    add_rect(slide, 2.75, 1.48, 7.83, 0.72, AMBER_BG, AMBER_BORDER, border_pt=1.8)
    add_textbox(
        slide, 2.85, 1.54, 7.63, 0.60,
        text="⚠  CÙNG TRIỆU CHỨNG:  Động cơ nóng 105°C",
        font_size=18, bold=True, color=AMBER, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE
    )

    # Cold scenario
    add_rect(slide, 0.55, 2.48, 5.92, 3.22, WHITE, BLUE_BORDER, border_pt=1.6)
    add_rect(slide, 0.55, 2.48, 5.92, 0.58, BLUE_BG, BLUE_BORDER, border_pt=1.2)
    add_textbox(slide, 0.72, 2.55, 5.60, 0.44, text="❄  Trời lạnh 15°C · Đường bằng", font_size=16, bold=True, color=BLUE, valign=MSO_ANCHOR.MIDDLE)
    add_rich_bullets(
        slide, 0.75, 3.24, 5.52, 1.50,
        [
            ("Không có lý do bên ngoài", " làm máy nóng."),
            ("Suy luận: ", "Khả năng Hỏng két nước vọt lên ≈ 85%."),
        ],
        font_size=14.5, lead_color=NAVY, space_after=12
    )
    add_rect(slide, 0.80, 4.92, 5.42, 0.56, RED_BG, RED_BORDER, border_pt=1.3)
    add_textbox(slide, 0.88, 4.98, 5.26, 0.44, text="→ Dừng xe ngay lập tức để sửa!", font_size=14.5, bold=True, color=RED, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)

    # Hot scenario
    add_rect(slide, 6.86, 2.48, 5.92, 3.22, WHITE, AMBER_BORDER, border_pt=1.6)
    add_rect(slide, 6.86, 2.48, 5.92, 0.58, AMBER_BG, AMBER_BORDER, border_pt=1.2)
    add_textbox(slide, 7.03, 2.55, 5.60, 0.44, text="☀  Trời nóng 40°C · Đang leo đèo", font_size=16, bold=True, color=AMBER, valign=MSO_ANCHOR.MIDDLE)
    add_rich_bullets(
        slide, 7.06, 3.24, 5.52, 1.50,
        [
            ("Giải thích thay thế: ", "Trời nóng + leo dốc gây quá tải nhiệt."),
            ("Suy luận: ", "Khả năng Hỏng két nước tụt còn ≈ 18%."),
        ],
        font_size=14.5, lead_color=NAVY, space_after=12
    )
    add_rect(slide, 7.11, 4.92, 5.42, 0.56, TEAL_BG, TEAL_BORDER, border_pt=1.3)
    add_textbox(slide, 7.19, 4.98, 5.26, 0.44, text="→ Giảm ga, nghỉ máy và theo dõi tiếp!", font_size=14.5, bold=True, color=TEAL, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)

    # Bottom takeaway
    add_rect(slide, 0.55, 5.96, 12.23, 0.86, NAVY, TEAL, border_pt=1.5)
    add_textbox(
        slide, 0.78, 6.06, 11.77, 0.66,
        text="Vấn đề của LLM / RAG thường: Thấy chữ “nóng 105°C” là kéo bài sửa két nước — không biết trừ khử nguyên nhân theo ngữ cảnh!",
        font_size=14.5, bold=True, color=WHITE, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE
    )

    add_notes(slide, """
Hãy nhìn vào ví dụ cực kỳ trực quan: cùng đèn báo động cơ nóng 105 độ C.
Nếu trời lạnh 15 độ chạy đường bằng, không có yếu tố ngoài nào, nên khả năng hỏng két nước lên tới 85% — phải dừng xe ngay.
Nhưng nếu trời nóng 40 độ và đang leo đèo, yếu tố bên ngoài đã giải thích hộ hiện tượng nóng máy, nên xác suất hỏng két nước tụt còn 18% — chỉ cần nghỉ máy và theo dõi tiếp.
LLM và RAG thông thường thất bại ở đây vì chúng chỉ so khớp từ khóa 'nóng 105°C', không cập nhật xác suất theo ngữ cảnh.
""")


def build_slide_3(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="2. Kiến trúc tổng quan",
        title="CAG-DBN hoạt động thế nào? (Chỉ 4 bước cốt lõi)",
        subtitle="Động cơ toán 2T-DBN lo tính xác suất bên ngoài (3.86 ms) • LLM đóng băng chỉ lo diễn giải",
        page_num=3,
    )

    steps = [
        ("Bước 1", "Đọc ngữ cảnh C_t", "Nhận cảm biến + bối cảnh hiện tại.\nThiếu dữ liệu tự bỏ qua an toàn.", "Xe: 40°C, leo đèo, 105°C", BLUE, BLUE_BG, BLUE_BORDER),
        ("Bước 2", "Lọc 2T-DBN + Phanh KL", "Cập nhật xác suất theo thời gian.\nPhanh KL chống cảm biến nháy lỗi.", "Xe: Hỏng máy tụt còn 18%", TEAL, TEAL_BG, TEAL_BORDER),
        ("Bước 3", "Path-Guided RAG", "Chọn đường đi mạnh nhất → kéo đúng tài liệu (Support / Contradict).", "Xe: Mở mục Quá tải nhiệt", AMBER, AMBER_BG, AMBER_BORDER),
        ("Bước 4", "LLM diễn giải bị khóa", "Nhận JSON xác suất cố định.\nChỉ dịch thành lời — cấm bịa số!", "Xe: Khuyên nghỉ máy, theo dõi", NAVY, BG_LIGHT, NAVY),
    ]

    card_w = 2.78
    gap = 0.37
    for i, (num, head, desc, ex, cm, cbg, cbd) in enumerate(steps):
        x = 0.55 + i * (card_w + gap)
        add_rect(slide, x, 1.68, card_w, 3.82, WHITE, cbd, border_pt=1.6)
        add_rect(slide, x, 1.68, card_w, 0.84, cbg, cbd, border_pt=1.1)
        add_textbox(slide, x + 0.10, 1.74, card_w - 0.20, 0.28, text=num, font_size=11, bold=True, color=MUTED, align=PP_ALIGN.CENTER)
        add_textbox(slide, x + 0.10, 2.02, card_w - 0.20, 0.42, text=head, font_size=14.5, bold=True, color=cm, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)
        add_textbox(slide, x + 0.14, 2.70, card_w - 0.28, 1.65, text=desc, font_size=13.0, color=SLATE)
        add_rect(slide, x + 0.12, 4.58, card_w - 0.24, 0.74, BG_LIGHT, BORDER, border_pt=1.0)
        add_textbox(slide, x + 0.16, 4.64, card_w - 0.32, 0.62, text=ex, font_size=11.5, bold=True, color=NAVY, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE)

        if i < 3:
            arr = slide.shapes.add_shape(
                MSO_SHAPE.RIGHT_ARROW,
                Inches(x + card_w + 0.06), Inches(3.38), Inches(0.25), Inches(0.36)
            )
            arr.fill.solid()
            arr.fill.fore_color.rgb = TEAL
            arr.line.fill.background()

    # Bottom highlight strip
    add_rect(slide, 0.55, 5.82, 12.23, 0.96, TEAL_BG, TEAL, border_pt=1.5)
    add_textbox(
        slide, 0.78, 5.94, 11.77, 0.72,
        text="Điểm khác biệt lớn nhất:  Không cần fine-tune LLM!  Mọi phép tính xác suất nằm trong 2T-DBN (chỉ 3.86 ms/bước trên CPU),\nnên kết quả hoàn toàn minh bạch, giải thích được và giảm ảo giác từ 11.7% xuống còn 1.7%.",
        font_size=13.8, bold=True, color=TEAL, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE
    )

    add_notes(slide, """
Toàn bộ hệ thống CAG-DBN gói gọn trong 4 bước rất dễ nhớ:
Bước 1 đọc ngữ cảnh hiện tại (nhiệt độ 40 độ, leo đèo, máy 105 độ).
Bước 2 đưa vào Mạng Bayes Động có phanh KL để tính chính xác xác suất hỏng máy còn 18%.
Bước 3 dùng đường đi nhân quả mạnh nhất để kéo đúng trang sổ tay hướng dẫn và gắn nhãn Support hay Contradict.
Bước 4 mới giao bản JSON đã chốt cho LLM diễn giải thành lời khuyên dễ hiểu, cấm tuyệt đối việc bịa số.
""")


def build_slide_4(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="3. Đồ thị nhân quả DAG",
        title="Vì sao dùng DAG? Collider & Explaining Away",
        subtitle="Đồ thị có hướng giúp AI tự động trừ khử nguyên nhân thay thế theo đúng định lý Bayes",
        page_num=4,
    )

    fig_path = Path("paper/figures/slide_car_collider.png")
    add_rect(slide, 0.55, 1.44, 12.23, 4.18, BG_LIGHT, BORDER, border_pt=1.1)
    add_picture_fit(slide, fig_path, 0.65, 1.50, 12.03, 4.06)

    # 2 clean takeaway cards
    add_rect(slide, 0.55, 5.76, 5.95, 1.12, WHITE, BLUE_BORDER, border_pt=1.4)
    add_textbox(slide, 0.74, 5.86, 5.58, 0.34, text="1. Cấu trúc Collider (A → E ← B)", font_size=14, bold=True, color=BLUE)
    add_textbox(slide, 0.74, 6.20, 5.58, 0.60, text="Khi thấy máy nóng (E), biết thêm trời nóng (B) tự động kéo giảm xác suất hỏng két nước (A) — RAG & Logic mờ không làm được.", font_size=12.5, color=SLATE)

    add_rect(slide, 6.83, 5.76, 5.95, 1.12, WHITE, AMBER_BORDER, border_pt=1.4)
    add_textbox(slide, 7.02, 5.86, 5.58, 0.34, text="2. Nhớ theo thời gian (t-1 → t)", font_size=14, bold=True, color=AMBER)
    add_textbox(slide, 7.02, 6.20, 5.58, 0.60, text="Nếu bước sau xe đã xuống đường bằng, trời mát mà máy VẪN nóng → 2T-DBN giữ lịch sử và lập tức chốt Hỏng thật!", font_size=12.5, color=SLATE)

    add_notes(slide, """
Vì sao bắt buộc dùng đồ thị có hướng DAG?
Nhìn vào hình: hai mũi tên Hỏng két nước (A) và Trời nóng/Leo đèo (B) cùng chĩa vào nút Động cơ nóng (E) tạo thành cấu trúc Collider.
Khi đã thấy máy nóng, nếu biết trời nóng leo đèo thì xác suất hỏng két nước tự động tụt mạnh từ 85% xuống 18%.
Và nhờ nối thêm mũi tên thời gian từ t-1 sang t, nếu xe đã xuống đường bằng trời mát mà máy vẫn nóng, hệ thống lập tức biết là hỏng thật!
""")


def build_slide_5(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="4. Công thức chính (Phanh KL)",
        title="Hiểu nhanh “Phanh an toàn KL” qua ví dụ Xe qua ổ gà",
        subtitle="Chống cảm biến nháy lỗi 1 giây mà không làm chậm tốc độ — tìm nghiệm duy nhất trong 3.86 ms",
        page_num=5,
    )

    # Top 3 ultra-simple plain-Vietnamese definition pills
    pills = [
        ("1. D_KL là gì?", "Là “độ giật mình” — đo niềm tin mới nhảy xa niềm tin cũ bao nhiêu.", BLUE, BLUE_BG, BLUE_BORDER),
        ("2. γ_t là gì?", "Là “núm vặn” mức tin vào dữ liệu mới (từ 0% đến 100%).", TEAL, TEAL_BG, TEAL_BORDER),
        ("3. Phanh ε_max làm gì?", "Tự hạ γ_t để D_KL ≤ ε_max → không báo hỏng giả khi nhiễu 1 giây!", AMBER, AMBER_BG, AMBER_BORDER),
    ]
    for i, (head, desc, cm, cbg, cbd) in enumerate(pills):
        x = 0.55 + i * 4.16
        add_rect(slide, x, 1.40, 3.92, 0.88, cbg, cbd, border_pt=1.2)
        add_textbox(slide, x + 0.12, 1.44, 3.68, 0.28, text=head, font_size=12.0, bold=True, color=cm)
        add_textbox(slide, x + 0.12, 1.72, 3.68, 0.52, text=desc, font_size=10.8, color=NAVY)

    # Middle: High-DPI visual diagram (slide_kl_brake.png)
    fig_path = Path("paper/figures/slide_kl_brake.png")
    add_rect(slide, 0.55, 2.38, 12.23, 3.12, WHITE, BORDER, border_pt=1.0)
    add_picture_fit(slide, fig_path, 0.65, 2.42, 12.03, 3.04)

    # Bottom Left: Crisp LaTeX KL Formula
    add_rect(slide, 0.55, 5.62, 7.65, 1.32, TEAL_BG, TEAL_BORDER, border_pt=1.4)
    add_picture_fit(slide, Path("paper/figures/eq2_kl_update.png"), 0.65, 5.66, 7.45, 1.24)

    # Bottom Right: Real Clinical Impact vs Unbounded DBN
    add_rect(slide, 8.38, 5.62, 4.40, 1.32, NAVY, TEAL, border_pt=1.5)
    add_textbox(slide, 8.54, 5.70, 4.08, 0.30, text="KẾT QUẢ THẬT (TEST 2025):", font_size=10.5, bold=True, color=TEAL_BORDER, align=PP_ALIGN.CENTER)
    add_textbox(
        slide, 8.54, 6.00, 4.08, 0.86,
        text="• Giảm 57.5% ECE so với DBN thường (0.073 → 0.031)\n• Giảm đảo nhãn nhiễu 1 ngày (47.7% → 31.4%)",
        font_size=11.0, bold=True, color=WHITE, valign=MSO_ANCHOR.MIDDLE
    )

    add_notes(slide, """
Để hiểu “Phanh an toàn KL” chỉ trong 10 giây, hãy hình dung chiếc xe đang chạy êm (xác suất hỏng chỉ 10%), bỗng đi qua ổ gà làm cảm biến nháy 120 độ trong đúng 1 giây!
- D_KL đơn giản là "độ giật mình" — đo xem niềm tin mới có nhảy quá xa niềm tin cũ không.
- Nếu dùng DBN thường (không phanh, gamma = 1), nó tin 100% cảm biến lỗi nên xác suất nhảy vọt từ 10% lên 92% và báo hỏng giả ngay lập tức (cột màu đỏ)!
- Với Phanh KL của CAG-DBN, ta đặt một giới hạn "độ giật mình" epsilon_max (đường đỏ đứt nét ở hình a). Vì đường cong D_KL luôn tăng đều (Mệnh đề 1), nó cắt đường phanh tại ĐÚNG 1 điểm duy nhất gamma* = 0.41 (tìm bằng tìm kiếm nhị phân chỉ mất 3.86 ms).
- Nhờ đó xác suất chỉ nhích lên 42% (cảnh giác chờ thêm 1 bước t+1: nếu bước sau vẫn nóng thì mới chốt hỏng thật!). Thực tế trên 1.227 ngày bệnh nhân, phanh KL giảm hơn một nửa sai số hiệu chuẩn ECE so với chính DBN thường (0.073 xuống 0.031).
""")


def build_slide_6(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="5. 3 Công thức còn lại",
        title="3 Công thức cốt lõi: Dự đoán • Path-RAG • Cờ ML",
        subtitle="Mỗi công thức giải quyết đúng 1 việc — ngắn gọn, rõ ràng và tính chính xác trên CPU",
        page_num=6,
    )

    rows_data = [
        (
            "1. Dự đoán thời gian",
            "Giữ ký ức từ bước t-1 sang bước t → không quên bệnh sử khi thiếu xét nghiệm (+17.6% F1 lớp khuyết AST/ALT).",
            Path("paper/figures/eq1_predict.png"),
            BLUE, BLUE_BG, BLUE_BORDER,
        ),
        (
            "2. Chấm điểm Path-RAG",
            "Chọn đường đi nhân quả mạnh nhất → kéo đúng trang phác đồ 3848/QĐ-BYT & gắn dấu Support / Contradict (GT-Ev@1 gấp 2× RAG thường).",
            Path("paper/figures/eq3_path_score.png"),
            TEAL, TEAL_BG, TEAL_BORDER,
        ),
        (
            "3. Cờ bất đồng ML (JSD)",
            "So chéo DBN với ML hộp đen: lệch > 0.15 → bật cờ! Đồng thuận đạt 87.5%; vùng bật cờ lỗi ML tăng 3.13× (sửa đúng 94 ca).",
            Path("paper/figures/eq4_js_audit.png"),
            AMBER, AMBER_BG, AMBER_BORDER,
        ),
    ]

    for idx, (head, desc, eq_path, cm, cbg, cbd) in enumerate(rows_data):
        y = 1.46 + idx * 1.84
        add_rect(slide, 0.55, y, 12.23, 1.64, WHITE, cbd, border_pt=1.5)
        add_rect(slide, 0.55, y, 4.35, 1.64, cbg, cbd, border_pt=1.1)
        add_textbox(slide, 0.72, y + 0.14, 4.02, 0.36, text=head, font_size=14.5, bold=True, color=cm)
        add_textbox(slide, 0.72, y + 0.52, 4.02, 1.02, text=desc, font_size=11.4, color=NAVY)
        add_rect(slide, 5.08, y + 0.16, 7.52, 1.32, cbg, cbd, border_pt=0.9)
        add_picture_fit(slide, eq_path, 5.18, y + 0.22, 7.32, 1.20)

    add_notes(slide, """
Bên cạnh Phanh KL ở slide trước, đây là 3 công thức cốt lõi còn lại của toàn bộ hệ thống:
1. Dự đoán thời gian: chuyển niềm tin từ bước t-1 sang bước t để không quên bệnh sử khi xét nghiệm bị khuyết.
2. Chấm điểm đường đi Path-RAG: tính trung bình log xác suất đồng thời của từng đường đi để kéo đúng mục phác đồ (như Mục 3.3 hay 4.3 trong Quyết định 3848/QĐ-BYT) và gắn nhãn Support hay Contradict.
3. Cờ bất đồng ML bằng khoảng cách Jensen-Shannon: khi DBN và ML hộp đen lệch quá 0.15 sẽ bật cờ — giúp bắt đúng vùng ML hay sai gấp 3.13 lần.
""")


def build_slide_7(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="6. Thực nghiệm thực tế",
        title="Từ Xe hơi → 1.776 Bệnh nhân Sốt Xuất Huyết thật",
        subtitle="Kiểm thử mù trên 284 bệnh nhân mới năm 2025 (1.227 ngày) & chạy thật Ollama Llama-3.1-8B",
        page_num=7,
    )

    # Compact 1-line Analogy Strip
    add_rect(slide, 0.55, 1.42, 12.23, 0.66, BLUE_BG, BLUE_BORDER, border_pt=1.2)
    add_textbox(
        slide, 0.72, 1.48, 11.90, 0.54,
        text="Ánh xạ 1-1:   Động cơ nóng 105°C ↔ Khó thở    |    Hỏng két nước ↔ Sốc Dengue (Ngày 4–5)    |    Trời 40°C leo đèo ↔ Quá tải dịch (Ngày 7)",
        font_size=12.8, bold=True, color=BLUE, align=PP_ALIGN.CENTER, valign=MSO_ANCHOR.MIDDLE
    )

    # Embedded high-DPI Benchmark Bar Chart
    fig_path = Path("paper/figures/slide_benchmark_bars.png")
    add_rect(slide, 0.55, 2.20, 12.23, 3.68, WHITE, BORDER, border_pt=1.0)
    add_picture_fit(slide, fig_path, 0.65, 2.26, 12.03, 3.56)

    # 3 Big Clean KPI Pills
    kpis = [
        ("ECE: 0.100 → 0.031", "Hiệu chuẩn xác suất vượt trội\n(Thắng B4 p=0.005, B5 p<0.0001)", TEAL, TEAL_BG, TEAL_BORDER),
        ("F1 Llama-3.1: 0.269 → 0.757", "Tăng gần 3× không cần fine-tune\n(B6 ToG có DAG vẫn chỉ 0.100)", BLUE, BLUE_BG, BLUE_BORDER),
        ("Ảo giác: 11.7% → 1.7%", "Độ trung thực đạt 99.9%\n(+17.6% F1 lớp khuyết AST/ALT)", AMBER, AMBER_BG, AMBER_BORDER),
    ]
    for i, (big, sub, cm, cbg, cbd) in enumerate(kpis):
        x = 0.55 + i * 4.16
        add_rect(slide, x, 6.00, 3.92, 0.96, cbg, cbd, border_pt=1.3)
        add_textbox(slide, x + 0.10, 6.06, 3.72, 0.36, text=big, font_size=14.5, bold=True, color=cm, align=PP_ALIGN.CENTER)
        add_textbox(slide, x + 0.10, 6.42, 3.72, 0.48, text=sub, font_size=10.5, color=NAVY, align=PP_ALIGN.CENTER)

    add_notes(slide, """
Áp dụng đúng 4 công thức đó lên dữ liệu bệnh viện thật gồm 1.776 bệnh nhân Sốt Xuất Huyết Dengue (học trên 2022–2023, kiểm thử mù hoàn toàn trên 284 bệnh nhân năm 2025):
Nhìn biểu đồ bên trái: CAG-DBN đẩy Macro-F1 lên 0.723 và hạ sai số hiệu chuẩn ECE xuống chỉ còn 0.031, thắng có ý nghĩa thống kê cả Static BN lẫn Logic mờ.
Nhìn biểu đồ bên phải khi chạy thật với Llama-3.1-8B: Macro-F1 nhảy từ 0.269 lên 0.757 và tỷ lệ ảo giác giảm từ 11.7% (RAG thường) và 21.7% (ToG có sẵn DAG) xuống chỉ còn 1.7%!
""")


def build_slide_8(prs: Presentation) -> None:
    slide = prs.slides.add_slide(prs.slide_layouts[6])
    add_header_and_footer(
        slide,
        tag="7. Case Study & Kết luận",
        title="Quỹ đạo Bệnh nhân thật PT_04ca3d963e & Kết luận",
        subtitle="Minh chứng sống động cho Explaining Away trên lâm sàng năm 2025 — Cảm ơn & Q&A",
        page_num=8,
    )

    # Embedded existing verified high-DPI figure
    fig_path = Path("paper/figures/calibration_and_trajectory.png")
    add_rect(slide, 0.55, 1.42, 12.23, 3.76, WHITE, BORDER, border_pt=1.0)
    add_picture_fit(slide, fig_path, 0.65, 1.48, 12.03, 3.64)

    # Bottom Left: 2-line Case Study takeaway
    add_rect(slide, 0.55, 5.32, 7.65, 1.62, WHITE, TEAL_BORDER, border_pt=1.4)
    add_textbox(slide, 0.74, 5.42, 7.28, 0.34, text="Diễn biến bệnh nhân thật PT_04ca3d963e (giống hệt chiếc Xe hơi!):", font_size=13.5, bold=True, color=TEAL)
    add_rich_bullets(
        slide, 0.74, 5.80, 7.28, 1.08,
        [
            ("Ngày 4–6 (Sốc thật): ", "P(Shock) đạt đỉnh 0.98 → Gắn Support phác đồ chống sốc."),
            ("Ngày 7→8 (Explaining Away -0.323): ", "Có dấu hiệu quá tải dịch → P(Shock) tụt dưới 0.15 → tự chuyển Contradict để tránh phù phổi!"),
        ],
        font_size=12.0, lead_color=NAVY, space_after=6
    )

    # Bottom Right: Crisp Thank You / Q&A Box
    add_rect(slide, 8.42, 5.32, 4.36, 1.62, NAVY, TEAL, border_pt=1.6)
    add_textbox(
        slide, 8.58, 5.48, 4.04, 0.62,
        text="Cảm ơn Quý Thầy/Cô\nvà các bạn đã lắng nghe!",
        font_size=16.5, bold=True, color=WHITE, align=PP_ALIGN.CENTER
    )
    add_textbox(
        slide, 8.58, 6.26, 4.04, 0.44,
        text="THẢO LUẬN & HỎI ĐÁP (Q&A)",
        font_size=13.0, bold=True, color=TEAL_BORDER, align=PP_ALIGN.CENTER
    )

    add_notes(slide, """
Slide cuối cùng cho thấy kết quả thực tế trên một bệnh nhân thật năm 2025 (PT_04ca3d963e):
- Từ Ngày 4 đến 6, bệnh nhân sốc thật, xác suất sốc đạt 0.98 — giống xe nóng trong trời lạnh.
- Sang Ngày 7–8, bệnh nhân xuất hiện quá tải dịch, cơ chế Explaining Away tự động kéo xác suất sốc giảm -0.323 xuống dưới ngưỡng 0.15 và chuyển phác đồ chống sốc sang Contradict để tránh truyền thêm dịch gây phù phổi!
- Tóm lại, chỉ với 4 công thức gọn nhẹ, CAG-DBN giúp AI hiểu đúng ngữ cảnh, chạy cực nhanh 3.86 ms và giảm ảo giác của LLM xuống còn 1.7%.
Xin cảm ơn quý thầy cô và các bạn đã lắng nghe!
""")


def main() -> None:
    prs = Presentation()
    prs.slide_width = SLIDE_W
    prs.slide_height = SLIDE_H

    build_slide_1(prs)
    build_slide_2(prs)
    build_slide_3(prs)
    build_slide_4(prs)
    build_slide_5(prs)
    build_slide_6(prs)
    build_slide_7(prs)
    build_slide_8(prs)

    out_path = Path("paper/CAG-DBN_Presentation_Simple.pptx")
    out_path.parent.mkdir(parents=True, exist_ok=True)
    prs.save(str(out_path))
    print(f"Saved simplified presentation: {out_path.resolve()} ({len(prs.slides)} slides)")


if __name__ == "__main__":
    main()
