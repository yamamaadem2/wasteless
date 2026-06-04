const admin = require('firebase-admin');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { logger } = require('firebase-functions');
const {
  todayAmmanYmd,
  dayOfWeekFromYmd,
  isoWeekNumberFromYmd,
} = require('./timeUtils');
const { resolveSalesLogItemId } = require('./salesLogItemId');

function monthYearFromYmd(ymd) {
  const [y, m] = ymd.split('-').map(Number);
  return { month: m, year: y };
}

/**
 * Load Jordan special days and find best match for this business on dateStr (YYYY-MM-DD).
 */
async function resolveSpecialDay(db, businessId, dateStr) {
  const snap = await db.collection('special_days').where('country', '==', 'JO').get();
  let picked = null;
  snap.forEach((doc) => {
    const d = doc.data();
    const start = d.startDate;
    const end = d.endDate;
    if (!start || !end) return;
    if (start <= dateStr && dateStr <= end) {
      const bid = d.businessId;
      if (bid != null && bid !== '' && bid !== businessId) return;
      picked = { id: doc.id, name: d.name || '', ...d };
    }
  });
  return picked;
}

function orderCountsAsAppSold(data) {
  const status = String(data.status || '')
    .toLowerCase()
    .trim()
    .replace(/\s+/g, '_');
  return (
    status === 'completed' ||
    status === 'picked_up' ||
    status === 'pickedup' ||
    status === 'delivered'
  );
}

async function sumClearedViaApp(db, itemId, dateStr) {
  const snap = await db.collection('orders').where('dateString', '==', dateStr).get();

  let sum = 0;
  snap.forEach((doc) => {
    const data = doc.data();
    if (!orderCountsAsAppSold(data)) return;
    const items = data.items;
    if (!Array.isArray(items)) return;
    for (const row of items) {
      if (!row || typeof row !== 'object') continue;
      if (String(row.itemId) === String(itemId)) {
        const q = Number(row.quantity) || 0;
        sum += q;
      }
    }
  });
  return sum;
}

async function sumClearedViaDonation(db, surplusItemId, dateStr) {
  const snap = await db
    .collection('donation_requests')
    .where('surplusItemId', '==', surplusItemId)
    .where('status', '==', 'completed')
    .where('dateString', '==', dateStr)
    .get();

  let sum = 0;
  snap.forEach((doc) => {
    const q = doc.data().quantity;
    sum += Number(q) || 0;
  });
  return sum;
}

/**
 * Group today's surplus listings by business + stable item id (catalogItemId when set).
 */
function groupSurplusByStableItem(surplusDocs) {
  const groups = new Map();

  for (const doc of surplusDocs) {
    const s = doc.data();
    const businessId = String(s.businessId || '');
    const stableItemId = resolveSalesLogItemId(s, doc.id);
    const key = `${businessId}__${stableItemId}`;

    let group = groups.get(key);
    if (!group) {
      group = {
        businessId,
        stableItemId,
        catalogItemId: s.catalogItemId ? String(s.catalogItemId).trim() : null,
        itemName: String(s.name || ''),
        businessName: String(s.businessName || ''),
        businessType: String(s.businessType || ''),
        businessArea: String(s.businessArea || ''),
        listingType: String(s.listingType || ''),
        producedQuantity: 0,
        soldQuantity: 0,
        quantityAvailable: 0,
        discountWeighted: 0,
        surplusDocIds: [],
      };
      groups.set(key, group);
    }

    group.producedQuantity += Number(s.producedQuantity) || 0;
    group.soldQuantity += Number(s.soldQuantity) || 0;
    group.quantityAvailable += Number(s.quantityAvailable) || 0;
    const produced = Number(s.producedQuantity) || 0;
    const discount = Number(s.discountPercentage) || 0;
    group.discountWeighted += discount * produced;
    group.surplusDocIds.push(doc.id);

    if (!group.itemName && s.name) group.itemName = String(s.name);
    if (!group.catalogItemId && s.catalogItemId) {
      group.catalogItemId = String(s.catalogItemId).trim();
    }
  }

  for (const group of groups.values()) {
    group.discountPercentage =
      group.producedQuantity > 0
        ? Math.round(group.discountWeighted / group.producedQuantity)
        : 0;
  }

  return groups;
}

const aggregateDailySales = onSchedule(
  {
    schedule: '55 23 * * *',
    timeZone: 'Asia/Amman',
    region: 'us-central1',
    timeoutSeconds: 540,
    memory: '512MiB',
  },
  async () => {
    const db = admin.firestore();
    const today = todayAmmanYmd();
    const { month, year } = monthYearFromYmd(today);
    const dow = dayOfWeekFromYmd(today);
    const weekNumber = isoWeekNumberFromYmd(today);

    logger.info(`[aggregateDailySales] Starting for date=${today}`);

    let surplusSnap;
    try {
      surplusSnap = await db.collection('surplus_items').where('dateString', '==', today).get();
    } catch (e) {
      logger.error('[aggregateDailySales] Fatal query surplus_items:', e);
      return;
    }

    const groups = groupSurplusByStableItem(surplusSnap.docs);
    let written = 0;
    let failures = 0;

    for (const group of groups.values()) {
      try {
        const {
          businessId,
          stableItemId,
          catalogItemId,
          itemName,
          businessName,
          businessType,
          businessArea,
          listingType,
          producedQuantity,
          soldQuantity,
          quantityAvailable,
          discountPercentage,
          surplusDocIds,
        } = group;

        const naturalDemand = soldQuantity;
        let clearedViaApp = 0;
        let clearedViaDonation = 0;
        for (const surplusDocId of surplusDocIds) {
          clearedViaApp += await sumClearedViaApp(db, surplusDocId, today);
          clearedViaDonation += await sumClearedViaDonation(db, surplusDocId, today);
        }

        const overProduced = Math.max(0, producedQuantity - naturalDemand);
        const trulyWasted = Math.max(
          0,
          overProduced - clearedViaApp - clearedViaDonation,
        );
        const soldOut =
          quantityAvailable === 0 && naturalDemand >= producedQuantity;

        const special = await resolveSpecialDay(db, businessId, today);

        const logId = `${businessId}_${stableItemId}_${today}`;
        const payload = {
          businessId,
          businessName,
          businessType,
          businessArea,
          itemId: stableItemId,
          itemName,
          date: today,
          dayOfWeek: dow,
          weekNumber,
          month,
          year,
          producedQuantity,
          naturalDemand,
          overProduced,
          clearedViaApp,
          clearedViaDonation,
          trulyWasted,
          soldOut,
          discountPercentage,
          listingType,
          isSpecialDay: !!special,
          specialDayId: special ? special.id : null,
          specialDayName: special ? special.name : null,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        };
        if (catalogItemId) {
          payload.catalogItemId = catalogItemId;
        }
        if (surplusDocIds.length > 1) {
          payload.surplusListingIds = surplusDocIds;
        }

        await db.collection('sales_logs').doc(logId).set(payload, { merge: true });
        written += 1;
      } catch (err) {
        failures += 1;
        logger.error(
          `[aggregateDailySales] Group failed business=${group.businessId} item=${group.stableItemId}:`,
          err,
        );
      }
    }

    logger.info(
      `[aggregateDailySales] Done date=${today} written=${written} failures=${failures} surplusDocs=${surplusSnap.size} groups=${groups.size}`,
    );
  },
);

module.exports = { aggregateDailySales, resolveSalesLogItemId, groupSurplusByStableItem };
