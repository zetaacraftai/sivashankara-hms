// Patient-flow engine: the doctor's handwritten flow, enforced in one place.
//
//  OPD:  registered → waiting → in_consult ─┬→ investigations → revisit_waiting → in_revisit ─┐
//                                           ├→ pharmacy → closed (home)                       │
//                                           ├→ closed (home)              ←────────────────────┘ (same choices)
//                                           └→ [admit] → new IP encounter, OP closed 'admitted'
//  IP:   admitted → procedure_planned → pre_op (INV sec) → in_procedure → post_op
//                 → discharge_initiated → discharged (home) | referred (higher centre)
//  Emergency skips OPD and creates the IP encounter directly.
import { db, bad, notFound, billNoFor } from '../core.js';

export const TRANSITIONS = {
  registered:          ['waiting', 'cancelled'],
  waiting:             ['in_consult', 'cancelled'],
  in_consult:          ['investigations', 'pharmacy', 'closed', 'waiting'],
  investigations:      ['revisit_waiting', 'cancelled'],
  revisit_waiting:     ['in_revisit', 'cancelled'],
  in_revisit:          ['investigations', 'pharmacy', 'closed', 'revisit_waiting'],
  pharmacy:            ['closed'],
  admitted:            ['procedure_planned', 'pre_op', 'post_op', 'discharge_initiated'],
  procedure_planned:   ['pre_op', 'in_procedure', 'admitted', 'discharge_initiated'],
  pre_op:              ['in_procedure', 'procedure_planned', 'admitted'],
  in_procedure:        ['post_op'],
  post_op:             ['procedure_planned', 'admitted', 'discharge_initiated'],
  discharge_initiated: ['discharged', 'referred', 'post_op', 'admitted'],
};
const TERMINAL = ['closed', 'discharged', 'referred', 'cancelled'];

export async function getEncounter(c, id, lock = false) {
  const e = await db.one(`SELECT * FROM encounters WHERE id=$1 ${lock ? 'FOR UPDATE' : ''}`, [id], c);
  if (!e) throw notFound('Visit not found');
  return e;
}

/** Move an encounter to a new stage (validated) and write the timeline event. */
export async function setStage(c, enc, stage, staffId, note = null, extra = {}) {
  if (enc.stage !== stage && !(TRANSITIONS[enc.stage] || []).includes(stage) && stage !== 'cancelled')
    throw bad(`Cannot move from ${enc.stage} to ${stage}`);
  const sets = ['stage=$2'], vals = [enc.id, stage];
  if (TERMINAL.includes(stage)) sets.push('closed_at=now()');
  for (const [k, v] of Object.entries(extra)) { vals.push(v); sets.push(`${k}=$${vals.length}`); }
  const row = await db.one(`UPDATE encounters SET ${sets.join(',')} WHERE id=$1 RETURNING *`, vals, c);
  await db.q('INSERT INTO encounter_events(encounter_id,stage,by_staff,note) VALUES ($1,$2,$3,$4)', [enc.id, stage, staffId, note], c);
  return row;
}

export async function nextToken(c, doctorId, day) {
  const r = await db.one(`INSERT INTO token_counters(doctor_id,day,last_token) VALUES ($1,$2,1)
    ON CONFLICT (doctor_id,day) DO UPDATE SET last_token = token_counters.last_token + 1 RETURNING last_token`, [doctorId, day], c);
  return r.last_token;
}

/** Create a bill. IP encounters keep ONE open bill that collects every charge until discharge. */
export async function createBill(c, { patientId, encounterId, kind, staffId }) {
  const n = await db.one(`SELECT nextval('bill_seq') AS n`, [], c);
  return db.one(`INSERT INTO bills(bill_no,patient_id,encounter_id,kind,created_by) VALUES ($1,$2,$3,$4,$5) RETURNING *`,
    [billNoFor(n.n), patientId, encounterId, kind, staffId], c);
}
export async function ipBill(c, encounterId) {
  const b = await db.one(`SELECT * FROM bills WHERE encounter_id=$1 AND kind='IP' AND status='open'`, [encounterId], c);
  if (!b) throw bad('No open IP bill for this admission');
  return b;
}
export async function addItem(c, billId, { kind, refId = null, description, qty = 1, unitPrice }) {
  return db.one(`INSERT INTO bill_items(bill_id,kind,ref_id,description,qty,unit_price,amount)
    VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`, [billId, kind, refId, description, qty, unitPrice, qty * unitPrice], c);
}
export async function addPayment(c, billId, { amount, mode = 'cash', kind = 'payment', refNo = null, staffId }) {
  if (!(amount > 0)) return null;
  return db.one(`INSERT INTO payments(bill_id,kind,mode,amount,ref_no,received_by) VALUES ($1,$2,$3,$4,$5,$6) RETURNING *`,
    [billId, kind, mode, amount, refNo, staffId], c);
}

/** Create the IP encounter + admission + open IP bill + bed allocation. Used by OPD→admit and Emergency. */
export async function admit(c, { patientId, deptId, doctorId, bedId, source, parentId = null, coupleId = null,
  provisionalDx, complaint, attendantName, attendantPhone, staffId, isEmergency = false }) {
  if (!bedId) {                                                   // a room booked for this patient is used automatically
    const booked = await db.one(`SELECT id FROM beds WHERE reserved_patient_id=$1 AND status='blocked' ORDER BY reserved_from NULLS LAST LIMIT 1`, [patientId], c);
    if (booked) bedId = booked.id;
  }
  if (bedId) {
    const bed = await db.one(`SELECT * FROM beds WHERE id=$1 FOR UPDATE`, [bedId], c);
    if (bed && bed.status === 'blocked' && Number(bed.reserved_patient_id) === Number(patientId)) bed.status = 'free';   // their own booking
    if (!bed) throw notFound('Bed not found');
    if (bed.status !== 'free') throw bad(`Bed ${bed.bed_no} is ${bed.status}`);
  }
  const enc = await db.one(`INSERT INTO encounters(patient_id,couple_id,dept_id,doctor_id,kind,stage,parent_id,is_emergency,chief_complaint,created_by)
    VALUES ($1,$2,$3,$4,'IP','admitted',$5,$6,$7,$8) RETURNING *`,
    [patientId, coupleId, deptId, doctorId, parentId, isEmergency, complaint, staffId], c);
  await db.q('INSERT INTO encounter_events(encounter_id,stage,by_staff,note) VALUES ($1,$2,$3,$4)',
    [enc.id, 'admitted', staffId, isEmergency ? 'Emergency admission' : 'Admitted from OPD'], c);
  await db.q(`INSERT INTO admissions(encounter_id,source,bed_id,provisional_dx,attendant_name,attendant_phone)
    VALUES ($1,$2,$3,$4,$5,$6)`, [enc.id, source, bedId || null, provisionalDx, attendantName, attendantPhone], c);
  if (bedId) {
    await db.q(`UPDATE beds SET status='occupied', current_encounter_id=$2, reserved_patient_id=NULL, reserved_from=NULL, reserved_note=NULL, reserved_by=NULL, reserved_at=NULL WHERE id=$1`, [bedId, enc.id], c);
    await db.q(`INSERT INTO bed_movements(encounter_id,bed_id) VALUES ($1,$2)`, [enc.id, bedId], c);
  }
  await createBill(c, { patientId, encounterId: enc.id, kind: 'IP', staffId });
  return enc;
}

/** Bed-day charges for the whole stay (any part of a calendar day counts as one day). */
export async function postBedCharges(c, encounterId, billId) {
  const rows = await db.many(`SELECT bm.*, w.name AS ward, w.daily_rate, b.bed_no FROM bed_movements bm
    JOIN beds b ON b.id=bm.bed_id JOIN wards w ON w.id=b.ward_id WHERE bm.encounter_id=$1 ORDER BY bm.from_at`, [encounterId], c);
  for (const r of rows) {
    const end = r.to_at ? new Date(r.to_at) : new Date();
    const days = Math.max(1, Math.ceil((end - new Date(r.from_at)) / 86400000));
    await addItem(c, billId, { kind: 'bed', refId: r.id, description: `${r.ward} – Bed ${r.bed_no} (${days} day${days > 1 ? 's' : ''})`, qty: days, unitPrice: r.daily_rate });
  }
}
