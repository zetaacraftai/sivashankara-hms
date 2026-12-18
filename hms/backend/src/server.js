import http from 'node:http';
import path from 'node:path';
import fs from 'node:fs';
import express from 'express';
import cors from 'cors';
import { config, HttpError, pool } from './core.js';
import { initRealtime } from './realtime.js';
import { startScheduler } from './services/scheduler.js';
import { ready } from './upgrade.js';
import { emitTo, broadcastCounts } from './realtime.js';

const upgrade = () => ready().catch((e) => console.error('upgrade', e.message));
import authR from './routes/auth.js';
import publicR from './routes/public.js';
import patientsR from './routes/patients.js';
import opdR from './routes/opd.js';
import billingR from './routes/billing.js';
import clinicalR from './routes/clinical.js';
import ipR from './routes/ip.js';
import ivfR from './routes/ivf.js';
import remindersR from './routes/reminders.js';
import adminR from './routes/admin.js';
import dashboardR from './routes/dashboard.js';
import portalR from './routes/portal.js';

const app = express();
app.set('trust proxy', 1);
app.use(cors({ origin: config.corsOrigins.includes('*') ? true : config.corsOrigins }));
app.use(express.json({ limit: '1mb' }));

// Render's liveness check: answers as long as the server is running (the database check is /api/health)
app.get('/api/ping', (_req, res) => res.json({ ok: true }));
app.get('/api/health', async (_req, res) => {
  // Explains database problems in plain words (never shows the password)
  try {
    const r = await pool.query(`SELECT to_regclass('public.staff') IS NOT NULL AS tables, to_regclass('public.demo_meta') IS NOT NULL AS demo`);
    const { tables, demo } = r.rows[0];
    if (!tables) return res.status(503).json({ ok: false, problem: 'Connected to the database, but the HMS tables are missing. Run the SQL files in Supabase (reset → sample or empty → supabase_secure).' });
    await upgrade();
    res.json({ ok: true, database: 'connected', demo, at: new Date() });
  } catch (e) {
    const m = String(e.message || e);
    const hint = /CIRCUITBREAKER|too many authentication failures/i.test(m)
        ? 'Supabase has temporarily blocked logins after repeated wrong passwords. Fix the password in DATABASE_URL, then wait a few minutes — the block lifts by itself.'
      : /password authentication/i.test(m) ? 'Wrong database password in DATABASE_URL.'
      : /Tenant or user not found/i.test(m) ? 'Wrong user name in DATABASE_URL — use the Session pooler line (user looks like postgres.xxxxxxxx).'
      : /ENOTFOUND|getaddrinfo/i.test(m) ? 'The database address in DATABASE_URL is wrong or misspelled.'
      : /timeout|ETIMEDOUT|ECONNREFUSED/i.test(m) ? 'Cannot reach the database — use the Session pooler line, port 5432, and check the Supabase project is not paused.'
      : /certificate|SSL/i.test(m) ? 'SSL problem — make sure DB_SSL is 1.'
      : /Invalid URL|ERR_INVALID_URL/i.test(m) ? 'DATABASE_URL is not a valid address — check for brackets, spaces or symbols in the password.'
      : 'Database error.';
    res.status(503).json({ ok: false, problem: hint, detail: m.replace(/postgres(ql)?:\/\/[^\s]+/g, '[hidden]').slice(0, 200) });
  }
});
// Any successful change tells every open screen to refresh (front desk, doctor, lab, pharmacy, billing…)
let flowT;
app.use('/api', (req, res, next) => {
  if (req.method !== 'GET') res.on('finish', () => {
    if (res.statusCode >= 400 || req.path.startsWith('/auth')) return;
    clearTimeout(flowT);
    flowT = setTimeout(() => { emitTo('hospital', 'flow:changed', { at: Date.now() }); broadcastCounts(); }, 250);
  });
  next();
});
app.use('/api/auth', authR);
app.use('/api/public', publicR);
app.use('/api/patients', patientsR);
app.use('/api/bills', billingR);
app.use('/api/ivf', ivfR);
app.use('/api/reminders', remindersR);
app.use('/api/admin', adminR);
app.use('/api/dashboard', dashboardR);
app.use('/api/me', portalR);
app.use('/api', opdR);
app.use('/api', clinicalR);
app.use('/api', ipR);
app.use('/api', (_req, _res, next) => next(new HttpError(404, 'Unknown API route')));

// The public website, served by the same server at /site (booking and live tokens then work with no setup)
const site = path.resolve(process.env.WEBSITE_DIR || '../../website');
if (fs.existsSync(path.join(site, 'index.html'))) app.use('/site', express.static(site));

// Optional: serve the built HMS app from the same server (single deployment)
const dist = path.resolve(process.env.HMS_DIST || '../frontend/dist');
if (fs.existsSync(dist)) {
  app.use(express.static(dist));
  app.get('/{*any}', (_req, res) => res.sendFile(path.join(dist, 'index.html')));
}

app.use((err, _req, res, _next) => {
  if (err.code === '23505') return res.status(409).json({ error: 'Already exists (duplicate value)' });
  if (err.code === '23503') return res.status(400).json({ error: 'Linked record not found' });
  if (err.code === '22P02' || err.code === '22007') return res.status(400).json({ error: 'Invalid value in request' });
  const status = err.status || 500;
  if (status >= 500) console.error(err);
  res.status(status).json({ error: status >= 500 ? 'Something went wrong' : err.message });
});

const server = http.createServer(app);
initRealtime(server);
server.listen(config.port, '0.0.0.0', () => {   // Render routes traffic to 0.0.0.0:PORT (IPv4 only)
  console.log(`${config.hospitalName} HMS API on :${config.port}`);
  if (process.env.DISABLE_SCHEDULER !== '1') startScheduler();
  // Sample data: keep "today" current (moves every date forward once per new day; no-op for real data)
  upgrade();
  const keepCurrent = () => pool.query(`SELECT CASE WHEN to_regclass('public.demo_meta') IS NOT NULL THEN demo_shift_to_today() END`).catch(() => {});
  keepCurrent(); setInterval(keepCurrent, 3600 * 1000);
});
