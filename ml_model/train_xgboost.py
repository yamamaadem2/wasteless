#!/usr/bin/env python3
"""Train an XGBoost demand model on combined_training_data.csv (local, minutes)."""
from __future__ import annotations

import json
import os
import sys
from datetime import datetime, timezone

import numpy as np
import pandas as pd
import xgboost as xgb
from sklearn.metrics import mean_absolute_error, mean_squared_error

from ml_features import (
    FEATURE_COLUMNS,
    TARGET_COLUMN,
    TIME_COLUMN,
    build_training_frame,
)
from evaluation_core import forecast_accuracy_percent
from training_data_sanitize import sanitize_combined_training_data

MODEL_DIR = os.path.join(os.path.dirname(__file__), "models")
MODEL_PATH = os.path.join(MODEL_DIR, "demand_xgb.json")
UBJ_PATH = os.path.join(MODEL_DIR, "demand_xgb.ubj")
META_PATH = os.path.join(MODEL_DIR, "training_meta.json")
DATA_PATH = os.path.join(os.path.dirname(__file__), "data", "combined_training_data.csv")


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


def main() -> None:
    if not os.path.isfile(DATA_PATH):
        raise SystemExit(
            f"[train_xgboost] Missing {DATA_PATH}\n"
            "  Run: python export_sales_logs.py && python adapt_kaggle_dataset.py"
        )

    print(f"[train_xgboost] Loading {DATA_PATH} ...")
    raw = pd.read_csv(DATA_PATH)
    clean = sanitize_combined_training_data(raw)
    frame = build_training_frame(clean)
    if len(frame) < 100:
        raise SystemExit(
            f"[train_xgboost] Too few training rows after feature engineering ({len(frame)}). "
            "Need more history or use Kaggle bootstrap."
        )

    train_df, test_df = _time_holdout_split(frame)
    X_train = train_df[FEATURE_COLUMNS].astype(np.float32)
    y_train = train_df[TARGET_COLUMN].astype(np.float32)
    X_test = test_df[FEATURE_COLUMNS].astype(np.float32)
    y_test = test_df[TARGET_COLUMN].astype(np.float32)

    print(f"[train_xgboost] rows train={len(train_df)} test={len(test_df)} series={frame['series_id'].nunique()}")

    model = xgb.XGBRegressor(
        n_estimators=200,
        max_depth=6,
        learning_rate=0.08,
        subsample=0.85,
        colsample_bytree=0.85,
        objective="reg:squarederror",
        random_state=42,
        n_jobs=-1,
    )
    model.fit(X_train, y_train, eval_set=[(X_test, y_test)], verbose=False)

    pred = model.predict(X_test)
    pred = np.clip(pred, 0, None)
    mae = float(mean_absolute_error(y_test, pred))
    rmse = float(np.sqrt(mean_squared_error(y_test, pred)))
    accuracy_pct = round(forecast_accuracy_percent(y_test, pred), 1)

    os.makedirs(MODEL_DIR, exist_ok=True)
    model.save_model(MODEL_PATH)
    model.get_booster().save_model(UBJ_PATH)

    meta = {
        "modelVersion": "xgboost-v1",
        "target": TARGET_COLUMN,
        "featureColumns": FEATURE_COLUMNS,
        "trainedAt": datetime.now(timezone.utc).isoformat(),
        "trainRows": int(len(train_df)),
        "testRows": int(len(test_df)),
        "seriesCount": int(frame["series_id"].nunique()),
        "holdoutMae": round(mae, 4),
        "holdoutRmse": round(rmse, 4),
        "holdoutAccuracyPct": accuracy_pct,
        "dataPath": DATA_PATH,
    }
    with open(META_PATH, "w", encoding="utf-8") as f:
        json.dump(meta, f, indent=2)

    print(f"[train_xgboost] Saved model → {MODEL_PATH}")
    print(f"[train_xgboost] Cloud bundle → {UBJ_PATH}")
    print(f"[train_xgboost] Metadata → {META_PATH}")
    print(f"[train_xgboost] Holdout MAE={mae:.3f} RMSE={rmse:.3f} Accuracy={accuracy_pct:.1f}%")
    print("[train_xgboost] Next: python predict_to_firestore.py")
    print("[train_xgboost] Deploy: firebase deploy --only functions:fetchDailyPredictions")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
