/**
 * Seeds `special_days` for Jordan (JO). Dates marked tentative follow common calendars;
 * confirm against official announcements before production use.
 *
 * Usage:
 *   cd functions && npm install
 *   cp .env.example .env   # set SEED_PROJECT_ID (optional if GCLOUD_PROJECT is set)
 *   GOOGLE_APPLICATION_CREDENTIALS=/path/to/serviceAccount.json node seedSpecialDays.js
 */
require('dotenv').config({ path: require('path').join(__dirname, '.env') });
const admin = require('firebase-admin');

const projectId =
  process.env.SEED_PROJECT_ID ||
  process.env.GCLOUD_PROJECT ||
  process.env.GCP_PROJECT;

if (!projectId) {
  console.error(
    'Missing project id: set SEED_PROJECT_ID in functions/.env, or export GCLOUD_PROJECT / GCP_PROJECT.',
  );
  process.exit(1);
}

admin.initializeApp({ projectId });

function slug(s) {
  return String(s)
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, '_')
    .replace(/^_|_$/g, '')
    .slice(0, 120);
}

/** @type {Array<Omit<Record<string, unknown>, 'createdAt'>>} */
const SPECIAL_DAYS = [
  // --- 2026 (tentative Islamic dates) ---
  {
    id: 'ramadan_2026_jo',
    name: 'Ramadan',
    startDate: '2026-02-19',
    endDate: '2026-03-18',
    type: 'event',
    expectedImpact: 'high',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'eid_al_fitr_2026_jo',
    name: 'Eid al-Fitr',
    startDate: '2026-03-19',
    endDate: '2026-03-21',
    type: 'holiday',
    expectedImpact: 'high',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'eid_al_adha_2026_jo',
    name: 'Eid al-Adha',
    startDate: '2026-05-27',
    endDate: '2026-05-30',
    type: 'holiday',
    expectedImpact: 'high',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'prophets_birthday_2026_jo',
    name: "Prophet's Birthday",
    startDate: '2026-09-14',
    endDate: '2026-09-14',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'christmas_2026_jo',
    name: 'Christmas',
    startDate: '2026-12-25',
    endDate: '2026-12-25',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'new_year_2026_jo',
    name: "New Year's Day",
    startDate: '2026-01-01',
    endDate: '2026-01-01',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'independence_day_2026_jo',
    name: 'Jordan Independence Day',
    startDate: '2026-05-25',
    endDate: '2026-05-25',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'arab_revolt_day_2026_jo',
    name: 'Arab Revolt Day',
    startDate: '2026-06-10',
    endDate: '2026-06-10',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'kings_birthday_2026_jo',
    name: "King's Birthday",
    startDate: '2026-01-30',
    endDate: '2026-01-30',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },

  // --- 2027 (tentative Islamic dates — timeanddate / astronomical) ---
  {
    id: 'ramadan_2027_jo',
    name: 'Ramadan',
    startDate: '2027-02-08',
    endDate: '2027-03-08',
    type: 'event',
    expectedImpact: 'high',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'eid_al_fitr_2027_jo',
    name: 'Eid al-Fitr',
    startDate: '2027-03-09',
    endDate: '2027-03-12',
    type: 'holiday',
    expectedImpact: 'high',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'eid_al_adha_2027_jo',
    name: 'Eid al-Adha',
    startDate: '2027-05-16',
    endDate: '2027-05-19',
    type: 'holiday',
    expectedImpact: 'high',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'prophets_birthday_2027_jo',
    name: "Prophet's Birthday",
    startDate: '2027-08-14',
    endDate: '2027-08-14',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'christmas_2027_jo',
    name: 'Christmas',
    startDate: '2027-12-25',
    endDate: '2027-12-25',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'new_year_2027_jo',
    name: "New Year's Day",
    startDate: '2027-01-01',
    endDate: '2027-01-01',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'independence_day_2027_jo',
    name: 'Jordan Independence Day',
    startDate: '2027-05-25',
    endDate: '2027-05-25',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'arab_revolt_day_2027_jo',
    name: 'Arab Revolt Day',
    startDate: '2027-06-10',
    endDate: '2027-06-10',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
  {
    id: 'kings_birthday_2027_jo',
    name: "King's Birthday",
    startDate: '2027-01-30',
    endDate: '2027-01-30',
    type: 'holiday',
    expectedImpact: 'med',
    businessId: null,
    country: 'JO',
    isRecurring: false,
  },
];

async function main() {
  const db = admin.firestore();
  console.log(`Seeding ${SPECIAL_DAYS.length} documents into special_days (project=${projectId})...`);

  let batch = db.batch();
  let ops = 0;

  for (const row of SPECIAL_DAYS) {
    const id = row.id || slug(`${row.name}_${row.startDate}`);
    const { id: _omit, ...rest } = row;
    const docRef = db.collection('special_days').doc(id);
    batch.set(
      docRef,
      {
        ...rest,
        createdAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      { merge: true },
    );
    ops += 1;

    if (ops >= 450) {
      await batch.commit();
      batch = db.batch();
      ops = 0;
      console.log('Committed intermediate batch...');
    }
  }

  if (ops > 0) {
    await batch.commit();
  }

  console.log('Done.');
  process.exit(0);
}

main().catch((e) => {
  console.error(e);
  process.exit(1);
});
