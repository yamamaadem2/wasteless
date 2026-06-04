#!/usr/bin/env python3
"""Remap Donut Factory (0b0tEOKHiLflyEXk1eLFgpPwj2q1) sales_logs CSV rows to three cookie SKUs."""
from __future__ import annotations

import os

import pandas as pd

from business_catalog import (
    DONUT_FACTORY_BUSINESS_ID,
    map_legacy_item_to_cookie,
    series_id_for,
)
from training_data_sanitize import sanitize_combined_training_data

ROOT = os.path.dirname(__file__)
FORMATTED = os.path.join(ROOT, "data", "sales_logs_formatted.csv")
COMBINED = os.path.join(ROOT, "data", "combined_training_data.csv")

GROUP_SUM = {
    "natural_demand": "sum",
    "truly_wasted": "sum",
    "produced_quantity": "sum",
    "discount_pct": "mean",
}


def _remap_frame(df: pd.DataFrame, business_col: str = "business_id") -> pd.DataFrame:
    mask = df[business_col].astype(str) == DONUT_FACTORY_BUSINESS_ID
    if not mask.any():
        return df

    other = df[~mask].copy()
    part = df[mask].copy()
    part["item_name"] = part["item_name"].map(map_legacy_item_to_cookie)
    part["series_id"] = part.apply(
        lambda r: series_id_for(DONUT_FACTORY_BUSINESS_ID, str(r["item_name"])),
        axis=1,
    )

    group_cols = [
        c
        for c in [
            "timestamp",
            "business_id",
            "item_name",
            "day_of_week",
            "month",
            "is_special_day",
            "is_ramadan",
            "is_weekend",
        ]
        if c in part.columns
    ]
    agg = {k: v for k, v in GROUP_SUM.items() if k in part.columns}
    part = part.groupby(group_cols, as_index=False).agg(agg)
    part["series_id"] = part.apply(
        lambda r: series_id_for(DONUT_FACTORY_BUSINESS_ID, str(r["item_name"])),
        axis=1,
    )

    out = pd.concat([other, part], ignore_index=True)
    return out


def main() -> None:
    if os.path.isfile(FORMATTED):
        fmt = pd.read_csv(FORMATTED)
        before = len(fmt[fmt["business_id"] == DONUT_FACTORY_BUSINESS_ID])
        fmt = _remap_frame(fmt)
        after_items = (
            fmt[fmt["business_id"] == DONUT_FACTORY_BUSINESS_ID]["item_name"].nunique()
        )
        fmt.to_csv(FORMATTED, index=False)
        print(f"[patch] {FORMATTED}: {before} rows -> item_names={after_items}")

    if os.path.isfile(COMBINED):
        comb = pd.read_csv(COMBINED)
        comb = _remap_frame(comb)
        comb = sanitize_combined_training_data(comb)
        comb.to_csv(COMBINED, index=False)
        sub = comb[comb["business_id"] == DONUT_FACTORY_BUSINESS_ID]
        print(
            f"[patch] {COMBINED}: rows={len(sub)} "
            f"items={sorted(sub['item_name'].unique().tolist())}"
        )


if __name__ == "__main__":
    main()
