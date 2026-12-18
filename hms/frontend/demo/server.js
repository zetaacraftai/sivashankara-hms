// The real HMS backend, running in the page: same route files, same SQL, PGlite instead of a server.
import { engine } from './engine.js';
import { Router, makeRes } from './express-shim.js';
import { HttpError } from './core-shim.js';
import { initRealtime, emitTo, broadcastCounts } from '../../backend/src/realtime.js';
import { startScheduler } from '../../backend/src/services/scheduler.js';
import { ensureUpgrades } from '../../backend/src/upgrade.js';
import authR from '../../backend/src/routes/auth.js';
import publicR from '../../backend/src/routes/public.js';
import patientsR from '../../backend/src/routes/patients.js';
import opdR from '../../backend/src/routes/opd.js';
import billingR from '../../backend/src/routes/billing.js';
import clinicalR from '../../backend/src/routes/clinical.js';
import ipR from '../../backend/src/routes/ip.js';
import ivfR from '../../backend/src/routes/ivf.js';
import remindersR from '../../backend/src/routes/reminders.js';
import adminR from '../../backend/src/routes/admin.js';
import dashboardR from '../../backend/src/routes/dashboard.js';
import portalR from '../../backend/src/routes/portal.js';

const app = Router();
app.get('/api/health', async (_req, res) => res.json({ ok: true, demo: true, at: new Date() }));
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

/** Load the sample hospital (first run) and bring its dates up to today. */
export async function boot(pg, sampleSql, { scheduler = true } = {}) {
  engine.pg = pg;
  const has = await pg.query(`SELECT to_regclass('public.patients') AS t`);
  if (!has.rows[0].t) {
    await pg.exec(sampleSql);
    // the front-desk alarm rings one minute after you first open the demo
    await pg.query(`UPDATE reminders SET next_fire_at = now() + interval '1 minute', start_date = (now() AT TIME ZONE 'Asia/Kolkata')::date
      WHERE recurrence='once' AND title LIKE 'Call Ramaiah%'`);
  }
  await ensureUpgrades();
  await pg.query('SELECT demo_shift_to_today()');
  initRealtime(null);
  if (scheduler) startScheduler(15000);
}

/** Handle one HTTP-style request. */
export async function handle(method, url, headers = {}, body) {
  const u = new URL(url, 'http://demo.local');
  const req = { method: method.toUpperCase(), path: u.pathname, url: u.pathname + u.search, ip: 'demo',
    query: Object.fromEntries(u.searchParams), headers: Object.fromEntries(Object.entries(headers).map(([k, v]) => [k.toLowerCase(), v])), body };
  const res = makeRes();
  try {
    const done = await app.handle(req, res);
    if (!done) throw new HttpError(404, 'Unknown API route');
    if (req.method !== 'GET' && !req.path.startsWith('/api/auth') && (res.statusCode || 200) < 400) setTimeout(() => { emitTo('hospital', 'flow:changed', {}); broadcastCounts(); }, 50);
  } catch (err) {
    let status = err.status || 500, msg = err.message;
    if (err.code === '23505') { status = 409; msg = 'Already exists (duplicate value)'; }
    else if (err.code === '23503') { status = 400; msg = 'Linked record not found'; }
    else if (err.code === '22P02' || err.code === '22007') { status = 400; msg = 'Invalid value in request'; }
    else if (status >= 500) { console.error(err); msg = 'Something went wrong'; }
    res.status(status).json({ error: msg });
  }
  return { status: res.statusCode, body: res.body };
}
