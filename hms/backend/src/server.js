import http from 'node:http';
import path from 'node:path';
import fs from 'node:fs';
import express from 'express';
import cors from 'cors';
import { config, HttpError, pool } from './core.js';
import { initRealtime } from './realtime.js';
import { startScheduler } from './services/scheduler.js';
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
import portalR from './routes/portal.js';

const app = express();
app.set('trust proxy', 1);
app.use(cors({ origin: config.corsOrigins.includes('*') ? true : config.corsOrigins }));
app.use(express.json({ limit: '1mb' }));

app.get('/api/health', async (_req, res) => {
  // demo: true when the sample data is loaded — the login screen then lists the demo accounts
  const demo = await pool.query(`SELECT to_regclass('public.demo_meta') IS NOT NULL AS d`).then((r) => r.rows[0].d).catch(() => false);
  res.json({ ok: true, demo, at: new Date() });
});
app.use('/api/auth', authR);
app.use('/api/public', publicR);
app.use('/api/patients', patientsR);
app.use('/api/bills', billingR);
app.use('/api/ivf', ivfR);
app.use('/api/reminders', remindersR);
app.use('/api/admin', adminR);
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
server.listen(config.port, () => {
  console.log(`${config.hospitalName} HMS API on :${config.port}`);
  if (process.env.DISABLE_SCHEDULER !== '1') startScheduler();
  // Sample data: keep "today" current (moves every date forward once per new day; no-op for real data)
  const keepCurrent = () => pool.query(`SELECT CASE WHEN to_regclass('public.demo_meta') IS NOT NULL THEN demo_shift_to_today() END`).catch(() => {});
  keepCurrent(); setInterval(keepCurrent, 3600 * 1000);
});
