// IVF: couples (one partner optional), treatment cycles, cycle events, embryology
import { Router } from 'express';
import { db, tx, auth, bad, notFound, audit } from '../core.js';

const r = Router();
const ivfStaff = auth('doctor', 'nurse', 'lab_tech', 'receptionist');

r.get('/couples', ivfStaff, async (req, res) => {
  const q = String(req.query.q || '').trim();
  res.json(await db.many(`SELECT c.*, f.uhid AS female_uhid, f.full_name AS female_name, m.uhid AS male_uhid, m.full_name AS male_name,
      (SELECT count(*) FROM ivf_cycles y WHERE y.couple_id=c.id) AS cycles,
      (SELECT status FROM ivf_cycles y WHERE y.couple_id=c.id ORDER BY cycle_no DESC LIMIT 1) AS current_status
    FROM couples c LEFT JOIN patients f ON f.id=c.female_patient_id LEFT JOIN patients m ON m.id=c.male_patient_id
    WHERE $1='' OR f.uhid ILIKE $1||'%' OR m.uhid ILIKE $1||'%' OR lower(f.full_name) LIKE lower($1)||'%' OR lower(m.full_name) LIKE lower($1)||'%' OR f.phone LIKE $1||'%'
    ORDER BY c.created_at DESC LIMIT 100`, [q]));
});

// Link existing patients as a couple (either side optional)
r.post('/couples', auth('doctor', 'receptionist', 'nurse'), async (req, res) => {
  const { female_patient_id, male_patient_id, married_years, infertility_type, notes } = req.body || {};
  if (!female_patient_id && !male_patient_id) throw bad('Select at least one partner');
  const c = await db.one(`INSERT INTO couples(female_patient_id,male_patient_id,married_years,infertility_type,notes) VALUES ($1,$2,$3,$4,$5) RETURNING *`,
    [female_patient_id || null, male_patient_id || null, married_years || null, infertility_type || null, notes || null]);
  res.status(201).json(c);
});

r.patch('/couples/:id', auth('doctor', 'receptionist'), async (req, res) => {
  const c = await db.one(`UPDATE couples SET female_patient_id=COALESCE($2,female_patient_id), male_patient_id=COALESCE($3,male_patient_id),
    married_years=COALESCE($4,married_years), infertility_type=COALESCE($5,infertility_type), notes=COALESCE($6,notes) WHERE id=$1 RETURNING *`,
    [req.params.id, req.body.female_patient_id, req.body.male_patient_id, req.body.married_years, req.body.infertility_type, req.body.notes]);
  res.json(c);
});

r.get('/couples/:id', ivfStaff, async (req, res) => {
  const c = await db.one(`SELECT c.*, f.uhid AS female_uhid, f.full_name AS female_name, f.dob AS female_dob, m.uhid AS male_uhid, m.full_name AS male_name, m.dob AS male_dob
    FROM couples c LEFT JOIN patients f ON f.id=c.female_patient_id LEFT JOIN patients m ON m.id=c.male_patient_id WHERE c.id=$1`, [req.params.id]);
  if (!c) throw notFound();
  const cycles = await db.many(`SELECT y.*, s.full_name AS doctor,
      (SELECT COALESCE(json_agg(ev ORDER BY ev.event_date, ev.id),'[]') FROM ivf_cycle_events ev WHERE ev.cycle_id=y.id) AS events,
      (SELECT COALESCE(json_agg(em ORDER BY em.embryo_no),'[]') FROM embryos em WHERE em.cycle_id=y.id) AS embryos
    FROM ivf_cycles y LEFT JOIN staff s ON s.id=y.doctor_id WHERE y.couple_id=$1 ORDER BY y.cycle_no DESC`, [c.id]);
  res.json({ ...c, cycles });
});

r.post('/couples/:id/cycles', auth('doctor'), async (req, res) => {
  const b = req.body || {};
  const y = await tx(async (c) => {
    const n = await db.one('SELECT COALESCE(max(cycle_no),0)+1 AS n FROM ivf_cycles WHERE couple_id=$1', [req.params.id], c);
    return db.one(`INSERT INTO ivf_cycles(couple_id,cycle_no,protocol,status,lmp,start_date,doctor_id,notes) VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING *`,
      [req.params.id, n.n, b.protocol || null, b.status || 'planned', b.lmp || null, b.start_date || null, req.user.sub, b.notes || null], c);
  });
  audit(req.user.sub, 'ivf_cycle', 'ivf_cycles', y.id);
  res.status(201).json(y);
});

r.patch('/cycles/:id', auth('doctor', 'lab_tech'), async (req, res) => {
  const allowed = ['protocol', 'status', 'lmp', 'start_date', 'outcome', 'notes'];
  const keys = Object.keys(req.body || {}).filter(k => allowed.includes(k));
  if (!keys.length) throw bad('Nothing to update');
  const y = await db.one(`UPDATE ivf_cycles SET ${keys.map((k, i) => `${k}=$${i + 2}`).join(',')} WHERE id=$1 RETURNING *`, [req.params.id, ...keys.map(k => req.body[k])]);
  res.json(y);
});

// Scan / trigger / OPU / ET / beta-hCG — free-form data JSON keeps one table for every event type
r.post('/cycles/:id/events', auth('doctor', 'nurse', 'lab_tech'), async (req, res) => {
  const { event_type, event_date, data, advance_status } = req.body || {};
  if (!event_type) throw bad('event_type is required');
  const ev = await db.one(`INSERT INTO ivf_cycle_events(cycle_id,event_type,event_date,data,by_staff) VALUES ($1,$2,COALESCE($3::date,current_date),$4,$5) RETURNING *`,
    [req.params.id, event_type, event_date || null, data ? JSON.stringify(data) : null, req.user.sub]);
  if (advance_status) await db.q('UPDATE ivf_cycles SET status=$2 WHERE id=$1', [req.params.id, advance_status]);
  res.status(201).json(ev);
});

r.post('/cycles/:id/embryos', auth('lab_tech', 'doctor'), async (req, res) => {
  const list = Array.isArray(req.body) ? req.body : [req.body];
  const out = await tx(async (c) => {
    const rows = [];
    let n = (await db.one('SELECT COALESCE(max(embryo_no),0) AS n FROM embryos WHERE cycle_id=$1', [req.params.id], c)).n;
    for (const e of list) rows.push(await db.one(`INSERT INTO embryos(cycle_id,embryo_no,day,grade,status,frozen_on,tank,canister,straw) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING *`,
      [req.params.id, ++n, e.day || null, e.grade || null, e.status || 'culturing', e.frozen_on || null, e.tank || null, e.canister || null, e.straw || null], c));
    return rows;
  });
  res.status(201).json(out);
});

r.patch('/embryos/:id', auth('lab_tech', 'doctor'), async (req, res) => {
  const allowed = ['day', 'grade', 'status', 'frozen_on', 'tank', 'canister', 'straw'];
  const keys = Object.keys(req.body || {}).filter(k => allowed.includes(k));
  if (!keys.length) throw bad('Nothing to update');
  res.json(await db.one(`UPDATE embryos SET ${keys.map((k, i) => `${k}=$${i + 2}`).join(',')} WHERE id=$1 RETURNING *`, [req.params.id, ...keys.map(k => req.body[k])]));
});

// Cryo inventory: every frozen embryo by tank
r.get('/cryo', ivfStaff, async (_req, res) => {
  res.json(await db.many(`SELECT em.*, y.cycle_no, c.id AS couple_id, f.full_name AS female_name, f.uhid AS female_uhid
    FROM embryos em JOIN ivf_cycles y ON y.id=em.cycle_id JOIN couples c ON c.id=y.couple_id LEFT JOIN patients f ON f.id=c.female_patient_id
    WHERE em.status='frozen' ORDER BY em.tank, em.canister, em.straw`));
});

export default r;
