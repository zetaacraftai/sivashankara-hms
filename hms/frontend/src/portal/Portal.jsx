// Patient portal (Telugu default). WhatsApp OTP login; one phone = whole family.
import { playSound } from '../components/AlarmCenter.jsx';
import { useEffect, useState } from 'react';
import { api, getSocket, closeSocket, inr, fmtDate, deptCls, today } from '../api.js';
import { Cross, Journey, Field, useToast } from '../components/ui.jsx';
import { T } from './i18n.js';

const KEY = 'ssh_portal';
const load = () => { try { return JSON.parse(localStorage.getItem(KEY)); } catch { return null; } };

export default function Portal() {
  const [s, setS] = useState(load);
  const [lang, setLang] = useState(() => { try { return localStorage.getItem('ssh_lang') || 'te'; } catch { return 'te'; } });
  const t = T[lang];
  useEffect(() => { try { localStorage.setItem('ssh_lang', lang); } catch {} document.documentElement.lang = lang; }, [lang]);
  const save = (v) => { try { v ? localStorage.setItem(KEY, JSON.stringify(v)) : localStorage.removeItem(KEY); } catch {} closeSocket(); setS(v); };
  return (
    <div className="portal" lang={lang}>
      <div className="portal-head">
        <div className="brand" style={{ padding: 0, color: 'var(--ink)' }}><div className="brand-mark"><Cross /></div><div><b>Shivashankara</b><span style={{ color: 'var(--ink-3)' }}>{t.title}</span></div></div>
        <div className="row"><div className="seg"><button className={lang === 'te' ? 'on' : ''} onClick={() => setLang('te')}>తెలుగు</button><button className={lang === 'en' ? 'on' : ''} onClick={() => setLang('en')}>English</button></div>
          {s && <button className="btn sm ghost" onClick={() => save(null)}>{t.logout}</button>}</div>
      </div>
      {!s ? <Login t={t} onIn={save} /> : <Home t={t} s={s} />}
    </div>
  );
}

function Login({ t, onIn }) {
  const [phone, setPhone] = useState('');
  const [code, setCode] = useState('');
  const [sent, setSent] = useState(null);
  const [err, setErr] = useState('');
  const send = async (e) => { e.preventDefault(); setErr(''); try { setSent(await api('/auth/patient/otp', { method: 'POST', body: { phone }, token: '' })); } catch (x) { setErr(x.message); } };
  const verify = async (e) => { e.preventDefault(); setErr(''); try { const r = await api('/auth/patient/verify', { method: 'POST', body: { phone, code }, token: '' }); onIn({ token: r.token, profiles: r.profiles, pid: r.profiles[0].id }); } catch (x) { setErr(x.message); } };
  return (
    <form className="panel panel-b stack" onSubmit={sent ? verify : send} style={{ maxWidth: 420, margin: '40px auto' }}>
      <Field label={t.phone}><input className="input" inputMode="numeric" maxLength={10} value={phone} onChange={(e) => setPhone(e.target.value)} disabled={!!sent} autoFocus /></Field>
      {sent && <><p className="small muted">{t.otpSent}{sent.devCode ? ` (demo: ${sent.devCode})` : ''}</p>
        <Field label={t.otp}><input className="input num" inputMode="numeric" maxLength={6} value={code} onChange={(e) => setCode(e.target.value)} autoFocus style={{ fontSize: 22, letterSpacing: 6 }} /></Field></>}
      {err && <div className="err">{err}</div>}
      <button className="btn primary lg">{sent ? t.verify : t.sendOtp}</button>
    </form>
  );
}

// Full-screen "your turn" alarm on the patient's phone: rings and vibrates until they tap OK
function PortalCall({ c, t, onOk }) {
  useEffect(() => {
    const ring = () => { playSound('alarm'); if (navigator.vibrate) navigator.vibrate([500, 200, 500, 200, 500]); };
    ring(); const id = setInterval(ring, 3500);
    const stop = setTimeout(() => clearInterval(id), 120000);
    return () => { clearInterval(id); clearTimeout(stop); };
  }, [c.token]);
  return (
    <div className="portal-call" role="alertdialog" aria-live="assertive">
      <div className="portal-call-n">{c.token}</div>
      <h1>{t.yourTurn}</h1>
      <p>{t.goInside} {c.doctor}</p>
      <button className="btn lg" onClick={onOk}>{t.goingIn}</button>
    </div>
  );
}

function Home({ t, s }) {
  const [pid, setPid] = useState(s.pid);
  const [data, setData] = useState(null);
  const [depts, setDepts] = useState([]);
  const [b, setB] = useState({ date: today() });
  const [called, setCalled] = useState(null);
  const toast = useToast();
  const fetchIt = () => api(`/me/${pid}/overview`, { token: s.token }).then(setData).catch((e) => toast(e.message, 'error'));
  useEffect(() => { fetchIt(); }, [pid]); // eslint-disable-line
  useEffect(() => {
    api.get('/public/departments').then(setDepts).catch(() => {});
    const sock = getSocket({ token: s.token });
    sock.on('portal:queue', fetchIt); sock.on('portal:report', fetchIt);
    sock.on('portal:called', (c) => { setCalled(c); fetchIt(); });
    return () => { sock.off('portal:queue'); sock.off('portal:report'); sock.off('portal:called'); };
  }, [pid]); // eslint-disable-line
  const book = async (e) => {
    e.preventDefault();
    try { await api(`/me/${pid}/appointments`, { method: 'POST', body: b, token: s.token }); toast(t.booked); setB({ date: today() }); fetchIt(); } catch (x) { toast(x.message, 'error'); }
  };
  if (!data) return null;
  const te = document.documentElement.lang === 'te';
  if (called) return <PortalCall c={called} t={t} onOk={() => setCalled(null)} />;
  return (
    <div className="stack-l">
      {s.profiles.length > 1 && <div className="seg">{s.profiles.map((p) => <button key={p.id} className={pid === p.id ? 'on' : ''} onClick={() => setPid(p.id)}>{p.full_name}</button>)}</div>}

      {data.active.length === 0 && <div className="panel panel-b muted">{t.noVisit}</div>}
      {data.active.map((e) => e.kind === 'OP' ? (
        <div key={e.id} className={`queue-hero ${deptCls(depts.find((d) => d.name === e.dept)?.code)}`}>
          <div className="spread"><div><div style={{ opacity: .85 }}>{t.yourToken} · {te && e.dept_te ? e.dept_te : e.dept}</div><div className="big">{e.token_no}</div></div>
            <div style={{ textAlign: 'right' }}><div style={{ opacity: .85 }}>{e.doctor}</div>
              {e.ahead != null && !['in_consult', 'in_revisit'].includes(e.stage) && <div><span className="num" style={{ fontSize: 34 }}>{e.ahead}</span><div style={{ opacity: .85 }}>{t.ahead}</div></div>}
              {['in_consult', 'in_revisit'].includes(e.stage) && <b>{t.withDoctor}</b>}
              {e.now_serving && <div style={{ opacity: .85 }}>{t.nowServing}: {e.now_serving}</div>}</div></div>
          <Journey kind="OP" stage={e.stage} labels={t.stops} />
        </div>
      ) : (
        <div key={e.id} className="panel panel-b"><h2>{t.admitted} · {te && e.dept_te ? e.dept_te : e.dept}</h2><p className="muted">{e.doctor} · {t.ward} {e.ward || '—'} · {t.bed} {e.bed_no || '—'}</p>
          <Journey kind="IP" stage={e.stage} /></div>
      ))}

      <section className="panel"><div className="panel-h"><h2>{t.reports}</h2></div>
        {!data.reports.length && <div className="panel-b muted small">—</div>}
        {data.reports.map((r) => <div key={r.id} className="panel-b" style={{ borderTop: '1px solid var(--line-2)' }}>
          <div className="spread"><b>{r.name}</b><span className={`tag ${r.status === 'reported' ? 'ok' : 'warn'}`}>{r.status === 'reported' ? t.ready : t.pending}</span></div>
          {r.status === 'reported' && <p className="small">{r.result_values && Object.entries(r.result_values).map(([k, v]) => `${k}: ${v}`).join(' · ')} {r.result_text}</p>}
          <p className="small muted">{fmtDate(r.ordered_at)}</p></div>)}</section>

      <section className="panel"><div className="panel-h"><h2>{t.medicines}</h2></div>
        {!data.prescriptions.length && <div className="panel-b muted small">—</div>}
        {data.prescriptions.map((p) => <div key={p.id} className="panel-b" style={{ borderTop: '1px solid var(--line-2)' }}>
          <b>{fmtDate(p.created_at)} · {p.doctor}</b>
          <ul style={{ margin: '6px 0', paddingLeft: 18 }}>{(p.items || []).map((i, k) => <li key={k}>{i.drug} — {i.frequency} × {i.days} {i.instructions ? `(${i.instructions})` : ''}</li>)}</ul>
          {p.follow_up_on && <span className="tag accent">{t.followUp}: {fmtDate(p.follow_up_on)}</span>}</div>)}</section>

      <section className="panel"><div className="panel-h"><h2>{t.bills}</h2></div>
        {!data.bills.length && <div className="panel-b muted small">—</div>}
        {data.bills.map((b2) => <div key={b2.id} className="panel-b spread" style={{ borderTop: '1px solid var(--line-2)' }}>
          <div><b>{b2.bill_no}</b><div className="small muted">{fmtDate(b2.created_at)}</div></div>
          <div style={{ textAlign: 'right' }}><div className="num">{inr(b2.net)}</div>{b2.due > 0 && <span className="tag danger">{t.due} {inr(b2.due)}</span>}</div></div>)}</section>

      <form className="panel panel-b stack" onSubmit={book}>
        <h2>{t.book}</h2>
        {data.appointments.map((a) => <div key={a.id} className="tag accent">{fmtDate(a.appt_date)} · {te && a.dept_te ? a.dept_te : a.dept} · {a.status}</div>)}
        <div className="grid-2">
          <Field label={t.dept}><select className="input" value={b.dept_id || ''} onChange={(e) => setB({ ...b, dept_id: e.target.value })} required><option value="" />
            {depts.map((d) => <option key={d.id} value={d.id}>{te && d.name_te ? d.name_te : d.name}</option>)}</select></Field>
          <Field label={t.date}><input className="input" type="date" min={today()} value={b.date} onChange={(e) => setB({ ...b, date: e.target.value })} required /></Field>
        </div>
        <Field label={t.reason}><input className="input" value={b.reason || ''} onChange={(e) => setB({ ...b, reason: e.target.value })} /></Field>
        <button className="btn primary">{t.submit}</button>
      </form>
    </div>
  );
}
