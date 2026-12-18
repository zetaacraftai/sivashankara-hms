// Waiting-room TV. Open /display (all departments) or /display?depts=ORTHO,IVF. No login needed.
import { useEffect, useState } from 'react';
import { api, getSocket, deptCls } from '../api.js';
import { Cross } from '../components/ui.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

export default function Display() {
  const depts = new URLSearchParams(location.search || location.hash.split('?')[1] || '').get('depts') || '';
  const [rows, setRows] = useState([]);
  const [now, setNow] = useState(new Date());
  const [flash, setFlash] = useState(null);
  const load = () => api.get(`/public/display${depts ? `?depts=${depts}` : ''}`).then(setRows).catch(() => {});
  useEffect(() => {
    load();
    const s = getSocket({ display: true });
    s.on('display:update', load);
    s.on('display:call', (d) => {
      setFlash(d); playSound('bell');
      try {
        const u = new SpeechSynthesisUtterance(`Token number ${d.token}, please go to ${d.doctor}`); u.lang = 'en-IN'; speechSynthesis.speak(u);
      } catch {}
      setTimeout(() => setFlash(null), 7000);
    });
    const t = setInterval(() => setNow(new Date()), 1000);
    const poll = setInterval(load, 30000);
    return () => { clearInterval(t); clearInterval(poll); s.off('display:update'); s.off('display:call'); };
  }, []); // eslint-disable-line
  const docs = {};
  for (const r of rows) (docs[r.doctor_id] ||= { ...r, list: [] }).list.push(r);
  return (
    <div className="tv">
      <div className="tv-head">
        <div className="row" style={{ gap: 14 }}><div className="brand-mark" style={{ width: 48, height: 48 }}><Cross /></div>
          <div><h1>Shivashankara Hospital</h1><span style={{ color: '#8FB0C3' }}>Please wait for your token to be called · దయచేసి మీ టోకెన్ కోసం వేచి ఉండండి</span></div></div>
        <div className="tv-clock">{now.toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' })}</div>
      </div>
      <div className="tv-grid">
        {!Object.keys(docs).length && <p style={{ color: '#8FB0C3', fontSize: 22 }}>No patients waiting right now.</p>}
        {Object.values(docs).map((d) => {
          const cur = d.list.find((r) => ['in_consult', 'in_revisit'].includes(r.stage));
          const next = d.list.filter((r) => r !== cur);
          return (
            <div key={d.doctor_id} className={`tv-doc ${deptCls(d.dept_code)}`}>
              <div><h2 style={{ fontSize: 24 }}>{d.doctor}</h2><span style={{ color: '#8FB0C3' }}>{d.dept}</span></div>
              <div className="tv-now"><div className="n">{cur ? cur.token_no : '—'}</div><div style={{ color: '#CFE0EA', fontSize: 18 }}>{cur ? 'Now consulting' : 'Doctor is free'}</div></div>
              <div><div style={{ color: '#8FB0C3', marginBottom: 8 }}>Next · తదుపరి</div>
                <div className="tv-next">{next.slice(0, 10).map((r) => <span key={r.token_no}>{r.token_no}{r.stage === 'revisit_waiting' ? ' R' : ''}</span>)}{!next.length && <span style={{ opacity: .5 }}>—</span>}</div></div>
            </div>);
        })}
      </div>
      {flash && <div className="tv-flash"><div><div style={{ fontSize: 34, color: '#CFE0EA' }}>Token · టోకెన్</div><div className="n">{flash.token}</div><div style={{ fontSize: 40 }}>{flash.doctor}</div></div></div>}
    </div>
  );
}
