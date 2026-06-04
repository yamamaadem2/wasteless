"""Normalize combined training CSV for demand forecasting (XGBoost / export)."""
from __future__ import annotations

import pandas as pd


def sanitize_combined_training_data(df: pd.DataFrame) -> pd.DataFrame:
    """
    - One row per (series_id, timestamp).
    - Per-series target must vary over time (constant series dropped).
    - Non-negative target for training stability.
    """
    df = df.copy()
    if "natural_demand" not in df.columns and "target" in df.columns:
        df = df.rename(columns={"target": "natural_demand"})
    if "series_id" not in df.columns:
        df["series_id"] = (
            df["business_id"].astype(str) + "__" + df["item_name"].astype(str).str.lower()
        )

    df["natural_demand"] = pd.to_numeric(df["natural_demand"], errors="coerce")
    df = df[df["natural_demand"].notna() & (df["natural_demand"] >= 0)]

    # Aggregate duplicate Firestore / merge rows: one row per series per calendar day
    agg = df.groupby(["series_id", "timestamp"], as_index=False).agg(
        {
            "natural_demand": "sum",
            "business_id": "first",
            "item_name": "first",
            "day_of_week": "first",
            "month": "first",
            "is_special_day": "max",
            "is_ramadan": "max",
            "is_weekend": "first",
            "truly_wasted": "sum",
            "produced_quantity": "sum",
            "discount_pct": "mean",
        }
    )

    # Drop series where target never changes
    nuniq = agg.groupby("series_id")["natural_demand"].transform("nunique")
    agg = agg[nuniq > 1]

    return agg
