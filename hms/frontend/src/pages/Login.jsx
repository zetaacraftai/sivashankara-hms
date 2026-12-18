import { useEffect, useState } from 'react';
import { Link } from 'react-router-dom';
import { api } from '../api.js';
import { useAuth } from '../auth.jsx';
import { Cross, Field } from '../components/ui.jsx';

// Shown only when the sample data is loaded (health → demo: true). Password for all: Shiva@123
const DEMO_ACCOUNTS = [
  ['Reception', 'Anitha (Front Desk)', '9000000040'],
  ['Doctor · Orthopaedics', 'Dr. Shivashankar Rao', '9000000010'],
  ['Doctor · IVF', 'Dr. Lakshmi Priya', '9000000020'],
  ['Nurse · Ortho ward', 'Sr. Mary', '9000000050'],
  ['Nurse · IVF', 'Sr. Padma', '9000000051'],
  ['Laboratory', 'Ramesh (Lab)', '9000000060'],
  ['Embryology', 'Divya (Embryology)', '9000000061'],
  ['Radiology', 'Venkat (Radiology)', '9000000070'],
  ['Pharmacy', 'Prasad (Pharmacy)', '9000000080'],
  ['Billing', 'Neelima (Accounts)', '9000000090'],
  ['Admin', 'Hospital Admin', '9000000001'],
];

export default function Login() {
  const { login } = useAuth();
  const [id, setId] = useState('');
  const [pw, setPw] = useState('');
  const [err, setErr] = useState('');
  const [busy, setBusy] = useState(false);
  const [demo, setDemo] = useState(false);
  useEffect(() => { api.get('/health').then((h) => setDemo(!!h.demo)).catch(() => {}); }, []);
  const go = async (l, p) => {
    setErr(''); setBusy(true);
    try { await login(l, p); } catch (x) { setErr(x.message); } finally { setBusy(false); }
  };
  const submit = (e) => { e.preventDefault(); go(id, pw); };
  return (
    <div className="login">
      <div className="login-art">
        <div className="brand" style={{ padding: 0 }}><div className="brand-mark"><Cross /></div><div><b>Shivashankara Hospital</b><span>Orthopaedics · IVF & Fertility · Paediatrics</span></div></div>
        <div style={{ position: 'relative', zIndex: 1 }}>
          <h1>Every patient, every step, in one place.</h1>
          <p>Reception, consultation, tests, admission and discharge — shared live between every desk in the hospital.</p>
        </div>
        <div className="split-bands" />
      </div>
      <div className="login-form">
        <div style={{ width: 'min(420px, 100%)', display: 'grid', gap: 22 }}>
          <form onSubmit={submit} style={{ width: '100%' }}>
            <div><h2>Staff sign in</h2><p className="muted small" style={{ marginTop: 4 }}>Use your registered mobile number or email.</p></div>
            <Field label="Mobile number or email"><input className="input" value={id} onChange={(e) => setId(e.target.value)} autoComplete="username" required autoFocus /></Field>
            <Field label="Password"><input className="input" type="password" value={pw} onChange={(e) => setPw(e.target.value)} autoComplete="current-password" required /></Field>
            {err && <div className="err">{err}</div>}
            <button className="btn primary lg" disabled={busy}>{busy ? 'Signing in…' : 'Sign in'}</button>
            <p className="small muted">Patients: <Link to="/portal">open the patient portal</Link> to see your token, reports and bills.</p>
          </form>
          {demo && (
            <div className="panel">
              <div className="panel-h"><h3>Sample hospital — sign in as</h3><span className="small muted">password Shiva@123</span></div>
              <div>{DEMO_ACCOUNTS.map(([role, name, phone]) => (
                <button key={phone} type="button" disabled={busy} onClick={() => go(phone, 'Shiva@123')} className="panel-b spread"
                  style={{ width: '100%', border: 0, borderTop: '1px solid var(--line-2)', background: '#fff', cursor: 'pointer', textAlign: 'left', padding: '9px 18px' }}>
                  <span><b style={{ fontSize: 14 }}>{role}</b><span className="small muted"> · {name}</span></span><span className="num small muted">{phone}</span>
                </button>))}</div>
              <div className="panel-b small muted" style={{ borderTop: '1px solid var(--line-2)' }}>
                Patient portal: mobile <b>9849010017</b> (Ramaiah Naidu, knee replacement) or <b>9849010043</b> (in today's queue) — the OTP is shown on screen.
                {typeof window.__sshResetDemo === 'function' && <div style={{ marginTop: 8 }}><button type="button" className="btn sm" onClick={() => window.__sshResetDemo()}>Reset demo data</button></div>}
              </div>
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
