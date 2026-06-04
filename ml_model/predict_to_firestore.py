#!/usr/bin/env python3
"""Run XGBoost inference and write tomorrow's predictions to Firestore."""
from __future__ import annotations

import argparse
import sys

from business_catalog import (
    CRUMB_BUSINESS_ID,
    CRUMB_LEGACY_BUSINESS_ID,
    CRUMBLE_BUSINESS_ID,
    DONUT_FACTORY_BUSINESS_ID,
    DONUT_FACTORY_LEGACY_BUSINESS_ID,
)
from env_util import load_dotenv_from_ml_model, require_env
from evaluation_core import evaluate_and_upload
from predict_core import run_daily_predictions

_PROFILE_BUSINESS_IDS: dict[str, list[str]] = {
    "crumble": [CRUMBLE_BUSINESS_ID],
    "crumb": [CRUMB_BUSINESS_ID, CRUMB_LEGACY_BUSINESS_ID],
    "donut-factory": [DONUT_FACTORY_BUSINESS_ID, DONUT_FACTORY_LEGACY_BUSINESS_ID],
}


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--business",
        choices=["all", *sorted(_PROFILE_BUSINESS_IDS.keys())],
        default="all",
        help="Limit to one test business (default: all sales_logs)",
    )
    args = parser.parse_args()

    load_dotenv_from_ml_model()
    require_env("FIREBASE_CREDENTIALS_PATH", "GOOGLE_CLOUD_PROJECT")

    business_ids = None if args.business == "all" else _PROFILE_BUSINESS_IDS[args.business]
    business_metrics: dict[str, dict] | None = None
    holdout_metrics: dict | None = None
    try:
        summary = evaluate_and_upload(business_ids=business_ids, upload=True)
        business_metrics = summary.get("businesses")
        holdout_metrics = summary.get("holdout")
    except Exception as exc:
        print(f"[predict] accuracy metrics skipped: {exc}", file=sys.stderr)
    run_daily_predictions(
        business_ids=business_ids,
        business_metrics=business_metrics,
        holdout_metrics=holdout_metrics,
    )


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
