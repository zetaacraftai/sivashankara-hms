// Reminders / alarms: department-wide or personal, one-time or recurring, with snooze.
import { Router } from 'express';
import { db, auth, bad, notFound, forbid, todayLocal } from '../core.js';
import { computeNext, parseTimes } from '../services/scheduler.js';
import { snoozeUntil } from '../services/recurrence.js';
import { emitTo } from '../realtime.js';

const r = Router();
const RECUR = ['once', 'daily', 'weekly', 'every_n_days', 'cycle'];

function validate(b) {
  if (!b.title) throw bad('Title is required');
  if (b.recurrence && !RECUR.includes(b.recurrence)) throw bad('Invalid repeat type');
  const times = (Array.isArray(b.times_of_day) ? b.times_of_day : [b.times_of_day]).filter(Boolean);
  if (!times.length || times.some(t => !/^\d{2}:\d{2}(:\d{2})?$/.test(t))) throw bad('Add at least one time (HH:MM)');
  if (b.recurrence === 'weekly' && !(b.weekdays > 0)) throw bad('Pick at least one weekday');
  if (b.recurrence === 'cycle' && !(b.cycle_on_days > 0)) throw bad('Enter the number of ON days');
  return times;
}

const FIELDS = ['title', 'message', 'target_dept_id', 'target_role', 'target_staff_id', 'target_patient_id', 'recurrence', 'weekdays',
  'interval_days', 'cycle_on_days', 'cycle_off_days', 'start_date', 'end_date', 'max_occurrences', 'sound', 'vibrate', 'whatsapp', 'priority'];

r.get('/', auth(), async (req, res) => {
  const u = req.user;
  const rows = await db.many(`SELECT r.*, s.full_name AS created_by_name, d.name AS dept_name, ts.full_name AS target_staff_name
    FROM reminders r JOIN staff s ON s.id=r.created_by LEFT JOIN departments d ON d.id=r.target_dept_id LEFT JOIN staff ts ON ts.id=r.target_staff_id
    WHERE r.created_by=$1 OR r.target_staff_id=$1 OR (r.target_dept_id=$2 AND (r.target_role IS NULL OR r.target_role=$3))
      OR (r.target_dept_id IS NULL AND r.target_role=$3) OR $3='admin'
    ORDER BY r.is_paused, r.next_fire_at NULLS LAST`, [u.sub, u.dept || null, u.role]);
  res.json(rows.map(x => ({ ...x, times_of_day: parseTimes(x.times_of_day).map(t => t.slice(0, 5)) })));
});

r.post('/', auth(), async (req, res) => {
  const b = { recurrence: 'once', start_date: todayLocal(), ...req.body };
  const times = validate(b);
  if (req.user.role !== 'admin' && b.target_dept_id && Number(b.target_dept_id) !== req.user.dept && req.user.role !== 'doctor')
    throw forbid('You can set department reminders only for your own department');
  const next = computeNext({ ...b, times_of_day: times, fired_count: 0, weekdays: b.weekdays ?? 127, interval_days: b.interval_days ?? 1 });
  if (!next) throw bad('That schedule has no future time — check the date and time');
  const cols = FIELDS.filter(k => b[k] !== undefined);
  const vals = cols.map(k => b[k] === '' ? null : b[k]);
  const row = await db.one(`INSERT INTO reminders(${cols.join(',')},times_of_day,created_by,next_fire_at)
    VALUES (${cols.map((_, i) => `$${i + 1}`).join(',')},$${cols.length + 1}::time[],$${cols.length + 2},$${cols.length + 3}) RETURNING *`,
    [...vals, times, req.user.sub, next]);
  res.status(201).json(row);
});

async function ownReminder(id, user) {
  const r0 = await db.one('SELECT * FROM reminders WHERE id=$1', [id]);
  if (!r0) throw notFound();
  if (r0.created_by !== user.sub && user.role !== 'admin') throw forbid('Only the creator can change this reminder');
  return r0;
}

r.patch('/:id', auth(), async (req, res) => {
  const cur = await ownReminder(req.params.id, req.user);
  const b = { ...cur, times_of_day: parseTimes(cur.times_of_day), ...req.body };
  const times = validate(b);
  const cols = FIELDS.filter(k => req.body[k] !== undefined);
  const next = computeNext({ ...b, times_of_day: times, paused_until: null });
  const row = await db.one(`UPDATE reminders SET ${cols.map((k, i) => `${k}=$${i + 2}`).concat([
    `times_of_day=$${cols.length + 2}::time[]`, `next_fire_at=$${cols.length + 3}`]).join(',')} WHERE id=$1 RETURNING *`,
  [cur.id, ...cols.map(k => req.body[k] === '' ? null : req.body[k]), times, next]);
  res.json(row);
});

// Pause indefinitely, or until a date; resume recomputes from now
r.post('/:id/pause', auth(), async (req, res) => {
  const cur = await ownReminder(req.params.id, req.user);
  if (req.body?.until) {
    const next = computeNext({ ...cur, paused_until: req.body.until });
    return res.json(await db.one('UPDATE reminders SET is_paused=false, paused_until=$2, next_fire_at=$3 WHERE id=$1 RETURNING *', [cur.id, req.body.until, next]));
  }
  res.json(await db.one('UPDATE reminders SET is_paused=true WHERE id=$1 RETURNING *', [cur.id]));
});
r.post('/:id/resume', auth(), async (req, res) => {
  const cur = await ownReminder(req.params.id, req.user);
  const next = computeNext({ ...cur, paused_until: null });
  res.json(await db.one('UPDATE reminders SET is_paused=false, paused_until=NULL, next_fire_at=$2 WHERE id=$1 RETURNING *', [cur.id, next]));
});
r.delete('/:id', auth(), async (req, res) => {
  await ownReminder(req.params.id, req.user);
  await db.q('DELETE FROM reminders WHERE id=$1', [req.params.id]);
  res.json({ ok: true });
});

// Active alarms for me (shown on login / reconnect)
r.get('/inbox/open', auth(), async (req, res) => {
  res.json(await db.many(`SELECT d.id AS "deliveryId", d.reminder_id AS "reminderId", d.fire_at AS "fireAt", d.status, d.snooze_until, d.snooze_count AS "snoozeCount",
      r.title, r.message, r.sound, r.vibrate, r.priority
    FROM reminder_deliveries d JOIN reminders r ON r.id=d.reminder_id
    WHERE d.staff_id=$1 AND d.status IN ('delivered','snoozed') ORDER BY d.fire_at DESC LIMIT 50`, [req.user.sub]));
});

async function myDelivery(id, user) {
  const d = await db.one('SELECT * FROM reminder_deliveries WHERE id=$1', [id]);
  if (!d || d.staff_id !== user.sub) throw notFound();
  return d;
}
r.post('/deliveries/:id/ack', auth(), async (req, res) => {
  await myDelivery(req.params.id, req.user);
  const d = await db.one(`UPDATE reminder_deliveries SET status='acknowledged', acted_at=now(), snooze_until=NULL WHERE id=$1 RETURNING *`, [req.params.id]);
  emitTo(`staff:${req.user.sub}`, 'reminder:closed', { deliveryId: d.id });
  res.json(d);
});
r.post('/deliveries/:id/dismiss', auth(), async (req, res) => {
  await myDelivery(req.params.id, req.user);
  const d = await db.one(`UPDATE reminder_deliveries SET status='dismissed', acted_at=now(), snooze_until=NULL WHERE id=$1 RETURNING *`, [req.params.id]);
  emitTo(`staff:${req.user.sub}`, 'reminder:closed', { deliveryId: d.id });
  res.json(d);
});
// Snooze: { preset: 15 | 30 | 60 | 120 | 'tomorrow' } or { until: ISO datetime }
r.post('/deliveries/:id/snooze', auth(), async (req, res) => {
  const d0 = await myDelivery(req.params.id, req.user);
  let until;
  try { until = snoozeUntil(req.body?.until || req.body?.preset || 15, d0.fire_at); } catch (e) { throw bad(e.message); }
  const d = await db.one(`UPDATE reminder_deliveries SET status='snoozed', snooze_until=$2, snooze_count=snooze_count+1 WHERE id=$1 RETURNING *`, [d0.id, until]);
  emitTo(`staff:${req.user.sub}`, 'reminder:closed', { deliveryId: d.id });
  res.json(d);
});

export default r;
