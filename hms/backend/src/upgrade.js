// Small, safe database upgrades applied at start-up (each step is idempotent).
import { db } from './core.js';

export async function ensureUpgrades() {
  const has = await db.one(`SELECT to_regclass('public.patients') IS NOT NULL AS t`);
  if (!has?.t) return;                                   // tables not loaded yet
  await db.q(`CREATE TABLE IF NOT EXISTS id_counters (prefix varchar(4) PRIMARY KEY, last_no integer NOT NULL DEFAULT 0)`);
  await db.q(`ALTER TABLE id_counters ENABLE ROW LEVEL SECURITY`);
  await db.q(`ALTER TABLE departments ADD COLUMN IF NOT EXISTS id_prefix varchar(4)`);
  await db.q(`ALTER TABLE patients ADD COLUMN IF NOT EXISTS reg_dept_id smallint REFERENCES departments(id)`);
  // room booking (a free bed held for a patient) and pre-op completion
  for (const col of ['reserved_patient_id bigint REFERENCES patients(id)', 'reserved_from date', 'reserved_note varchar(200)',
    'reserved_by integer REFERENCES staff(id)', 'reserved_at timestamptz'])
    await db.q(`ALTER TABLE beds ADD COLUMN IF NOT EXISTS ${col}`);
  await db.q(`ALTER TABLE procedures ADD COLUMN IF NOT EXISTS pre_op_done_at timestamptz`);
  await db.q(`ALTER TABLE appointments ADD COLUMN IF NOT EXISTS reminded_at timestamptz`);
  await db.q(`ALTER TABLE appointments ADD COLUMN IF NOT EXISTS booked_by integer REFERENCES staff(id)`);
  await db.q(`ALTER TABLE procedures ADD COLUMN IF NOT EXISTS pre_op_done_by integer REFERENCES staff(id)`);
  await db.q(`UPDATE departments SET id_prefix = CASE code WHEN 'ORTHO' THEN 'OR' WHEN 'IVF' THEN 'IV' WHEN 'PAED' THEN 'PD'
    ELSE upper(left(code,2)) END WHERE id_prefix IS NULL`);

  // Patients registered with the old SSH26-000001 style get a department ID (OR / IV / PD), oldest first
  const old = await db.one(`SELECT count(*)::int AS n FROM patients WHERE uhid LIKE 'SSH%'`);
  if (old.n > 0) {
    await db.q(`UPDATE patients p SET reg_dept_id = COALESCE(p.reg_dept_id,
        (SELECT e.dept_id FROM encounters e WHERE e.patient_id=p.id ORDER BY e.opened_at LIMIT 1),
        (SELECT d.id FROM couples c JOIN departments d ON d.code='IVF' WHERE p.id IN (c.female_patient_id, c.male_patient_id) LIMIT 1),
        (SELECT id FROM departments ORDER BY id LIMIT 1))
      WHERE p.uhid LIKE 'SSH%'`);
    await db.q(`WITH base AS (SELECT d.id_prefix AS prefix, COALESCE(k.last_no,0) AS start FROM departments d LEFT JOIN id_counters k ON k.prefix=d.id_prefix),
      ranked AS (SELECT p.id, d.id_prefix AS prefix, row_number() OVER (PARTITION BY d.id_prefix ORDER BY p.created_at, p.id) AS rn
                   FROM patients p JOIN departments d ON d.id=p.reg_dept_id WHERE p.uhid LIKE 'SSH%')
      UPDATE patients p SET uhid = r.prefix || lpad((b.start + r.rn)::text, 7, '0')
      FROM ranked r JOIN base b ON b.prefix=r.prefix WHERE p.id=r.id`);
  }
  // keep the counters in step with the highest number in use
  await db.q(`INSERT INTO id_counters(prefix,last_no)
      SELECT left(uhid,2), max(substr(uhid,3)::int) FROM patients WHERE uhid ~ '^[A-Z]{2}[0-9]{7}$' GROUP BY 1
    ON CONFLICT (prefix) DO UPDATE SET last_no = GREATEST(id_counters.last_no, EXCLUDED.last_no)`);
}

// Run the upgrades once per process (retried on the next call if they failed)
let pending = null;
export function ready() {
  if (!pending) pending = ensureUpgrades().catch((e) => { pending = null; throw e; });
  return pending;
}
