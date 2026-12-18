// Waiting-room TV. Open /display (all departments) or /display?depts=ORTHO,IVF. No login needed.
import { useEffect, useState } from 'react';
import { api, getSocket, deptCls, loadDeptColors } from '../api.js';
import { Cross } from '../components/ui.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

export default function Display() {
  useEffect(() => { loadDeptColors(); }, []);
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
          const upNext = next[0];
          const later = next.slice(1, 9);
          return (
            <div key={d.doctor_id} className={`tv-doc ${deptCls(d.dept_code)}`}>
              <div className="tv-doc-h"><h2>{d.doctor}</h2><span>{d.dept}</span></div>
              <div className="tv-now"><span className="tv-lab">Now · ఇప్పుడు</span><div className="n">{cur ? cur.token_no : '—'}</div><span className="tv-sub">{cur ? 'In with the doctor' : 'Doctor is free'}</span></div>
              <div className="tv-upnext"><span className="tv-lab">Next · తదుపరి</span><div className="n2">{upNext ? `${upNext.token_no}${upNext.stage === 'revisit_waiting' ? ' R' : ''}` : '—'}</div><span className="tv-sub">{upNext ? 'Please be ready' : 'No one waiting'}</span></div>
              <div className="tv-later">{later.length ? <><span className="tv-lab">Then</span><div className="tv-next">{later.map((r) => <span key={r.token_no}>{r.token_no}{r.stage === 'revisit_waiting' ? ' R' : ''}</span>)}</div></> : null}</div>
            </div>);
        })}
      </div>
      {flash && <div className="tv-flash"><div><div style={{ fontSize: 34, color: '#CFE0EA' }}>Token · టోకెన్</div><div className="n">{flash.token}</div><div style={{ fontSize: 40 }}>{flash.doctor}</div></div></div>}
    </div>
  );
}
