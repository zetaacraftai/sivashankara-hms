// Demo entry: start Postgres-in-the-browser with the sample hospital, route /api calls to the real
// backend code running in this page, then start the normal HMS app.
import { PGlite } from '@electric-sql/pglite';
import { loadEngine } from 'demo-assets';
import sampleSql from '../../../database/shivashankara_hms_sample.sql?raw';
import { boot, handle } from './server.js';

const DB = 'idb://shivashankara-hms-demo';
const msg = (t) => { const el = document.getElementById('boot-msg'); if (el) el.textContent = t; };

window.__sshResetDemo = async () => {
  try { indexedDB.deleteDatabase('/pglite/shivashankara-hms-demo'); } catch (e) {}
  try { localStorage.clear(); } catch (e) {}
  location.reload();
};

// Every /api call is answered by the backend running in this page (calls made before the database is
// ready simply wait for it).
let readyNow;
const ready = new Promise((r) => (readyNow = r));
const realFetch = window.fetch.bind(window);
window.fetch = async (input, init = {}) => {
  const url = typeof input === 'string' ? input : input.url;
  const i = url.indexOf('/api/');
  if (i < 0) return realFetch(input, init);
  let body = init.body;
  if (typeof body === 'string') { try { body = JSON.parse(body); } catch (e) {} }
  else if (body) body = {};
  await ready;
  const r = await handle(init.method || 'GET', url.slice(i), init.headers || {}, body);
  return new Response(r.body === undefined ? '{}' : JSON.stringify(r.body), { status: r.status, headers: { 'Content-Type': 'application/json' } });
};


async function start() {
  msg('Starting the database engine…');
  const assets = await loadEngine();
  const opts = { ...assets, parsers: { 20: (v) => Number(v), 1082: (v) => v }, relaxedDurability: true };
  let pg;
  try { pg = await PGlite.create(DB, opts); } catch (e) { console.warn('No browser storage, data resets on reload', e); pg = await PGlite.create(opts); }
  msg('Loading 50 sample patients…');
  await boot(pg, sampleSql);

  readyNow();
  await import('../src/main.jsx');
  document.getElementById('boot')?.remove();
}
start().catch((e) => { console.error(e); msg('The demo could not start in this browser: ' + e.message); });
