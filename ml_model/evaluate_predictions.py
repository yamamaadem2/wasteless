#!/usr/bin/env python3
"""Evaluate forecast accuracy and upload ml_model_metrics to Firestore."""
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

_PROFILE_BUSINESS_IDS: dict[str, list[str]] = {
    "crumble": [CRUMBLE_BUSINESS_ID],
    "crumb": [CRUMB_BUSINESS_ID, CRUMB_LEGACY_BUSINESS_ID],
    "donut-factory": [DONUT_FACTORY_BUSINESS_ID, DONUT_FACTORY_LEGACY_BUSINESS_ID],
}


def _print_summary(summary: dict) -> None:
    holdout = summary.get("holdout")
    if holdout:
        print(
            f"[evaluate] Model holdout accuracy: {holdout['holdoutAccuracyPct']:.1f}% "
            f"(MAE={holdout['holdoutMae']}, n={holdout['holdoutSamples']})"
        )
    else:
        print("[evaluate] No local training data for holdout metrics.")

    businesses = summary.get("businesses") or {}
    if not businesses:
        print("[evaluate] No per-business backtest metrics (need sales_logs in Firestore).")
        return

    for auth_uid, m in sorted(businesses.items()):
        src = m.get("source", "?")
        print(
            f"[evaluate] Business {auth_uid[:8]}… "
            f"accuracy={m.get('accuracyPct')}% "
            f"MAE={m.get('mae')} "
            f"samples={m.get('sampleCount')} "
            f"({src})"
        )


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--business",
        choices=["all", *sorted(_PROFILE_BUSINESS_IDS.keys())],
        default="all",
    )
    parser.add_argument(
        "--no-upload",
        action="store_true",
        help="Compute metrics only; do not write Firestore",
    )
    args = parser.parse_args()

    load_dotenv_from_ml_model()
    if not args.no_upload:
        require_env("FIREBASE_CREDENTIALS_PATH", "GOOGLE_CLOUD_PROJECT")

    business_ids = None if args.business == "all" else _PROFILE_BUSINESS_IDS[args.business]
    summary = evaluate_and_upload(
        business_ids=business_ids,
        upload=not args.no_upload,
    )
    _print_summary(summary)

    holdout = summary.get("holdout")
    if holdout:
        print(
            f"\n✅ Forecast accuracy (holdout): {holdout['holdoutAccuracyPct']:.1f}%"
        )


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(130)
