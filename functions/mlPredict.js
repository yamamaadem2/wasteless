/**
 * Lazy-loaded XGBoost WASM model for Cloud Functions inference.
 */
const fs = require('fs');
const path = require('path');

const MODEL_PATH = path.join(__dirname, 'models', 'demand_xgb.ubj');
const META_PATH = path.join(__dirname, 'models', 'training_meta.json');

let loadPromise = null;
let booster = null;
let modelVersion = 'xgboost-v1';

async function ensureModel() {
  if (booster) return booster;
  if (!loadPromise) {
    loadPromise = (async () => {
      if (!fs.existsSync(MODEL_PATH)) {
        throw new Error(
          `Model not found: ${MODEL_PATH}. Run scripts/sync_ml_for_cloud.sh after train_xgboost.py`,
        );
      }
      if (fs.existsSync(META_PATH)) {
        const meta = JSON.parse(fs.readFileSync(META_PATH, 'utf8'));
        modelVersion = meta.modelVersion || modelVersion;
      }
      const { loadXGB, Booster } = await import('@wlearn/xgboost');
      await loadXGB();
      const buf = fs.readFileSync(MODEL_PATH);
      booster = Booster.loadModel(new Uint8Array(buf));
      return booster;
    })();
  }
  return loadPromise;
}

/**
 * @param {number[]} featureRow length FEATURE_COLUMNS
 * @returns {Promise<number>}
 */
async function predictDemand(featureRow) {
  const bst = await ensureModel();
  const { DMatrix } = await import('@wlearn/xgboost');
  const dmat = new DMatrix([featureRow]);
  try {
    const out = bst.predict(dmat);
    return Number(out[0]) || 0;
  } finally {
    dmat.dispose();
  }
}

function getModelVersion() {
  return modelVersion;
}

module.exports = { predictDemand, getModelVersion, MODEL_PATH };
