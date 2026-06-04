const admin = require('firebase-admin');
const { onSchedule } = require('firebase-functions/v2/scheduler');

const ACTIVE_ORDER_STATUSES = new Set([
  'pending',
  'accepted',
  'ready_for_pickup',
]);

const CANCELLABLE_DONATION_STATUSES = new Set([
  'available',
  'pending',
  'pending_pickup',
  'pickup_requested',
  'pickup_pending',
  'awaiting_business',
  'awaiting_acceptance',
  'accepted',
  'reserved_for_charity',
  'ready_for_pickup',
]);

function todayMidnight(date = new Date()) {
  return new Date(date.getFullYear(), date.getMonth(), date.getDate());
}

function isExpired(expiryTimestamp, now = new Date()) {
  if (!expiryTimestamp || !expiryTimestamp.toDate) return false;
  const expiry = expiryTimestamp.toDate();
  const expiryDay = new Date(
    expiry.getFullYear(),
    expiry.getMonth(),
    expiry.getDate(),
  );
  return expiryDay < todayMidnight(now);
}

function normalizeStatus(raw) {
  return String(raw || '')
    .toLowerCase()
    .trim()
    .replace(/[\s-]+/g, '_');
}

function charityIdFromField(raw) {
  if (!raw) return '';
  if (raw.id) return raw.id;
  return String(raw).trim();
}

async function notifyUser(db, { userId, type, title, body, extra = {} }) {
  if (!userId) return;
  await db.collection('app_notifications').add({
    userId,
    type,
    title,
    body,
    read: false,
    createdAt: admin.firestore.FieldValue.serverTimestamp(),
    ...extra,
  });
}

async function cancelOrdersForBusiness(db, businessId, expiredItemIds) {
  const ordersSnap = await db
    .collection('orders')
    .where('businessId', '==', businessId)
    .get();

  for (const doc of ordersSnap.docs) {
    const data = doc.data();
    const status = normalizeStatus(data.status);
    if (!ACTIVE_ORDER_STATUSES.has(status)) continue;

    const items = data.items || [];
    const touchesExpired = items.some((line) =>
      expiredItemIds.has(line.itemId),
    );
    if (!touchesExpired) continue;

    await doc.ref.update({
      status: 'cancelled',
      cancellationReason: 'item_expired',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const summary = items
      .map((line) => line.name || '')
      .filter(Boolean)
      .slice(0, 2)
      .join(', ');

    await notifyUser(db, {
      userId: data.customerId || '',
      type: 'order_cancelled_expired',
      title: 'Order cancelled',
      body: `Your order${summary ? ` for ${summary}` : ''} was cancelled because the item has expired.`,
      orderId: doc.id,
    });
  }
}

async function cancelDonationsForBusiness(db, businessId, expiredItemIds) {
  const donationsSnap = await db
    .collection('donations')
    .where('businessId', '==', businessId)
    .get();

  const businessRef = db.collection('businesses').doc(businessId);
  const donationsRefSnap = await db
    .collection('donations')
    .where('businessId', '==', businessRef)
    .get();

  const byId = new Map();
  donationsSnap.docs.forEach((doc) => byId.set(doc.id, doc));
  donationsRefSnap.docs.forEach((doc) => byId.set(doc.id, doc));

  for (const doc of byId.values()) {
    const data = doc.data();
    const surplusId = data.surplusItemId || '';
    if (!expiredItemIds.has(surplusId)) continue;

    const status = normalizeStatus(data.status);
    if (!CANCELLABLE_DONATION_STATUSES.has(status)) continue;

    const batch = db.batch();
    batch.update(doc.ref, {
      status: 'cancelled',
      cancellationReason: 'item_expired',
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const reqRef = db.collection('donation_requests').doc(doc.id);
    const reqSnap = await reqRef.get();
    if (reqSnap.exists) {
      batch.update(reqRef, {
        status: 'cancelled',
        cancellationReason: 'item_expired',
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
    await batch.commit();

    const charityId = charityIdFromField(data.charityId);
    if (charityId) {
      await notifyUser(db, {
        userId: charityId,
        type: 'donation_cancelled_expired',
        title: 'Pickup cancelled',
        body: `Your pickup request for "${data.itemName || 'donation'}" was cancelled because the donated item has expired.`,
        donationId: doc.id,
      });
    }
  }
}

exports.cancelExpiredListings = onSchedule('every 60 minutes', async () => {
  const db = admin.firestore();
  const now = new Date();
  const cutoff = admin.firestore.Timestamp.fromDate(todayMidnight(now));

  const expiredSnap = await db
    .collection('surplus_items')
    .where('expiryDate', '<', cutoff)
    .get();

  const byBusiness = new Map();

  for (const doc of expiredSnap.docs) {
    const data = doc.data();
    const status = normalizeStatus(data.status);
    if (status === 'expired' || status === 'sold') continue;

    await doc.ref.update({
      status: 'expired',
      quantityAvailable: 0,
      autoDonatePending: false,
      updatedAt: admin.firestore.FieldValue.serverTimestamp(),
    });

    const businessId = data.businessId || '';
    if (!businessId) continue;
    if (!byBusiness.has(businessId)) {
      byBusiness.set(businessId, new Set());
    }
    byBusiness.get(businessId).add(doc.id);
  }

  for (const [businessId, expiredItemIds] of byBusiness.entries()) {
    await cancelOrdersForBusiness(db, businessId, expiredItemIds);
    await cancelDonationsForBusiness(db, businessId, expiredItemIds);
  }
});
