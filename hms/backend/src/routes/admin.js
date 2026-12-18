// Admin: staff accounts, departments, catalogues, wards/beds, reports, maintenance
import { ready } from '../upgrade.js';
import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { db, tx, auth, bad, need, toPaise, toRupees, audit } from '../core.js';

const r = Router();
const admin = auth('admin');

r.get('/departments', auth(), async (_req, res) =>
  res.json((await db.many('SELECT * FROM departments ORDER BY id')).map(d => ({ ...d, consult_fee: toRupees(d.consult_fee) }))));
r.patch('/departments/:id', admin, async (req, res) => {
  const b = req.body;
  res.json(await db.one(`UPDATE departments SET name=COALESCE($2,name), name_te=COALESCE($3,name_te), theme_color=COALESCE($4,theme_color),
    consult_fee=COALESCE($5,consult_fee), revisit_free_days=COALESCE($6,revisit_free_days), is_active=COALESCE($7,is_active) WHERE id=$1 RETURNING *`,
    [req.params.id, b.name, b.name_te, b.theme_color, b.consult_fee !== undefined ? toPaise(b.consult_fee) : null, b.revisit_free_days, b.is_active]));
});
r.post('/departments', admin, async (req, res) => {
  need(req.body, 'code', 'name');
  await ready();
  const b = req.body;
  const code = String(b.code).toUpperCase().replace(/[^A-Z]/g, '').slice(0, 12);
  const prefix = String(b.id_prefix || code.slice(0, 2)).toUpperCase().replace(/[^A-Z]/g, '').slice(0, 2);
  if (code.length < 2) throw bad('The short code needs at least 2 letters');
  if (prefix.length !== 2) throw bad('The patient-ID prefix must be 2 letters');
  if (await db.one('SELECT 1 FROM departments WHERE code=$1', [code])) throw bad(`A department with code ${code} already exists`);
  const clash = await db.one('SELECT name FROM departments WHERE id_prefix=$1', [prefix]);
  if (clash) throw bad(`Prefix ${prefix} is already used by ${clash.name} — choose another`);
  const d = await db.one(`INSERT INTO departments(code,name,name_te,theme_color,consult_fee,revisit_free_days,id_prefix) VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
    [code, b.name.trim(), b.name_te || null, /^#[0-9a-f]{6}$/i.test(b.theme_color || '') ? b.theme_color : '#0EA5E9', toPaise(b.consult_fee ?? 500), Number(b.revisit_free_days ?? 7), prefix]);
  audit(req.user.sub, 'add_department', 'department', d.id, { code, prefix });
  res.status(201).json({ ...d, consult_fee: toRupees(d.consult_fee) });
});

// Doctors list is readable by all staff (reception needs it)
r.get('/staff', auth(), async (req, res) => {
  res.json(await db.many(`SELECT s.id,s.role,s.full_name,s.phone,s.email,s.dept_id,s.designation,s.qualification,s.reg_no,s.is_active,
      s.consult_fee/100.0 AS consult_fee, d.code AS dept_code, d.name AS dept_name
    FROM staff s LEFT JOIN departments d ON d.id=s.dept_id WHERE ($1::staff_role IS NULL OR s.role=$1) AND ($2::smallint IS NULL OR s.dept_id=$2)
    ORDER BY s.role, s.full_name`, [req.query.role || null, req.query.dept_id || null]));
});
r.post('/staff', admin, async (req, res) => {
  const b = req.body || {};
  need(b, 'role', 'full_name', 'phone', 'password');
  if (b.password.length < 8) throw bad('Password must be at least 8 characters');
  const s = await db.one(`INSERT INTO staff(role,dept_id,full_name,phone,email,password_hash,reg_no,qualification,designation,consult_fee)
    VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9,$10) RETURNING id,role,full_name,phone,email,dept_id`,
    [b.role, b.dept_id || null, b.full_name, b.phone, b.email || null, await bcrypt.hash(b.password, 10), b.reg_no || null,
     b.qualification || null, b.designation || null, b.consult_fee ? toPaise(b.consult_fee) : null]);
  audit(req.user.sub, 'create', 'staff', s.id);
  res.status(201).json(s);
});
r.patch('/staff/:id', admin, async (req, res) => {
  const b = req.body || {};
  const allowed = ['role', 'dept_id', 'full_name', 'phone', 'email', 'reg_no', 'qualification', 'designation', 'is_active'];
  const keys = Object.keys(b).filter(k => allowed.includes(k));
  const vals = keys.map(k => b[k]);
  if (b.consult_fee !== undefined) { keys.push('consult_fee'); vals.push(b.consult_fee === null ? null : toPaise(b.consult_fee)); }
  if (b.password) { if (b.password.length < 8) throw bad('Password too short'); keys.push('password_hash'); vals.push(await bcrypt.hash(b.password, 10)); }
  if (!keys.length) throw bad('Nothing to update');
  const s = await db.one(`UPDATE staff SET ${keys.map((k, i) => `${k}=$${i + 2}`).join(',')} WHERE id=$1 RETURNING id,role,full_name,is_active`, [req.params.id, ...vals]);
  audit(req.user.sub, 'update', 'staff', s.id, { ...b, password: b.password ? '***' : undefined });
  res.json(s);
});

// Catalogue maintenance (prices in rupees)
r.post('/catalog/investigations', admin, async (req, res) => {
  const b = req.body;
  res.status(201).json(await db.one(`INSERT INTO investigation_catalog(category,code,name,price,tat_hours,ref_range) VALUES ($1,$2,$3,$4,$5,$6) RETURNING *`,
    [b.category, b.code, b.name, toPaise(b.price), b.tat_hours || 4, b.ref_range || null]));
});
r.patch('/catalog/investigations/:id', admin, async (req, res) => {
  const b = req.body;
  res.json(await db.one(`UPDATE investigation_catalog SET name=COALESCE($2,name), price=COALESCE($3,price), is_active=COALESCE($4,is_active) WHERE id=$1 RETURNING *`,
    [req.params.id, b.name, b.price !== undefined ? toPaise(b.price) : null, b.is_active]));
});
r.post('/catalog/procedures', admin, async (req, res) => {
  const b = req.body;
  res.status(201).json(await db.one(`INSERT INTO procedure_catalog(dept_id,name,package_price,package_days,includes) VALUES ($1,$2,$3,$4,$5) RETURNING *`,
    [b.dept_id, b.name, toPaise(b.package_price), b.package_days || null, b.includes || null]));
});
r.post('/wards', admin, async (req, res) => {
  const b = req.body;
  const out = await tx(async (c) => {
    const w = await db.one(`INSERT INTO wards(name,ward_type,dept_id,daily_rate) VALUES ($1,$2,$3,$4) RETURNING *`, [b.name, b.ward_type, b.dept_id || null, toPaise(b.daily_rate)], c);
    for (let i = 1; i <= (b.beds || 0); i++) await db.q('INSERT INTO beds(ward_id,bed_no) VALUES ($1,$2)', [w.id, `${b.prefix || w.name[0]}${i}`], c);
    return w;
  });
  res.status(201).json(out);
});

// Reports: footfall + revenue per day & department
r.get('/reports/daily', admin, async (req, res) => {
  const from = req.query.from || new Date(Date.now() - 29 * 86400000).toISOString().slice(0, 10);
  const to = req.query.to || new Date().toISOString().slice(0, 10);
  const [footfall, revenue, ip] = await Promise.all([
    db.many(`SELECT e.visit_date AS day, d.code, count(*) FILTER (WHERE e.kind='OP') AS op, count(*) FILTER (WHERE e.kind='IP') AS ip,
        count(*) FILTER (WHERE e.is_emergency) AS er
      FROM encounters e JOIN departments d ON d.id=e.dept_id WHERE e.visit_date BETWEEN $1 AND $2 GROUP BY 1,2 ORDER BY 1`, [from, to]),
    db.many(`SELECT (p.at AT TIME ZONE 'Asia/Kolkata')::date AS day, b.kind, sum(CASE WHEN p.kind='refund' THEN -p.amount ELSE p.amount END)/100.0 AS amount
      FROM payments p JOIN bills b ON b.id=p.bill_id WHERE (p.at AT TIME ZONE 'Asia/Kolkata')::date BETWEEN $1 AND $2 GROUP BY 1,2 ORDER BY 1`, [from, to]),
    db.one(`SELECT round(avg(extract(epoch FROM (discharged_at-admitted_at))/86400)::numeric,1) AS avg_los_days, count(*) AS discharges
      FROM admissions WHERE discharged_at::date BETWEEN $1 AND $2`, [from, to]),
  ]);
  res.json({ from, to, footfall, revenue, ip });
});

r.get('/audit', admin, async (req, res) => {
  res.json(await db.many(`SELECT a.*, s.full_name FROM audit_log a LEFT JOIN staff s ON s.id=a.staff_id
    WHERE a.at > now() - interval '7 days' AND ($1::int IS NULL OR a.staff_id=$1) ORDER BY a.at DESC LIMIT 300`, [req.query.staff_id || null]));
});

// Storage housekeeping: create future partitions; show table sizes
r.post('/maintenance/partitions', admin, async (_req, res) => { await db.q('SELECT ensure_month_partitions(1,6)'); res.json({ ok: true }); });
// Database size vs. the plan limit (DB_LIMIT_MB, default 500 = Supabase free plan)
export async function storageStatus() {
  const limitMb = Number(process.env.DB_LIMIT_MB || 500);
  const { bytes } = await db.one('SELECT pg_database_size(current_database()) AS bytes');
  const pct = Math.round((bytes / (limitMb * 1048576)) * 1000) / 10;
  return { used_mb: Math.round(bytes / 104857.6) / 10, limit_mb: limitMb, used_pct: pct, level: pct >= 90 ? 'critical' : pct >= 75 ? 'warning' : 'ok' };
}
r.get('/storage-status', auth(), async (_req, res) => res.json(await storageStatus()));
r.get('/maintenance/storage', admin, async (_req, res) => {
  const tables = await db.many(`SELECT relname AS table, pg_size_pretty(pg_total_relation_size(c.oid)) AS size, reltuples::bigint AS approx_rows
    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace WHERE n.nspname='public' AND c.relkind IN ('r','p')
    ORDER BY pg_total_relation_size(c.oid) DESC LIMIT 40`);
  res.json({ ...(await storageStatus()), tables });
});

// Read-only data browser: every table with live rows (passwords and OTPs never leave the server)
const HIDDEN_TABLES = ['otp_codes'];
const HIDDEN_COLS = ['password_hash', 'code_hash'];
r.get('/tables', admin, async (_req, res) => {
  res.json(await db.many(`SELECT c.relname AS name, (SELECT count(*) FROM pg_inherits i WHERE i.inhparent=c.oid) AS partitions,
      obj_description(c.oid) AS note
    FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='public' AND c.relkind IN ('r','p') AND NOT c.relispartition AND c.relname <> ALL($1) ORDER BY 1`, [HIDDEN_TABLES])
    .then(async (rows) => { for (const t of rows) t.rows = (await db.one(`SELECT count(*) AS n FROM "${t.name}"`)).n; return rows; }));
});
r.get('/tables/:name', admin, async (req, res) => {
  const name = req.params.name;
  const ok = await db.one(`SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid=c.relnamespace
    WHERE n.nspname='public' AND c.relkind IN ('r','p') AND NOT c.relispartition AND c.relname=$1 AND c.relname <> ALL($2)`, [name, HIDDEN_TABLES]);
  if (!ok) throw bad('Unknown table');
  const cols = (await db.many(`SELECT column_name, data_type FROM information_schema.columns WHERE table_schema='public' AND table_name=$1 ORDER BY ordinal_position`, [name]))
    .filter((c) => !HIDDEN_COLS.includes(c.column_name));
  const limit = Math.min(Number(req.query.limit) || 100, 500), offset = Number(req.query.offset) || 0;
  const first = cols[0].column_name;
  const q = String(req.query.q || '').trim() || null;            // filter: matches any column's text
  const where = `WHERE ($1::text IS NULL OR t::text ILIKE '%' || $1 || '%')`;
  const rows = await db.many(`SELECT ${cols.map((c) => `t."${c.column_name}"`).join(',')} FROM "${name}" t ${where} ORDER BY t."${first}" DESC LIMIT ${limit} OFFSET ${offset}`, [q]);
  const total = (await db.one(`SELECT count(*) AS n FROM "${name}" t ${where}`, [q])).n;
  res.json({ name, columns: cols, rows, total, limit, offset });
});

export default r;
