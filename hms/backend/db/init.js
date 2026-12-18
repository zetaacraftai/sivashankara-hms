// One-step database setup for an EMPTY database (no psql needed):
//   npm run db:sample   → schema + full sample hospital (2 doctors, every role, 50 patients)   ← for checking
//   npm run db:fresh    → schema + master data only (departments, staff logins, catalogues, 100 beds)
import fs from 'node:fs';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { pool } from '../src/core.js';

const dir = path.dirname(fileURLToPath(import.meta.url));
const mode = process.argv[2] || 'sample';
const has = (await pool.query(`SELECT to_regclass('public.patients') AS t`)).rows[0].t;
if (has) { console.log('Database already has the HMS tables — nothing to do.'); await pool.end(); process.exit(0); }

if (mode === 'sample') {
  const file = [path.join(dir, '../../../database/shivashankara_hms_sample.sql'), path.join(dir, 'shivashankara_hms_sample.sql')].find(fs.existsSync);
  if (!file) throw new Error('database/shivashankara_hms_sample.sql not found');
  await pool.query(fs.readFileSync(file, 'utf8'));
  const n = (await pool.query('SELECT count(*)::int AS n FROM patients')).rows[0].n;
  console.log(`Sample hospital loaded: ${n} patients. Staff password: Shiva@123`);
} else {
  await pool.query(fs.readFileSync(path.join(dir, 'schema.sql'), 'utf8'));
  await pool.query(fs.readFileSync(path.join(dir, 'demo_tools.sql'), 'utf8').replace(/CREATE TABLE IF NOT EXISTS demo_meta[^;]*;/, ''));
  await pool.end();
  spawnSync(process.execPath, [path.join(dir, 'seed.js')], { stdio: 'inherit' });
  process.exit(0);
}
await pool.end();
