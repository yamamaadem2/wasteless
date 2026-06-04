#!/usr/bin/env python3
"""Export Firestore `sales_logs` to CSV for local ML training."""
from __future__ import annotations

import os
import sys
from datetime import date

import firebase_admin
import pandas as pd
from firebase_admin import credentials, firestore

from env_util import load_dotenv_from_ml_model, require_env


import numpy as np


def _js_dow_from_ymd(ymd: str) -> float:
    """Match functions/timeUtils.js dayOfWeekFromYmd: 0=Sun .. 6=Sat (calendar date)."""
    try:
        parts = str(ymd).strip().split("-")
        if len(parts) != 3:
            return np.nan
        y, m, d = int(parts[0]), int(parts[1]), int(parts[2])
        dt = date(y, m, d)
        return float((dt.weekday() + 1) % 7)
    except (ValueError, TypeError):
        return np.nan


def main() -> None:
    load_dotenv_from_ml_model()
    cfg = require_env("FIREBASE_CREDENTIALS_PATH", "GOOGLE_CLOUD_PROJECT")

    cred_path = cfg["FIREBASE_CREDENTIALS_PATH"]
    if not os.path.isfile(cred_path):
        raise SystemExit(f"Credential file not found: {cred_path}")

    print(f"[export_sales_logs] Using credentials: {cred_path}")
    print(f"[export_sales_logs] Project: {cfg['GOOGLE_CLOUD_PROJECT']}")

    if not firebase_admin._apps:
        firebase_admin.initialize_app(
            credentials.Certificate(cred_path),
            {"projectId": cfg["GOOGLE_CLOUD_PROJECT"]},
        )

    db = firestore.client()
    print("[export_sales_logs] Reading collection 'sales_logs'...")

    docs = db.collection("sales_logs").stream()
    rows = []
    for doc in docs:
        d = doc.to_dict() or {}
        d["_id"] = doc.id
        rows.append(d)

    print(f"[export_sales_logs] Retrieved {len(rows)} raw documents.")

    if not rows:
        raise SystemExit("No sales_logs documents found. Run Cloud Functions aggregation first.")

    df = pd.DataFrame(rows)
    initial_n = len(df)

    if "naturalDemand" in df.columns:
        df = df[df["naturalDemand"].notna() & (df["naturalDemand"] >= 0)]
    dropped_natural = initial_n - len(df)

    if "date" in df.columns:
        df = df[df["date"].notna() & (df["date"].astype(str).str.len() > 0)]
    dropped_date = initial_n - dropped_natural - len(df)

    df["isSpecialDay"] = df["isSpecialDay"].fillna(False)
    df["specialDayName"] = df["specialDayName"].fillna("")
    df["trulyWasted"] = df["trulyWasted"].fillna(0)
    df["producedQuantity"] = df["producedQuantity"].fillna(0)
    if "discountPercentage" not in df.columns:
        df["discountPercentage"] = 0.0
    df["discountPercentage"] = pd.to_numeric(df["discountPercentage"], errors="coerce").fillna(0.0)

    df["dayOfWeek"] = pd.to_numeric(df["dayOfWeek"], errors="coerce")
    df["month"] = pd.to_numeric(df["month"], errors="coerce")
    date_str = df["date"].astype(str)
    derived_dow = date_str.map(lambda s: _js_dow_from_ymd(s))
    derived_month = pd.to_numeric(date_str.str.split("-").str[1], errors="coerce")
    df["dayOfWeek"] = df["dayOfWeek"].fillna(derived_dow)
    df["month"] = df["month"].fillna(derived_month)

    before_coerce = len(df)
    df = df[df["dayOfWeek"].notna() & df["month"].notna()]
    dropped_calendar = before_coerce - len(df)

    df["businessId"] = df["businessId"].fillna("").astype(str)
    df["itemName"] = df["itemName"].fillna("").astype(str)
    before_ids = len(df)
    df = df[(df["businessId"].str.len() > 0) & (df["itemName"].str.len() > 0)]
    dropped_ids = before_ids - len(df)

    dow_int = df["dayOfWeek"].astype(int)
    bid = df["businessId"].astype(str)
    iname = df["itemName"].astype(str).str.lower()
    df_out = pd.DataFrame(
        {
            "timestamp": df["date"].astype(str),
            "natural_demand": df["naturalDemand"].astype(float),
            "series_id": bid + "__" + iname,
            "business_id": df["businessId"],
            "item_name": df["itemName"],
            "day_of_week": dow_int,
            "month": df["month"].astype(int),
            "is_special_day": df["isSpecialDay"].astype(int),
            "is_ramadan": df["specialDayName"]
            .fillna("")
            .astype(str)
            .str.lower()
            .str.contains("ramadan")
            .astype(int),
            "is_weekend": dow_int.isin([5, 6]).astype(int),
            "truly_wasted": df["trulyWasted"].astype(float),
            "produced_quantity": df["producedQuantity"].astype(float),
            "discount_pct": df["discountPercentage"].astype(float),
        }
    )

    out_dir = os.path.join(os.path.dirname(__file__), "data")
    os.makedirs(out_dir, exist_ok=True)
    out_path = os.path.join(out_dir, "sales_logs_formatted.csv")
    df_out.to_csv(out_path, index=False)

    print(f"[export_sales_logs] Wrote {len(df_out)} rows -> {out_path}")
    print(
        f"[export_sales_logs] Summary: total_rows={len(df_out)} unique_businesses="
        f"{df_out['business_id'].nunique()} unique_items={df_out['item_name'].nunique()}"
    )
    print(
        f"[export_sales_logs] Date range: {df_out['timestamp'].min()} .. {df_out['timestamp'].max()}"
    )
    print(
        f"[export_sales_logs] Rows dropped: invalid naturalDemand={dropped_natural}, invalid date={dropped_date}, "
        f"calendar_fill_failed={dropped_calendar}, missing business/item={dropped_ids}"
    )


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
