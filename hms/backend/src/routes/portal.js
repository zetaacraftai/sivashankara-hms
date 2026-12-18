// Patient portal API (Telugu-first UI). A login can see every profile registered on that phone.
import { Router } from 'express';
import { db, auth, bad, forbid, toRupees, todayLocal } from '../core.js';
import { queueFor, emitTo } from '../realtime.js';

const r = Router();
r.use(auth.patient);

const mine = (req) => {
  const pid = Number(req.params.pid);
  if (!req.user.pids.includes(pid)) throw forbid();
  return pid;
};

r.get('/profiles', async (req, res) => {
  res.json(await db.many('SELECT id,uhid,full_name,gender,dob,blood_group,preferred_lang FROM patients WHERE id = ANY($1::bigint[]) ORDER BY id', [req.user.pids]));
});

r.get('/:pid/overview', async (req, res) => {
  const pid = mine(req);
  const active = await db.many(`SELECT e.id,e.kind,e.stage,e.token_no,e.doctor_id,e.visit_date,d.name AS dept,d.name_te AS dept_te,d.theme_color,s.full_name AS doctor,
      b.bed_no, w.name AS ward
    FROM encounters e JOIN departments d ON d.id=e.dept_id LEFT JOIN staff s ON s.id=e.doctor_id
    LEFT JOIN admissions a ON a.encounter_id=e.id LEFT JOIN beds b ON b.id=a.bed_id LEFT JOIN wards w ON w.id=b.ward_id
    WHERE e.patient_id=$1 AND e.closed_at IS NULL ORDER BY e.opened_at DESC`, [pid]);
  for (const e of active) {
    if (e.kind === 'OP' && e.visit_date === todayLocal()) {
      const q = await queueFor(e.doctor_id);
      const idx = q.findIndex(x => x.encounter_id === e.id);
      e.ahead = idx < 0 ? null : q.slice(0, idx).filter(x => !['in_consult', 'in_revisit'].includes(x.stage)).length;
      e.now_serving = q.find(x => ['in_consult', 'in_revisit'].includes(x.stage))?.token_no || null;
    }
  }
  const [reports, prescriptions, bills, appointments] = await Promise.all([
    db.many(`SELECT o.id,o.category,o.status,o.ordered_at,o.reported_at,o.result_text,o.result_values,o.report_key,c.name,c.ref_range
      FROM investigation_orders o JOIN investigation_catalog c ON c.id=o.item_id WHERE o.patient_id=$1 ORDER BY o.ordered_at DESC LIMIT 50`, [pid]),
    db.many(`SELECT p.id,p.created_at,p.advice,p.follow_up_on,s.full_name AS doctor,
        (SELECT json_agg(json_build_object('drug',i.drug_text,'dose',i.dose,'frequency',i.frequency,'days',i.duration_days,'instructions',i.instructions) ORDER BY i.id)
         FROM prescription_items i WHERE i.prescription_id=p.id) AS items
      FROM prescriptions p JOIN staff s ON s.id=p.prescribed_by WHERE p.patient_id=$1 ORDER BY p.created_at DESC LIMIT 20`, [pid]),
    db.many(`SELECT id,bill_no,kind,status,net,paid,created_at FROM bills WHERE patient_id=$1 AND status<>'cancelled' ORDER BY created_at DESC LIMIT 30`, [pid]),
    db.many(`SELECT a.id,a.appt_date,a.slot,a.status,d.name AS dept,d.name_te AS dept_te FROM appointments a JOIN departments d ON d.id=a.dept_id
      WHERE (a.patient_id=$1 OR a.phone=$2) AND a.appt_date >= current_date ORDER BY a.appt_date`, [pid, req.user.phone]),
  ]);
  res.json({ active, reports, prescriptions, appointments,
    bills: bills.map(b => ({ ...b, net: toRupees(b.net), paid: toRupees(b.paid), due: toRupees(b.net - b.paid) })) });
});

r.post('/:pid/appointments', async (req, res) => {
  const pid = mine(req);
  const { dept_id, doctor_id, date, slot, reason } = req.body || {};
  if (!dept_id || !date || date < todayLocal()) throw bad('Choose department and a future date');
  const p = await db.one('SELECT full_name, phone FROM patients WHERE id=$1', [pid]);
  const a = await db.one(`INSERT INTO appointments(patient_id,name,phone,dept_id,doctor_id,appt_date,slot,reason,source)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8,'portal') RETURNING *`, [pid, p.full_name, p.phone, dept_id, doctor_id || null, date, slot || null, reason || null]);
  emitTo('role:receptionist', 'appointment:new', { id: a.id, name: p.full_name, date });
  res.status(201).json(a);
});

r.patch('/:pid/language', async (req, res) => {
  const pid = mine(req);
  await db.q('UPDATE patients SET preferred_lang=$2 WHERE id=$1', [pid, req.body.lang === 'en' ? 'en' : 'te']);
  res.json({ ok: true });
});

export default r;
