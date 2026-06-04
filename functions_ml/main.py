"""Scheduled Cloud Function: daily ML predictions → Firestore ml_predictions."""
from __future__ import annotations

import os
import sys

from firebase_functions import logger, options, scheduler_fn

# Deployed bundle lives in functions_ml/ (synced from ml_model via scripts/sync_ml_for_functions.sh)
_HERE = os.path.dirname(os.path.abspath(__file__))
if _HERE not in sys.path:
    sys.path.insert(0, _HERE)


@scheduler_fn.on_schedule(
    schedule="0 6 * * *",
    timezone="Asia/Amman",
    region="us-central1",
    memory=options.MemoryOption.GB_2,
    timeout_sec=540,
)
def fetchDailyPredictions(event: scheduler_fn.ScheduledEvent) -> None:
    """
    Runs after aggregateDailySales (23:55 Amman).
    Uses bundled XGBoost model + latest sales_logs.
    """
    from predict_core import run_daily_predictions

    try:
        summary = run_daily_predictions(models_dir=os.path.join(_HERE, "models"))
        logger.info(
            f"[fetchDailyPredictions] Done written={summary['written']} "
            f"failures={summary['failures']} items={summary['items']}"
        )
    except Exception as exc:
        logger.error("[fetchDailyPredictions] Fatal", error=str(exc))
        raise
