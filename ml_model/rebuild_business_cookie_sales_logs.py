#!/usr/bin/env python3
"""
Replace a business sales_logs with synthetic history from business_catalog_items.

Usage:
    .venv/bin/python3 rebuild_business_cookie_sales_logs.py --business crumble
    .venv/bin/python3 rebuild_business_cookie_sales_logs.py --business crumb
    .venv/bin/python3 rebuild_business_cookie_sales_logs.py --business donut-factory
"""
from __future__ import annotations

import argparse
import os
import sys
from dataclasses import dataclass
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

import firebase_admin
import numpy as np
import pandas as pd
from firebase_admin import credentials, firestore

from business_catalog import (
    CRUMB_BUSINESS_ID,
    CRUMB_COOKIE_ITEMS,
    CRUMB_LEGACY_BUSINESS_ID,
    CRUMBLE_BUSINESS_ID,
    CRUMBLE_MENU_ITEMS,
    DONUT_FACTORY_BUSINESS_ID,
    DONUT_FACTORY_COOKIE_ITEMS,
    DONUT_FACTORY_LEGACY_BUSINESS_ID,
    is_cookie_item_name,
)
from env_util import load_dotenv_from_ml_model, require_env
from generate_synthetic_dataset import (
    generate_demand,
    generate_production,
    get_special_days,
)

AMMAN = ZoneInfo("Asia/Amman")


# Distinct days in the 60-day Amman window (see predict_core.confidence_from_days).
HIGH_HISTORY_DAYS = 61
MEDIUM_HISTORY_DAYS = 35


@dataclass(frozen=True)
class BusinessProfile:
    key: str
    business_id: str
    legacy_ids: tuple[str, ...]
    display_name: str
    business_type: str
    area: str
    catalog_items: list[dict]
    csv_filename: str
    default_hero_item: str
    # "cookies" = legacy test bakeries; "all" = every business_catalog_items row (Crumble).
    menu_filter: str = "cookies"


PROFILES: dict[str, BusinessProfile] = {
    "crumble": BusinessProfile(
        key="crumble",
        business_id=CRUMBLE_BUSINESS_ID,
        legacy_ids=(),
        display_name="Crumble",
        business_type="bakery",
        area="Amman",
        catalog_items=CRUMBLE_MENU_ITEMS,
        csv_filename="crumble_sales_logs.csv",
        default_hero_item="Sugar Cookie",
        menu_filter="all",
    ),
    "crumb": BusinessProfile(
        key="crumb",
        business_id=CRUMB_BUSINESS_ID,
        legacy_ids=(CRUMB_LEGACY_BUSINESS_ID,),
        display_name="Crumb",
        business_type="bakery",
        area="Downtown Amman",
        catalog_items=CRUMB_COOKIE_ITEMS,
        csv_filename="crumb_sales_logs.csv",
        default_hero_item="Chocolate Chip Cookie",
    ),
    "donut-factory": BusinessProfile(
        key="donut-factory",
        business_id=DONUT_FACTORY_BUSINESS_ID,
        legacy_ids=(DONUT_FACTORY_LEGACY_BUSINESS_ID,),
        display_name="Donut Factory",
        business_type="bakery",
        area="Abdali",
        catalog_items=DONUT_FACTORY_COOKIE_ITEMS,
        csv_filename="donut_factory_sales_logs.csv",
        default_hero_item="Classic Cookie",
    ),
}


def today_amman() -> date:
    return datetime.now(AMMAN).date()


def _catalog_by_name(profile: BusinessProfile) -> dict[str, dict]:
    return {str(i["name"]): i for i in profile.catalog_items}


def _pick_doc_id(business_id: str, doc_id: str) -> int:
    """Prefer canonical {businessId}_{slug} surplus doc ids."""
    if doc_id.startswith(f"{business_id}_"):
        return 2
    return 1


def _include_menu_item(name: str, profile: BusinessProfile) -> bool:
    if not name:
        return False
    if profile.menu_filter == "all":
        return True
    return is_cookie_item_name(name)


def fetch_menu_items(db: firestore.Client, profile: BusinessProfile) -> list[dict]:
    """Menu SKUs keyed by business_catalog_items id (same id sales_logs / ML use)."""
    config = _catalog_by_name(profile)
    items: list[dict] = []

    biz_doc = db.collection("businesses").document(profile.business_id).get()
    if biz_doc.exists:
        biz = biz_doc.to_dict() or {}
        profile_area = str(biz.get("area") or profile.area)
        profile_type = str(biz.get("businessType") or profile.business_type)
        profile_name = str(biz.get("businessName") or profile.display_name)
    else:
        profile_area = profile.area
        profile_type = profile.business_type
        profile_name = profile.display_name

    catalog_snap = (
        db.collection("business_catalog_items")
        .where(filter=firestore.FieldFilter("businessId", "==", profile.business_id))
        .stream()
    )
    for doc in catalog_snap:
        d = doc.to_dict() or {}
        name = str(d.get("name") or "").strip()
        if not _include_menu_item(name, profile):
            continue
        cfg = config.get(name, {})
        items.append(
            {
                "itemId": doc.id,
                "name": name,
                "base_demand": int(cfg.get("base_demand") or 40),
                "waste_rate": float(cfg.get("waste_rate") or 0.14),
                "price": float(d.get("defaultPrice") or cfg.get("price") or 1.0),
                "businessName": profile_name,
                "businessType": profile_type,
                "businessArea": profile_area,
            }
        )

    if items:
        items.sort(key=lambda x: x["name"])
        return items

    # Legacy: no business_catalog_items yet — infer from surplus_items + stable doc ids.
    best_by_name: dict[str, tuple[int, dict]] = {}
    for doc in (
        db.collection("surplus_items")
        .where(filter=firestore.FieldFilter("businessId", "==", profile.business_id))
        .stream()
    ):
        d = doc.to_dict() or {}
        name = str(d.get("name") or "").strip()
        if not _include_menu_item(name, profile):
            continue

        catalog_id = str(d.get("catalogItemId") or "").strip()
        stable_id = catalog_id if catalog_id else doc.id

        cfg = config.get(name, {})
        sold = int(d.get("soldQuantity") or cfg.get("base_demand") or 40)
        waste = float(cfg.get("waste_rate") or 0.14)
        candidate = {
            "itemId": stable_id,
            "name": name,
            "base_demand": int(cfg.get("base_demand") or sold),
            "waste_rate": waste,
            "price": float(d.get("originalPrice") or cfg.get("price") or 1.0),
            "businessName": str(d.get("businessName") or profile_name),
            "businessType": str(d.get("businessType") or profile_type),
            "businessArea": str(d.get("businessArea") or profile_area),
        }
        score = 3 if catalog_id else _pick_doc_id(profile.business_id, doc.id)
        prev = best_by_name.get(name)
        if prev is None or score > prev[0]:
            best_by_name[name] = (score, candidate)

    items = [v[1] for v in best_by_name.values()]
    items.sort(key=lambda x: x["name"])
    if not items:
        hint = (
            "Add items under Menu (business_catalog_items)."
            if profile.menu_filter == "all"
            else "Add cookie-named items under Menu or surplus_items."
        )
        raise RuntimeError(
            f"No menu items for {profile.display_name} ({profile.business_id}). {hint}"
        )
    return items


# Backward-compatible alias
fetch_cookie_items = fetch_menu_items


def delete_sales_logs(db: firestore.Client, profile: BusinessProfile, *, dry_run: bool) -> int:
    deleted = 0
    for business_id in (profile.business_id, *profile.legacy_ids):
        while True:
            docs = list(
                db.collection("sales_logs")
                .where(filter=firestore.FieldFilter("businessId", "==", business_id))
                .limit(400)
                .stream()
            )
            if not docs:
                break
            if dry_run:
                deleted += len(docs)
                continue
            batch = db.batch()
            for doc in docs:
                batch.delete(doc.reference)
            batch.commit()
            deleted += len(docs)
            print(f"  deleted {deleted} sales_logs so far…")
    return deleted


def build_sales_log_row(
    *,
    profile: BusinessProfile,
    item: dict,
    day: date,
    special_days: list,
) -> dict:
    sold_qty, is_special, special_name = generate_demand(
        item["base_demand"], datetime(day.year, day.month, day.day), special_days
    )
    produced_qty = generate_production(sold_qty, item["waste_rate"])
    over_produced = produced_qty - sold_qty
    cleared_via_app = int(over_produced * np.random.uniform(0.10, 0.30))
    remaining = over_produced - cleared_via_app
    cleared_via_donation = int(remaining * np.random.uniform(0.05, 0.15))
    truly_wasted = max(0, over_produced - cleared_via_app - cleared_via_donation)
    ymd = day.strftime("%Y-%m-%d")
    item_id = item["itemId"]

    return {
        "businessId": profile.business_id,
        "businessName": item["businessName"],
        "businessType": item["businessType"],
        "businessArea": item["businessArea"],
        "itemId": item_id,
        "itemName": item["name"],
        "date": ymd,
        "dayOfWeek": day.weekday(),
        "weekNumber": day.isocalendar()[1],
        "month": day.month,
        "year": day.year,
        "producedQuantity": produced_qty,
        "naturalDemand": sold_qty,
        "overProduced": over_produced,
        "clearedViaApp": cleared_via_app,
        "clearedViaDonation": cleared_via_donation,
        "trulyWasted": truly_wasted,
        "soldOut": produced_qty <= sold_qty,
        "discountPercentage": int(np.random.uniform(20, 50)) if over_produced > 0 else 0,
        "listingType": "sale",
        "isSpecialDay": is_special,
        "specialDayId": None,
        "specialDayName": special_name if is_special else None,
        "_doc_id": f"{profile.business_id}_{item_id}_{ymd}",
    }


def write_sales_logs(db: firestore.Client, rows: list[dict], *, dry_run: bool) -> int:
    if dry_run:
        return len(rows)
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
    return n


def prune_predictions(
    db: firestore.Client, profile: BusinessProfile, valid_item_ids: set[str], *, dry_run: bool
) -> int:
    removed = 0
    ref = db.collection("ml_predictions").document(profile.business_id).collection("items")
    for doc in ref.stream():
        if doc.id in valid_item_ids:
            continue
        if not dry_run:
            doc.reference.delete()
        removed += 1
    return removed


def init_db() -> firestore.Client:
    load_dotenv_from_ml_model()
    require_env("FIREBASE_CREDENTIALS_PATH", "GOOGLE_CLOUD_PROJECT")
    cred_path = os.environ["FIREBASE_CREDENTIALS_PATH"].strip()
    project = os.environ.get("GOOGLE_CLOUD_PROJECT", "").strip()
    if not firebase_admin._apps:
        firebase_admin.initialize_app(
            credentials.Certificate(cred_path),
            {"projectId": project} if project else None,
        )
    return firestore.client()


def _history_days_for_item(
    item: dict,
    *,
    one_high: bool,
    hero_name: str,
    default_days: int,
) -> int:
    if not one_high:
        return default_days
    return HIGH_HISTORY_DAYS if item["name"] == hero_name else MEDIUM_HISTORY_DAYS


def rebuild(
    profile: BusinessProfile,
    *,
    days: int,
    dry_run: bool,
    skip_predict: bool,
    one_high: bool = False,
    hero_item: str | None = None,
) -> None:
    np.random.seed(42)
    db = init_db()

    print(f"Reading {profile.display_name} menu items from business_catalog_items…")
    items = fetch_menu_items(db, profile)
    hero_name = hero_item or profile.default_hero_item
    if one_high and not any(it["name"] == hero_name for it in items):
        raise SystemExit(f"Hero item {hero_name!r} not in catalog: {[it['name'] for it in items]}")

    for it in items:
        hist = _history_days_for_item(
            it, one_high=one_high, hero_name=hero_name, default_days=days
        )
        tag = " → high" if one_high and it["name"] == hero_name else (
            " → medium" if one_high else ""
        )
        print(f"  • {it['name']} ({it['itemId']}) — {hist} days{tag}")

    ids = (profile.business_id, *profile.legacy_ids)
    print(f"\nDeleting existing sales_logs {ids}…")
    removed = delete_sales_logs(db, profile, dry_run=dry_run)
    print(f"  removed {removed} documents")

    end = today_amman()
    rows: list[dict] = []
    for item in items:
        item_days = _history_days_for_item(
            item, one_high=one_high, hero_name=hero_name, default_days=days
        )
        start = end - timedelta(days=item_days - 1)
        special_days = get_special_days(start.year)
        for i in range(item_days):
            rows.append(
                build_sales_log_row(
                    profile=profile,
                    item=item,
                    day=start + timedelta(days=i),
                    special_days=special_days,
                )
            )

    print(f"\nWriting {len(rows)} sales_logs (through {end})…")
    written = write_sales_logs(db, rows, dry_run=dry_run)
    print(f"  wrote {written} documents")

    if dry_run:
        print("(dry-run) skipped CSV, prune, predict")
        return

    out_dir = os.path.join(os.path.dirname(__file__), "data")
    os.makedirs(out_dir, exist_ok=True)
    csv_path = os.path.join(out_dir, profile.csv_filename)
    pd.DataFrame([{k: v for k, v in r.items() if k != "_doc_id"} for r in rows]).to_csv(csv_path, index=False)
    print(f"  saved {csv_path}")

    valid_ids = {it["itemId"] for it in items}
    pruned = prune_predictions(db, profile, valid_ids, dry_run=False)
    if pruned:
        print(f"  pruned {pruned} stale ml_predictions (donuts / legacy SKUs)")

    if not skip_predict:
        from predict_core import run_daily_predictions

        print("\nRefreshing ml_predictions…")
        run_daily_predictions(business_ids=[profile.business_id, *profile.legacy_ids])


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--business",
        choices=sorted(PROFILES.keys()),
        required=True,
        help="crumble = uWmuBX… (live menu); crumb / donut-factory = demo accounts",
    )
    parser.add_argument("--days", type=int, default=90)
    parser.add_argument(
        "--one-high",
        action="store_true",
        help="Only the hero SKU gets 61 days (high); others get 35 days (medium)",
    )
    parser.add_argument(
        "--hero-item",
        default=None,
        help="Cookie name for high confidence (default: Chocolate Chip / Classic Cookie)",
    )
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--skip-predict", action="store_true")
    args = parser.parse_args()
    rebuild(
        PROFILES[args.business],
        days=args.days,
        dry_run=args.dry_run,
        skip_predict=args.skip_predict,
        one_high=args.one_high,
        hero_item=args.hero_item,
    )


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
