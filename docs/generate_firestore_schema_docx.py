#!/usr/bin/env python3
"""Generate a .docx from a Markdown file (default: firestore-schema.md)."""

from __future__ import annotations

import argparse
import re
import sys
from pathlib import Path

try:
    from docx import Document
    from docx.enum.text import WD_ALIGN_PARAGRAPH
    from docx.oxml.ns import qn
    from docx.oxml import OxmlElement
    from docx.shared import Pt, RGBColor
except ImportError:
    print("Install: pip install python-docx", file=sys.stderr)
    sys.exit(1)

ROOT = Path(__file__).resolve().parent
MD_PATH = ROOT / "firestore-schema.md"
OUT_PATH = ROOT / "firestore-schema.docx"


def strip_md_inline(text: str) -> str:
    text = re.sub(r"\*\*(.+?)\*\*", r"\1", text)
    text = re.sub(r"`([^`]+)`", r"\1", text)
    text = re.sub(r"\[([^\]]+)\]\([^)]+\)", r"\1", text)
    return text.strip()


def set_cell_shading(cell, fill: str) -> None:
    shading = OxmlElement("w:shd")
    shading.set(qn("w:fill"), fill)
    cell._tc.get_or_add_tcPr().append(shading)


def add_table(doc: Document, rows: list[list[str]], header: bool = True) -> None:
    if not rows:
        return
    ncols = max(len(r) for r in rows)
    table = doc.add_table(rows=len(rows), cols=ncols)
    table.style = "Table Grid"
    for i, row in enumerate(rows):
        for j in range(ncols):
            cell_text = strip_md_inline(row[j]) if j < len(row) else ""
            cell = table.rows[i].cells[j]
            cell.text = cell_text
            for p in cell.paragraphs:
                p.paragraph_format.space_after = Pt(2)
                for run in p.runs:
                    run.font.size = Pt(9)
            if header and i == 0:
                set_cell_shading(cell, "D9E2F3")
                for p in cell.paragraphs:
                    for run in p.runs:
                        run.bold = True
    doc.add_paragraph()


def parse_table_row(line: str) -> list[str]:
    line = line.strip()
    if line.startswith("|"):
        line = line[1:]
    if line.endswith("|"):
        line = line[:-1]
    return [c.strip() for c in line.split("|")]


def is_separator_row(cells: list[str]) -> bool:
    return all(re.match(r"^:?-+:?$", c.replace(" ", "")) for c in cells if c)


def convert(md_path: Path, out_path: Path) -> None:
    lines = md_path.read_text(encoding="utf-8").splitlines()
    doc = Document()
    style = doc.styles["Normal"]
    style.font.name = "Calibri"
    style.font.size = Pt(11)

    title = doc.add_heading("Wasteless — Firestore Database Schema", level=0)
    title.alignment = WD_ALIGN_PARAGRAPH.CENTER

    sub = doc.add_paragraph(
        "Single reference for all Firestore collections. "
        "Derived from firestore.rules, Dart models, and Cloud Functions."
    )
    sub.alignment = WD_ALIGN_PARAGRAPH.CENTER
    for run in sub.runs:
        run.font.size = Pt(10)
        run.font.color.rgb = RGBColor(0x66, 0x66, 0x66)

    doc.add_paragraph()

    i = 0
    table_buffer: list[list[str]] = []
    in_code = False

    while i < len(lines):
        line = lines[i]

        if line.strip().startswith("```"):
            in_code = not in_code
            if not in_code and "mermaid" in lines[max(0, i - 5) : i + 1][0] if i > 0 else "":
                pass
            i += 1
            continue
        if in_code:
            i += 1
            continue

        if line.strip() == "---":
            if table_buffer:
                add_table(doc, table_buffer)
                table_buffer = []
            i += 1
            continue

        if line.strip().startswith("|"):
            cells = parse_table_row(line)
            if not is_separator_row(cells):
                table_buffer.append(cells)
            i += 1
            continue
        elif table_buffer:
            add_table(doc, table_buffer)
            table_buffer = []

        if line.startswith("# "):
            doc.add_heading(strip_md_inline(line[2:]), level=1)
        elif line.startswith("## "):
            doc.add_heading(strip_md_inline(line[3:]), level=2)
        elif line.startswith("### "):
            doc.add_heading(strip_md_inline(line[4:]), level=3)
        elif line.startswith("#### "):
            doc.add_heading(strip_md_inline(line[5:]), level=4)
        elif line.strip().startswith("- "):
            p = doc.add_paragraph(style="List Bullet")
            p.add_run(strip_md_inline(line.strip()[2:]))
        elif line.strip().startswith("**") and line.strip().endswith("**"):
            p = doc.add_paragraph()
            run = p.add_run(strip_md_inline(line.strip()))
            run.bold = True
        elif line.strip():
            p = doc.add_paragraph()
            p.add_run(strip_md_inline(line))

        i += 1

    if table_buffer:
        add_table(doc, table_buffer)

    doc.save(out_path)
    print(f"Wrote {out_path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description="Markdown → Word (.docx)")
    parser.add_argument(
        "-i",
        "--input",
        type=Path,
        default=MD_PATH,
        help="Source markdown file",
    )
    parser.add_argument(
        "-o",
        "--output",
        type=Path,
        default=None,
        help="Output .docx path (default: same name as input)",
    )
    args = parser.parse_args()
    out = args.output or args.input.with_suffix(".docx")
    convert(args.input, out)
