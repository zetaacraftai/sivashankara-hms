// Doctor types any ID (UHID / mobile) → full history
import { useEffect, useState } from 'react';
import { useNavigate, useParams } from 'react-router-dom';
import { api } from '../api.js';
import { Empty, SearchBox } from '../components/ui.jsx';
import PatientHistory from '../components/PatientHistory.jsx';

export default function History() {
  const { key } = useParams();
  const nav = useNavigate();
  const [q, setQ] = useState(key || '');
  const [data, setData] = useState(null);
  const [err, setErr] = useState('');
  const [matches, setMatches] = useState([]);
  useEffect(() => {
    setErr(''); setData(null);
    if (key) api.get(`/patients/${encodeURIComponent(key)}/history`).then(setData).catch((e) => setErr(e.message));
  }, [key]);
  useEffect(() => {
    if (q.length < 2 || q === key) { setMatches([]); return; }
    const t = setTimeout(() => api.get(`/patients?q=${encodeURIComponent(q)}`).then(setMatches).catch(() => {}), 220);
    return () => clearTimeout(t);
  }, [q, key]);
  return (
    <div className="stack-l">
      <div className="page-head"><div><h1>Patient history</h1><p>Enter a patient ID (e.g. OR0000001), mobile number or name.</p></div></div>
      <form className="row" onSubmit={(e) => { e.preventDefault(); if (q.trim()) nav(`/history/${q.trim().toUpperCase()}`); }} style={{ maxWidth: 620 }}>
        <div className="grow"><SearchBox value={q} onChange={setQ} placeholder="UHID / mobile / name" autoFocus={!key} /></div>
        <button className="btn primary">Show history</button>
      </form>
      {matches.length > 0 && <div className="panel" style={{ maxWidth: 620 }}>{matches.map((m) => (
        <button key={m.id} className="panel-b" onClick={() => { setQ(m.uhid); nav(`/history/${m.uhid}`); }} style={{ display: 'block', width: '100%', border: 0, borderTop: '1px solid var(--line-2)', background: '#fff', textAlign: 'left', cursor: 'pointer' }}>
          <b>{m.full_name}</b> <span className="small muted">{m.uhid} · {m.phone}</span></button>))}</div>}
      {err && <div className="err">{err}</div>}
      {data ? <PatientHistory data={data} /> : !key && <div className="panel"><Empty title="Look up any patient">Every visit, report, prescription, procedure and bill appears in one place.</Empty></div>}
    </div>
  );
}
