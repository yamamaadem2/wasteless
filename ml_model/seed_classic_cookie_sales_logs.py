#!/usr/bin/env python3
"""
Seed daily sales_logs for Donut Factory Classic Cookie so ML confidence reaches high (>=60 distinct days).

Uses stable doc ids: {businessId}_{itemId}_{date} (same as aggregateDailySales).
"""
from __future__ import annotations

import argparse
import sys
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

import firebase_admin
from firebase_admin import credentials, firestore

from business_catalog import (
    DONUT_FACTORY_BUSINESS_ID,
    DONUT_FACTORY_COOKIE_ITEMS,
    item_id_for,
)
from env_util import load_dotenv_from_ml_model, require_env

AMMAN = ZoneInfo("Asia/Amman")
ITEM_NAME = "Classic Cookie"


def today_amman() -> date:
    return datetime.now(AMMAN).date()


def day_multiplier(d: date) -> float:
    w = d.weekday()
    if w == 4:
        return 1.35
    if w == 5:
        return 1.40
    if w == 6:
        return 1.20
    if w in (0, 1):
        return 0.90
    return 1.00


def build_row(
    *,
    business: dict,
    item: dict,
    day: date,
) -> dict:
    base = int(item["base_demand"])
    waste_rate = float(item["waste_rate"])
    natural = max(1, int(round(base * day_multiplier(day))))
    produced = max(natural, int(round(natural / (1 - waste_rate))))
    wasted = max(0, produced - natural)
    over = max(0, produced - natural)
    cleared_app = min(natural, int(natural * 0.15))
    cleared_donation = min(wasted, int(wasted * 0.4))
    truly_wasted = max(0, wasted - cleared_donation)

    ymd = day.strftime("%Y-%m-%d")
    item_id = item_id_for(business["id"], ITEM_NAME)
    return {
        "businessId": business["id"],
        "businessName": business["name"],
        "businessType": business["type"],
        "businessArea": business["area"],
        "itemId": item_id,
        "itemName": ITEM_NAME,
        "date": ymd,
        "dayOfWeek": day.weekday(),
        "weekNumber": day.isocalendar()[1],
        "month": day.month,
        "year": day.year,
        "naturalDemand": natural,
        "producedQuantity": produced,
        "overProduced": over,
        "clearedViaApp": cleared_app,
        "clearedViaDonation": cleared_donation,
        "trulyWasted": truly_wasted,
        "soldOut": natural >= produced and produced > 0,
        "discountPercentage": 10.0,
        "listingType": "surplus",
        "isSpecialDay": False,
        "specialDayId": None,
        "specialDayName": None,
        "_doc_id": f"{business['id']}_{item_id}_{ymd}",
    }


def seed(*, days: int, dry_run: bool) -> int:
    load_dotenv_from_ml_model()
    require_env("FIREBASE_CREDENTIALS_PATH", "GOOGLE_CLOUD_PROJECT")
    cred_path = __import__("os").environ["FIREBASE_CREDENTIALS_PATH"].strip()
    project = __import__("os").environ.get("GOOGLE_CLOUD_PROJECT", "").strip()

    item_cfg = next(i for i in DONUT_FACTORY_COOKIE_ITEMS if i["name"] == ITEM_NAME)
    business = {
        "id": DONUT_FACTORY_BUSINESS_ID,
        "name": "Donut Factory",
        "type": "bakery",
        "area": "Abdali",
    }

    end = today_amman()
    start = end - timedelta(days=days - 1)
    rows = [
        build_row(business=business, item=item_cfg, day=start + timedelta(days=i))
        for i in range(days)
    ]

    print(f"Classic Cookie seed: {len(rows)} days ({rows[0]['date']} → {rows[-1]['date']})")
    print(f"  businessId={business['id']}")
    print(f"  itemId={rows[0]['itemId']}")

    if dry_run:
        print("Dry run — no Firestore writes.")
        return len(rows)

    if not firebase_admin._apps:
        opts = {"projectId": project} if project else None
        firebase_admin.initialize_app(credentials.Certificate(cred_path), opts)

    db = firestore.client()
    batch = db.batch()
    n = 0
    for row in rows:
        doc_id = row.pop("_doc_id")
        row["createdAt"] = firestore.SERVER_TIMESTAMP
        row["updatedAt"] = firestore.SERVER_TIMESTAMP
        batch.set(db.collection("sales_logs").document(doc_id), row, merge=True)
        n += 1
        if n % 400 == 0:
            batch.commit()
            batch = db.batch()

    if n % 400 != 0:
        batch.commit()

    print(f"✅ Wrote {n} sales_logs documents.")
    return n


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--days",
        type=int,
        default=61,
        help="Consecutive calendar days ending today (Amman); default 61 for high confidence",
    )
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args()
    if args.days < 60:
        print("Warning: need >=60 distinct days in the 60-day window for high confidence.", file=sys.stderr)
    seed(days=args.days, dry_run=args.dry_run)


if __name__ == "__main__":
    main()
