// Pure scheduling maths for reminders (unit-tested in test/recurrence.test.js).
//
// Supported patterns
//   once          — start_date at each time
//   daily         — every day
//   weekly        — chosen weekdays (bitmask Mon=1 … Sun=64), e.g. Mon/Wed/Fri
//   every_n_days  — interval_days: 2 = alternate days (embryo/LN2 checks), 3 = every third day
//   cycle         — run cycle_on_days, then pause cycle_off_days, repeat (e.g. 2 on / 1 off)
// Plus: several times per day, end date, max occurrences, pause-until date.

const DAY = 86400000;

function tzOffsetMs(tz, date) {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: tz, hourCycle: 'h23', year: 'numeric', month: '2-digit', day: '2-digit',
    hour: '2-digit', minute: '2-digit', second: '2-digit',
  }).formatToParts(date);
  const m = Object.fromEntries(parts.map(p => [p.type, p.value]));
  return Date.UTC(+m.year, +m.month - 1, +m.day, +m.hour, +m.minute, +m.second) - date.getTime();
}

/** Local wall time (YYYY-MM-DD + HH:MM[:SS]) in tz -> UTC Date */
export function zonedToUtc(ymd, hms, tz) {
  const [y, mo, d] = ymd.split('-').map(Number);
  const [h, mi, s = 0] = hms.split(':').map(Number);
  const guess = Date.UTC(y, mo - 1, d, h, mi, s);
  let t = guess - tzOffsetMs(tz, new Date(guess));
  const off2 = tzOffsetMs(tz, new Date(t));
  if (guess - off2 !== t) t = guess - off2;
  return new Date(t);
}

export const localYmd = (date, tz) => new Intl.DateTimeFormat('en-CA', { timeZone: tz }).format(date);
const ymdToMs = (ymd) => Date.parse(`${ymd}T00:00:00Z`);
const msToYmd = (ms) => new Date(ms).toISOString().slice(0, 10);
const weekdayBit = (ymd) => 1 << ((new Date(ymdToMs(ymd)).getUTCDay() + 6) % 7); // Mon=bit0

export function dateMatches(r, ymd) {
  const diff = Math.round((ymdToMs(ymd) - ymdToMs(r.start_date)) / DAY);
  if (diff < 0) return false;
  switch (r.recurrence) {
    case 'once':         return diff === 0;
    case 'daily':        return true;
    case 'weekly':       return (r.weekdays & weekdayBit(ymd)) !== 0;
    case 'every_n_days': return diff % Math.max(1, r.interval_days || 1) === 0;
    case 'cycle': {
      const on = Math.max(1, r.cycle_on_days || 1), off = Math.max(0, r.cycle_off_days || 0);
      return diff % (on + off) < on;
    }
    default: return false;
  }
}

/** Next fire instant strictly after `after`, or null when the reminder has finished. */
export function nextOccurrence(r, after = new Date()) {
  if (r.max_occurrences && r.fired_count >= r.max_occurrences) return null;
  const tz = r.tz || 'Asia/Kolkata';
  const times = [...r.times_of_day].map(t => t.length === 5 ? `${t}:00` : t).sort();
  let startYmd = localYmd(after, tz);
  for (const floor of [r.start_date, r.paused_until]) if (floor && floor > startYmd) startYmd = floor;
  let ms = ymdToMs(startYmd);
  for (let i = 0; i < 800; i++, ms += DAY) {
    const ymd = msToYmd(ms);
    if (r.end_date && ymd > r.end_date) return null;
    if (!dateMatches(r, ymd)) { if (r.recurrence === 'once' && ymd > r.start_date) return null; continue; }
    for (const t of times) {
      const at = zonedToUtc(ymd, t, tz);
      if (at > after) return at;
    }
  }
  return null;
}

/** Snooze presets used by the UI: 15m, 30m, 1h, 2h, 'tomorrow' (same clock time), or exact ISO. */
export function snoozeUntil(preset, fireAt, now = new Date(), tz = 'Asia/Kolkata') {
  if (preset === 'tomorrow') {
    const base = new Date(fireAt || now);
    const t = new Intl.DateTimeFormat('en-GB', { timeZone: tz, hour: '2-digit', minute: '2-digit', hourCycle: 'h23' }).format(base);
    return zonedToUtc(msToYmd(ymdToMs(localYmd(now, tz)) + DAY), t, tz);
  }
  if (typeof preset === 'number' || /^\d+$/.test(String(preset))) return new Date(now.getTime() + Number(preset) * 60000);
  const d = new Date(preset);
  if (isNaN(d) || d <= now) throw new Error('Snooze time must be in the future');
  return d;
}
