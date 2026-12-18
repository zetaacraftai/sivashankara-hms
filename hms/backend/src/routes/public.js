// Public endpoints used by the separate hospital WEBSITE and the TV display (no login).
// The website only needs HMS_API_URL to plug in — see website/js/config.js.
import { Router } from 'express';
import { db, bad, todayLocal } from '../core.js';
import { emitTo } from '../realtime.js';
import { sendWhatsApp } from '../services/whatsapp.js';

const r = Router();

// Tiny in-memory rate limiter for the booking form (per IP, 10 / 10 min)
const hits = new Map();
const limit = (req) => {
  const k = req.ip, now = Date.now();
  const arr = (hits.get(k) || []).filter(t => now - t < 600000);
  if (arr.length >= 10) throw bad('Too many requests, please call the hospital');
  arr.push(now); hits.set(k, arr);
};

r.get('/departments', async (_req, res) => {
  res.json(await db.many(`SELECT id, code, name, name_te, theme_color, consult_fee/100 AS consult_fee FROM departments WHERE is_active ORDER BY id`));
});

r.get('/doctors', async (req, res) => {
  res.json(await db.many(`SELECT s.id, s.full_name, s.qualification, s.designation, s.photo_key, d.code AS dept_code, d.name AS dept_name
    FROM staff s JOIN departments d ON d.id=s.dept_id WHERE s.role='doctor' AND s.is_active AND ($1::text IS NULL OR d.code=$1)
    ORDER BY d.id, s.id`, [req.query.dept || null]));
});

r.post('/appointments', async (req, res) => {
  limit(req);
  const { name, phone, dept_code, doctor_id, date, slot, reason, lang } = req.body || {};
  const ph = String(phone || '').replace(/\D/g, '').slice(-10);
  if (!name || ph.length !== 10) throw bad('Please enter your name and a 10-digit mobile number');
  if (!date || date < todayLocal()) throw bad('Please choose today or a future date');
  const dept = await db.one('SELECT id, name FROM departments WHERE code=$1 AND is_active', [dept_code]);
  if (!dept) throw bad('Please choose a department');
  const patient = await db.one('SELECT id FROM patients WHERE phone=$1 ORDER BY id LIMIT 1', [ph]);
  const a = await db.one(`INSERT INTO appointments(patient_id,name,phone,dept_id,doctor_id,appt_date,slot,reason,source)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8,'website') RETURNING id, appt_date, slot, status`,
    [patient?.id || null, String(name).slice(0, 80), ph, dept.id, doctor_id || null, date, slot || null, reason ? String(reason).slice(0, 250) : null]);
  sendWhatsApp(ph, 'appointment', [`#${a.id}`, date, dept.name], lang === 'en' ? 'en' : 'te');
  emitTo('role:receptionist', 'appointment:new', { id: a.id, name, dept: dept.name, date });
  res.status(201).json({ ok: true, appointment: a });
});

// TV display: token numbers only, names masked
r.get('/display', async (req, res) => {
  const rows = await db.many(`SELECT q.doctor_id, s.full_name AS doctor, d.code AS dept_code, d.name AS dept, d.theme_color, q.token_no, q.stage,
      regexp_replace(q.full_name, '(\\w)\\w*', '\\1***', 'g') AS name
    FROM v_live_queue q JOIN staff s ON s.id=q.doctor_id JOIN departments d ON d.id=q.dept_id
    WHERE ($1::text IS NULL OR d.code = ANY(string_to_array($1, ',')))
    ORDER BY d.id, q.doctor_id, (q.stage IN ('in_consult','in_revisit')) DESC, q.is_emergency DESC, q.queued_at`, [req.query.depts || null]);
  res.json(rows);
});

export default r;
