"""Forecast accuracy metrics (holdout + walk-forward backtest on sales_logs)."""
from __future__ import annotations

import json
import os
from dataclasses import dataclass
from datetime import datetime, timezone
from typing import Any

import numpy as np
import pandas as pd
import xgboost as xgb
from firebase_admin import firestore
from sklearn.metrics import mean_absolute_error

from ml_features import (
    FEATURE_COLUMNS,
    TARGET_COLUMN,
    TIME_COLUMN,
    build_training_frame,
    feature_vector,
    features_for_tomorrow,
    series_id,
)
from predict_core import (
    _catalog_business_id_query_keys,
    _resolve_auth_uid,
    add_calendar_days_ymd,
    init_firebase,
    resolve_tomorrow_special,
    today_amman_ymd,
)
from training_data_sanitize import sanitize_combined_training_data

_DATA_DIR = os.path.join(os.path.dirname(__file__), "data")
_HOLDOUT_DATA_CANDIDATES = [
    os.path.join(_DATA_DIR, "combined_training_data.csv"),
    os.path.join(_DATA_DIR, "sales_logs_formatted.csv"),
]
META_FILENAME = "training_meta.json"


def _resolve_holdout_data_path() -> str | None:
    for path in _HOLDOUT_DATA_CANDIDATES:
        if os.path.isfile(path):
            return path
    return None

BACKTEST_DAYS = 14
MIN_BACKTEST_SAMPLES = 5
METRICS_COLLECTION = "ml_model_metrics"


def _time_holdout_split(frame: pd.DataFrame, test_frac: float = 0.1) -> tuple[pd.DataFrame, pd.DataFrame]:
    dates = sorted(frame[TIME_COLUMN].unique())
    cut = max(1, int(len(dates) * (1.0 - test_frac)))
    train_dates = set(dates[:cut])
    train = frame[frame[TIME_COLUMN].isin(train_dates)]
    test = frame[~frame[TIME_COLUMN].isin(train_dates)]
    if test.empty:
        test = train.sample(frac=0.1, random_state=42)
        train = train.drop(test.index)
    return train, test


def forecast_accuracy_percent(
    actuals: np.ndarray | list[float],
    preds: np.ndarray | list[float],
) -> float:
    """
    Forecast accuracy % = 100 × (1 − WAPE), clamped to [0, 100].
    WAPE = sum(|actual − pred|) / sum(actual).
    """
    a = np.asarray(actuals, dtype=np.float64)
    p = np.asarray(preds, dtype=np.float64)
    if len(a) == 0:
        return 0.0
    total = float(a.sum())
    if total > 0:
        wape = float(np.abs(a - p).sum() / total)
        return max(0.0, min(100.0, 100.0 * (1.0 - wape)))
    mean_a = float(a.mean())
    if mean_a <= 0:
        return 0.0
    mae = float(np.abs(a - p).mean())
    return max(0.0, min(100.0, 100.0 * (1.0 - mae / mean_a)))


@dataclass(frozen=True)
class SalesDay:
    date: str
    natural_demand: float
    truly_wasted: float
    produced_quantity: float
    discount_pct: float


def evaluate_holdout_from_disk(
    *,
    models_dir: str | None = None,
) -> dict[str, Any] | None:
    """Replay the training holdout split and return accuracy metrics."""
    base = models_dir or os.path.join(os.path.dirname(__file__), "models")
    model_path = os.path.join(base, "demand_xgb.json")
    data_path = _resolve_holdout_data_path()

    if not os.path.isfile(model_path) or not data_path:
        return None

    raw = pd.read_csv(data_path)
    clean = sanitize_combined_training_data(raw)
    frame = build_training_frame(clean)
    if frame.empty:
        return None

    train_df, test_df = _time_holdout_split(frame)
    if test_df.empty:
        return None

    model = xgb.XGBRegressor()
    model.load_model(model_path)

    X_test = test_df[FEATURE_COLUMNS].astype(np.float32)
    y_test = test_df[TARGET_COLUMN].astype(np.float32)
    pred = np.clip(model.predict(X_test), 0, None)

    mae = float(mean_absolute_error(y_test, pred))
    rmse = float(np.sqrt(np.mean((y_test - pred) ** 2)))
    accuracy_pct = round(forecast_accuracy_percent(y_test, pred), 1)

    meta_path = os.path.join(base, META_FILENAME)
    with open(meta_path, encoding="utf-8") as f:
        meta = json.load(f)

    return {
        "modelVersion": meta.get("modelVersion", "xgboost-v1"),
        "holdoutAccuracyPct": accuracy_pct,
        "holdoutMae": round(mae, 4),
        "holdoutRmse": round(rmse, 4),
        "holdoutSamples": int(len(test_df)),
        "dataPath": data_path,
        "source": "holdout",
    }


def _backtest_one_series(
    *,
    model: xgb.XGBRegressor,
    business_id: str,
    item_name: str,
    days: list[SalesDay],
    special_resolver,
    backtest_days: int = BACKTEST_DAYS,
) -> list[tuple[float, float]]:
    """Return list of (actual, predicted) for walk-forward backtest."""
    days = sorted(days, key=lambda d: d.date)
    if len(days) < backtest_days + 3:
        return []

    pairs: list[tuple[float, float]] = []
    targets = days[-backtest_days:]

    for target in targets:
        history = [(d.date, d.natural_demand) for d in days if d.date < target.date]
        if len(history) < 2:
            continue

        prior = [d for d in days if d.date < target.date]
        latest = max(prior, key=lambda d: d.date)
        is_special, is_ramadan = special_resolver(business_id, target.date)

        feats = features_for_tomorrow(
            tomorrow_ymd=target.date,
            is_special_day=is_special,
            is_ramadan=is_ramadan,
            truly_wasted=latest.truly_wasted,
            produced_quantity=latest.produced_quantity,
            discount_pct=latest.discount_pct,
            history_demands=history,
        )
        raw = float(model.predict(feature_vector(feats))[0])
        pred = max(0.0, raw)
        pairs.append((target.natural_demand, pred))

    return pairs


def _load_sales_days_for_auth_business(
    db: firestore.Client,
    auth_uid: str,
    *,
    history_days: int = 90,
) -> dict[tuple[str, str], list[SalesDay]]:
    """Group sales_logs by (businessId, itemId) for all legacy/auth ids."""
    today = today_amman_ymd()
    from_date = add_calendar_days_ymd(today, -history_days)
    series: dict[tuple[str, str], dict[str, SalesDay]] = {}

    for bid in _catalog_business_id_query_keys(auth_uid):
        for doc in (
            db.collection("sales_logs")
            .where(filter=firestore.FieldFilter("businessId", "==", bid))
            .where(filter=firestore.FieldFilter("date", ">=", from_date))
            .where(filter=firestore.FieldFilter("date", "<=", today))
            .stream()
        ):
            d = doc.to_dict() or {}
            item_id = str(d.get("itemId") or "")
            ds = str(d.get("date") or "")
            if not item_id or not ds:
                continue
            key = (bid, item_id)
            by_date = series.setdefault(key, {})
            by_date[ds] = SalesDay(
                date=ds,
                natural_demand=float(d.get("naturalDemand") or 0),
                truly_wasted=float(d.get("trulyWasted") or 0),
                produced_quantity=float(d.get("producedQuantity") or 0),
                discount_pct=float(d.get("discountPercentage") or 0),
            )

    return {k: sorted(v.values(), key=lambda x: x.date) for k, v in series.items()}


def evaluate_business_backtest(
    db: firestore.Client,
    auth_uid: str,
    model: xgb.XGBRegressor,
    *,
    item_names: dict[tuple[str, str], str] | None = None,
) -> dict[str, Any] | None:
    """Walk-forward backtest for one business account (auth uid)."""
    grouped = _load_sales_days_for_auth_business(db, auth_uid)
    if not grouped:
        return None

    def special_resolver(business_id: str, ymd: str) -> tuple[int, int]:
        return resolve_tomorrow_special(db, business_id, ymd)

    actuals: list[float] = []
    preds: list[float] = []

    for (business_id, item_id), days in grouped.items():
        name = (item_names or {}).get((business_id, item_id), item_id)
        pairs = _backtest_one_series(
            model=model,
            business_id=business_id,
            item_name=name,
            days=days,
            special_resolver=special_resolver,
        )
        for actual, pred in pairs:
            actuals.append(actual)
            preds.append(pred)

    if len(actuals) < MIN_BACKTEST_SAMPLES:
        return None

    return {
        "accuracyPct": round(forecast_accuracy_percent(actuals, preds), 1),
        "mae": round(float(mean_absolute_error(actuals, preds)), 4),
        "sampleCount": len(actuals),
        "backtestDays": BACKTEST_DAYS,
        "source": "backtest",
    }


def upload_metrics(
    db: firestore.Client,
    *,
    global_metrics: dict[str, Any] | None,
    business_metrics: dict[str, dict[str, Any]],
    model_version: str,
) -> None:
    now = firestore.SERVER_TIMESTAMP
    if global_metrics:
        payload = {
            **global_metrics,
            "modelVersion": model_version,
            "evaluatedAt": now,
        }
        db.collection(METRICS_COLLECTION).document("global").set(payload, merge=True)

    for auth_uid, metrics in business_metrics.items():
        if not auth_uid or not metrics:
            continue
        payload = {
            **metrics,
            "businessId": auth_uid,
            "modelVersion": model_version,
            "evaluatedAt": now,
        }
        db.collection(METRICS_COLLECTION).document(auth_uid).set(payload, merge=True)


def evaluate_and_upload(
    *,
    business_ids: list[str] | None = None,
    models_dir: str | None = None,
    upload: bool = True,
) -> dict[str, Any]:
    """
    Compute holdout + per-business backtest metrics; optionally write Firestore.
    Returns summary dict for CLI logging.
    """
    base = models_dir or os.path.join(os.path.dirname(__file__), "models")
    model_path = os.path.join(base, "demand_xgb.json")
    if not os.path.isfile(model_path):
        raise FileNotFoundError(f"Model not found: {model_path}")

    model = xgb.XGBRegressor()
    model.load_model(model_path)

    with open(os.path.join(base, "training_meta.json"), encoding="utf-8") as f:
        meta = json.load(f)
    model_version = meta.get("modelVersion", "xgboost-v1")

    holdout = evaluate_holdout_from_disk(models_dir=base)
    if holdout:
        meta_update = {
            **meta,
            "holdoutAccuracyPct": holdout["holdoutAccuracyPct"],
            "holdoutMae": holdout["holdoutMae"],
            "holdoutRmse": holdout["holdoutRmse"],
            "metricsUpdatedAt": datetime.now(timezone.utc).isoformat(),
        }
        meta_path = os.path.join(base, "training_meta.json")
        with open(meta_path, "w", encoding="utf-8") as f:
            json.dump(meta_update, f, indent=2)

    db = init_firebase() if upload else None
    business_metrics: dict[str, dict[str, Any]] = {}

    auth_targets: set[str] = set()
    if business_ids:
        for bid in business_ids:
            auth_targets.add(_resolve_auth_uid(bid))
    elif db is not None:
        combos: set[str] = set()
        for doc in db.collection("sales_logs").stream():
            d = doc.to_dict() or {}
            bid = d.get("businessId")
            if bid:
                combos.add(_resolve_auth_uid(str(bid)))
        auth_targets = combos

    if db is not None:
        for auth_uid in sorted(auth_targets):
            backtest = evaluate_business_backtest(db, auth_uid, model)
            if backtest:
                business_metrics[auth_uid] = backtest
            elif holdout:
                business_metrics[auth_uid] = {
                    "accuracyPct": holdout["holdoutAccuracyPct"],
                    "mae": holdout["holdoutMae"],
                    "sampleCount": holdout["holdoutSamples"],
                    "source": "model_holdout",
                }

        if upload:
            upload_metrics(
                db,
                global_metrics=holdout,
                business_metrics=business_metrics,
                model_version=model_version,
            )

    return {
        "holdout": holdout,
        "businesses": business_metrics,
        "modelVersion": model_version,
    }
