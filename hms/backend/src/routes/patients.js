import { Router } from 'express';
import { db, tx, auth, bad, notFound, need, audit, toRupees } from '../core.js';
import { ready } from '../upgrade.js';
import { nextUhid, UHID_RE } from '../services/ids.js';
import { doctorOf, patientMine, assertPatient } from '../services/scope.js';

const r = Router();
const COLS = 'id,uhid,full_name,gender,dob,phone,alt_phone,email,address,city,blood_group,allergies,preferred_lang,reg_dept_id,created_at';

/** Resolve "OR0000123", "123" (id) or a 10-digit phone to one patient. */
export async function findPatient(key, c) {
  const k = String(key).trim().toUpperCase();
  let p;
  if (UHID_RE.test(k)) p = await db.one(`SELECT ${COLS} FROM patients WHERE uhid=$1`, [k], c);
  else if (/^\d{10}$/.test(k)) p = await db.one(`SELECT ${COLS} FROM patients WHERE phone=$1 ORDER BY id DESC LIMIT 1`, [k], c);
  else if (/^\d+$/.test(k)) p = await db.one(`SELECT ${COLS} FROM patients WHERE id=$1`, [k], c);
  if (!p) throw notFound('No patient with that ID');
  return p;
}

async function insertPatient(c, b, staffId) {
  need(b, 'full_name', 'gender', 'phone');
  const phone = String(b.phone).replace(/\D/g, '').slice(-10);
  if (phone.length !== 10) throw bad('Phone must be 10 digits');
  let dob = b.dob || null;
  if (!dob && b.age) dob = `${new Date().getFullYear() - Number(b.age)}-01-01`;
  const uhid = await nextUhid(c, b.dept_id);
  const dept = b.dept_id || (await db.one(`SELECT id FROM departments WHERE id_prefix=$1`, [uhid.slice(0, 2)], c))?.id || null;
  return db.one(`INSERT INTO patients(uhid,full_name,gender,dob,phone,alt_phone,email,address,city,blood_group,allergies,preferred_lang,created_by,reg_dept_id)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10,$11,$12,$13,$14) RETURNING ${COLS}`,
    [uhid, b.full_name.trim(), b.gender, dob, phone, b.alt_phone || null, b.email || null, b.address || null,
     b.city || null, b.blood_group || null, b.allergies || null, b.preferred_lang || 'te', staffId, dept], c);
}

// Search: UHID, phone, or name prefix
r.get('/', auth(), async (req, res) => {
  const q = String(req.query.q || '').trim();
  if (q.length < 2) return res.json([]);
  const d = doctorOf(req);
  const rows = await db.many(`SELECT ${COLS} FROM patients p
    WHERE (uhid ILIKE $1 || '%' OR phone LIKE $1 || '%' OR lower(full_name) LIKE lower($1) || '%')
      ${d ? `AND ${patientMine('p', 2, 3)}` : ''}
    ORDER BY created_at DESC LIMIT 20`, d ? [q, d.id, d.dept] : [q]);
  res.json(rows);
});

// Register (optionally with IVF couple: partner may be omitted)
// Preview of the next patient ID for a department (nothing is reserved until the patient is registered)
r.get('/next-id', auth('receptionist', 'nurse'), async (req, res) => {
  await ready();
  const d = await db.one('SELECT id_prefix FROM departments WHERE id=$1', [req.query.dept_id]);
  if (!d) throw bad('Choose the department');
  const k = await db.one('SELECT last_no FROM id_counters WHERE prefix=$1', [d.id_prefix]);
  res.json({ next: d.id_prefix + String((k?.last_no || 0) + 1).padStart(7, '0') });
});

// Only the front desk and nursing register patients (doctors see patients sent to them)
r.post('/', auth('receptionist', 'nurse'), async (req, res) => {
  await ready();                                   // make sure patient-ID tables exist
  const out = await tx(async (c) => {
    if (req.body.couple && !req.body.dept_id) req.body.dept_id = (await db.one(`SELECT id FROM departments WHERE code='IVF'`, [], c))?.id;
    const patient = await insertPatient(c, req.body, req.user.sub);
    let couple = null;
    if (req.body.couple) {
      const partner = req.body.couple.partner?.full_name ? await insertPatient(c, { dept_id: patient.reg_dept_id, phone: patient.phone, preferred_lang: patient.preferred_lang, city: patient.city, address: patient.address,
        gender: patient.gender === 'F' ? 'M' : 'F', ...req.body.couple.partner }, req.user.sub) : null;
      const female = patient.gender === 'F' ? patient : partner?.gender === 'F' ? partner : null;
      const male   = patient.gender === 'M' ? patient : partner?.gender === 'M' ? partner : null;
      couple = await db.one(`INSERT INTO couples(female_patient_id,male_patient_id,married_years,infertility_type,notes)
        VALUES ($1,$2,$3,$4,$5) RETURNING *`, [female?.id || null, male?.id || null,
        req.body.couple.married_years || null, req.body.couple.infertility_type || null, req.body.couple.notes || null], c);
      couple.partner = partner;
    }
    return { patient, couple };
  });
  audit(req.user.sub, 'register', 'patient', out.patient.id);
  res.status(201).json(out);
});

r.get('/:key', auth(), async (req, res) => {
  const p = await findPatient(req.params.key);
  await assertPatient(req, p.id);
  res.json(p);
});

r.patch('/:id', auth('receptionist', 'doctor', 'nurse'), async (req, res) => {
  const allowed = ['full_name', 'dob', 'phone', 'alt_phone', 'email', 'address', 'city', 'blood_group', 'allergies', 'preferred_lang'];
  const keys = Object.keys(req.body || {}).filter(k => allowed.includes(k));
  if (!keys.length) throw bad('Nothing to update');
  const p = await db.one(`UPDATE patients SET ${keys.map((k, i) => `${k}=$${i + 2}`).join(',')} WHERE id=$1 RETURNING ${COLS}`,
    [req.params.id, ...keys.map(k => req.body[k])]);
  if (!p) throw notFound();
  audit(req.user.sub, 'update', 'patient', p.id, req.body);
  res.json(p);
});

/**
 * Complete patient history by UHID / phone / id — the doctor's "enter ID, see everything" screen.
 * All sections are fetched in parallel; each table is hit once using its patient_id index.
 */
export async function patientHistory(patient) {
  const id = patient.id;
  const [encounters, notes, investigations, prescriptions, procedures, couples, bills] = await Promise.all([
    db.many(`SELECT e.id,e.kind,e.stage,e.outcome,e.visit_date,e.opened_at,e.closed_at,e.chief_complaint,e.is_emergency,e.referred_to,e.parent_id,
        d.name AS dept, d.code AS dept_code, d.theme_color, s.full_name AS doctor,
        a.admitted_at, a.discharged_at, a.provisional_dx, a.discharge_summary, b.bed_no, w.name AS ward
      FROM encounters e JOIN departments d ON d.id=e.dept_id LEFT JOIN staff s ON s.id=e.doctor_id
      LEFT JOIN admissions a ON a.encounter_id=e.id LEFT JOIN beds b ON b.id=a.bed_id LEFT JOIN wards w ON w.id=b.ward_id
      WHERE e.patient_id=$1 ORDER BY e.opened_at DESC LIMIT 200`, [id]),
    db.many(`SELECT n.id,n.encounter_id,n.note_type,n.vitals,n.complaints,n.findings,n.diagnosis,n.icd10,n.plan,n.created_at,s.full_name AS author
      FROM clinical_notes n JOIN staff s ON s.id=n.author_id WHERE n.patient_id=$1 ORDER BY n.created_at DESC LIMIT 300`, [id]),
    db.many(`SELECT o.id,o.encounter_id,o.category,o.phase,o.status,o.ordered_at,o.reported_at,o.result_text,o.result_values,o.report_key,
        c.name, c.code, c.ref_range FROM investigation_orders o JOIN investigation_catalog c ON c.id=o.item_id
      WHERE o.patient_id=$1 ORDER BY o.ordered_at DESC LIMIT 300`, [id]),
    db.many(`SELECT p.id,p.encounter_id,p.advice,p.follow_up_on,p.dispensed,p.created_at,s.full_name AS doctor,
        COALESCE(json_agg(json_build_object('medicine_id',i.medicine_id,'drug',i.drug_text,'dose',i.dose,'frequency',i.frequency,'days',i.duration_days,
          'instructions',i.instructions,'qty',i.qty) ORDER BY i.id) FILTER (WHERE i.id IS NOT NULL),'[]') AS items
      FROM prescriptions p JOIN staff s ON s.id=p.prescribed_by LEFT JOIN prescription_items i ON i.prescription_id=p.id
      WHERE p.patient_id=$1 GROUP BY p.id,s.full_name ORDER BY p.created_at DESC LIMIT 100`, [id]),
    db.many(`SELECT pr.id,pr.encounter_id,pr.name,pr.status,pr.scheduled_at,pr.ended_at,pr.anaesthesia,pr.op_notes,s.full_name AS surgeon
      FROM procedures pr JOIN encounters e ON e.id=pr.encounter_id LEFT JOIN staff s ON s.id=pr.surgeon_id
      WHERE e.patient_id=$1 ORDER BY pr.created_at DESC`, [id]),
    db.many(`SELECT c.*, f.full_name AS female_name, f.uhid AS female_uhid, m.full_name AS male_name, m.uhid AS male_uhid,
        (SELECT COALESCE(json_agg(json_build_object('id',y.id,'cycle_no',y.cycle_no,'protocol',y.protocol,'status',y.status,'outcome',y.outcome,'start_date',y.start_date) ORDER BY y.cycle_no),'[]')
           FROM ivf_cycles y WHERE y.couple_id=c.id) AS cycles
      FROM couples c LEFT JOIN patients f ON f.id=c.female_patient_id LEFT JOIN patients m ON m.id=c.male_patient_id
      WHERE c.female_patient_id=$1 OR c.male_patient_id=$1`, [id]),
    db.many(`SELECT id,bill_no,kind,status,net,paid,created_at,encounter_id FROM bills WHERE patient_id=$1 ORDER BY created_at DESC LIMIT 100`, [id]),
  ]);
  return {
    patient, encounters, notes, investigations, prescriptions, procedures, couples,
    bills: bills.map(b => ({ ...b, net: toRupees(b.net), paid: toRupees(b.paid), due: toRupees(b.net - b.paid) })),
    summary: {
      visits: encounters.filter(e => e.kind === 'OP').length,
      admissions: encounters.filter(e => e.kind === 'IP').length,
      last_visit: encounters[0]?.opened_at || null,
      last_diagnosis: notes.find(n => n.diagnosis)?.diagnosis || null,
      due: toRupees(bills.reduce((s, b) => s + (b.status !== 'cancelled' ? b.net - b.paid : 0), 0)),
    },
  };
}

r.get('/:key/history', auth('doctor', 'nurse', 'receptionist', 'billing', 'lab_tech', 'radiology_tech', 'pharmacist'), async (req, res) => {
  const p = await findPatient(req.params.key);
  await assertPatient(req, p.id);
  audit(req.user.sub, 'view_history', 'patient', p.id);
  res.json(await patientHistory(p));
});

export default r;
