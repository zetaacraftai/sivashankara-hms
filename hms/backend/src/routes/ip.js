// In-patient: beds, procedure registration → pre-op → procedure → post-op → discharge / refer
import { doctorOf, encMine, assertEncounter } from '../services/scope.js';
import { Router } from 'express';
import { db, tx, auth, bad, notFound, need, toPaise, toRupees, audit } from '../core.js';
import { setStage, getEncounter, admit, ipBill, addItem, postBedCharges } from '../services/flow.js';
import { broadcastCounts, emitTo } from '../realtime.js';
import { sendWhatsApp } from '../services/whatsapp.js';

const r = Router();

r.get('/beds', auth(), async (req, res) => {
  const rows = await db.many(`SELECT v.*, b.reserved_patient_id, b.reserved_from, b.reserved_note, b.reserved_at,
      rp.uhid AS reserved_uhid, rp.full_name AS reserved_name, rp.phone AS reserved_phone
    FROM v_bed_board v JOIN beds b ON b.id=v.bed_id LEFT JOIN patients rp ON rp.id=b.reserved_patient_id
    WHERE ($1::smallint IS NULL OR v.dept_id=$1 OR v.dept_id IS NULL) ORDER BY v.ward, v.bed_no`, [req.query.dept_id || null]);
  const d = doctorOf(req);
  if (d) for (const b of rows) if (b.reserved_patient_id) { b.reserved_name = 'Booked'; b.reserved_uhid = null; b.reserved_phone = null; }
  if (d && rows.some((b) => b.encounter_id)) {                     // a doctor sees names only on beds of their own patients
    const mine = new Set((await db.many(`SELECT e.id FROM encounters e WHERE e.kind='IP' AND e.closed_at IS NULL AND ${encMine('e', 1, 2)}`, [d.id, d.dept])).map((x) => Number(x.id)));
    for (const b of rows) if (b.encounter_id && !mine.has(Number(b.encounter_id))) { b.full_name = 'Occupied'; b.uhid = null; b.encounter_id = null; b.other_doctor = true; }
  }
  res.json(rows);
});
r.get('/wards', auth(), async (_req, res) => res.json((await db.many('SELECT * FROM wards ORDER BY id')).map(w => ({ ...w, daily_rate: toRupees(w.daily_rate) }))));

// Room booking: reception or admin holds a free bed for a patient (planned surgery, IVF day-care…).
// The bed shows as booked; when that patient is admitted the bed is used automatically.
r.post('/beds/:id/book', auth('receptionist'), async (req, res) => {
  need(req.body, 'patient_id');
  const b = await tx(async (c) => {
    const bed = await db.one('SELECT * FROM beds WHERE id=$1 FOR UPDATE', [req.params.id], c);
    if (!bed) throw notFound();
    if (bed.reserved_patient_id) throw bad(`Bed ${bed.bed_no} is already booked — choose another bed`);
    if (bed.status !== 'free') throw bad(`Bed ${bed.bed_no} is ${bed.status} — choose a free bed`);
    const other = await db.one(`SELECT b.bed_no, w.name AS ward FROM beds b JOIN wards w ON w.id=b.ward_id WHERE b.reserved_patient_id=$1`, [req.body.patient_id], c);
    if (other) throw bad(`This patient already has ${other.ward} ${other.bed_no} booked — cancel that booking first`);
    const open = await db.one(`SELECT 1 FROM encounters WHERE patient_id=$1 AND kind='IP' AND closed_at IS NULL`, [req.body.patient_id], c);
    if (open) throw bad('This patient is already admitted');
    return db.one(`UPDATE beds SET status='blocked', reserved_patient_id=$2, reserved_from=$3, reserved_note=$4, reserved_by=$5, reserved_at=now()
      WHERE id=$1 RETURNING *`, [bed.id, req.body.patient_id, req.body.from_date || null, req.body.note || null, req.user.sub], c);
  });
  audit(req.user.sub, 'book_bed', 'bed', b.id, { patient_id: req.body.patient_id });
  emitTo('hospital', 'beds:changed', {}); broadcastCounts();
  res.json(b);
});
r.post('/beds/:id/unbook', auth('receptionist'), async (req, res) => {
  const b = await db.one(`UPDATE beds SET status='free', reserved_patient_id=NULL, reserved_from=NULL, reserved_note=NULL, reserved_by=NULL, reserved_at=NULL
    WHERE id=$1 AND reserved_patient_id IS NOT NULL RETURNING *`, [req.params.id]);
  if (!b) throw bad('This bed has no booking');
  audit(req.user.sub, 'unbook_bed', 'bed', b.id);
  emitTo('hospital', 'beds:changed', {}); broadcastCounts();
  res.json(b);
});

r.post('/beds/:id/status', auth('nurse', 'receptionist'), async (req, res) => {
  if (!['free', 'cleaning', 'blocked'].includes(req.body.status)) throw bad('Invalid status');
  const b = await db.one(`UPDATE beds SET status=$2 WHERE id=$1 AND status<>'occupied' AND reserved_patient_id IS NULL RETURNING *`, [req.params.id, req.body.status]);
  if (!b && (await db.one('SELECT reserved_patient_id FROM beds WHERE id=$1', [req.params.id]))?.reserved_patient_id) throw bad('This bed is booked — cancel the booking first');
  if (!b) throw bad('Bed is occupied');
  emitTo('hospital', 'beds:changed', {}); broadcastCounts();
  res.json(b);
});

// Direct admission (planned surgery, IVF OPU day-care etc.)
r.post('/admissions', auth('receptionist', 'doctor'), async (req, res) => {
  need(req.body, 'patient_id', 'dept_id');
  const b = req.body;
  const enc = await tx(c => admit(c, { patientId: b.patient_id, deptId: b.dept_id, doctorId: b.doctor_id, bedId: b.bed_id, source: 'direct',
    coupleId: b.couple_id, provisionalDx: b.provisional_dx, complaint: b.complaint, attendantName: b.attendant_name, attendantPhone: b.attendant_phone, staffId: req.user.sub }));
  emitTo('hospital', 'beds:changed', {}); broadcastCounts();
  res.status(201).json(enc);
});

// Assign / transfer bed
r.post('/encounters/:id/bed', auth('nurse', 'receptionist', 'doctor'), async (req, res) => {
  await tx(async (c) => {
    const e = await getEncounter(c, req.params.id, true); assertEncounter(req, e);
    if (e.kind !== 'IP' || e.closed_at) throw bad('Not an active admission');
    const bed = await db.one('SELECT * FROM beds WHERE id=$1 FOR UPDATE', [req.body.bed_id], c);
    const ownBooking = bed && bed.status === 'blocked' && Number(bed.reserved_patient_id) === Number(e.patient_id);
    if (!bed || (bed.status !== 'free' && !ownBooking)) throw bad('Bed not free');
    const a = await db.one('SELECT * FROM admissions WHERE encounter_id=$1', [e.id], c);
    if (a.bed_id) {
      await db.q(`UPDATE beds SET status='cleaning', current_encounter_id=NULL WHERE id=$1`, [a.bed_id], c);
      await db.q(`UPDATE bed_movements SET to_at=now() WHERE encounter_id=$1 AND to_at IS NULL`, [e.id], c);
    }
    await db.q(`UPDATE beds SET status='occupied', current_encounter_id=$2, reserved_patient_id=NULL, reserved_from=NULL, reserved_note=NULL, reserved_by=NULL, reserved_at=NULL WHERE id=$1`, [bed.id, e.id], c);
    await db.q(`INSERT INTO bed_movements(encounter_id,bed_id) VALUES ($1,$2)`, [e.id, bed.id], c);
    await db.q(`UPDATE admissions SET bed_id=$2 WHERE encounter_id=$1`, [e.id, bed.id], c);
  });
  emitTo('hospital', 'beds:changed', {});
  res.json({ ok: true });
});

r.get('/catalog/procedures', auth(), async (req, res) => {
  const rows = await db.many(`SELECT * FROM procedure_catalog WHERE is_active AND ($1::smallint IS NULL OR dept_id=$1) ORDER BY name`, [req.query.dept_id || null]);
  res.json(rows.map(x => ({ ...x, package_price: toRupees(x.package_price) })));
});

// Tell the patient's doctor and the surgeon about a procedure step; `alarm` rings their screen for that many seconds
async function procAlert(encounterId, proc, title, body, alarm = 0) {
  const e = await db.one(`SELECT e.doctor_id, p.full_name, p.uhid, b.bed_no, w.name AS ward FROM encounters e JOIN patients p ON p.id=e.patient_id
    LEFT JOIN admissions a ON a.encounter_id=e.id LEFT JOIN beds b ON b.id=a.bed_id LEFT JOIN wards w ON w.id=b.ward_id WHERE e.id=$1`, [encounterId]);
  const msg = { title, body: `${e.full_name} (${e.uhid})${e.bed_no ? ` · ${e.ward} ${e.bed_no}` : ''} · ${proc.name}${body ? ` — ${body}` : ''}`,
    encounterId: Number(encounterId), procedureId: Number(proc.id), alarm, at: new Date().toISOString() };
  for (const id of new Set([e.doctor_id, proc.surgeon_id].filter(Boolean).map(Number))) emitTo(`doctor:${id}`, 'procedure:alert', msg);
}

// "Procedure Reg." — register the planned procedure; package price goes on the IP bill
r.post('/encounters/:id/procedures', auth('doctor'), async (req, res) => {
  const b = req.body || {};
  const out = await tx(async (c) => {
    const e = await getEncounter(c, req.params.id, true); assertEncounter(req, e);
    if (e.kind !== 'IP') throw bad('Procedures are registered on an admission');
    const cat = b.catalog_id ? await db.one('SELECT * FROM procedure_catalog WHERE id=$1', [b.catalog_id], c) : null;
    if (!cat && !b.name) throw bad('Choose a procedure');
    const p = await db.one(`INSERT INTO procedures(encounter_id,catalog_id,name,scheduled_at,surgeon_id,anaesthetist,anaesthesia,created_by)
      VALUES ($1,$2,$3,$4,$5,$6,$7,$8) RETURNING *`, [e.id, cat?.id || null, cat?.name || b.name, b.scheduled_at || null,
      b.surgeon_id || req.user.sub, b.anaesthetist || null, b.anaesthesia || null, req.user.sub], c);
    const bill = await ipBill(c, e.id);
    const price = cat ? cat.package_price : toPaise(b.price || 0);
    if (price) await addItem(c, bill.id, { kind: cat ? 'package' : 'procedure', refId: p.id, description: cat ? `${cat.name} (package)` : p.name, unitPrice: price });
    if (['admitted', 'post_op'].includes(e.stage)) await setStage(c, e, 'procedure_planned', req.user.sub, p.name);
    return p;
  });
  emitTo('role:nurse', 'ot:changed', {});
  procAlert(out.encounter_id, out, 'Procedure registered', out.scheduled_at ? `planned ${new Date(out.scheduled_at).toLocaleString('en-IN', { timeZone: 'Asia/Kolkata', dateStyle: 'medium', timeStyle: 'short' })}` : 'next: pre-op').catch(() => {});
  res.status(201).json(out);
});

// Move procedure through pre-op → in theatre → done (encounter stage follows)
r.patch('/procedures/:id', auth('doctor', 'nurse'), async (req, res) => {
  const b = req.body || {};
  const out = await tx(async (c) => {
    const p = await db.one('SELECT * FROM procedures WHERE id=$1 FOR UPDATE', [req.params.id], c);
    if (!p) throw notFound();
    const e = await getEncounter(c, p.encounter_id, true);
    const sets = [], vals = [p.id];
    const put = (k, v) => { vals.push(v); sets.push(`${k}=$${vals.length}`); };
    assertEncounter(req, e);
    for (const k of ['op_notes', 'post_op_orders', 'anaesthetist', 'anaesthesia', 'scheduled_at']) if (b[k] !== undefined) put(k, b[k]);
    if (b.pre_op_done) {                                             // pre-op checklist finished: ready for theatre
      if (p.status !== 'pre_op') throw bad('Start pre-op first');
      if (p.pre_op_done_at) throw bad('Pre-op is already marked complete');
      put('pre_op_done_at', new Date()); put('pre_op_done_by', req.user.sub);
    }
    if (b.status && b.status !== p.status) {
      put('status', b.status);
      const stageFor = { pre_op: 'pre_op', in_progress: 'in_procedure', done: 'post_op', cancelled: 'admitted' }[b.status];
      if (b.status === 'in_progress') put('started_at', new Date());
      if (b.status === 'done') put('ended_at', new Date());
      if (stageFor && e.stage !== stageFor) await setStage(c, e, stageFor, req.user.sub, `${p.name}: ${b.status}`);
    }
    if (!sets.length) return p;
    const np = await db.one(`UPDATE procedures SET ${sets.join(',')} WHERE id=$1 RETURNING *`, vals, c);
    if (b.op_notes && b.status === 'done')
      await db.q(`INSERT INTO clinical_notes(encounter_id,patient_id,author_id,note_type,findings,plan) VALUES ($1,$2,$3,'op_note',$4,$5)`,
        [e.id, e.patient_id, req.user.sub, b.op_notes, b.post_op_orders || null], c);
    return np;
  });
  emitTo('role:nurse', 'ot:changed', {}); broadcastCounts();
  if (b.pre_op_done) procAlert(out.encounter_id, out, 'Pre-op completed — ready for theatre', `marked by ${req.user.name}`, 15).catch(() => {});
  else if (b.status === 'pre_op') procAlert(out.encounter_id, out, 'Pre-op started', 'pre-op tests and checklist under way').catch(() => {});
  else if (b.status === 'in_progress') procAlert(out.encounter_id, out, 'Procedure started', '').catch(() => {});
  else if (b.status === 'done') procAlert(out.encounter_id, out, 'Procedure finished — post-op', '').catch(() => {});
  res.json(out);
});

r.get('/ot/schedule', auth(), async (req, res) => {
  const d = doctorOf(req);
  res.json(await db.many(`SELECT pr.*, p.uhid, p.full_name, s.full_name AS surgeon, d.code AS dept_code FROM procedures pr
    JOIN encounters e ON e.id=pr.encounter_id JOIN patients p ON p.id=e.patient_id JOIN departments d ON d.id=e.dept_id
    LEFT JOIN staff s ON s.id=pr.surgeon_id WHERE pr.status IN ('planned','pre_op','in_progress')
      AND ($1::int IS NULL OR ${encMine('e', 1, 2)} OR pr.surgeon_id=$1)
    ORDER BY pr.scheduled_at NULLS LAST`, [d?.id ?? null, d?.dept ?? null]));
});

// Discharge preview (bill estimate including bed-days so far)
r.get('/encounters/:id/discharge-preview', auth(), async (req, res) => {
  const bill = await db.one(`SELECT * FROM bills WHERE encounter_id=$1 AND kind='IP' AND status='open'`, [req.params.id]);
  if (!bill) throw bad('No open bill');
  const beds = await db.many(`SELECT bm.from_at, bm.to_at, w.daily_rate, w.name FROM bed_movements bm JOIN beds b ON b.id=bm.bed_id JOIN wards w ON w.id=b.ward_id WHERE bm.encounter_id=$1`, [req.params.id]);
  const bedCharge = beds.reduce((s, x) => s + Math.max(1, Math.ceil(((x.to_at ? new Date(x.to_at) : new Date()) - new Date(x.from_at)) / 86400000)) * x.daily_rate, 0);
  res.json({ bill_no: bill.bill_no, charges: toRupees(bill.gross), bed_charges: toRupees(bedCharge), discount: toRupees(bill.discount),
    total: toRupees(bill.gross + bedCharge - bill.discount), paid: toRupees(bill.paid), due: toRupees(bill.gross + bedCharge - bill.discount - bill.paid) });
});

// Discharge → home, or refer to a higher centre. Posts bed charges, finalises bill, frees bed.
r.post('/encounters/:id/discharge', auth('doctor'), async (req, res) => {
  const b = req.body || {};
  const type = b.type || 'home';
  if (!['home', 'referred', 'lama', 'death'].includes(type)) throw bad('Invalid discharge type');
  if (type === 'referred' && !b.referred_to) throw bad('Enter the hospital referred to');
  const out = await tx(async (c) => {
    let e = await getEncounter(c, req.params.id, true);
    if (e.kind !== 'IP' || e.closed_at) throw bad('Not an active admission');
    if (e.stage !== 'discharge_initiated') e = await setStage(c, e, 'discharge_initiated', req.user.sub);
    const a = await db.one('SELECT * FROM admissions WHERE encounter_id=$1', [e.id], c);
    await db.q(`UPDATE bed_movements SET to_at=now() WHERE encounter_id=$1 AND to_at IS NULL`, [e.id], c);
    const bill = await ipBill(c, e.id);
    await postBedCharges(c, e.id, bill.id);
    await db.q(`UPDATE bills SET status='final', finalized_at=now() WHERE id=$1`, [bill.id], c);
    if (a.bed_id) await db.q(`UPDATE beds SET status='cleaning', current_encounter_id=NULL WHERE id=$1`, [a.bed_id], c);
    await db.q(`UPDATE admissions SET discharged_at=now(), discharge_type=$2, referred_to=$3, discharge_summary=$4 WHERE encounter_id=$1`,
      [e.id, type, b.referred_to || null, b.summary || null], c);
    if (b.summary) await db.q(`INSERT INTO clinical_notes(encounter_id,patient_id,author_id,note_type,diagnosis,plan) VALUES ($1,$2,$3,'discharge_summary',$4,$5)`,
      [e.id, e.patient_id, req.user.sub, b.final_diagnosis || null, b.summary], c);
    const fin = await setStage(c, e, type === 'referred' ? 'referred' : 'discharged', req.user.sub, b.referred_to || null,
      { outcome: type, referred_to: b.referred_to || null });
    const nb = await db.one('SELECT * FROM bills WHERE id=$1', [bill.id], c);
    return { encounter: fin, bill: nb };
  });
  const p = await db.one('SELECT full_name,phone,preferred_lang FROM patients WHERE id=$1', [out.encounter.patient_id]);
  sendWhatsApp(p.phone, 'discharged', [p.full_name], p.preferred_lang);
  emitTo('hospital', 'beds:changed', {}); broadcastCounts();
  audit(req.user.sub, 'discharge', 'encounter', out.encounter.id, { type });
  res.json({ encounter: out.encounter, bill: { ...out.bill, net: toRupees(out.bill.net), paid: toRupees(out.bill.paid), due: toRupees(out.bill.net - out.bill.paid) } });
});

export default r;
