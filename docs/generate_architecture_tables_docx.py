#!/usr/bin/env python3
"""Generate architecture section tables as a Word document for copy-paste into the report."""

from __future__ import annotations

import sys
from pathlib import Path

try:
    from docx import Document
    from docx.oxml import OxmlElement
    from docx.oxml.ns import qn
    from docx.shared import Pt
except ImportError:
    print("Install: pip install python-docx", file=sys.stderr)
    sys.exit(1)

ROOT = Path(__file__).resolve().parent
OUT_PATH = ROOT / "architecture-section-tables.docx"


def set_cell_shading(cell, fill: str) -> None:
    shading = OxmlElement("w:shd")
    shading.set(qn("w:fill"), fill)
    cell._tc.get_or_add_tcPr().append(shading)


def add_table(
    doc: Document,
    caption: str,
    headers: list[str],
    rows: list[list[str]],
) -> None:
    p = doc.add_paragraph()
    run = p.add_run(caption)
    run.bold = True
    run.font.size = Pt(11)

    table = doc.add_table(rows=1 + len(rows), cols=len(headers))
    table.style = "Table Grid"

    for j, h in enumerate(headers):
        cell = table.rows[0].cells[j]
        cell.text = h
        set_cell_shading(cell, "D9E2F3")
        for para in cell.paragraphs:
            para.paragraph_format.space_after = Pt(2)
            for r in para.runs:
                r.bold = True
                r.font.size = Pt(10)

    for i, row in enumerate(rows):
        for j, text in enumerate(row):
            cell = table.rows[i + 1].cells[j]
            cell.text = text
            for para in cell.paragraphs:
                para.paragraph_format.space_after = Pt(2)
                for r in para.runs:
                    r.font.size = Pt(10)

    doc.add_paragraph()


def build() -> Document:
    doc = Document()
    style = doc.styles["Normal"]
    style.font.name = "Calibri"
    style.font.size = Pt(11)

    title = doc.add_heading("Section 4.3 — Architecture Tables", level=0)
    title.alignment = 0

    doc.add_paragraph(
        "Copy these tables into your graduation report (Section 4.3). "
        "They reflect the implemented system: Firestore + scheduled Cloud Functions, "
        "not a REST API between the mobile app and an external ML server."
    )

    add_table(
        doc,
        "Table 14: System Architecture Layers and Technologies Used",
        ["Layer", "Technology", "Description"],
        [
            [
                "Presentation",
                "Flutter (Dart)",
                "Role-based screens, navigation (go_router), forms, charts (fl_chart)",
            ],
            [
                "Application logic",
                "Provider",
                "Auth, cart, orders, donations, catalog, location, surplus listings",
            ],
            [
                "Cloud data",
                "Firebase Firestore & Authentication",
                "Profiles, listings, orders, sales_logs, ml_predictions; security rules",
            ],
            [
                "Media",
                "Firebase Storage",
                "Business/charity logos and product images",
            ],
            [
                "Geocoding (optional)",
                "Google Geocoding API + http package",
                "Forward geocoding for Jordan addresses when Maps API key is configured",
            ],
            [
                "Analytics & forecasting",
                "Firebase Cloud Functions (Node.js), scheduled",
                "aggregateDailySales, fetchDailyPredictions, cancelExpiredListings, checkRetrainingQueue",
            ],
            [
                "ML training (offline)",
                "Python, XGBoost, pandas",
                "Scripts in ml_model/; trained model synced to functions/models/",
            ],
            [
                "ML inference (online)",
                "XGBoost (WASM in Cloud Functions)",
                "Reads sales_logs; writes ml_predictions for the business app",
            ],
        ],
    )

    add_table(
        doc,
        "Table 15: Scheduled Cloud Functions (Backend Jobs)",
        ["Function", "Schedule (Asia/Amman)", "Purpose"],
        [
            [
                "aggregateDailySales",
                "Nightly (~23:55)",
                "Summarizes previous day into sales_logs for ML and reporting",
            ],
            [
                "fetchDailyPredictions",
                "Daily 6:00 AM",
                "Reads sales history, runs XGBoost, writes ml_predictions",
            ],
            [
                "cancelExpiredListings",
                "Every 60 minutes",
                "Expires surplus listings and cancels related open orders/donations",
            ],
            [
                "checkRetrainingQueue",
                "Scheduled",
                "Flags businesses with enough history for offline model retraining",
            ],
        ],
    )

    add_table(
        doc,
        "Table 16: ml_predictions Document Fields (written by fetchDailyPredictions)",
        ["Field", "Type", "Description"],
        [
            ["businessId", "string", "Business identifier (parent document ID)"],
            ["itemId", "string", "Catalog item ID (subdocument ID)"],
            ["itemName", "string", "Display name from sales/catalog history"],
            ["recommendedQuantity", "int", "Suggested production for predictedFor (min. 1)"],
            ["confidence", "string", "high (60+ days), medium (30–59), low (<30)"],
            ["predictedFor", "string", "Target date YYYY-MM-DD (tomorrow)"],
            ["generatedAt", "timestamp", "Server time when prediction was written"],
            ["daysOfHistory", "int", "Distinct days of sales_logs used"],
            ["rawPrediction", "number", "Model output before rounding"],
            ["modelVersion", "string", "e.g. xgboost-v1 from training metadata"],
            ["seriesId", "string", "Stable key: businessId_itemName"],
        ],
    )

    add_table(
        doc,
        "Table 17: Integration Approach — Design vs Implementation",
        ["Aspect", "Early design (not implemented)", "Implemented approach"],
        [
            [
                "App ↔ ML communication",
                "REST API; JSON request/response",
                "Firestore documents; app reads ml_predictions",
            ],
            [
                "Sales history for ML",
                "App sends historical sales to ML server",
                "aggregateDailySales writes sales_logs; fetchDailyPredictions reads them",
            ],
            [
                "Forecast delivery",
                "ML server returns JSON to app",
                "fetchDailyPredictions writes ml_predictions; app uses Firestore listener",
            ],
            [
                "ML runtime",
                "Separate external ML server",
                "XGBoost in scheduled Cloud Functions; training offline in Python",
            ],
        ],
    )

    add_table(
        doc,
        "Table 18: Architecture Advantages (summary)",
        ["#", "Advantage", "Explanation"],
        [
            [
                "1",
                "Unified mobile codebase",
                "One Flutter project for business, customer, and charity roles",
            ],
            [
                "2",
                "Scalability",
                "Firestore and serverless jobs scale with usage; models redeployed without app changes",
            ],
            [
                "3",
                "Data integrity",
                "sales_logs and ml_predictions written by backend jobs, not end-user clients",
            ],
            [
                "4",
                "Decoupling via database",
                "App and ML interact through Firestore collections, not a custom REST ML API",
            ],
            [
                "5",
                "Future extensibility",
                "HTTP endpoints could be added later for POS/ERP integration",
            ],
            [
                "6",
                "Improved efficiency",
                "Precomputed forecasts enable fast business screens at peak hours",
            ],
        ],
    )

    return doc


def main() -> None:
    doc = build()
    doc.save(OUT_PATH)
    print(f"Wrote {OUT_PATH}")


if __name__ == "__main__":
    main()
