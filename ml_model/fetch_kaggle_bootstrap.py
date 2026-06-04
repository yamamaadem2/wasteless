#!/usr/bin/env python3
"""Download the Kaggle bootstrap CSV expected by adapt_kaggle_dataset.py.

Dataset: matthieugimbert/french-bakery-daily-sales (file: Bakery sales.csv)
Columns: date, article, Quantity, ...

Requires Kaggle API credentials (~/.kaggle/kaggle.json from Kaggle account → API → Create New Token).
"""
from __future__ import annotations

import os
import shutil
import sys

import pandas as pd

from env_util import load_dotenv_from_ml_model

DATASET_SLUG = "matthieugimbert/french-bakery-daily-sales"
OUTPUT_NAME = "kaggle_raw.csv"


def _csv_matches_schema(path: str) -> bool:
    df = pd.read_csv(path, nrows=5)
    cols = {c.strip().lower(): c for c in df.columns}
    has_date = "date" in cols
    has_article = "article" in cols
    has_qty = any(c.strip().lower() == "quantity" for c in df.columns)
    return has_date and has_article and has_qty


def main() -> None:
    load_dotenv_from_ml_model()

    root = os.path.dirname(__file__)
    data_dir = os.path.join(root, "data")
    out_path = os.path.join(data_dir, OUTPUT_NAME)
    staging = os.path.join(data_dir, ".kaggle_staging")

    try:
        from kaggle.api.kaggle_api_extended import KaggleApi
    except ImportError:
        raise SystemExit("Install the Kaggle client: pip install kaggle")

    if os.path.isdir(staging):
        shutil.rmtree(staging)
    os.makedirs(staging, exist_ok=True)

    print(f"[fetch_kaggle_bootstrap] Downloading {DATASET_SLUG} ...")
    api = KaggleApi()
    api.authenticate()
    api.dataset_download_files(DATASET_SLUG, path=staging, unzip=True, quiet=False)

    candidates: list[str] = []
    for walk_root, _, files in os.walk(staging):
        for name in files:
            if not name.lower().endswith(".csv"):
                continue
            full = os.path.join(walk_root, name)
            if os.path.basename(full) == OUTPUT_NAME:
                continue
            candidates.append(full)

    chosen: str | None = None
    for path in sorted(candidates):
        try:
            if _csv_matches_schema(path):
                chosen = path
                break
        except Exception:
            continue

    if not chosen:
        raise SystemExit(
            f"[fetch_kaggle_bootstrap] No CSV with columns date, article, Quantity under {staging}. "
            f"Found files: {candidates}"
        )

    os.makedirs(data_dir, exist_ok=True)
    shutil.copy2(chosen, out_path)
    shutil.rmtree(staging)

    print(f"[fetch_kaggle_bootstrap] Wrote {out_path} (from {os.path.basename(chosen)})")
    print("[fetch_kaggle_bootstrap] Next: python adapt_kaggle_dataset.py")


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
