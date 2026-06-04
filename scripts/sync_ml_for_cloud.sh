#!/usr/bin/env bash
# Copy ML model artifacts for Node Cloud Function (fetchDailyPredictions).
set -euo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ML="$ROOT/ml_model"
DEST="$ROOT/functions/models"

mkdir -p "$DEST"

# UBJ for @wlearn/xgboost in Node (generate from JSON if missing)
if [[ ! -f "$ML/models/demand_xgb.ubj" ]]; then
  echo "[sync_ml_for_cloud] Generating demand_xgb.ubj from JSON ..."
  (cd "$ML" && python3 -c "
import xgboost as xgb
m = xgb.XGBRegressor()
m.load_model('models/demand_xgb.json')
m.get_booster().save_model('models/demand_xgb.ubj')
")
fi

cp "$ML/models/demand_xgb.ubj" "$DEST/"
cp "$ML/models/training_meta.json" "$DEST/"

# Also sync Python bundle if functions_ml is used
if [[ -d "$ROOT/functions_ml" ]]; then
  mkdir -p "$ROOT/functions_ml/models"
  cp "$ML/ml_features.py" "$ROOT/functions_ml/"
  cp "$ML/predict_core.py" "$ROOT/functions_ml/"
  cp "$ML/models/"*.json "$ROOT/functions_ml/models/"
fi

echo "[sync_ml_for_cloud] Updated $DEST"
