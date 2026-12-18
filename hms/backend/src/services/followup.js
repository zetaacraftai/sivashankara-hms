// Follow-up visits: booked by the doctor (prescription "Review on" date) or by reception ("Next visit").
// Each booking becomes an appointment and the patient gets a WhatsApp message at once, and again the day before.
import { db, todayLocal } from '../core.js';
import { sendWhatsApp } from './whatsapp.js';

const fmt = (d) => new Date(`${String(d).slice(0, 10)}T12:00:00+05:30`).toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short', year: 'numeric' });

/** Book (or move) the patient's follow-up; one follow-up per patient per doctor stays open at a time */
export async function bookFollowUp(c, { patientId, date, deptId, doctorId, note, source = 'follow_up', staffId }) {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(String(date || ''))) return null;
  if (String(date) < todayLocal()) throw Object.assign(new Error('The next visit date is in the past'), { status: 400 });
  const p = await db.one('SELECT id, full_name, phone, preferred_lang FROM patients WHERE id=$1', [patientId], c);
  if (!p) return null;
  const doc = doctorId ? await db.one('SELECT full_name FROM staff WHERE id=$1', [doctorId], c) : null;
  const dept = await db.one('SELECT name FROM departments WHERE id=$1', [deptId], c);
  // an open follow-up with the same doctor is moved to the new date instead of adding a second one
  const open = await db.one(`SELECT id, appt_date FROM appointments WHERE patient_id=$1 AND source IN ('follow_up','desk')
      AND status IN ('requested','confirmed') AND appt_date >= $2 AND (doctor_id IS NOT DISTINCT FROM $3) ORDER BY appt_date LIMIT 1`, [patientId, todayLocal(), doctorId || null], c);
  const a = open
    ? await db.one(`UPDATE appointments SET appt_date=$2, reason=COALESCE($3,reason), status='confirmed', reminded_at=NULL WHERE id=$1 RETURNING *`, [open.id, date, note || null], c)
    : await db.one(`INSERT INTO appointments(patient_id,name,phone,dept_id,doctor_id,appt_date,reason,status,source,booked_by)
        VALUES ($1,$2,$3,$4,$5,$6,$7,'confirmed',$8,$9) RETURNING *`, [patientId, p.full_name, p.phone, deptId, doctorId || null, date, note || null, source, staffId || null], c);
  if (open && String(open.appt_date).slice(0, 10) === String(date)) return { ...a, unchanged: true };
  sendWhatsApp(p.phone, 'follow_up', [p.full_name, fmt(date), doc?.full_name || dept?.name || 'the hospital'], p.preferred_lang);
  return { ...a, whatsapp: true, moved: !!open };
}

/** Once a day (after 9 am India time) remind patients whose visit is tomorrow */
let lastRun = '';
export async function sendFollowUpReminders() {
  const now = new Date(Date.now() + 5.5 * 3600e3);
  const today = now.toISOString().slice(0, 10);
  if (now.getUTCHours() < 9 || lastRun === today) return 0;
  lastRun = today;
  const rows = await db.many(`SELECT a.id, a.appt_date, a.phone, a.name, p.preferred_lang, s.full_name AS doctor, d.name AS dept
    FROM appointments a LEFT JOIN patients p ON p.id=a.patient_id LEFT JOIN staff s ON s.id=a.doctor_id JOIN departments d ON d.id=a.dept_id
    WHERE a.appt_date = ($1::date + 1) AND a.status IN ('requested','confirmed') AND a.reminded_at IS NULL`, [today]);
  for (const r of rows) {
    sendWhatsApp(r.phone, 'follow_up_reminder', [r.name, fmt(r.appt_date), r.doctor || r.dept], r.preferred_lang || 'te');
    await db.q('UPDATE appointments SET reminded_at=now() WHERE id=$1', [r.id]);
  }
  return rows.length;
}
