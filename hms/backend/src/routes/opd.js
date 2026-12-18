// OPD + Emergency + live queue + the doctor's consultation desk
import { Router } from 'express';
import { db, tx, auth, bad, need, todayLocal, toPaise, toRupees, audit, config } from '../core.js';
import { ready } from '../upgrade.js';
import { nextUhid } from '../services/ids.js';
import { doctorOf, encMine, assertEncounter, assertPatient } from '../services/scope.js';
import { bookFollowUp } from '../services/followup.js';
import { setStage, getEncounter, nextToken, createBill, addItem, addPayment, admit, ipBill } from '../services/flow.js';
import { broadcastQueue, broadcastCounts, liveCounts, queueFor, emitTo } from '../realtime.js';
import { sendWhatsApp } from '../services/whatsapp.js';

const r = Router();

// ---------- OPD registration (reception) ----------
r.post('/opd/register', auth('receptionist'), async (req, res) => {
  const b = req.body || {};
  need(b, 'patient_id', 'dept_id', 'doctor_id');
  const day = todayLocal();
  const out = await tx(async (c) => {
    const doc = await db.one(`SELECT s.id,s.full_name,s.consult_fee,s.dept_id,d.consult_fee AS dept_fee,d.revisit_free_days,d.name AS dept
      FROM staff s JOIN departments d ON d.id=$2 WHERE s.id=$1 AND s.role='doctor' AND s.is_active`, [b.doctor_id, b.dept_id], c);
    if (!doc) throw bad('Doctor not found');
    const dup = await db.one(`SELECT id FROM encounters WHERE patient_id=$1 AND doctor_id=$2 AND visit_date=$3 AND kind='OP' AND closed_at IS NULL`,
      [b.patient_id, b.doctor_id, day], c);
    if (dup) throw bad('Patient already has an open visit with this doctor today');
    // Follow-up within N days with the same doctor is free
    const recent = await db.one(`SELECT 1 FROM encounters WHERE patient_id=$1 AND doctor_id=$2 AND kind='OP' AND stage='closed'
      AND visit_date >= $3::date - $4::int`, [b.patient_id, b.doctor_id, day, doc.revisit_free_days], c);
    const fee = recent ? 0 : (doc.consult_fee ?? doc.dept_fee);
    const token = await nextToken(c, b.doctor_id, day);
    let enc = await db.one(`INSERT INTO encounters(patient_id,couple_id,dept_id,doctor_id,kind,stage,visit_date,token_no,chief_complaint,created_by)
      VALUES ($1,$2,$3,$4,'OP','registered',$5,$6,$7,$8) RETURNING *`,
      [b.patient_id, b.couple_id || null, b.dept_id, b.doctor_id, day, token, b.complaint || null, req.user.sub], c);
    await db.q(`INSERT INTO encounter_events(encounter_id,stage,by_staff) VALUES ($1,'registered',$2)`, [enc.id, req.user.sub], c);
    const bill = await createBill(c, { patientId: b.patient_id, encounterId: enc.id, kind: 'OP', staffId: req.user.sub });
    await addItem(c, bill.id, { kind: 'consult', description: `Consultation – ${doc.full_name}${fee === 0 ? ' (follow-up, free)' : ''}`, unitPrice: fee });
    if (fee > 0 && b.payment?.mode) await addPayment(c, bill.id, { amount: fee, mode: b.payment.mode, refNo: b.payment.ref_no, staffId: req.user.sub });
    if (fee === 0 || b.payment?.mode) enc = await setStage(c, enc, 'waiting', req.user.sub, null, { queued_at: new Date() });
    if (b.appointment_id) await db.q(`UPDATE appointments SET status='checked_in', encounter_id=$2, patient_id=$3 WHERE id=$1`, [b.appointment_id, enc.id, b.patient_id], c);
    const p = await db.one('SELECT full_name,phone,preferred_lang,uhid FROM patients WHERE id=$1', [b.patient_id], c);
    return { enc, bill: await db.one('SELECT * FROM bills WHERE id=$1', [bill.id], c), p, doc, fee };
  });
  sendWhatsApp(out.p.phone, 'token_issued', [out.p.full_name, out.enc.token_no, out.doc.full_name], out.p.preferred_lang);
  await broadcastQueue(out.enc.doctor_id);
  audit(req.user.sub, 'opd_register', 'encounter', out.enc.id);
  res.status(201).json({ encounter: out.enc, token: out.enc.token_no, fee: toRupees(out.fee), bill: { ...out.bill, net: toRupees(out.bill.net), paid: toRupees(out.bill.paid) } });
});

// ---------- Emergency: straight to admission (skips OPD) ----------
r.post('/emergency', auth('receptionist', 'doctor', 'nurse'), async (req, res) => {
  await ready();                                   // make sure patient-ID tables exist
  const b = req.body || {};
  need(b, 'dept_id');
  const out = await tx(async (c) => {
    let pid = b.patient_id;
    if (!pid) {                                   // quick registration, details can be completed later
      need(b.patient || {}, 'full_name', 'gender');
      const p = await db.one(`INSERT INTO patients(uhid,full_name,gender,dob,phone,created_by,reg_dept_id) VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING id`,
        [await nextUhid(c, b.dept_id), b.patient.full_name, b.patient.gender, b.patient.age ? `${new Date().getFullYear() - b.patient.age}-01-01` : null,
         String(b.patient.phone || b.attendant_phone || '0000000000').replace(/\D/g, '').slice(-10), req.user.sub, b.dept_id], c);
      pid = p.id;
    }
    const enc = await admit(c, { patientId: pid, deptId: b.dept_id, doctorId: b.doctor_id || null, bedId: b.bed_id || null,
      source: 'emergency', provisionalDx: b.provisional_dx, complaint: b.complaint, attendantName: b.attendant_name,
      attendantPhone: b.attendant_phone, staffId: req.user.sub, isEmergency: true });
    if (b.advance?.amount) {
      const bill = await ipBill(c, enc.id);
      await addPayment(c, bill.id, { amount: toPaise(b.advance.amount), mode: b.advance.mode || 'cash', kind: 'advance', staffId: req.user.sub });
    }
    return enc;
  });
  emitTo('hospital', 'emergency:new', { encounterId: out.id, deptId: out.dept_id, complaint: out.chief_complaint });
  if (out.doctor_id) emitTo(`doctor:${out.doctor_id}`, 'alert', { level: 'high', text: `Emergency admission: ${b.complaint || ''}`, encounterId: out.id });
  broadcastCounts();
  audit(req.user.sub, 'emergency_admit', 'encounter', out.id);
  res.status(201).json(out);
});

// ---------- Live queue & counts ----------
r.get('/queue', auth(), async (req, res) => {
  const d = doctorOf(req);
  if (d) return res.json(await queueFor(d.id));                  // a doctor only ever gets their own queue
  if (req.query.doctor_id) return res.json(await queueFor(req.query.doctor_id));
  const rows = await db.many(`SELECT q.*, s.full_name AS doctor FROM v_live_queue q JOIN staff s ON s.id=q.doctor_id
    WHERE ($1::smallint IS NULL OR q.dept_id=$1) ORDER BY q.doctor_id, (stage IN ('in_consult','in_revisit')) DESC, is_emergency DESC, queued_at`,
    [req.query.dept_id || null]);
  res.json(rows);
});
r.get('/dashboard/counts', auth(), async (_req, res) => res.json(await liveCounts()));

// Today's board for reception: every OP visit today with its current stage and bill status
r.get('/opd/today', auth(), async (req, res) => {
  res.json(await db.many(`SELECT e.id,e.token_no,e.stage,e.outcome,e.queued_at,e.opened_at,e.dept_id,d.code AS dept_code,d.theme_color,
      e.doctor_id,(e.stage IN ('revisit_waiting','in_revisit')) AS is_revisit,s.full_name AS doctor,p.id AS patient_id,p.uhid,p.full_name,p.phone,p.gender,p.dob,e.chief_complaint,
      (SELECT COALESCE(sum(net-paid),0) FROM bills b WHERE b.encounter_id=e.id AND b.status<>'cancelled') AS due,
      EXISTS (SELECT 1 FROM prescriptions rx WHERE rx.encounter_id=e.id) AS has_rx,
      (SELECT array_agg(rx.id ORDER BY rx.id) FROM prescriptions rx WHERE rx.encounter_id=e.id) AS rx_ids
    FROM encounters e JOIN patients p ON p.id=e.patient_id JOIN departments d ON d.id=e.dept_id LEFT JOIN staff s ON s.id=e.doctor_id
    WHERE e.kind='OP' AND e.visit_date=$1 AND ($2::smallint IS NULL OR e.dept_id=$2) AND ($3::int IS NULL OR ${encMine('e', 3, 4)})
    ORDER BY d.id, e.doctor_id, e.token_no NULLS LAST, e.opened_at`,
    [todayLocal(), req.query.dept_id || null, doctorOf(req)?.id ?? null, doctorOf(req)?.dept ?? null]).then(rows => rows.map(x => ({ ...x, due: toRupees(x.due) }))));
});

// Doctor calls the next patient (or a specific one)
// One patient with a doctor at a time: the next one can be called only when the room is free
async function roomBusy(c, doctorId) {
  return db.one(`SELECT e.id, e.token_no, p.full_name FROM encounters e JOIN patients p ON p.id=e.patient_id
    WHERE e.doctor_id=$1 AND e.visit_date=$2 AND e.stage IN ('in_consult','in_revisit') LIMIT 1`, [doctorId, todayLocal()], c);
}
r.post('/queue/next', auth('doctor', 'receptionist'), async (req, res) => {
  const doctorId = req.user.role === 'doctor' ? req.user.sub : req.body.doctor_id;
  if (!doctorId) throw bad('Choose the doctor');
  const enc = await tx(async (c) => {
    const busy = await roomBusy(c, doctorId);
    if (busy) throw bad(`Token ${busy.token_no} (${busy.full_name}) is still with the doctor — finish that visit first`);
    const nxt = await db.one(`SELECT * FROM encounters WHERE doctor_id=$1 AND visit_date=$2 AND stage IN ('waiting','revisit_waiting')
      ORDER BY is_emergency DESC, queued_at LIMIT 1 FOR UPDATE SKIP LOCKED`, [doctorId, todayLocal()], c);
    if (!nxt) return null;
    return setStage(c, nxt, nxt.stage === 'waiting' ? 'in_consult' : 'in_revisit', req.user.sub);
  });
  if (!enc) return res.json({ empty: true });
  await afterCall(enc);
  res.json(enc);
});
r.post('/encounters/:id/call', auth('doctor', 'receptionist'), async (req, res) => {
  const enc = await tx(async (c) => {
    const e = await getEncounter(c, req.params.id, true);
    assertEncounter(req, e);
    if (!['waiting', 'revisit_waiting'].includes(e.stage)) throw bad(e.stage === 'registered' ? 'Collect the consultation fee first' : 'This patient is not waiting');
    const busy = await roomBusy(c, e.doctor_id);
    if (busy) throw bad(`Token ${busy.token_no} (${busy.full_name}) is still with the doctor — finish that visit first`);
    return setStage(c, e, e.stage === 'revisit_waiting' ? 'in_revisit' : 'in_consult', req.user.sub);
  });
  await afterCall(enc);
  res.json(enc);
});
async function afterCall(enc, { recall = false } = {}) {
  const p = await db.one(`SELECT p.full_name,p.uhid,p.phone,p.preferred_lang,s.full_name AS doctor,d.code AS dept_code
    FROM patients p, staff s, departments d WHERE p.id=$1 AND s.id=$2 AND d.id=$3`, [enc.patient_id, enc.doctor_id, enc.dept_id]);
  if (!recall) sendWhatsApp(p.phone, 'your_turn', [p.full_name, enc.token_no, p.doctor], p.preferred_lang);
  emitTo('display', 'display:call', { token: enc.token_no, doctorId: enc.doctor_id, doctor: p.doctor });
  // Ring the front desk and the department's nurses until someone sends the patient in
  const call = { encounterId: Number(enc.id), token: enc.token_no, name: p.full_name, uhid: p.uhid, doctor: p.doctor,
    doctorId: enc.doctor_id, deptCode: p.dept_code, recall, at: new Date().toISOString() };
  emitTo('role:receptionist', 'patient:called', call);
  emitTo(`dept:${enc.dept_id}`, 'patient:called', call);
  emitTo(`patient:${enc.patient_id}`, 'portal:called', { encounterId: Number(enc.id), token: enc.token_no, doctor: p.doctor });
  await broadcastQueue(enc.doctor_id);
}
const callClosed = (encounterId, by) => emitTo('hospital', 'patient:call-closed', { encounterId: Number(encounterId), by });

// Doctor rings again for the patient already called in
r.post('/encounters/:id/recall', auth('doctor'), async (req, res) => {
  const e = await getEncounter(undefined, req.params.id); assertEncounter(req, e);
  if (!['in_consult', 'in_revisit'].includes(e.stage)) throw bad('This patient is not called in');
  await afterCall(e, { recall: true });
  res.json({ ok: true });
});
// Front desk / nurse confirms the patient went in: stops the alarm on every screen
r.post('/encounters/:id/sent-in', auth('receptionist', 'nurse', 'doctor'), async (req, res) => {
  const e = await getEncounter(undefined, req.params.id);
  audit(req.user.sub, 'sent_in', 'encounter', e.id);
  emitTo(`doctor:${e.doctor_id}`, 'alert', { level: 'info', text: `Token ${e.token_no} is on the way in`, encounterId: e.id });
  callClosed(e.id, req.user.name);
  res.json({ ok: true });
});

// Put back in queue / skip (patient not present)
r.post('/encounters/:id/requeue', auth('doctor', 'receptionist'), async (req, res) => {
  const enc = await tx(async (c) => {
    const e = await getEncounter(c, req.params.id, true); assertEncounter(req, e);
    const back = e.stage === 'in_revisit' ? 'revisit_waiting' : 'waiting';
    return setStage(c, e, back, req.user.sub, 'Re-queued', { queued_at: new Date() });
  });
  await broadcastQueue(enc.doctor_id);
  callClosed(enc.id);
  res.json(enc);
});

// Reception marks that the patient is back with reports (when reports came from outside / manual)
r.post('/encounters/:id/revisit', auth('receptionist', 'doctor'), async (req, res) => {
  const enc = await tx(async (c) => setStage(c, await getEncounter(c, req.params.id, true), 'revisit_waiting', req.user.sub, 'Back with reports', { queued_at: new Date() }));
  await broadcastQueue(enc.doctor_id);
  res.json(enc);
});

r.post('/encounters/:id/cancel', auth('receptionist', 'doctor'), async (req, res) => {
  const enc = await tx(async (c) => setStage(c, await getEncounter(c, req.params.id, true), 'cancelled', req.user.sub, req.body?.reason, { outcome: 'cancelled' }));
  await broadcastQueue(enc.doctor_id);
  res.json(enc);
});

// Online appointments (website / portal) for the front desk
r.get('/appointments', auth(), async (req, res) => {
  res.json(await db.many(`SELECT a.*, d.code AS dept_code, d.name AS dept, s.full_name AS doctor, p.uhid
    FROM appointments a JOIN departments d ON d.id=a.dept_id LEFT JOIN staff s ON s.id=a.doctor_id LEFT JOIN patients p ON p.id=a.patient_id
    WHERE a.appt_date = COALESCE($1::date, $2::date) ORDER BY a.status, a.created_at`, [req.query.date || null, todayLocal()]));
});
// Next visit date entered by reception or the doctor: books the visit and WhatsApps the patient
r.post('/follow-ups', auth('receptionist', 'doctor', 'nurse'), async (req, res) => {
  need(req.body, 'patient_id', 'date');
  const b = req.body;
  if (doctorOf(req)) await assertPatient(req, b.patient_id);
  let deptId = b.dept_id, doctorId = b.doctor_id || null;
  if (b.encounter_id) { const e = await db.one('SELECT dept_id, doctor_id FROM encounters WHERE id=$1', [b.encounter_id]); deptId ||= e?.dept_id; doctorId ||= e?.doctor_id; }
  if (req.user.role === 'doctor') doctorId ||= req.user.sub;
  if (!doctorId) doctorId = (await db.one(`SELECT doctor_id FROM encounters WHERE patient_id=$1 AND doctor_id IS NOT NULL ${deptId ? 'AND dept_id=$2' : ''}
    ORDER BY opened_at DESC LIMIT 1`, deptId ? [b.patient_id, deptId] : [b.patient_id]))?.doctor_id || null;   // their usual doctor
  if (!deptId) deptId = (await db.one('SELECT reg_dept_id FROM patients WHERE id=$1', [b.patient_id]))?.reg_dept_id;
  if (!deptId) throw bad('Choose the department');
  let out;
  try {
    out = await tx((c) => bookFollowUp(c, { patientId: b.patient_id, date: b.date, deptId, doctorId, note: b.note, source: req.user.role === 'doctor' ? 'follow_up' : 'desk', staffId: req.user.sub }));
  } catch (e) { if (e.status === 400) throw bad(e.message); throw e; }
  audit(req.user.sub, 'book_follow_up', 'appointment', out?.id, { date: b.date });
  emitTo('role:receptionist', 'appointment:new', {});
  res.status(201).json(out);
});

r.post('/appointments/:id/status', auth('receptionist'), async (req, res) => {
  if (!['confirmed', 'cancelled', 'no_show'].includes(req.body.status)) throw bad('Invalid status');
  res.json(await db.one('UPDATE appointments SET status=$2 WHERE id=$1 RETURNING *', [req.params.id, req.body.status]));
});

// ---------- Doctor finishes consultation: one call does notes + tests + Rx + decision ----------
r.post('/encounters/:id/consult', auth('doctor'), async (req, res) => {
  const b = req.body || {};
  const decision = b.decision || (b.investigations?.length ? 'investigations' : b.prescription?.items?.length ? 'pharmacy' : 'close');
  if (!['investigations', 'pharmacy', 'close', 'admit'].includes(decision)) throw bad('Unknown decision');
  const out = await tx(async (c) => {
    const e = await getEncounter(c, req.params.id, true);
    assertEncounter(req, e);
    if (!['in_consult', 'in_revisit'].includes(e.stage)) throw bad('Call the patient in first');
    const noteType = e.stage === 'in_revisit' ? 'revisit' : 'consult';
    if (b.note) await insertNote(c, e, req.user.sub, noteType, b.note);

    let target = e, ipEnc = null;
    if (decision === 'admit') {
      ipEnc = await admit(c, { patientId: e.patient_id, deptId: e.dept_id, doctorId: e.doctor_id, coupleId: e.couple_id,
        bedId: b.admission?.bed_id || null, source: 'opd', parentId: e.id, provisionalDx: b.admission?.provisional_dx || b.note?.diagnosis,
        complaint: e.chief_complaint, attendantName: b.admission?.attendant_name, attendantPhone: b.admission?.attendant_phone, staffId: req.user.sub });
      target = ipEnc;
    }
    const orders = b.investigations?.length ? await orderInvestigations(c, target, b.investigations, req.user.sub, ipEnc ? 'pre_op' : 'primary') : [];
    const rx = b.prescription?.items?.length ? await insertPrescription(c, target, b.prescription, req.user.sub) : null;

    let next;
    if (decision === 'admit') next = await setStage(c, e, 'closed', req.user.sub, 'Admitted', { outcome: 'admitted' });
    else if (orders.length) next = await setStage(c, e, 'investigations', req.user.sub, `${orders.length} test(s) ordered`);
    else if (rx || await db.one('SELECT 1 FROM prescriptions WHERE encounter_id=$1 AND NOT dispensed LIMIT 1', [e.id], c))
      next = await setStage(c, e, 'pharmacy', req.user.sub);        // any prescription → pharmacy before going home
    else next = await setStage(c, e, 'closed', req.user.sub, null, { outcome: 'home' });
    return { encounter: next, admission: ipEnc, orders, prescription: rx };
  });
  await broadcastQueue(out.encounter.doctor_id);
  if (out.orders.length) { emitTo('role:lab_tech', 'worklist:changed', {}); emitTo('role:radiology_tech', 'worklist:changed', {}); }
  emitTo('role:pharmacist', 'pharmacy:changed', {});
  emitTo('hospital', 'queue:changed', {});
  broadcastCounts();
  if (out.orders.length && !out.admission) emitTo('role:receptionist', 'billing:due', { encounterId: out.encounter.id, text: 'Investigation bill pending' });
  audit(req.user.sub, 'consult', 'encounter', out.encounter.id, { decision });
  res.json(out);
});

export async function insertNote(c, e, authorId, noteType, n) {
  return db.one(`INSERT INTO clinical_notes(encounter_id,patient_id,author_id,note_type,vitals,complaints,findings,diagnosis,icd10,plan)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING *`,
    [e.id, e.patient_id, authorId, noteType, n.vitals ? JSON.stringify(n.vitals) : null, n.complaints || null, n.findings || null,
     n.diagnosis || null, n.icd10?.length ? n.icd10 : null, n.plan || null], c);
}

/** OP: one investigation bill, unpaid (patient pays at reception, then lab sees it).
 *  IP: charged straight to the running IP bill and sent to the lab immediately. */
export async function orderInvestigations(c, e, list, staffId, phase = 'primary') {
  const ids = list.map(x => typeof x === 'object' ? Number(x.item_id) : Number(x));
  const cat = await db.many('SELECT * FROM investigation_catalog WHERE id = ANY($1::int[]) AND is_active', [ids], c);
  if (cat.length !== new Set(ids).size) throw bad('Unknown investigation in order');
  const bill = e.kind === 'IP' ? await ipBill(c, e.id) : await createBill(c, { patientId: e.patient_id, encounterId: e.id, kind: 'OP', staffId });
  const orders = [];
  for (const x of list) {
    const item = cat.find(k => k.id === (typeof x === 'object' ? Number(x.item_id) : Number(x)));
    const o = await db.one(`INSERT INTO investigation_orders(encounter_id,patient_id,item_id,category,phase,status,is_urgent,clinical_note,ordered_by)
      VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9) RETURNING *`,
      [e.id, e.patient_id, item.id, item.category, phase, e.kind === 'IP' ? 'billed' : 'ordered', !!x.urgent, x.note || null, staffId], c);
    await addItem(c, bill.id, { kind: 'investigation', refId: o.id, description: item.name, unitPrice: item.price });
    orders.push({ ...o, name: item.name });
  }
  return orders;
}

export async function insertPrescription(c, e, p, staffId) {
  const rx = await db.one(`INSERT INTO prescriptions(encounter_id,patient_id,prescribed_by,advice,follow_up_on) VALUES ($1,$2,$3,$4,$5) RETURNING *`,
    [e.id, e.patient_id, staffId, p.advice || null, p.follow_up_on || null], c);
  if (p.follow_up_on) rx.follow_up = await bookFollowUp(c, { patientId: e.patient_id, date: p.follow_up_on, deptId: e.dept_id,
    doctorId: e.doctor_id || staffId, note: 'Review visit', source: 'follow_up', staffId });
  for (const i of p.items) {
    if (!i.drug_text && !i.medicine_id) continue;
    let name = i.drug_text;
    if (i.medicine_id && !name) name = (await db.one('SELECT name||\' \'||COALESCE(strength,\'\') AS n FROM medicines WHERE id=$1', [i.medicine_id], c))?.n;
    await db.q(`INSERT INTO prescription_items(prescription_id,medicine_id,drug_text,dose,frequency,duration_days,route,instructions,qty)
      VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`, [rx.id, i.medicine_id || null, name, i.dose || null, i.frequency || null,
      i.duration_days || null, i.route || null, i.instructions || null, i.qty || 1], c);
  }
  return rx;
}

// ---------- Encounter detail & lists ----------
r.get('/encounters/:id', auth(), async (req, res) => {
  const id = req.params.id;
  const e = await db.one(`SELECT e.*, p.uhid,p.full_name,p.gender,p.dob,p.phone,p.allergies,p.blood_group,
      d.name AS dept,d.code AS dept_code,d.theme_color, s.full_name AS doctor
    FROM encounters e JOIN patients p ON p.id=e.patient_id JOIN departments d ON d.id=e.dept_id LEFT JOIN staff s ON s.id=e.doctor_id WHERE e.id=$1`, [id]);
  if (!e) throw bad('Visit not found');
  assertEncounter(req, e);
  const [notes, orders, rx, procs, adm, bills, events] = await Promise.all([
    db.many(`SELECT n.*, s.full_name AS author FROM clinical_notes n JOIN staff s ON s.id=n.author_id WHERE encounter_id=$1 ORDER BY created_at`, [id]),
    db.many(`SELECT o.*, c.name, c.ref_range FROM investigation_orders o JOIN investigation_catalog c ON c.id=o.item_id WHERE encounter_id=$1 ORDER BY ordered_at`, [id]),
    db.many(`SELECT p.*, (SELECT json_agg(i ORDER BY i.id) FROM prescription_items i WHERE i.prescription_id=p.id) AS items FROM prescriptions p WHERE encounter_id=$1 ORDER BY created_at`, [id]),
    db.many(`SELECT pr.*, s.full_name AS surgeon FROM procedures pr LEFT JOIN staff s ON s.id=pr.surgeon_id WHERE encounter_id=$1 ORDER BY created_at`, [id]),
    db.one(`SELECT a.*, b.bed_no, w.name AS ward FROM admissions a LEFT JOIN beds b ON b.id=a.bed_id LEFT JOIN wards w ON w.id=b.ward_id WHERE encounter_id=$1`, [id]),
    db.many(`SELECT * FROM bills WHERE encounter_id=$1 ORDER BY id`, [id]),
    db.many(`SELECT ev.stage, ev.note, ev.at, s.full_name AS by FROM encounter_events ev LEFT JOIN staff s ON s.id=ev.by_staff WHERE encounter_id=$1 ORDER BY ev.at`, [id]),
  ]);
  res.json({ ...e, notes, orders, prescriptions: rx, procedures: procs, admission: adm, events,
    bills: bills.map(b => ({ ...b, gross: toRupees(b.gross), net: toRupees(b.net), paid: toRupees(b.paid), discount: toRupees(b.discount) })) });
});

r.get('/encounters', auth(), async (req, res) => {
  const { kind, active, dept_id, stage, doctor_id } = req.query;
  res.json(await db.many(`SELECT e.id,e.kind,e.stage,e.token_no,e.visit_date,e.opened_at,e.is_emergency,e.chief_complaint,e.dept_id,
      d.code AS dept_code,d.theme_color,p.id AS patient_id,p.uhid,p.full_name,p.gender,p.dob,s.full_name AS doctor,
      a.admitted_at,a.provisional_dx,b.bed_no,w.name AS ward
    FROM encounters e JOIN patients p ON p.id=e.patient_id JOIN departments d ON d.id=e.dept_id LEFT JOIN staff s ON s.id=e.doctor_id
    LEFT JOIN admissions a ON a.encounter_id=e.id LEFT JOIN beds b ON b.id=a.bed_id LEFT JOIN wards w ON w.id=b.ward_id
    WHERE ($1::encounter_kind IS NULL OR e.kind=$1) AND ($2::boolean IS NOT TRUE OR e.closed_at IS NULL)
      AND ($3::smallint IS NULL OR e.dept_id=$3) AND ($4::encounter_stage IS NULL OR e.stage=$4) AND ($5::int IS NULL OR e.doctor_id=$5)
      AND ($6::int IS NULL OR ${encMine('e', 6, 7)})
    ORDER BY e.opened_at DESC LIMIT 300`, [kind || null, active === '1' || active === 'true', dept_id || null, stage || null, doctor_id || null,
      doctorOf(req)?.id ?? null, doctorOf(req)?.dept ?? null]));
});

// Notes on any encounter (IP daily notes, nursing notes, vitals)
r.post('/encounters/:id/notes', auth('doctor', 'nurse'), async (req, res) => {
  const e = await getEncounter(undefined, req.params.id); assertEncounter(req, e);
  const type = req.body.note_type || (req.user.role === 'nurse' ? 'nursing' : 'ip_daily');
  const n = await insertNote(undefined, e, req.user.sub, type, req.body);
  emitTo(`doctor:${e.doctor_id}`, 'encounter:note', { encounterId: e.id });
  res.status(201).json(n);
});

// Extra investigations / prescription later in the stay (IP or OP)
r.post('/encounters/:id/investigations', auth('doctor'), async (req, res) => {
  const orders = await tx(async (c) => {
    const e = await getEncounter(c, req.params.id, true); assertEncounter(req, e);
    return orderInvestigations(c, e, req.body.items || [], req.user.sub, req.body.phase || (e.kind === 'IP' ? 'pre_op' : 'primary'));
  });
  emitTo('role:lab_tech', 'worklist:changed', {}); emitTo('role:radiology_tech', 'worklist:changed', {});
  res.status(201).json(orders);
});
r.post('/encounters/:id/prescriptions', auth('doctor'), async (req, res) => {
  if (!(req.body?.items || []).some(i => i.drug_text || i.medicine_id)) throw bad('Add at least one medicine');
  const rx = await tx(async (c) => {
    const e = await getEncounter(c, req.params.id);
    assertEncounter(req, e);
    if (e.closed_at) throw bad('This visit is already closed');
    return insertPrescription(c, e, req.body, req.user.sub);
  });
  emitTo('role:pharmacist', 'pharmacy:changed', {});
  emitTo('hospital', 'queue:changed', {});
  broadcastCounts();
  audit(req.user.sub, 'prescribe', 'prescription', rx.id);
  res.status(201).json(rx);
});

// One prescription with everything needed to print it (patient, doctor, visit notes, tests)
r.get('/prescriptions/:id', auth(), async (req, res) => {
  const rx = await db.one(`SELECT rx.*, e.kind, e.token_no, e.visit_date, e.chief_complaint, e.id AS encounter_id,
      p.uhid, p.full_name, p.gender, p.dob, p.phone, p.city, p.address, p.allergies, p.blood_group,
      d.name AS dept, d.code AS dept_code, s.full_name AS doctor, s.qualification, s.reg_no, s.designation,
      b.bed_no, w.name AS ward
    FROM prescriptions rx JOIN encounters e ON e.id=rx.encounter_id JOIN patients p ON p.id=rx.patient_id
    JOIN departments d ON d.id=e.dept_id JOIN staff s ON s.id=rx.prescribed_by
    LEFT JOIN admissions a ON a.encounter_id=e.id LEFT JOIN beds b ON b.id=a.bed_id LEFT JOIN wards w ON w.id=b.ward_id
    WHERE rx.id=$1`, [req.params.id]);
  if (!rx) throw bad('Prescription not found');
  if (doctorOf(req) && Number(rx.prescribed_by) !== doctorOf(req).id) assertEncounter(req, await db.one('SELECT doctor_id, dept_id FROM encounters WHERE id=$1', [rx.encounter_id]));
  if (req.user.role === 'patient' && Number(req.user.sub) !== Number(rx.patient_id)) throw bad('Prescription not found');
  const [items, notes, orders] = await Promise.all([
    db.many('SELECT * FROM prescription_items WHERE prescription_id=$1 ORDER BY id', [rx.id]),
    db.many(`SELECT vitals, complaints, findings, diagnosis, plan FROM clinical_notes WHERE encounter_id=$1 ORDER BY created_at DESC LIMIT 1`, [rx.encounter_id]),
    db.many(`SELECT c.name, o.status FROM investigation_orders o JOIN investigation_catalog c ON c.id=o.item_id WHERE o.encounter_id=$1 ORDER BY o.ordered_at`, [rx.encounter_id]),
  ]);
  res.json({ ...rx, items, note: notes[0] || null, orders, hospital: config.hospitalName });
});

export default r;
