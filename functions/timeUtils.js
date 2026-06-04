/**
 * Calendar date strings (YYYY-MM-DD) in Asia/Amman for scheduler-aligned logic.
 */

function pad2(n) {
  return String(n).padStart(2, '0');
}

/** Today's date in Asia/Amman */
function todayAmmanYmd(now = new Date()) {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Amman',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(now);
  const get = (t) => Number(parts.find((p) => p.type === t)?.value || '0');
  const year = get('year');
  const month = get('month');
  const day = get('day');
  return `${year}-${pad2(month)}-${pad2(day)}`;
}

/** Tomorrow's date in Asia/Amman (calendar arithmetic in Amman wall clock). */
function tomorrowAmmanYmd(now = new Date()) {
  const todayStr = todayAmmanYmd(now);
  const [y, m, d] = todayStr.split('-').map(Number);
  const utcNoon = Date.UTC(y, m - 1, d, 12, 0, 0);
  const next = new Date(utcNoon + 86400000);
  return todayAmmanYmd(next);
}

/** Parse YYYY-MM-DD to UTC noon Date for stable weekday/month extraction */
function parseYmdToUtcDate(ymd) {
  const [y, m, d] = ymd.split('-').map(Number);
  return new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
}

/** dayOfWeek 0=Sun .. 6=Sat for that calendar date */
function dayOfWeekFromYmd(ymd) {
  return parseYmdToUtcDate(ymd).getUTCDay();
}

/** ISO 8601 week number (approximation consistent per calendar date). */
function isoWeekNumberFromYmd(ymd) {
  const [y, m, d] = ymd.split('-').map(Number);
  const t = new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
  t.setUTCDate(t.getUTCDate() + 4 - (t.getUTCDay() || 7));
  const yearStart = new Date(Date.UTC(t.getUTCFullYear(), 0, 1));
  return Math.ceil(((t - yearStart) / 86400000 + 1) / 7);
}

function addCalendarDaysYmd(ymd, deltaDays) {
  const [y, m, d] = ymd.split('-').map(Number);
  const t = new Date(Date.UTC(y, m - 1, d, 12, 0, 0));
  t.setUTCDate(t.getUTCDate() + deltaDays);
  const yy = t.getUTCFullYear();
  const mm = String(t.getUTCMonth() + 1).padStart(2, '0');
  const dd = String(t.getUTCDate()).padStart(2, '0');
  return `${yy}-${mm}-${dd}`;
}

module.exports = {
  todayAmmanYmd,
  tomorrowAmmanYmd,
  parseYmdToUtcDate,
  dayOfWeekFromYmd,
  isoWeekNumberFromYmd,
  addCalendarDaysYmd,
};
