# ML pipeline (local XGBoost)

Trains a **demand forecasting model on your laptop** and writes predictions to Firestore for the Flutter app. See **[ML_GUIDE.md](ML_GUIDE.md)** for a full shareable guide (plain English + technical), or **[LOCAL_ML.md](LOCAL_ML.md)** for a short command reference.

## Quick start

```bash
cd ml_model
python3 -m venv .venv && source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env   # set FIREBASE_CREDENTIALS_PATH, GOOGLE_CLOUD_PROJECT

python export_sales_logs.py
python adapt_kaggle_dataset.py   # optional Kaggle merge
python train_xgboost.py
python predict_to_firestore.py
```

## Scripts

| Script | Purpose |
|--------|---------|
| `export_sales_logs.py` | Firestore `sales_logs` → CSV |
| `adapt_kaggle_dataset.py` | Kaggle bootstrap → `combined_training_data.csv` |
| `fetch_kaggle_bootstrap.py` | Download Kaggle CSV |
| `train_xgboost.py` | Train model → `models/demand_xgb.json` |
| `predict_to_firestore.py` | Tomorrow's predictions → `ml_predictions` |
| `upload_to_firestore.py` | Seed synthetic demo data (optional) |

## Environment

| Variable | Required |
|----------|----------|
| `FIREBASE_CREDENTIALS_PATH` | Yes |
| `GOOGLE_CLOUD_PROJECT` | Yes |

## Production notes

- **`aggregateDailySales`** (Cloud Function) still fills `sales_logs` nightly.
- **`fetchDailyPredictions`** (Node Cloud Function) runs daily at 6:00 AM Amman; redeploy after `train_xgboost.py` to refresh the bundled model.
- **Manual:** `predict_to_firestore.py` uses the same `predict_core.py` logic.
- **`checkRetrainingQueue`** flags businesses with 30+ days of logs; re-run train + predict when ready.
