#!/usr/bin/env python3
"""Adapt an external Kaggle CSV into the same schema as export_sales_logs output."""
from __future__ import annotations

import os
import sys
from datetime import datetime

import pandas as pd

from env_util import load_dotenv_from_ml_model
from business_catalog import (
    DONUT_FACTORY_BUSINESS_ID,
    map_legacy_item_to_cookie,
    series_id_for,
)
from training_data_sanitize import sanitize_combined_training_data

# --- User: align these with your Kaggle CSV column names ---
KAGGLE_DATE_COLUMN = "date"
KAGGLE_ITEM_COLUMN = "article"
KAGGLE_QUANTITY_COLUMN = "Quantity"
# Align with Firestore `sales_logs.businessId` for merged bootstrap history (see export_sales_logs / Vertex CSV).
KAGGLE_BUSINESS_ID = DONUT_FACTORY_BUSINESS_ID
KAGGLE_BUSINESS_NAME = "Donut Factory"


def _parse_date_series(raw: pd.Series) -> pd.Series:
    """Best-effort parse to timezone-naive dates."""
    return pd.to_datetime(raw, errors="coerce").dt.normalize()


def main() -> None:
    load_dotenv_from_ml_model()

    root = os.path.dirname(__file__)
    raw_path = os.path.join(root, "data", "kaggle_raw.csv")
    if not os.path.isfile(raw_path):
        raise SystemExit(
            f"Place your Kaggle file at: {raw_path}\n"
            f"Or download the expected dataset with: python fetch_kaggle_bootstrap.py\n"
            f"(see ml_model/README.md — French bakery daily sales on Kaggle)"
        )

    print(f"[adapt_kaggle_dataset] Reading {raw_path} ...")
    df = pd.read_csv(raw_path)
    for col in (KAGGLE_DATE_COLUMN, KAGGLE_ITEM_COLUMN, KAGGLE_QUANTITY_COLUMN):
        if col not in df.columns:
            raise SystemExit(f"Column '{col}' not found. Available: {list(df.columns)}")

    df["_dt"] = _parse_date_series(df[KAGGLE_DATE_COLUMN])
    df = df[df["_dt"].notna()]
    df["timestamp"] = df["_dt"].dt.strftime("%Y-%m-%d")
    df["day_of_week"] = df["_dt"].dt.dayofweek  # Monday=0 — convert to Sun=0
    df["day_of_week"] = (df["day_of_week"] + 1) % 7
    df["month"] = df["_dt"].dt.month

    df["business_id"] = KAGGLE_BUSINESS_ID
    df["item_name"] = df[KAGGLE_ITEM_COLUMN].astype(str).map(map_legacy_item_to_cookie)
    df["natural_demand"] = pd.to_numeric(df[KAGGLE_QUANTITY_COLUMN], errors="coerce").fillna(0)
    df["is_special_day"] = 0
    df["is_ramadan"] = 0
    df["is_weekend"] = df["day_of_week"].isin([5, 6]).astype(int)
    df["produced_quantity"] = 0
    df["truly_wasted"] = 0
    df["discount_pct"] = 0
    df["series_id"] = df.apply(
        lambda r: series_id_for(str(r["business_id"]), str(r["item_name"])),
        axis=1,
    )
    # Collapse multiple Kaggle articles mapped to the same cookie on the same day
    group_cols = [
        "timestamp",
        "business_id",
        "item_name",
        "day_of_week",
        "month",
        "is_special_day",
        "is_ramadan",
        "is_weekend",
    ]
    df = (
        df.groupby(group_cols, as_index=False)
        .agg(
            natural_demand=("natural_demand", "sum"),
            truly_wasted=("truly_wasted", "sum"),
            produced_quantity=("produced_quantity", "sum"),
            discount_pct=("discount_pct", "mean"),
        )
    )
    df["series_id"] = df.apply(
        lambda r: series_id_for(str(r["business_id"]), str(r["item_name"])),
        axis=1,
    )

    out_cols = [
        "timestamp",
        "natural_demand",
        "series_id",
        "business_id",
        "item_name",
        "day_of_week",
        "month",
        "is_special_day",
        "is_ramadan",
        "is_weekend",
        "truly_wasted",
        "produced_quantity",
        "discount_pct",
    ]
    adapted = df[out_cols].copy()

    data_dir = os.path.join(root, "data")
    os.makedirs(data_dir, exist_ok=True)
    adapted_path = os.path.join(data_dir, "kaggle_adapted.csv")
    adapted.to_csv(adapted_path, index=False)
    print(f"[adapt_kaggle_dataset] Wrote {len(adapted)} rows -> {adapted_path}")

    formatted_path = os.path.join(data_dir, "sales_logs_formatted.csv")
    combined_path = os.path.join(data_dir, "combined_training_data.csv")

    if os.path.isfile(formatted_path):
        print(f"[adapt_kaggle_dataset] Merging with {formatted_path} ...")
        other = pd.read_csv(formatted_path)
        if "series_id" not in other.columns:
            other["series_id"] = (
                other["business_id"].astype(str) + "__" + other["item_name"].astype(str).str.lower()
            )
        merged = pd.concat([other, adapted], ignore_index=True)
        merged = sanitize_combined_training_data(merged)
        merged.to_csv(combined_path, index=False)
        print(
            f"[adapt_kaggle_dataset] Combined rows={len(merged)} businesses="
            f"{merged['business_id'].nunique()} -> {combined_path}"
        )
    else:
        adapted = sanitize_combined_training_data(adapted)
        adapted.to_csv(combined_path, index=False)
        print(
            f"[adapt_kaggle_dataset] No sales_logs_formatted.csv yet; wrote combined -> {combined_path}"
        )


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
