"""Shared XGBoost inference → Firestore ml_predictions (local CLI + Cloud Function)."""
from __future__ import annotations

import json
import os
import sys
from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

import firebase_admin
import xgboost as xgb
from firebase_admin import credentials, firestore

from ml_features import features_for_tomorrow, feature_vector, series_id

AMMAN = ZoneInfo("Asia/Amman")

# Align with lib/providers/business_provider.dart and ml_model/business_catalog.py
_LEGACY_BUSINESS_ID_TO_AUTH_UID = {
    "crumb_bakery_001": "6U1ObXRBzkVN7QdotPFtzFr6t3s2",
    "donut_factory_001": "0b0tEOKHiLflyEXk1eLFgpPwj2q1",
}


def _resolve_auth_uid(business_id: str) -> str:
    return _LEGACY_BUSINESS_ID_TO_AUTH_UID.get(business_id, business_id)


def _catalog_business_id_query_keys(auth_uid: str) -> list[str]:
    keys = [auth_uid]
    for legacy, uid in _LEGACY_BUSINESS_ID_TO_AUTH_UID.items():
        if uid == auth_uid:
            keys.append(legacy)
    return keys


def load_catalog_item_ids(db: firestore.Client, business_id: str) -> set[str]:
    """Document ids in business_catalog_items for this account (auth or legacy id)."""
    auth_uid = _resolve_auth_uid(business_id)
    ids: set[str] = set()
    for bid in _catalog_business_id_query_keys(auth_uid):
        for doc in (
            db.collection("business_catalog_items")
            .where(filter=firestore.FieldFilter("businessId", "==", bid))
            .stream()
        ):
            ids.add(doc.id)
    return ids


def filter_combos_by_catalog(
    db: firestore.Client, combos: list[dict]
) -> list[dict]:
    """Drop sales_logs SKUs that are no longer on the business menu."""
    catalog_cache: dict[str, set[str]] = {}
    filtered: list[dict] = []
    for combo in combos:
        bid = combo["businessId"]
        auth_uid = _resolve_auth_uid(bid)
        if auth_uid not in catalog_cache:
            catalog_cache[auth_uid] = load_catalog_item_ids(db, auth_uid)
        catalog_ids = catalog_cache[auth_uid]
        if catalog_ids and combo["itemId"] not in catalog_ids:
            continue
        filtered.append(combo)
    return filtered


def _models_dir() -> str:
    return os.path.join(os.path.dirname(__file__), "models")


def today_amman_ymd() -> str:
    return datetime.now(AMMAN).date().strftime("%Y-%m-%d")


def tomorrow_amman_ymd() -> str:
    return (datetime.now(AMMAN).date() + timedelta(days=1)).strftime("%Y-%m-%d")


def add_calendar_days_ymd(ymd: str, delta: int) -> str:
    y, m, d = (int(x) for x in ymd.split("-"))
    return (date(y, m, d) + timedelta(days=delta)).strftime("%Y-%m-%d")


def confidence_from_days(n: int) -> str:
    if n >= 60:
        return "high"
    if n >= 30:
        return "medium"
    return "low"


def init_firebase(*, models_dir: str | None = None) -> firestore.Client:
    """Local: service account from env. Cloud: Application Default Credentials."""
    if not firebase_admin._apps:
        cred_path = os.environ.get("FIREBASE_CREDENTIALS_PATH", "").strip()
        project = os.environ.get("GOOGLE_CLOUD_PROJECT", "").strip()
        if cred_path and os.path.isfile(cred_path):
            opts = {"projectId": project} if project else None
            firebase_admin.initialize_app(credentials.Certificate(cred_path), opts)
        else:
            firebase_admin.initialize_app()
    return firestore.client()


def resolve_tomorrow_special(
    db: firestore.Client, business_id: str, tomorrow: str
) -> tuple[int, int]:
    is_special, is_ramadan = 0, 0
    for doc in (
        db.collection("special_days")
        .where(filter=firestore.FieldFilter("country", "==", "JO"))
        .stream()
    ):
        d = doc.to_dict() or {}
        start, end = d.get("startDate"), d.get("endDate")
        if not start or not end or not (start <= tomorrow <= end):
            continue
        bid = d.get("businessId")
        if bid not in (None, "", business_id):
            continue
        is_special = 1
        if "ramadan" in str(d.get("name", "")).lower():
            is_ramadan = 1
    return is_special, is_ramadan


def _ingest_sales_log_combo(out: dict[str, dict], d: dict) -> None:
    bid, iid = d.get("businessId"), d.get("itemId")
    if not bid or not iid:
        return
    key = f"{bid}__{iid}"
    prev = out.get(key)
    dt = str(d.get("date") or "")
    if not prev or dt > prev.get("date", ""):
        out[key] = {
            "businessId": str(bid),
            "itemId": str(iid),
            "itemName": str(d.get("itemName") or ""),
            "date": dt,
        }


def load_combos(
    db: firestore.Client, business_ids: list[str] | None = None
) -> list[dict]:
    """Distinct businessId + itemId from sales_logs (latest row per pair)."""
    out: dict[str, dict] = {}
    if business_ids:
        for bid in business_ids:
            if not bid:
                continue
            for doc in (
                db.collection("sales_logs")
                .where(filter=firestore.FieldFilter("businessId", "==", bid))
                .stream()
            ):
                _ingest_sales_log_combo(out, doc.to_dict() or {})
    else:
        for doc in db.collection("sales_logs").stream():
            _ingest_sales_log_combo(out, doc.to_dict() or {})
    return list(out.values())


def prune_stale_predictions(
    db: firestore.Client, business_id: str, valid_item_ids: set[str]
) -> int:
    """Remove ml_predictions items not in the valid id set (menu catalog or active combos)."""
    removed = 0
    ref = db.collection("ml_predictions").document(business_id).collection("items")
    for doc in ref.stream():
        if doc.id in valid_item_ids:
            continue
        doc.reference.delete()
        removed += 1
    return removed


def _accuracy_fields_for_business(
    business_id: str,
    *,
    business_metrics: dict[str, dict] | None,
    holdout_metrics: dict | None,
) -> dict[str, object]:
    """Stamp accuracy on prediction docs (readable under existing ml_predictions rules)."""
    auth_uid = _resolve_auth_uid(business_id)
    metrics = (business_metrics or {}).get(auth_uid) or (business_metrics or {}).get(
        business_id
    )
    if metrics and metrics.get("accuracyPct") is not None:
        return {
            "forecastAccuracyPct": float(metrics["accuracyPct"]),
            "forecastAccuracySource": str(metrics.get("source") or "backtest"),
        }
    if holdout_metrics and holdout_metrics.get("holdoutAccuracyPct") is not None:
        return {
            "forecastAccuracyPct": float(holdout_metrics["holdoutAccuracyPct"]),
            "forecastAccuracySource": str(holdout_metrics.get("source") or "holdout"),
        }
    return {}


def run_daily_predictions(
    *,
    models_dir: str | None = None,
    business_ids: list[str] | None = None,
    business_metrics: dict[str, dict] | None = None,
    holdout_metrics: dict | None = None,
) -> dict[str, int]:
    """
    Run inference for tomorrow and write ml_predictions.
    Returns summary counts: written, failures, items.
    """
    base = models_dir or _models_dir()
    model_path = os.path.join(base, "demand_xgb.json")
    meta_path = os.path.join(base, "training_meta.json")

    if not os.path.isfile(model_path):
        raise FileNotFoundError(
            f"Model not found: {model_path}\n  Run: python train_xgboost.py"
        )

    with open(meta_path, encoding="utf-8") as f:
        meta = json.load(f)
    model_version = meta.get("modelVersion", "xgboost-v1")

    model = xgb.XGBRegressor()
    model.load_model(model_path)

    db = init_firebase()
    today = today_amman_ymd()
    tomorrow = tomorrow_amman_ymd()
    combos = load_combos(db, business_ids=business_ids)
    if not combos:
        raise RuntimeError(
            "No sales_logs found. Run aggregateDailySales in production first."
        )

    raw_count = len(combos)
    combos = filter_combos_by_catalog(db, combos)
    if raw_count != len(combos):
        print(f"[predict] catalog filter: {raw_count} -> {len(combos)} item(s)")

    scope = f" businesses={business_ids}" if business_ids else ""
    print(
        f"[predict] today={today} predictFor={tomorrow} items={len(combos)} "
        f"model={model_version}{scope}"
    )

    written = failures = 0
    from_str = add_calendar_days_ymd(today, -60)

    for combo in combos:
        business_id = combo["businessId"]
        item_id = combo["itemId"]
        item_name = combo["itemName"]
        try:
            hist = (
                db.collection("sales_logs")
                .where(filter=firestore.FieldFilter("businessId", "==", business_id))
                .where(filter=firestore.FieldFilter("itemId", "==", item_id))
                .where(filter=firestore.FieldFilter("date", ">=", from_str))
                .where(filter=firestore.FieldFilter("date", "<=", today))
                .stream()
            )
            rows = []
            latest = None
            for doc in hist:
                d = doc.to_dict() or {}
                ds = str(d.get("date") or "")
                if not ds:
                    continue
                nd = float(d.get("naturalDemand") or 0)
                rows.append((ds, nd))
                if latest is None or ds > latest["date"]:
                    latest = {
                        "date": ds,
                        "trulyWasted": float(d.get("trulyWasted") or 0),
                        "producedQuantity": float(d.get("producedQuantity") or 0),
                        "discountPercentage": float(d.get("discountPercentage") or 0),
                    }

            rows.sort(key=lambda x: x[0])
            distinct_dates = {r[0] for r in rows}
            days_of_history = len(distinct_dates)

            if days_of_history < 2:
                failures += 1
                continue

            is_special, is_ramadan = resolve_tomorrow_special(db, business_id, tomorrow)
            feats = features_for_tomorrow(
                tomorrow_ymd=tomorrow,
                is_special_day=is_special,
                is_ramadan=is_ramadan,
                truly_wasted=latest["trulyWasted"] if latest else 0.0,
                produced_quantity=latest["producedQuantity"] if latest else 0.0,
                discount_pct=latest["discountPercentage"] if latest else 0.0,
                history_demands=rows,
            )
            raw = float(model.predict(feature_vector(feats))[0])
            raw = max(0.0, raw)
            recommended = max(1, int(round(raw)))
            confidence = confidence_from_days(days_of_history)
            accuracy_fields = _accuracy_fields_for_business(
                business_id,
                business_metrics=business_metrics,
                holdout_metrics=holdout_metrics,
            )

            payload: dict[str, object] = {
                "businessId": business_id,
                "itemId": item_id,
                "itemName": item_name,
                "recommendedQuantity": recommended,
                "confidence": confidence,
                "predictedFor": tomorrow,
                "generatedAt": firestore.SERVER_TIMESTAMP,
                "daysOfHistory": days_of_history,
                "rawPrediction": raw,
                "modelVersion": model_version,
                "seriesId": series_id(business_id, item_name),
            }
            payload.update(accuracy_fields)

            db.collection("ml_predictions").document(business_id).collection("items").document(
                item_id
            ).set(payload, merge=True)
            written += 1
        except Exception as exc:
            failures += 1
            print(
                f"[predict] failed {business_id}/{item_id}: {exc}",
                file=sys.stderr,
            )

    valid_by_business: dict[str, set[str]] = {}
    for combo in combos:
        valid_by_business.setdefault(combo["businessId"], set()).add(combo["itemId"])

    pruned = 0
    businesses_to_prune: set[str] = set(valid_by_business)
    if business_ids:
        businesses_to_prune.update(business_ids)
    for bid in businesses_to_prune:
        catalog_ids = load_catalog_item_ids(db, bid)
        valid_ids = catalog_ids if catalog_ids else valid_by_business.get(bid, set())
        if valid_ids:
            pruned += prune_stale_predictions(db, bid, valid_ids)
    if pruned:
        print(f"[predict] pruned {pruned} stale ml_predictions item(s)")

    print(f"[predict] Done written={written} failures={failures}")
    return {"written": written, "failures": failures, "items": len(combos), "pruned": pruned}
