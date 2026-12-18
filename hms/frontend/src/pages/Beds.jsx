import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { api, fmtDate } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction, useLive, FilterBar, rowMatches, Select } from '../components/ui.jsx';

export default function Beds() {
  const { user } = useAuth();
  const [beds, reload] = useLoad(() => api.get('/beds'));
  const [run] = useAction();
  const nav = useNavigate();
  useLive(reload, ['beds:changed']);
  const [q, setQ] = useState(''), [st, setSt] = useState('');
  const shown = (beds || []).filter((b) => (!st || b.status === st) && rowMatches(b, q));
  const wards = {};
  for (const b of shown) (wards[b.ward] ||= []).push(b);
  const n = (s) => (beds || []).filter((b) => b.status === s).length;
  const click = (b) => {
    if (b.status === 'occupied') return b.encounter_id ? nav(`/ip/${b.encounter_id}`) : undefined;
    if (b.status === 'cleaning' && ['nurse', 'receptionist', 'admin'].includes(user.role))
      run(() => api.post(`/beds/${b.bed_id}/status`, { status: 'free' }), `Bed ${b.bed_no} is ready`).then(reload);
  };
  return (
    <div>
      <div className="page-head">
        <div><h1>Bed board</h1><p>Tap an occupied bed to open the patient · tap a bed being cleaned to mark it ready</p></div>
        <div className="row wrap"><span className="tag ok">{n('free')} free</span><span className="tag accent">{n('occupied')} occupied</span><span className="tag warn">{n('cleaning')} cleaning</span><span className="tag">{n('blocked')} blocked</span></div>
      </div>
      <FilterBar q={q} onQ={setQ} placeholder="Filter: bed, ward, patient…" shown={shown.length} total={beds?.length || 0}>
        <Select style={{ width: 150 }} value={st} onChange={(e) => setSt(e.target.value)} aria-label="Bed status"><option value="">Every bed</option><option value="free">Free</option><option value="occupied">Occupied</option><option value="cleaning">Cleaning</option><option value="blocked">Blocked</option></Select>
      </FilterBar>
      <div className="stack-l">{Object.entries(wards).map(([w, list]) => (
        <section key={w} className="panel">
          <div className="panel-h"><h2>{w}</h2><span className="small muted">{list.filter((b) => b.status === 'free').length} of {list.length} free</span></div>
          <div className="panel-b beds">{list.map((b) => (
            <button key={b.bed_id} className={`bed bed-${b.status}`} onClick={() => click(b)} title={b.full_name || b.status}>
              <b>{b.bed_no}</b>
              <span>{b.status === 'occupied' ? b.full_name : b.status === 'cleaning' ? 'Cleaning' : b.status === 'blocked' ? 'Blocked' : 'Free'}</span>
              {b.admitted_at && <small>since {fmtDate(b.admitted_at)}</small>}
            </button>))}</div>
        </section>))}</div>
    </div>
  );
}
