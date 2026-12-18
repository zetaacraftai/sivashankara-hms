// Patient IDs by department: OR0000001 (Ortho), IV0000001 (IVF), PD0000001 (Paediatrics)
import { db } from '../core.js';

export const UHID_RE = /^[A-Z]{2}\d{7}$|^SSH\d{2}-\d{6}$/;

export async function nextUhid(c, deptId) {
  const d = deptId ? await db.one('SELECT id_prefix FROM departments WHERE id=$1', [deptId], c) : null;
  const prefix = d?.id_prefix || (await db.one('SELECT id_prefix FROM departments WHERE is_active ORDER BY id LIMIT 1', [], c))?.id_prefix || 'OR';
  const r = await db.one(`INSERT INTO id_counters(prefix,last_no) VALUES ($1,1)
    ON CONFLICT (prefix) DO UPDATE SET last_no=id_counters.last_no+1 RETURNING last_no`, [prefix], c);
  return prefix + String(r.last_no).padStart(7, '0');
}
