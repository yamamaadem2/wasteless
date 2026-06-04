const admin = require('firebase-admin');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { logger } = require('firebase-functions');
const {
  todayAmmanYmd,
  tomorrowAmmanYmd,
  addCalendarDaysYmd,
} = require('./timeUtils');
const { featuresForTomorrow, featureVector, seriesId } = require('./predictFeatures');
const { predictDemand, getModelVersion } = require('./mlPredict');

/** Align with lib/providers/business_provider.dart */
const LEGACY_BUSINESS_ID_TO_AUTH_UID = {
  crumb_bakery_001: '6U1ObXRBzkVN7QdotPFtzFr6t3s2',
  donut_factory_001: '0b0tEOKHiLflyEXk1eLFgpPwj2q1',
};

function resolveAuthUid(businessId) {
  return LEGACY_BUSINESS_ID_TO_AUTH_UID[businessId] || businessId;
}

function catalogBusinessIdQueryKeys(authUid) {
  const keys = [authUid];
  for (const [legacy, uid] of Object.entries(LEGACY_BUSINESS_ID_TO_AUTH_UID)) {
    if (uid === authUid) keys.push(legacy);
  }
  return keys;
}

async function loadCatalogItemIds(db, businessId) {
  const authUid = resolveAuthUid(businessId);
  const ids = new Set();
  for (const bid of catalogBusinessIdQueryKeys(authUid)) {
    const snap = await db
      .collection('business_catalog_items')
      .where('businessId', '==', bid)
      .get();
    snap.forEach((doc) => ids.add(doc.id));
  }
  return ids;
}

async function filterCombosByCatalog(db, combos) {
  const catalogCache = new Map();
  const filtered = [];
  for (const combo of combos) {
    const authUid = resolveAuthUid(combo.businessId);
    if (!catalogCache.has(authUid)) {
      catalogCache.set(authUid, await loadCatalogItemIds(db, authUid));
    }
    const catalogIds = catalogCache.get(authUid);
    if (catalogIds.size > 0 && !catalogIds.has(combo.itemId)) continue;
    filtered.push(combo);
  }
  return filtered;
}

function confidenceFromDays(n) {
  if (n >= 60) return 'high';
  if (n >= 30) return 'medium';
  return 'low';
}

async function resolveTomorrowSpecial(db, businessId, tomorrow) {
  let isSpecial = 0;
  let isRamadan = 0;
  const snap = await db.collection('special_days').where('country', '==', 'JO').get();
  snap.forEach((doc) => {
    const d = doc.data();
    const start = d.startDate;
    const end = d.endDate;
    if (!start || !end || !(start <= tomorrow && tomorrow <= end)) return;
    const bid = d.businessId;
    if (bid != null && bid !== '' && bid !== businessId) return;
    isSpecial = 1;
    if (String(d.name || '').toLowerCase().includes('ramadan')) isRamadan = 1;
  });
  return { isSpecial, isRamadan };
}

function ingestSalesLogCombo(out, d) {
  const bid = d.businessId;
  const iid = d.itemId;
  if (!bid || !iid) return;
  const key = `${bid}__${iid}`;
  const dt = String(d.date || '');
  const prev = out.get(key);
  if (!prev || dt > prev.date) {
    out.set(key, {
      businessId: String(bid),
      itemId: String(iid),
      itemName: String(d.itemName || ''),
      date: dt,
    });
  }
}

async function loadCombos(db, businessIds = null) {
  const out = new Map();
  if (businessIds && businessIds.length) {
    for (const bid of businessIds) {
      if (!bid) continue;
      const snap = await db.collection('sales_logs').where('businessId', '==', bid).get();
      snap.forEach((doc) => ingestSalesLogCombo(out, doc.data()));
    }
  } else {
    const snap = await db.collection('sales_logs').get();
    snap.forEach((doc) => ingestSalesLogCombo(out, doc.data()));
  }
  return [...out.values()];
}

async function pruneStalePredictions(db, businessId, validItemIds) {
  const ref = db.collection('ml_predictions').doc(businessId).collection('items');
  const snap = await ref.get();
  let removed = 0;
  const batch = db.batch();
  snap.forEach((doc) => {
    if (validItemIds.has(doc.id)) return;
    batch.delete(doc.ref);
    removed += 1;
  });
  if (removed > 0) await batch.commit();
  return removed;
}

async function runDailyPredictions(db) {
  const today = todayAmmanYmd();
  const tomorrow = tomorrowAmmanYmd();
  let combos = await loadCombos(db);
  if (!combos.length) {
    throw new Error('No sales_logs found. Run aggregateDailySales in production first.');
  }

  const rawCount = combos.length;
  combos = await filterCombosByCatalog(db, combos);
  if (rawCount !== combos.length) {
    logger.info(`[fetchDailyPredictions] catalog filter: ${rawCount} -> ${combos.length} item(s)`);
  }

  const modelVersion = getModelVersion();
  logger.info(
    `[fetchDailyPredictions] today=${today} predictFor=${tomorrow} items=${combos.length} model=${modelVersion}`,
  );

  const fromStr = addCalendarDaysYmd(today, -60);
  let written = 0;
  let failures = 0;

  for (const combo of combos) {
    const { businessId, itemId, itemName } = combo;
    try {
      const histSnap = await db
        .collection('sales_logs')
        .where('businessId', '==', businessId)
        .where('itemId', '==', itemId)
        .where('date', '>=', fromStr)
        .where('date', '<=', today)
        .get();

      const rows = [];
      let latest = null;
      histSnap.forEach((doc) => {
        const d = doc.data();
        const ds = String(d.date || '');
        if (!ds) return;
        const nd = Number(d.naturalDemand) || 0;
        rows.push([ds, nd]);
        if (!latest || ds > latest.date) {
          latest = {
            date: ds,
            trulyWasted: Number(d.trulyWasted) || 0,
            producedQuantity: Number(d.producedQuantity) || 0,
            discountPercentage: Number(d.discountPercentage) || 0,
          };
        }
      });

      rows.sort((a, b) => (a[0] < b[0] ? -1 : a[0] > b[0] ? 1 : 0));
      const distinctDates = new Set(rows.map((r) => r[0]));
      const daysOfHistory = distinctDates.size;
      if (daysOfHistory < 2) {
        failures += 1;
        continue;
      }

      const { isSpecial, isRamadan } = await resolveTomorrowSpecial(db, businessId, tomorrow);
      const feats = featuresForTomorrow({
        tomorrowYmd: tomorrow,
        isSpecialDay: isSpecial,
        isRamadan,
        trulyWasted: latest ? latest.trulyWasted : 0,
        producedQuantity: latest ? latest.producedQuantity : 0,
        discountPct: latest ? latest.discountPercentage : 0,
        historyDemands: rows,
      });

      let raw = await predictDemand(featureVector(feats));
      raw = Math.max(0, raw);
      const recommended = Math.max(1, Math.round(raw));
      const confidence = confidenceFromDays(daysOfHistory);

      await db
        .collection('ml_predictions')
        .doc(businessId)
        .collection('items')
        .doc(itemId)
        .set(
          {
            businessId,
            itemId,
            itemName,
            recommendedQuantity: recommended,
            confidence,
            predictedFor: tomorrow,
            generatedAt: admin.firestore.FieldValue.serverTimestamp(),
            daysOfHistory,
            rawPrediction: raw,
            modelVersion,
            seriesId: seriesId(businessId, itemName),
          },
          { merge: true },
        );
      written += 1;
    } catch (err) {
      failures += 1;
      logger.error(`[fetchDailyPredictions] failed ${businessId}/${itemId}:`, err);
    }
  }

  const validByBusiness = new Map();
  for (const combo of combos) {
    if (!validByBusiness.has(combo.businessId)) {
      validByBusiness.set(combo.businessId, new Set());
    }
    validByBusiness.get(combo.businessId).add(combo.itemId);
  }

  const businessesToPrune = new Set(validByBusiness.keys());
  let pruned = 0;
  for (const bid of businessesToPrune) {
    const catalogIds = await loadCatalogItemIds(db, bid);
    const validIds =
      catalogIds.size > 0 ? catalogIds : validByBusiness.get(bid) || new Set();
    if (validIds.size > 0) {
      pruned += await pruneStalePredictions(db, bid, validIds);
    }
  }
  if (pruned > 0) {
    logger.info(`[fetchDailyPredictions] pruned ${pruned} stale ml_predictions item(s)`);
  }

  logger.info(`[fetchDailyPredictions] Done written=${written} failures=${failures}`);
  return { written, failures, items: combos.length, pruned };
}

const fetchDailyPredictions = onSchedule(
  {
    schedule: '0 6 * * *',
    timeZone: 'Asia/Amman',
    region: 'us-central1',
    timeoutSeconds: 540,
    memory: '2GiB',
  },
  async () => {
    const db = admin.firestore();
    try {
      await runDailyPredictions(db);
    } catch (err) {
      logger.error('[fetchDailyPredictions] Fatal:', err);
      throw err;
    }
  },
);

module.exports = { fetchDailyPredictions, runDailyPredictions };
