// Doctor isolation: a doctor sees only the patients under their own care.
//  - a visit/admission is "theirs" when doctor_id is the doctor, or it has no doctor yet and is in their department
//  - a patient is "theirs" when any of the patient's visits is theirs, or the patient has no visits yet and was
//    registered for their department
// Every other role is unaffected (reception, nursing, lab, pharmacy, billing and admin work across doctors).
import { db, HttpError } from '../core.js';

export const doctorOf = (req) => (req.user?.role === 'doctor' ? { id: Number(req.user.sub), dept: req.user.dept ? Number(req.user.dept) : null } : null);

/** SQL condition on an encounters alias, using two parameter numbers for doctor id and department id */
export const encMine = (a, pDoc, pDept) => `(${a}.doctor_id = $${pDoc} OR (${a}.doctor_id IS NULL AND ${a}.dept_id = $${pDept}))`;

/** SQL condition on a patients alias */
export const patientMine = (a, pDoc, pDept) => `(EXISTS (SELECT 1 FROM encounters x WHERE x.patient_id = ${a}.id AND ${encMine('x', pDoc, pDept)})
  OR (NOT EXISTS (SELECT 1 FROM encounters x WHERE x.patient_id = ${a}.id) AND ${a}.reg_dept_id = $${pDept}))`;

const notYours = () => new HttpError(403, 'This patient is under another doctor');

export function assertEncounter(req, e) {
  const d = doctorOf(req);
  if (!d || !e) return;
  if (Number(e.doctor_id) === d.id || (e.doctor_id == null && Number(e.dept_id) === d.dept)) return;
  throw notYours();
}
export async function assertPatient(req, patientId, c) {
  const d = doctorOf(req);
  if (!d) return;
  const ok = await db.one(`SELECT 1 AS ok FROM patients p WHERE p.id = $1 AND ${patientMine('p', 2, 3)}`, [patientId, d.id, d.dept], c);
  if (!ok) throw notYours();
}
