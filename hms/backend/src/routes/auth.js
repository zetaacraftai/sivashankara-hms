import { Router } from 'express';
import bcrypt from 'bcryptjs';
import { db, sign, auth, bad, HttpError, config, audit } from '../core.js';
import { sendWhatsApp } from '../services/whatsapp.js';

const r = Router();

// Staff login: phone or email + password
r.post('/staff/login', async (req, res) => {
  const { login, password } = req.body || {};
  if (!login || !password) throw bad('Phone/email and password are required');
  const s = await db.one(`SELECT s.*, d.code AS dept_code, d.name AS dept_name, d.theme_color FROM staff s
    LEFT JOIN departments d ON d.id=s.dept_id WHERE (s.phone=$1 OR lower(s.email)=lower($1)) AND s.is_active`, [login.trim()]);
  if (!s || !(await bcrypt.compare(password, s.password_hash))) throw new HttpError(401, 'Wrong login or password');
  audit(s.id, 'login', 'staff', s.id);
  const { password_hash, ...user } = s;
  res.json({ token: sign({ kind: 'staff', sub: s.id, role: s.role, dept: s.dept_id, name: s.full_name }), user });
});

r.get('/me', auth(), async (req, res) => {
  const s = await db.one(`SELECT s.id,s.role,s.full_name,s.phone,s.email,s.dept_id,s.designation,d.code AS dept_code,d.name AS dept_name,d.theme_color
    FROM staff s LEFT JOIN departments d ON d.id=s.dept_id WHERE s.id=$1`, [req.user.sub]);
  res.json(s);
});

r.post('/change-password', auth(), async (req, res) => {
  const { current, next } = req.body || {};
  if (!next || next.length < 8) throw bad('New password must be at least 8 characters');
  const s = await db.one('SELECT password_hash FROM staff WHERE id=$1', [req.user.sub]);
  if (!(await bcrypt.compare(current || '', s.password_hash))) throw bad('Current password is wrong');
  await db.q('UPDATE staff SET password_hash=$2 WHERE id=$1', [req.user.sub, await bcrypt.hash(next, 10)]);
  res.json({ ok: true });
});

// Patient portal: WhatsApp OTP on the registered phone. One phone can hold a whole family.
r.post('/patient/otp', async (req, res) => {
  const phone = String(req.body?.phone || '').replace(/\D/g, '').slice(-10);
  if (phone.length !== 10) throw bad('Enter a 10-digit mobile number');
  const pts = await db.many('SELECT id, preferred_lang FROM patients WHERE phone=$1 AND portal_enabled', [phone]);
  if (!pts.length) throw bad('This number is not registered at the hospital');
  const code = String(Math.floor(100000 + Math.random() * 900000));
  await db.q(`INSERT INTO otp_codes(phone,code_hash,expires_at) VALUES ($1,$2,now()+interval '5 minutes')
    ON CONFLICT (phone) DO UPDATE SET code_hash=EXCLUDED.code_hash, expires_at=EXCLUDED.expires_at, attempts=0`,
    [phone, await bcrypt.hash(code, 8)]);
  sendWhatsApp(phone, 'otp', [code], pts[0].preferred_lang);
  // Show the code on screen only while WhatsApp is not connected AND this is a test setup
  // (development, SAMPLE_DATA=1, or the sample hospital is loaded). A real hospital never sees it.
  const demo = !config.whatsapp.token && (config.devOtp
    || (await db.one(`SELECT to_regclass('public.demo_meta') IS NOT NULL AS d`)).d);
  res.json({ sent: true, ...(demo ? { devCode: code } : {}) });
});

r.post('/patient/verify', async (req, res) => {
  const phone = String(req.body?.phone || '').replace(/\D/g, '').slice(-10);
  const o = await db.one('SELECT * FROM otp_codes WHERE phone=$1', [phone]);
  if (!o || new Date(o.expires_at) < new Date() || o.attempts >= 5) throw bad('OTP expired, please request again');
  if (!(await bcrypt.compare(String(req.body?.code || ''), o.code_hash))) {
    await db.q('UPDATE otp_codes SET attempts=attempts+1 WHERE phone=$1', [phone]);
    throw bad('Wrong OTP');
  }
  await db.q('DELETE FROM otp_codes WHERE phone=$1', [phone]);
  const profiles = await db.many('SELECT id,uhid,full_name,gender,dob,preferred_lang FROM patients WHERE phone=$1 ORDER BY id', [phone]);
  res.json({ token: sign({ kind: 'patient', phone, pids: profiles.map(p => p.id) }), profiles });
});

export default r;
