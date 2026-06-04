const admin = require('firebase-admin');
const { onSchedule } = require('firebase-functions/v2/scheduler');
const { logger } = require('firebase-functions');

const checkRetrainingQueue = onSchedule(
  {
    schedule: '0 2 * * 0',
    timeZone: 'Asia/Amman',
    region: 'us-central1',
    timeoutSeconds: 300,
    memory: '256MiB',
  },
  async () => {
    const db = admin.firestore();

    const counts = new Map();
    let lastDoc = null;
    const pageSize = 500;

    try {
      while (true) {
        let q = db.collection('sales_logs').orderBy(admin.firestore.FieldPath.documentId()).limit(pageSize);
        if (lastDoc) q = q.startAfter(lastDoc);
        const snap = await q.get();
        if (snap.empty) break;
        snap.forEach((doc) => {
          const bid = doc.data().businessId;
          if (!bid) return;
          counts.set(bid, (counts.get(bid) || 0) + 1);
        });
        lastDoc = snap.docs[snap.docs.length - 1];
        if (snap.size < pageSize) break;
      }
    } catch (e) {
      logger.error('[checkRetrainingQueue] Failed counting sales_logs:', e);
      return;
    }

    let flagged = 0;

    for (const [businessId, salesLogCount] of counts.entries()) {
      if (salesLogCount < 30) continue;

      try {
        const jobRef = db.collection('ml_retraining_jobs').doc(businessId);
        const jobSnap = await jobRef.get();
        if (jobSnap.exists && jobSnap.data()?.status === 'completed') {
          continue;
        }

        let businessName = '';
        const bizSnap = await db.collection('businesses').doc(businessId).get();
        if (bizSnap.exists) {
          businessName = String(bizSnap.data()?.businessName || bizSnap.data()?.name || '');
        }

        await jobRef.set(
          {
            businessId,
            businessName,
            salesLogCount,
            status: 'ready_to_retrain',
            triggeredAt: admin.firestore.FieldValue.serverTimestamp(),
            note: 'Run ml_model: export_sales_logs.py → adapt_kaggle_dataset.py → train_xgboost.py → predict_to_firestore.py',
          },
          { merge: true },
        );
        flagged += 1;
      } catch (err) {
        logger.error(`[checkRetrainingQueue] businessId=${businessId}:`, err);
      }
    }

    logger.info(`[checkRetrainingQueue] Flagged ${flagged} businesses`);
  },
);

module.exports = { checkRetrainingQueue };
