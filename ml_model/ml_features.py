"""Feature engineering shared by train_xgboost.py and predict_to_firestore.py."""
from __future__ import annotations

from datetime import date, timedelta
from typing import Any

import numpy as np
import pandas as pd

TARGET_COLUMN = "natural_demand"
TIME_COLUMN = "timestamp"
SERIES_COLUMN = "series_id"

# Order must match training; persisted in models/training_meta.json
FEATURE_COLUMNS: list[str] = [
    "day_of_week",
    "month",
    "is_special_day",
    "is_ramadan",
    "is_weekend",
    "truly_wasted",
    "produced_quantity",
    "discount_pct",
    "lag_1",
    "lag_7",
    "rolling_mean_7",
]


def series_id(business_id: str, item_name: str) -> str:
    return f"{business_id}__{str(item_name or '').lower()}"


def day_of_week_from_ymd(ymd: str) -> int:
    """Match functions/timeUtils.js: 0=Sun .. 6=Sat."""
    y, m, d = (int(x) for x in ymd.split("-"))
    return (date(y, m, d).weekday() + 1) % 7


def add_history_features(df: pd.DataFrame) -> pd.DataFrame:
    """Per-series lags and rolling mean (sorted by time)."""
    out = df.sort_values([SERIES_COLUMN, TIME_COLUMN]).copy()
    g = out.groupby(SERIES_COLUMN, group_keys=False)
    out["lag_1"] = g[TARGET_COLUMN].shift(1)
    out["lag_7"] = g[TARGET_COLUMN].shift(7)
    out["rolling_mean_7"] = g[TARGET_COLUMN].transform(
        lambda s: s.shift(1).rolling(7, min_periods=1).mean()
    )
    return out


def build_training_frame(df: pd.DataFrame) -> pd.DataFrame:
    """Sanitized CSV → model-ready rows (drops rows without lags)."""
    frame = add_history_features(df)
    frame = frame.dropna(subset=FEATURE_COLUMNS + [TARGET_COLUMN])
    return frame


def features_for_tomorrow(
    *,
    tomorrow_ymd: str,
    is_special_day: int,
    is_ramadan: int,
    truly_wasted: float,
    produced_quantity: float,
    discount_pct: float,
    history_demands: list[tuple[str, float]],
) -> dict[str, float]:
    """
    Build one feature row for inference.
    history_demands: (date YYYY-MM-DD, natural_demand) sorted oldest→newest.
    """
    dow = day_of_week_from_ymd(tomorrow_ymd)
    month = int(tomorrow_ymd.split("-")[1])
    is_weekend = 1 if dow in (5, 6) else 0

    demands = [float(d) for _, d in history_demands if d is not None]
    lag_1 = demands[-1] if demands else 0.0
    lag_7 = demands[-7] if len(demands) >= 7 else (demands[0] if demands else 0.0)
    rolling_mean_7 = float(np.mean(demands[-7:])) if demands else 0.0

    return {
        "day_of_week": float(dow),
        "month": float(month),
        "is_special_day": float(is_special_day),
        "is_ramadan": float(is_ramadan),
        "is_weekend": float(is_weekend),
        "truly_wasted": float(truly_wasted),
        "produced_quantity": float(produced_quantity),
        "discount_pct": float(discount_pct),
        "lag_1": lag_1,
        "lag_7": lag_7,
        "rolling_mean_7": rolling_mean_7,
    }


def feature_vector(features: dict[str, float]) -> np.ndarray:
    return np.array([[features[c] for c in FEATURE_COLUMNS]], dtype=np.float32)
