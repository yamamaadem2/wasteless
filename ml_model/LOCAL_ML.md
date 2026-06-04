# Local ML pipeline (XGBoost)

This replaces the Vertex AI Tabular Workflow path for the grad project: **train on your laptop**, **predict into Firestore**, **Flutter reads `ml_predictions`** — no 40-step GCP pipeline or online endpoint.

## End-to-end flow

```text
┌──────────────────────────────────────────────────────────────────────────┐
│ 1. APP (daily)                                                            │
│    Businesses list surplus → orders/donations                             │
└───────────────────────────────┬──────────────────────────────────────────┘
                                ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 2. CLOUD (automatic) — Firebase Function `aggregateDailySales`           │
│    Every night ~23:55 Amman → one row per item/day in `sales_logs`       │
└───────────────────────────────┬──────────────────────────────────────────┘
                                ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 3. YOUR LAPTOP — data prep (run when you train or before demo)           │
│    export_sales_logs.py  → data/sales_logs_formatted.csv                 │
│    adapt_kaggle_dataset.py → data/combined_training_data.csv (optional)  │
└───────────────────────────────┬──────────────────────────────────────────┘
                                ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 4. YOUR LAPTOP — train (minutes)                                        │
│    train_xgboost.py → models/demand_xgb.json + models/training_meta.json │
└───────────────────────────────┬──────────────────────────────────────────┘
                                ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 5. CLOUD — predict (automatic)                                          │
│    fetchDailyPredictions @ 6:00 AM Amman (Node Cloud Function)          │
│    Or locally: predict_to_firestore.py                                  │
└───────────────────────────────┬──────────────────────────────────────────┘
                                ▼
┌──────────────────────────────────────────────────────────────────────────┐
│ 6. APP                                                                    │
│    ml_predictions_screen.dart listens to Firestore                       │
└──────────────────────────────────────────────────────────────────────────┘
```

**“Locally”** = steps 3–5 run in `ml_model/` on your Mac (Python venv), not on Vertex training VMs.

## What the model learns

- **Target:** `natural_demand` (units sold that day).
- **Key:** `series_id` = `{businessId}__{itemNameLower}` (one time series per product).
- **Features:** calendar (day of week, month, weekend, special/Ramadan), latest waste/production/discount, and **history** (lag 1, lag 7, 7-day rolling mean of demand).

Algorithm: **XGBoost regressor** (supervised ML — not a simple average rule).

## Commands (in order)

```bash
cd ml_model
source .venv/bin/activate
pip install -r requirements.txt

# Optional: Kaggle bootstrap
python fetch_kaggle_bootstrap.py

# Data
python export_sales_logs.py
python adapt_kaggle_dataset.py

# Train (~5–15 min on laptop)
python train_xgboost.py

# Predict for tomorrow → Firestore (run daily or before demo)
python predict_to_firestore.py
```

## Environment (`ml_model/.env`)

| Variable | Required for |
|----------|----------------|
| `FIREBASE_CREDENTIALS_PATH` | export, predict |
| `GOOGLE_CLOUD_PROJECT` | export, predict |

You do **not** need `VERTEX_*`, `GCS_BUCKET_NAME`, or Dataflow for this path.

## Daily predictions (Cloud)

Scheduled function **`fetchDailyPredictions`** (Node, same as `aggregateDailySales`) runs at **6:00 AM Asia/Amman**, after `aggregateDailySales` (23:55).

```bash
# Deploy (syncs UBJ model from ml_model/ automatically)
firebase deploy --only functions:fetchDailyPredictions

# Logs
firebase functions:log --only fetchDailyPredictions
```

After retraining, redeploy so the bundled model updates:

```bash
python train_xgboost.py
firebase deploy --only functions:fetchDailyPredictions
```

**Manual / demo:** `python predict_to_firestore.py` (same logic as the Cloud Function).

## Retraining

When `checkRetrainingQueue` flags `ml_retraining_jobs` as `ready_to_retrain`:

```bash
python export_sales_logs.py
python adapt_kaggle_dataset.py
python train_xgboost.py
python predict_to_firestore.py
```

Mark the job `completed` in Firestore when done.

## For your report

- **Data:** Firestore `sales_logs` (+ optional Kaggle merge).
- **Model:** XGBoost with temporal lags; holdout MAE/RMSE and **accuracy %** printed by `train_xgboost.py`.
- **Accuracy:** `python evaluate_predictions.py` → writes `ml_model_metrics` (shown in app).
- **Serving:** Batch inference script → `ml_predictions`.
- **Future work:** Vertex Tabular Workflow if you need managed scale (removed from this repo for now).
