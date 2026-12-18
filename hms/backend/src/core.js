// Core: config, database pool, errors, auth, audit. Kept in one small module
// so every route file imports from a single place.
import 'dotenv/config';
import pg from 'pg';
import jwt from 'jsonwebtoken';

export const config = {
  port: Number(process.env.PORT || 4000),
  databaseUrl: process.env.DATABASE_URL || 'postgres://postgres@localhost:5432/ssh_hms',
  jwtSecret: process.env.JWT_SECRET || 'change-me-in-production',
  jwtTtl: process.env.JWT_TTL || '12h',
  corsOrigins: (process.env.CORS_ORIGINS || '*').split(',').map(s => s.trim()),
  hospitalName: process.env.HOSPITAL_NAME || 'Shivashankara Hospital',
  tz: process.env.HOSPITAL_TZ || 'Asia/Kolkata',
  // OTP shown on screen only while WhatsApp is not connected AND (not production OR sample data for testing)
  devOtp: !process.env.WHATSAPP_TOKEN && (process.env.NODE_ENV !== 'production' || process.env.SAMPLE_DATA === '1'),
  whatsapp: {
    token: process.env.WHATSAPP_TOKEN || '',
    phoneId: process.env.WHATSAPP_PHONE_ID || '',
    apiVersion: process.env.WHATSAPP_API_VERSION || 'v20.0',
  },
};

// ---------- Database ----------
pg.types.setTypeParser(1082, v => v);            // date  -> 'YYYY-MM-DD' (no TZ shifts)
pg.types.setTypeParser(20, v => Number(v));      // int8  -> number (ids stay < 2^53)
// Hosted databases (Supabase, Neon, Render external URL…) need SSL: set DB_SSL=1
const ssl = process.env.DB_SSL === '1' ? { rejectUnauthorized: false } : undefined;
export const pool = new pg.Pool({ connectionString: config.databaseUrl.replace(/[?&]sslmode=[^&]*/, ''), ssl, max: Number(process.env.DB_POOL || 10) });

export const db = {
  q:    (t, p, c = pool) => c.query(t, p),
  one:  async (t, p, c = pool) => (await c.query(t, p)).rows[0] || null,
  many: async (t, p, c = pool) => (await c.query(t, p)).rows,
};

export async function tx(fn) {
  const c = await pool.connect();
  try {
    await c.query('BEGIN');
    const r = await fn(c);
    await c.query('COMMIT');
    return r;
  } catch (e) {
    await c.query('ROLLBACK').catch(() => {});
    throw e;
  } finally { c.release(); }
}

// ---------- Errors ----------
export class HttpError extends Error {
  constructor(status, message) { super(message); this.status = status; }
}
export const bad      = (m) => new HttpError(400, m);
export const notFound = (m = 'Not found') => new HttpError(404, m);
export const forbid   = (m = 'Not allowed') => new HttpError(403, m);

export function need(obj, ...keys) {
  for (const k of keys) if (obj?.[k] === undefined || obj[k] === null || obj[k] === '') throw bad(`${k} is required`);
}

// Rupees <-> paise. API accepts/returns rupees; DB stores integer paise.
export const toPaise = (r) => Math.round(Number(r || 0) * 100);
export const toRupees = (p) => Math.round(Number(p || 0)) / 100;

export const todayLocal = () => new Intl.DateTimeFormat('en-CA', { timeZone: config.tz }).format(new Date());

// ---------- Auth ----------
export const sign = (payload) => jwt.sign(payload, config.jwtSecret, { expiresIn: config.jwtTtl });
export const verify = (token) => jwt.verify(token, config.jwtSecret);

/** auth() = any logged-in staff; auth('doctor','admin') = only those roles; auth.patient = portal users */
export function auth(...roles) {
  return (req, _res, next) => {
    const h = req.headers.authorization || '';
    const token = h.startsWith('Bearer ') ? h.slice(7) : null;
    if (!token) return next(new HttpError(401, 'Login required'));
    try { req.user = verify(token); } catch { return next(new HttpError(401, 'Session expired')); }
    if (req.user.kind !== 'staff') return next(forbid());
    if (roles.length && !roles.includes(req.user.role) && req.user.role !== 'admin') return next(forbid());
    next();
  };
}
auth.patient = (req, _res, next) => {
  const h = req.headers.authorization || '';
  try { req.user = verify(h.slice(7)); } catch { return next(new HttpError(401, 'Login required')); }
  if (req.user.kind !== 'patient') return next(forbid());
  next();
};

// ---------- Audit (fire and forget, never blocks a request) ----------
export function audit(staffId, action, entity, entityId, detail) {
  pool.query('INSERT INTO audit_log(staff_id,action,entity,entity_id,detail) VALUES($1,$2,$3,$4,$5)',
    [staffId || null, action, entity, entityId || null, detail ? JSON.stringify(detail) : null])
    .catch(e => console.error('audit failed', e.message));
}

export const uhidFor = (n) => `SSH${new Date().getFullYear() % 100}-${String(n).padStart(6, '0')}`;
export const billNoFor = (n) => {
  const d = new Date();
  return `B${String(d.getFullYear() % 100)}${String(d.getMonth() + 1).padStart(2, '0')}-${String(n).padStart(6, '0')}`;
};
