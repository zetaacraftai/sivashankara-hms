// Applies schema.sql to an empty database: `npm run db:init`
import fs from 'node:fs';
import path from 'node:path';
import { fileURLToPath } from 'node:url';
import { pool } from '../src/core.js';

const dir = path.dirname(fileURLToPath(import.meta.url));
const exists = await pool.query(`SELECT to_regclass('public.patients') AS t`);
if (exists.rows[0].t) { console.log('Schema already present — nothing to do.'); process.exit(0); }
await pool.query(fs.readFileSync(path.join(dir, 'schema.sql'), 'utf8'));
console.log('Schema created.');
await pool.end();
