/**
 * Feature engineering for demand model (mirrors ml_model/ml_features.py).
 */

const FEATURE_COLUMNS = [
  'day_of_week',
  'month',
  'is_special_day',
  'is_ramadan',
  'is_weekend',
  'truly_wasted',
  'produced_quantity',
  'discount_pct',
  'lag_1',
  'lag_7',
  'rolling_mean_7',
];

/** dayOfWeek 0=Sun .. 6=Sat (matches functions/timeUtils.js). */
function dayOfWeekFromYmd(ymd) {
  const [y, m, d] = ymd.split('-').map(Number);
  const t = new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
  return t.getUTCDay();
}

function seriesId(businessId, itemName) {
  return `${businessId}__${String(itemName || '').toLowerCase()}`;
}

/**
 * @param {object} opts
 * @param {string} opts.tomorrowYmd
 * @param {number} opts.isSpecialDay
 * @param {number} opts.isRamadan
 * @param {number} opts.trulyWasted
 * @param {number} opts.producedQuantity
 * @param {number} opts.discountPct
 * @param {Array<[string, number]>} opts.historyDemands sorted oldest→newest
 */
function featuresForTomorrow(opts) {
  const {
    tomorrowYmd,
    isSpecialDay,
    isRamadan,
    trulyWasted,
    producedQuantity,
    discountPct,
    historyDemands,
  } = opts;

  const dow = dayOfWeekFromYmd(tomorrowYmd);
  const month = Number(tomorrowYmd.split('-')[1]);
  const isWeekend = dow === 5 || dow === 6 ? 1 : 0;

  const demands = historyDemands.map(([, d]) => Number(d) || 0);
  const lag1 = demands.length ? demands[demands.length - 1] : 0;
  const lag7 = demands.length >= 7 ? demands[demands.length - 7] : demands[0] || 0;
  const slice = demands.slice(-7);
  const rollingMean7 = slice.length
    ? slice.reduce((a, b) => a + b, 0) / slice.length
    : 0;

  return {
    day_of_week: dow,
    month,
    is_special_day: isSpecialDay,
    is_ramadan: isRamadan,
    is_weekend: isWeekend,
    truly_wasted: trulyWasted,
    produced_quantity: producedQuantity,
    discount_pct: discountPct,
    lag_1: lag1,
    lag_7: lag7,
    rolling_mean_7: rollingMean7,
  };
}

function featureVector(features) {
  return FEATURE_COLUMNS.map((c) => Number(features[c]) || 0);
}

module.exports = {
  FEATURE_COLUMNS,
  dayOfWeekFromYmd,
  seriesId,
  featuresForTomorrow,
  featureVector,
};
