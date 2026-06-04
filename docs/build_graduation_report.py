#!/usr/bin/env python3
"""Regenerate graduation report from wasteless.docx template (same layout and prose style)."""
from __future__ import annotations

import re
import shutil
from pathlib import Path

from docx import Document

from report_content import LIST_OF_TABLES_CAPTIONS, PARA_REPLACEMENTS

TEMPLATE = Path("/Users/yamamaadem/Downloads/wasteless.docx")
OUTPUT = Path(__file__).resolve().parent / "WASTELESS_GRADUATION_REPORT.docx"


def set_para_text(paragraph, text: str) -> None:
    try:
        paragraph.text = text
    except Exception:
        if not paragraph.runs:
            paragraph.add_run(text)
            return
        paragraph.runs[0].text = text
        for run in paragraph.runs[1:]:
            run.text = ""


def replace_first(doc: Document, prefix: str, new_text: str) -> bool:
    for p in doc.paragraphs:
        t = p.text.strip()
        if t.startswith(prefix) or t == prefix:
            set_para_text(p, new_text)
            return True
    return False


def set_table_cell(table, row: int, col: int, text: str) -> None:
    cell = table.rows[row].cells[col]
    if cell.paragraphs:
        set_para_text(cell.paragraphs[0], text)
    else:
        cell.text = text


def update_comparison_table(doc: Document) -> None:
    if len(doc.tables) < 3:
        return
    t = doc.tables[2]
    set_table_cell(t, 0, 5, "Proposed System (Wasteless)")
    rows = [
        ("Focus", "Manual tracking", "Waste analysis", "Surplus resale", "Enterprise forecasting", "Forecast + surplus + charity"),
        ("Core function", "POS, spreadsheets", "Waste reporting", "Discount bags", "ERP planning", "Catalog, listings, orders, donations, ML"),
        ("Strength", "Low cost", "Waste visibility", "Large user base", "Rich reporting", "SME-friendly, local, three-role platform"),
        ("Limitation", "No prediction", "Reactive", "No forecasting", "Cost/complexity", "Needs history; no card payments yet"),
    ]
    for i, row_vals in enumerate(rows, start=1):
        if i >= len(t.rows):
            break
        for j, val in enumerate(row_vals):
            if j < len(t.rows[i].cells):
                set_table_cell(t, i, j, val)


def update_stakeholders_table(doc: Document) -> None:
    if len(doc.tables) < 4:
        return
    t = doc.tables[3]
    data = [
        ("Business owner", "Reduce waste, sell surplus, view forecasts", "High", "Registers business, manages catalog and listings, fulfills orders"),
        ("Customer", "Affordable food nearby", "High", "Browses map-sorted offers, carts, checks out"),
        ("Charity", "Reliable donated food", "High", "Requests donations, coordinates pickup"),
        ("Project team", "Deliver working system", "High", "Design, implement, test, document"),
        ("Supervisor", "Academic quality", "High", "Guides scope and evaluation"),
        ("Cloud provider", "Hosting services", "Medium", "Auth, database, storage, scheduled jobs"),
    ]
    for i, row in enumerate(data, start=1):
        if i >= len(t.rows):
            break
        for j, val in enumerate(row):
            if j < len(t.rows[i].cells):
                set_table_cell(t, i, j, val)


def update_schema_tables(doc: Document) -> None:
    specs = [
        [
            ("uid", "string", "Unique business identifier (document ID)"),
            ("businessName", "string", "Display name"),
            ("businessType", "string", "Bakery, restaurant, café, etc."),
            ("phoneNumber", "string", "Contact number"),
            ("operatingHours", "map", "Opening and closing times"),
            ("address", "map", "Area, street, building, latitude, longitude"),
            ("logoUrl", "string", "Optional logo image URL"),
        ],
        [
            ("documentId", "string", "Auto-generated ID"),
            ("businessId", "string", "Owning business"),
            ("name", "string", "Product name"),
            ("category", "string", "Category label"),
            ("defaultPrice", "number", "Template price"),
            ("imageUrl", "string", "Optional image URL"),
        ],
        [
            ("documentId", "string", "Composite business-item-date key"),
            ("businessId", "string", "Business reference"),
            ("itemId", "string", "Catalog product reference"),
            ("date", "string", "Calendar date (YYYY-MM-DD)"),
            ("naturalDemand", "number", "Effective demand (sold quantity)"),
            ("producedQuantity", "number", "Units produced"),
            ("trulyWasted", "number", "Waste metric"),
            ("discountPercentage", "number", "Discount applied"),
        ],
        [
            ("documentId", "string", "Auto-generated ID"),
            ("businessId", "string", "Owning business"),
            ("name", "string", "Item name"),
            ("producedQuantity", "int", "Units prepared"),
            ("soldQuantity", "int", "Units sold"),
            ("quantityAvailable", "int", "Remaining units"),
            ("listingType", "string", "Sale or donation"),
            ("status", "string", "Available, sold, or donated"),
            ("discountPercentage", "int", "Discount percent"),
        ],
        [
            ("documentId", "string", "Auto-generated ID"),
            ("businessId", "string", "Donor business"),
            ("charityId", "string", "Assigned charity"),
            ("itemName", "string", "Food description"),
            ("quantity", "int", "Units"),
            ("status", "string", "Workflow status"),
            ("donationType", "string", "Manual or automatic"),
        ],
        [
            ("documentId", "string", "Request identifier"),
            ("donationId", "string", "Linked donation"),
            ("businessId", "string", "Business reference"),
            ("charityId", "string", "Charity reference"),
            ("status", "string", "Request status"),
            ("pickupDeadline", "timestamp", "Latest pickup time"),
        ],
        [
            ("uid", "string", "Customer identifier"),
            ("firstName", "string", "Given name"),
            ("lastName", "string", "Family name"),
            ("phoneNumber", "string", "Contact"),
            ("address", "map", "Delivery area and location"),
            ("email", "string", "Login email"),
        ],
        [
            ("uid", "string", "Charity identifier"),
            ("organizationName", "string", "Organization name"),
            ("registrationNumber", "string", "Official registration"),
            ("phoneNumber", "string", "Contact"),
            ("address", "map", "Organization address"),
        ],
        [
            ("documentId", "string", "Order identifier"),
            ("customerId", "string", "Buyer"),
            ("items", "array", "Line items with quantity and price"),
            ("fulfillmentMethod", "string", "Pickup or delivery"),
            ("total", "number", "Order total"),
            ("status", "string", "Order workflow status"),
            ("dateString", "string", "Order date"),
        ],
    ]
    for spec_idx, fields in enumerate(specs):
        t_idx = spec_idx + 4
        if t_idx >= len(doc.tables):
            break
        table = doc.tables[t_idx]
        for r in range(2, len(table.rows)):
            for c in range(len(table.rows[r].cells)):
                set_table_cell(table, r, c, "")
        for r, (fname, ftype, fdesc) in enumerate(fields, start=2):
            if r >= len(table.rows):
                break
            set_table_cell(table, r, 0, fname)
            if len(table.rows[r].cells) > 1:
                set_table_cell(table, r, 1, ftype)
            if len(table.rows[r].cells) > 2:
                set_table_cell(table, r, 2, fdesc)


def update_architecture_table(doc: Document) -> None:
    if len(doc.tables) < 14:
        return
    t = doc.tables[13]
    rows = [
        ("Presentation", "Flutter mobile UI", "Role-based screens, navigation, forms, charts"),
        ("Application logic", "Provider state layer", "Auth, cart, orders, donations, catalog, location"),
        ("Cloud data", "Firebase Firestore & Auth", "Profiles, listings, orders, logs, predictions"),
        ("Media", "Firebase Storage", "Logos and product images"),
        ("Serverless jobs", "Cloud Functions (Node.js)", "Nightly aggregation, morning forecasts, retrain flags"),
        ("ML training", "Python + XGBoost", "Offline training on exported sales history"),
        ("Maps", "Google Maps & GPS", "Business location and customer distance sorting"),
    ]
    for i, row in enumerate(rows, start=1):
        if i >= len(t.rows):
            break
        for j, val in enumerate(row):
            if j < len(t.rows[i].cells):
                set_table_cell(t, i, j, val)


def update_test_tables(doc: Document) -> None:
    if len(doc.tables) < 16:
        return
    ft = doc.tables[14]
    functional = [
        ("FT-01", "Business registration", "Valid four-step form", "Business profile created", "Business can sign in"),
        ("FT-02", "Customer login", "Valid credentials", "Customer home displayed", "Role routing works"),
        ("FT-03", "Add sale surplus", "Catalog item and quantity", "Listing visible to customers", "Sale type listing"),
        ("FT-04", "Customer checkout", "Non-empty cart, pickup", "Order created, stock reserved", "End-to-end purchase"),
        ("FT-05", "Charity donation cart", "Two donation items", "Requests submitted", "Business can respond"),
        ("FT-06", "Daily aggregation", "Surplus with sales for day", "Sales log written", "Runs overnight"),
        ("FT-07", "View predictions", "Business with history", "Recommendations shown", "Morning update"),
        ("FT-08", "Accept order", "Pending customer order", "Status accepted", "Business workflow"),
        ("FT-09", "Donation listing", "Donation type surplus", "Charity can request", "Donation workflow"),
        ("FT-10", "Access control", "Edit another user profile", "Operation denied", "Security rules"),
    ]
    for i, row in enumerate(functional, start=1):
        if i >= len(ft.rows):
            break
        for j, val in enumerate(row):
            if j < len(ft.rows[i].cells):
                set_table_cell(ft, i, j, val)

    nft = doc.tables[15]
    nonfunc = [
        ("NFT-01", "Performance", "Open customer home", "Loads within acceptable time", "Wi-Fi test"),
        ("NFT-02", "Security", "Unauthorized data change", "Denied by rules", "Integrity"),
        ("NFT-03", "Usability", "Reach checkout from home", "Four taps or fewer", "UX review"),
        ("NFT-04", "Reliability", "Scheduled forecast job", "Predictions available by morning", "Daily operation"),
        ("NFT-05", "Maintainability", "User logout", "Streams cleared", "No stale data"),
        ("NFT-06", "Scalability", "Many surplus listings", "List renders correctly", "Query performance"),
    ]
    for i, row in enumerate(nonfunc, start=1):
        if i >= len(nft.rows):
            break
        for j, val in enumerate(row):
            if j < len(nft.rows[i].cells):
                set_table_cell(nft, i, j, val)


def fix_list_of_tables_entries(doc: Document) -> None:
    for p in doc.paragraphs:
        if (p.style.name or "").lower() != "table of figures":
            continue
        text = p.text.strip()
        m = re.match(r"Table\s+(\d+):", text)
        if not m:
            continue
        num = int(m.group(1))
        if num not in LIST_OF_TABLES_CAPTIONS:
            continue
        page_m = re.search(r"\t(\d+)", text)
        page = "\t" + page_m.group(1) if page_m else ""
        set_para_text(p, LIST_OF_TABLES_CAPTIONS[num] + page)


def fix_table_captions(doc: Document) -> None:
    for p in doc.paragraphs:
        if (p.style.name or "").lower() != "caption":
            continue
        for num, caption in LIST_OF_TABLES_CAPTIONS.items():
            if p.text.strip().startswith(f"Table {num}:"):
                set_para_text(p, caption)
                break


def main() -> None:
    if not TEMPLATE.is_file():
        raise SystemExit(f"Template not found: {TEMPLATE}")

    shutil.copy2(TEMPLATE, OUTPUT)
    doc = Document(str(OUTPUT))

    applied = 0
    for prefix, new in PARA_REPLACEMENTS:
        if replace_first(doc, prefix, new):
            applied += 1

    update_comparison_table(doc)
    update_stakeholders_table(doc)
    update_schema_tables(doc)
    update_architecture_table(doc)
    update_test_tables(doc)
    fix_list_of_tables_entries(doc)
    fix_table_captions(doc)

    doc.save(str(OUTPUT))
    print(f"Wrote {OUTPUT}")
    print(f"Applied {applied} paragraph replacements (of {len(PARA_REPLACEMENTS)} defined).")


if __name__ == "__main__":
    main()
