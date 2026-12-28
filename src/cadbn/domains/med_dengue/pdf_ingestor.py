"""Clean Structural & Reflowed Clinical PDF Ingestor for CAG-DBN.

Transforms raw medical/technical guideline PDFs (such as Vietnam MOH Decision
3848/QĐ-BYT) into clean, self-contained knowledge units with ZERO hardcoded
section-to-DAG rules:

1. Strips PDF footer/stamp artifacts (e.g. `3848 08 12`, `(Ban hành kèm theo...)`),
   control characters, TOC pages, abbreviations glossaries, bibliography,
   community vector-control chapters, empty image-only appendices, blank fill-in
   hospital forms (`☐`, `.......`), and repetitive nursing/family-education tables.
2. Detects up to 4 heading levels (`1.`, `2.1.`, `2.1.1.`, `2.1.1.2`, `3.3.1.4`,
   `Phụ lục 11`, `Phụ lục 14`) and automatically attaches parent section titles
   as hierarchical breadcrumbs (`2.1.1. Triệu chứng lâm sàng > 2.1.1.2. Giai đoạn toàn phát`),
   eliminating empty parent chapter stubs.
3. Reflows hard A4 right-margin line wraps into complete, unbroken Vietnamese
   sentences and bullet items while preserving clinical threshold tables.
"""

from __future__ import annotations

import re
from pathlib import Path
from typing import Dict, List, Optional, Tuple

from cadbn.core.dbn import TwoSliceDBN
from cadbn.llm.ollama_client import OllamaClient
from cadbn.rag.auto_kg_extractor import AutoKGExtractor, HybridDenseEmbedder
from cadbn.rag.corpus import EvidenceCorpus, EvidenceDocument


DEFAULT_BYT_3848_PATHS = (
    Path("MEDdataset/3848-qd-byt-110158.pdf"),
    Path("docs/guidelines/3848-qd-byt-110158.pdf"),
)

_CTRL_CHARS_RE = re.compile(r"[\x00-\x08\x0B-\x1F\x7F\uFFFD]")
_STAMP_INLINE_RE = re.compile(r"\b3848\s+08\s+12\b")
_STAMP_SINGLE_RE = re.compile(r"^(?:3848|08|12)$")
_ISSUANCE_BOILERPLATE_RE = re.compile(
    r"^\(?(?:Ban hành kèm theo Quyết định|của Bộ trưởng Bộ Y tế|Hà Nội,\s*năm\s*\d{4})",
    re.IGNORECASE,
)

# Heading regexes supporting up to 4 levels (e.g. 2.1.1.2, 3.3.1.4, 4.2.3.5)
_HEADING_NUM_RE = re.compile(r"^(\d+(?:\.\d+){1,3})\.?\s+([^\d\.].*)$")
# Handles MOH Word-export doubled chapter numbers ("11. ĐẠI CƯƠNG" -> "1", "44. ĐIỀU TRỊ..." -> "4")
_HEADING_CH_RE = re.compile(r"^(?:([1-9])\1|([1-9]))\.\s+([A-ZĐÂĂÊÔƠƯ][^\n]{2,})$")
_APPENDIX_RE = re.compile(r"^(?:PHỤ LỤC|Phụ lục|APPENDIX|Appendix)\s+(\d{1,2})\b(.*)$")
_ABBREV_RE = re.compile(r"^(?:DANH MỤC CHỮ VIẾT TẮT|ABBREVIATIONS)\b", re.IGNORECASE)
_TOC_DOTS_RE = re.compile(r"\.{5,}\s*\d+$")
_REF_TITLE_RE = re.compile(r"^(?:TÀI LIỆU THAM KHẢO|REFERENCES)\b", re.IGNORECASE)
_NON_CLINICAL_CH_RE = re.compile(
    r"^(?:PHÒNG NGỪA\s+BỆNH|CHĂM SÓC\s+ĐIỀU DƯỠNG)\b",
    re.IGNORECASE,
)
_NURSING_APPENDIX_TITLE_RE = re.compile(
    r"^(?:HƯỚNG DẪN\s+CHĂM SÓC|CHĂM SÓC\s+ĐIỀU DƯỠNG|MẪU\s+GIẤY|PHIẾU\s+SIÊU\s+ÂM)\b",
    re.IGNORECASE,
)

# Line reflow markers
_NEW_BULLET_RE = re.compile(
    r"^(?:[-–+•▪*ü]\s*|o\s+[A-ZĐÂĂÊÔƠƯTrNg]|(?:\([ivxIVX]+\)|[a-fA-F][\.\)]|\d{1,2}[\.\)])\s+)"
)
_TABLE_ROW_START_RE = re.compile(
    r"^(?:PI\s*[<>≤≥]|<[0-9]|[0-9]{1,2}\s*[-–]\s*[0-9]{1,2}\s*kg|≥\s*[0-9]+\s*kg|[0-9]{1,2}\s+[0-9]{1,2}\s+[0-9]{1,2}\b)"
)
_CONTINUATION_TAIL_RE = re.compile(
    r"(?:[≤≥<>=\+\-–×/,\(]|(?:\b(?:và|hoặc|như|là|có|ở|với|theo|trong|của|cho|đến|từ|khoảng|trên|dưới|kèm|bằng|do|để|khi)))\s*$",
    re.IGNORECASE,
)


def sanitize_vietnamese_pdf_text(raw_text: str) -> str:
    """Strip hidden PDF control characters & stamp artifacts while preserving Vietnamese UTF-8."""
    txt = _CTRL_CHARS_RE.sub(" ", raw_text or "")
    txt = _STAMP_INLINE_RE.sub("", txt)
    return txt


def find_byt_3848_pdf(pdf_path: Optional[str | Path] = None) -> Optional[Path]:
    """Locate a clinical guideline PDF if present locally."""
    if pdf_path is not None:
        p = Path(pdf_path)
        return p if p.exists() else None
    for cand in DEFAULT_BYT_3848_PATHS:
        if cand.exists():
            return cand
    return None


def extract_pages_text(pdf_path: Path, start_page: int = 1, end_page: Optional[int] = None) -> List[Tuple[int, str]]:
    """Extract clean page texts (1-indexed inclusive) read-only via PyMuPDF or pypdf."""
    pages: List[Tuple[int, str]] = []
    try:
        import fitz  # PyMuPDF

        with fitz.open(str(pdf_path)) as doc:
            hi = min(end_page, len(doc)) if end_page is not None else len(doc)
            for pno in range(max(0, start_page - 1), hi):
                txt = sanitize_vietnamese_pdf_text(doc[pno].get_text("text"))
                pages.append((pno + 1, txt))
        return pages
    except ImportError:
        pass

    from pypdf import PdfReader

    reader = PdfReader(str(pdf_path))
    hi = min(end_page, len(reader.pages)) if end_page is not None else len(reader.pages)
    for pno in range(max(0, start_page - 1), hi):
        txt = sanitize_vietnamese_pdf_text(reader.pages[pno].extract_text() or "")
        pages.append((pno + 1, txt))
    return pages


def _clean_page_lines(raw_text: str, page_num: int) -> List[str]:
    """Clean a single page's lines, dropping page numbers and red stamp digits (`3848`, `08`, `12`)."""
    raw_lines = [re.sub(r"\s+", " ", l).strip() for l in sanitize_vietnamese_pdf_text(raw_text).splitlines()]
    raw_lines = [l for l in raw_lines if l and l != str(page_num)]

    # Drop trailing 3-line stamp block ("3848", "08", "12") or standalone footer stamp tokens
    cleaned: List[str] = []
    i = 0
    while i < len(raw_lines):
        if (
            i + 2 < len(raw_lines)
            and raw_lines[i] == "3848"
            and raw_lines[i + 1] == "08"
            and raw_lines[i + 2] == "12"
        ):
            i += 3
            continue
        line = raw_lines[i]
        if _STAMP_SINGLE_RE.match(line) and (i >= len(raw_lines) - 4):
            i += 1
            continue
        if _ISSUANCE_BOILERPLATE_RE.match(line):
            i += 1
            continue
        cleaned.append(line)
        i += 1
    return cleaned


def reflow_clinical_lines(lines: List[str]) -> List[str]:
    """Unwrap hard A4 PDF margin line-breaks into complete logical sentences/bullets while keeping table rows."""
    if not lines:
        return []

    reflowed: List[str] = [lines[0]]
    for idx, line in enumerate(lines[1:], start=1):
        prev = reflowed[-1]

        # Never merge into the top section heading line (idx == 1)
        if idx == 1:
            reflowed.append(line)
            continue

        # Pair 2-column short table cells like "PI > 1,4" + "Bình thường" onto one clean line
        if re.match(r"^PI\s*[<>≤≥]\s*\d", prev) and len(prev) <= 16 and len(line) <= 40:
            reflowed[-1] = f"{prev} → {line}"
            continue

        # Explicit new bullet, numbered item, or table threshold row starts a new logical line
        if _NEW_BULLET_RE.match(line) or _TABLE_ROW_START_RE.match(line):
            # Exception: if previous line ended with an unfinished comparison operator like "≤" or "-"
            # and current line starts with a number+unit ("20 mmHg)", "7 giờ"), merge it!
            if re.search(r"[≤≥<>=\-–×]\s*$", prev) and re.match(r"^\d+(?:[.,]\d+)?\s*(?:mmHg|giờ|phút|ngày|ml|mg|g/dL|U/L|%|\))", line, re.I):
                sep = "" if prev.endswith("-") and not prev.endswith(" -") else " "
                reflowed[-1] = f"{prev}{sep}{line}"
            else:
                reflowed.append(line)
            continue

        # Sub-label lines like "* Lưu ý:" or "* Chú ý:"
        if line.startswith("*"):
            reflowed.append(line)
            continue

        # Decide whether `line` is a wrapped continuation of `prev`
        prev_ends_sentence = bool(re.search(r"[.!?:;]\s*$", prev))
        starts_lower_or_punct = bool(re.match(r"^[a-zđâăêôơư\(\[,;0-9≤≥<>%]", line))
        prev_asks_continuation = bool(_CONTINUATION_TAIL_RE.search(prev))

        if (not prev_ends_sentence) and (starts_lower_or_punct or prev_asks_continuation or len(prev) >= 55):
            # Handle hyphenated word split at end of line if any
            reflowed[-1] = f"{prev} {line}".strip()
        else:
            reflowed.append(line)

    return reflowed


def _is_blank_form_or_noise_appendix(sec_id: str, title: str, lines: List[str], physician_only: bool) -> bool:
    """Filter out empty image-only appendices, blank fill-in forms (`☐`, `.....`), and nursing repetition."""
    if not sec_id.startswith("PL"):
        return False

    # 1. Repetitive Nursing & Family-Education plans (Appendices 16 & 17)
    if physician_only and _NURSING_APPENDIX_TITLE_RE.search(title):
        return True

    body_lines = lines[1:] if len(lines) > 1 else []
    body_text = "\n".join(body_lines).strip()

    # 2. Blank hospital fill-in forms (contain multiple checkboxes ☐ or dotted blanks .......)
    checkbox_count = body_text.count("☐")
    dotted_blanks = len(re.findall(r"[.…]{5,}", body_text))
    if checkbox_count >= 4 or dotted_blanks >= 3:
        return True

    # 3. Image-only flowchart appendices with no substantive clinical text layer
    #    (e.g. Appendices 1-10, 12 whose full text algorithms already live in Sections 3.2-3.4 & 4.1.3)
    non_legend_chars = len(
        re.sub(r"^\(Nguồn:.*?\)$", "", body_text, flags=re.MULTILINE | re.IGNORECASE).strip()
    )
    if non_legend_chars < 340 and "Phân tích kết quả" not in body_text:
        return True

    return False


def _filter_device_operation_steps(sec_id: str, title: str, lines: List[str]) -> List[str]:
    """For technical device-measurement appendices (e.g. Appendix 14 PI), retain ONLY clinical threshold interpretation."""
    if not sec_id.startswith("PL"):
        return lines
    joined = "\n".join(lines)
    if "Mở máy" not in joined and "Dụng cụ" not in joined:
        return lines

    # Extract only the clinical interpretation sub-block (e.g. "4. Phân tích kết quả PI" up to "5. Những điểm...")
    kept: List[str] = [lines[0]]
    capture = False
    for l in lines[1:]:
        if re.match(r"^\d+\.\s*(?:Phân tích kết quả|Ý nghĩa lâm sàng|Giá trị tham chiếu)", l, re.I):
            capture = True
        elif capture and re.match(r"^\d+\.\s*(?:Những điểm cần lưu ý|Bảo quản|Vệ sinh|Dụng cụ|Các bước)", l, re.I):
            capture = False
        if capture:
            kept.append(l)
    return kept if len(kept) >= 3 else []


def _build_breadcrumb_title(sec_id: str, own_title: str, title_registry: Dict[str, str]) -> str:
    """Build hierarchical parent > child title so subsections like `4.3.2 Điều trị` carry `4.3 Dư dịch, quá tải`."""
    if sec_id.startswith("PL") or "." not in sec_id:
        return f"{sec_id}: {own_title}"

    parts = sec_id.split(".")
    ancestors: List[str] = []
    # Include immediate clinical topic ancestor(s) (level 2 and/or level 3, e.g. 4.3 or 2.1.1)
    for depth in range(2, len(parts)):
        anc_id = ".".join(parts[:depth])
        anc_title = title_registry.get(anc_id)
        if anc_title and anc_title.lower() not in own_title.lower():
            ancestors.append(f"{anc_id}. {anc_title}")
    if not ancestors and len(parts) == 2:
        ch_id = parts[0]
        ch_title = title_registry.get(ch_id)
        if ch_title and len(own_title) < 22:
            ancestors.append(f"{ch_id}. {ch_title}")

    if ancestors:
        return f"{' > '.join(ancestors[-2:])} > {sec_id}. {own_title}"
    return f"{sec_id}. {own_title}"


def extract_raw_pdf_chunks(
    pdf_path: str | Path,
    source_label: Optional[str] = None,
    ref_prefix: Optional[str] = None,
    max_chars_per_chunk: int = 1650,
    physician_only: bool = True,
) -> List[EvidenceDocument]:
    """Extract clean, reflowed, 4-level hierarchical clinical sections from a guideline PDF."""
    resolved = Path(pdf_path)
    if not resolved.exists():
        raise FileNotFoundError(f"PDF not found: {resolved}")

    src_name = source_label or resolved.name
    prefix = ref_prefix or resolved.stem.upper()[:16]
    pages = extract_pages_text(resolved, start_page=1, end_page=None)

    sections: List[Dict] = []
    title_registry: Dict[str, str] = {}
    cur: Optional[Dict] = None
    skip_mode = True  # Ignore front administrative cover/committees until Chapter 1
    in_appendices = False

    def _flush() -> None:
        nonlocal cur
        if cur is not None and cur["lines"]:
            sections.append(cur)
        cur = None

    for pno, raw in pages:
        lines = _clean_page_lines(raw, pno)
        if not lines:
            continue

        # Skip dotted Table-of-Contents pages
        toc_line_hits = sum(1 for l in lines if _TOC_DOTS_RE.search(l))
        if toc_line_hits >= 4:
            continue

        idx = 0
        while idx < len(lines):
            line = lines[idx]

            # Skip Abbreviations glossary completely
            if _ABBREV_RE.match(line):
                _flush()
                skip_mode = True
                idx += 1
                continue

            # Detect Appendix headers ("Phụ lục 1" .. "Phụ lục 17")
            m_app = _APPENDIX_RE.match(line)
            if m_app and len(line) <= 95 and not line.endswith("."):
                _flush()
                in_appendices = True
                skip_mode = False
                app_num = m_app.group(1)
                inline_title = m_app.group(2).strip(" :–-")
                consumed_next = False
                if not inline_title and idx + 1 < len(lines):
                    inline_title = lines[idx + 1].strip()
                    consumed_next = True
                    # Merge wrapped 2nd uppercase title line if present
                    if (
                        idx + 2 < len(lines)
                        and lines[idx + 2] == lines[idx + 2].upper()
                        and len(lines[idx + 2]) <= 70
                        and not lines[idx + 2].startswith("(")
                    ):
                        inline_title = f"{inline_title} {lines[idx + 2].strip()}"
                        idx += 1

                sec_key = f"PL{app_num}"
                title_registry[sec_key] = inline_title
                cur = {
                    "sec_id": sec_key,
                    "own_title": inline_title[:110],
                    "page_start": pno,
                    "page_end": pno,
                    "lines": [f"Phụ lục {app_num}: {inline_title}"],
                }
                idx += 2 if consumed_next else 1
                continue

            if not in_appendices:
                # Top-level Chapter headers ("1. ĐẠI CƯƠNG" / "11. ĐẠI CƯƠNG" .. "9. PHỤ LỤC")
                m_ch = _HEADING_CH_RE.match(line)
                if m_ch and len(line) <= 105:
                    ch_id = m_ch.group(1) or m_ch.group(2)
                    ch_title = m_ch.group(3).strip().rstrip(":")
                    # Merge wrapped ALL-CAPS chapter continuation line (e.g. "HUYẾT DENGUE" on next line)
                    if (
                        ch_title == ch_title.upper()
                        and idx + 1 < len(lines)
                        and lines[idx + 1] == lines[idx + 1].upper()
                        and len(lines[idx + 1]) <= 45
                        and not _HEADING_NUM_RE.match(lines[idx + 1])
                    ):
                        ch_title = f"{ch_title} {lines[idx + 1].strip()}"
                        idx += 1

                    if _REF_TITLE_RE.match(ch_title):
                        _flush()
                        skip_mode = True
                        idx += 1
                        continue
                    if ch_title.upper().startswith(("PHỤ LỤC", "APPENDIX")):
                        _flush()
                        skip_mode = True  # Skip the appendix TOC list on page 52 until actual "Phụ lục 1"
                        in_appendices = True
                        idx += 1
                        continue
                    if ch_title == ch_title.upper() and len(ch_title) >= 5:
                        _flush()
                        if physician_only and _NON_CLINICAL_CH_RE.match(ch_title):
                            skip_mode = True
                            idx += 1
                            continue
                        skip_mode = False
                        clean_ch_title = ch_title.title()
                        title_registry[ch_id] = clean_ch_title
                        cur = {
                            "sec_id": ch_id,
                            "own_title": clean_ch_title,
                            "page_start": pno,
                            "page_end": pno,
                            "lines": [f"{ch_id}. {ch_title}"],
                        }
                        idx += 1
                        continue

                # Sub-section headings up to 4 levels (2.1, 2.1.1, 2.1.1.1, 3.3.1.4, 4.2.3.6...)
                if not skip_mode:
                    m_num = _HEADING_NUM_RE.match(line)
                    if m_num and len(line) <= 115:
                        sec_id = m_num.group(1)
                        sec_title = m_num.group(2).strip().rstrip(":")
                        _flush()
                        title_registry[sec_id] = sec_title
                        cur = {
                            "sec_id": sec_id,
                            "own_title": sec_title,
                            "page_start": pno,
                            "page_end": pno,
                            "lines": [f"{sec_id}. {sec_title}"],
                        }
                        idx += 1
                        continue

            if skip_mode:
                idx += 1
                continue

            if cur is not None:
                cur["page_end"] = pno
                cur["lines"].append(line)
            idx += 1

    _flush()

    raw_docs: List[EvidenceDocument] = []
    seen_ids: Dict[str, int] = {}

    for sec in sections:
        sec_id = sec["sec_id"]
        own_title = sec["own_title"]

        # Drop empty parent section stubs (where lines only contain the heading itself!)
        if len(sec["lines"]) <= 1:
            continue

        # Filter appendices: drop image-only stubs, blank fill-in hospital forms, and nursing plans
        if _is_blank_form_or_noise_appendix(sec_id, own_title, sec["lines"], physician_only=physician_only):
            continue

        filtered_lines = _filter_device_operation_steps(sec_id, own_title, sec["lines"])
        if len(filtered_lines) <= 1:
            continue

        # Reflow broken A4 right-margin line wraps into complete, unbroken Vietnamese sentences/bullets!
        reflowed_lines = reflow_clinical_lines(filtered_lines)
        full_title = _build_breadcrumb_title(sec_id, own_title, title_registry)
        # Replace top heading line with full hierarchical breadcrumb so chunk content is self-contextualizing
        reflowed_lines[0] = full_title

        p_start, p_end = int(sec["page_start"]), int(sec["page_end"])
        page_label = f"Tr. {p_start}" if p_start == p_end else f"Tr. {p_start}-{p_end}"

        # Split strictly on complete reflowed bullet/paragraph boundaries if section > max_chars_per_chunk
        chunks: List[str] = []
        header_line = reflowed_lines[0]
        buf: List[str] = [header_line]
        buf_len = len(header_line)

        for rline in reflowed_lines[1:]:
            if len(buf) > 1 and buf_len + len(rline) + 1 > max_chars_per_chunk:
                chunks.append("\n".join(buf))
                # Start continuation sub-chunk with parent breadcrumb header so context is NEVER lost!
                buf = [f"{header_line} (tiếp)", rline]
                buf_len = len(buf[0]) + len(rline) + 1
            else:
                buf.append(rline)
                buf_len += len(rline) + 1

        if len(buf) > 1:
            if chunks and sum(len(x) for x in buf[1:]) < 220:
                chunks[-1] = chunks[-1] + "\n" + "\n".join(buf[1:])
            else:
                chunks.append("\n".join(buf))

        slug = f"{resolved.stem[:10].lower().replace('-', '_')}_{sec_id.lower().replace('.', '_')}"
        slug = re.sub(r"[^a-z0-9_]+", "_", slug)
        seen_ids[slug] = seen_ids.get(slug, 0) + 1
        if seen_ids[slug] > 1:
            slug = f"{slug}_v{seen_ids[slug]}"

        sec_disp = sec_id.replace("PL", "Phụ lục ")
        for idx_c, chunk_text in enumerate(chunks, start=1):
            suffix = f"_p{idx_c}" if len(chunks) > 1 else ""
            ref_id = (
                f"{prefix} | {sec_disp} ({page_label})"
                if sec_id.startswith("PL")
                else f"{prefix} | Mục {sec_disp} ({page_label})"
            )
            raw_docs.append(
                EvidenceDocument(
                    doc_id=f"{slug}{suffix}",
                    title=full_title,
                    source=src_name,
                    reference_id=ref_id,
                    content=chunk_text,
                    page_start=p_start,
                    page_end=p_end,
                    chunk_type="narrative",
                )
            )

    return raw_docs


def load_auto_kg_pdf_corpus(
    dbn: TwoSliceDBN,
    pdf_path: Optional[str | Path] = None,
    ollama: Optional[OllamaClient] = None,
    mode: str = "auto",
    vector_dim: int = 1024,
    embed_model: Optional[str] = "bge-m3",
    domain_name: str = "med_dengue",
    force_refresh: bool = False,
    prefer_ollama_embed: bool = True,
    verbose: bool = False,
) -> Tuple[EvidenceCorpus, HybridDenseEmbedder]:
    """Ingest ANY PDF automatically into a DAG-linked Dual-Layer Corpus + Dense Embedder."""
    resolved = find_byt_3848_pdf(pdf_path)
    if resolved is None:
        raise FileNotFoundError("Guideline PDF not found.")

    is_3848 = "3848" in resolved.name
    src_label = (
        "Bộ Y tế Việt Nam — Quyết định số 3848/QĐ-BYT (08/12/2026)"
        if is_3848
        else f"Clinical Guideline PDF ({resolved.name})"
    )
    ref_prefix = "BYT-3848-2026" if is_3848 else resolved.stem.upper()[:16]

    raw_docs = extract_raw_pdf_chunks(
        resolved,
        source_label=src_label,
        ref_prefix=ref_prefix,
    )
    extractor = AutoKGExtractor(
        dbn=dbn,
        ollama=ollama,
        mode=mode,
        vector_dim=vector_dim,
        embed_model=embed_model,
    )
    return extractor.extract_or_load_cached(
        raw_docs=raw_docs,
        domain_name=domain_name,
        force_refresh=force_refresh,
        prefer_ollama_embed=prefer_ollama_embed,
        verbose=verbose,
    )
