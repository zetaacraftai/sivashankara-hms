// Reminder engine. Every 15 s it:
//   1. picks reminders whose next_fire_at has passed (SKIP LOCKED → safe with several API instances),
//   2. creates one delivery per recipient and pushes it live (sound + vibration in the app),
//   3. sends WhatsApp if enabled, 4. computes the next fire time,
//   5. re-fires snoozed deliveries whose snooze has expired.
import { sendFollowUpReminders } from './followup.js';
import { db, tx, pool } from '../core.js';
import { emitTo } from '../realtime.js';
import { nextOccurrence } from './recurrence.js';
import { sendWhatsApp } from './whatsapp.js';

export const parseTimes = (v) => Array.isArray(v) ? v : String(v || '').replace(/[{}"]/g, '').split(',').filter(Boolean);

export async function recipientsFor(r, c = pool) {
  const ids = new Set();
  if (r.target_staff_id) ids.add(r.target_staff_id);
  if (r.target_dept_id || r.target_role) {
    const rows = await db.many(`SELECT id FROM staff WHERE is_active
      AND ($1::smallint IS NULL OR dept_id=$1) AND ($2::staff_role IS NULL OR role=$2)`,
      [r.target_dept_id, r.target_role], c);
    rows.forEach(x => ids.add(x.id));
  }
  if (!ids.size && !r.target_patient_id) ids.add(r.created_by);
  return [...ids];
}

export function computeNext(r, after = new Date()) {
  return nextOccurrence({ ...r, times_of_day: parseTimes(r.times_of_day) }, after);
}

async function deliverPayload(d, r) {
  return { deliveryId: d.id, reminderId: r.id, title: r.title, message: r.message, sound: r.sound,
    vibrate: r.vibrate, priority: r.priority, fireAt: d.fire_at, snoozeCount: d.snooze_count };
}

export async function tick() {
  // 1-4: due reminders
  const fired = await tx(async (c) => {
    const due = await db.many(`SELECT * FROM reminders WHERE NOT is_paused AND next_fire_at <= now()
      ORDER BY next_fire_at LIMIT 100 FOR UPDATE SKIP LOCKED`, [], c);
    const out = [];
    for (const r of due) {
      const staffIds = await recipientsFor(r, c);
      for (const sid of staffIds) {
        const d = await db.one(`INSERT INTO reminder_deliveries(reminder_id,staff_id,fire_at,status)
          VALUES ($1,$2,$3,'delivered') RETURNING *`, [r.id, sid, r.next_fire_at], c);
        out.push({ room: `staff:${sid}`, payload: await deliverPayload(d, r) });
      }
      const fc = r.fired_count + 1;
      const next = computeNext({ ...r, fired_count: fc }, new Date(Math.max(Date.now(), new Date(r.next_fire_at).getTime())));
      await db.q('UPDATE reminders SET fired_count=$2, next_fire_at=$3 WHERE id=$1', [r.id, fc, next], c);
      if (r.whatsapp) {
        const phones = await db.many(`SELECT phone, 'en' AS lang FROM staff WHERE id = ANY($1::int[])
          UNION ALL SELECT phone, preferred_lang FROM patients WHERE id=$2`, [staffIds, r.target_patient_id], c);
        phones.forEach(p => sendWhatsApp(p.phone, 'reminder', [r.title, r.message || ''], p.lang));
      }
    }
    return out;
  });
  fired.forEach(f => emitTo(f.room, 'reminder:fire', f.payload));

  // 5: snoozes that are due again
  const again = await db.many(`UPDATE reminder_deliveries d SET status='delivered', snooze_until=NULL
    WHERE status='snoozed' AND snooze_until <= now() RETURNING d.*`);
  for (const d of again) {
    const r = await db.one('SELECT * FROM reminders WHERE id=$1', [d.reminder_id]);
    if (r) emitTo(`staff:${d.staff_id}`, 'reminder:fire', await deliverPayload(d, r));
  }

  // Housekeeping: anything un-acknowledged for 24 h becomes 'missed'
  await db.q(`UPDATE reminder_deliveries SET status='missed' WHERE status='delivered' AND fire_at < now() - interval '24 hours'`);
}

let timer;
let pausedUntil = 0;
export function startScheduler(everyMs = 15000) {
  // If the database refuses our password, stop retrying for 5 minutes: repeated wrong logins make
  // Supabase block ALL connections for a while (ECIRCUITBREAKER).
  const run = () => {
    if (Date.now() < pausedUntil) return;
    tick().catch((e) => {
      console.error('scheduler', e.message);
      if (/authentication|CIRCUITBREAKER|Tenant or user/i.test(e.message)) pausedUntil = Date.now() + 5 * 60 * 1000;
    });
  };
  run();
  timer = setInterval(run, everyMs);
  // follow-up reminders: checked every 10 minutes, sent once a day after 9 am
  setInterval(() => { if (Date.now() >= pausedUntil) sendFollowUpReminders().catch((e) => console.error('follow-up reminders', e.message)); }, 10 * 60 * 1000);
  // daily: make sure next months' partitions exist
  setInterval(() => db.q('SELECT ensure_month_partitions(1,3)').catch(() => {}), 6 * 3600 * 1000);
}
export const stopScheduler = () => clearInterval(timer);
