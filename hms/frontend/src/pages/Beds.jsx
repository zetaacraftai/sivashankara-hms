import { useNavigate } from 'react-router-dom';
import { api, fmtDate } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction } from '../components/ui.jsx';

export default function Beds() {
  const { user } = useAuth();
  const [beds, reload] = useLoad(() => api.get('/beds'));
  const [run] = useAction();
  const nav = useNavigate();
  useSocket(['beds:changed', 'counts:update'], reload);
  const wards = {};
  for (const b of beds || []) (wards[b.ward] ||= []).push(b);
  const n = (s) => (beds || []).filter((b) => b.status === s).length;
  const click = (b) => {
    if (b.status === 'occupied') return nav(`/ip/${b.encounter_id}`);
    if (b.status === 'cleaning' && ['nurse', 'receptionist', 'admin'].includes(user.role))
      run(() => api.post(`/beds/${b.bed_id}/status`, { status: 'free' }), `Bed ${b.bed_no} is ready`).then(reload);
  };
  return (
    <div>
      <div className="page-head">
        <div><h1>Bed board</h1><p>Tap an occupied bed to open the patient · tap a bed being cleaned to mark it ready</p></div>
        <div className="row wrap"><span className="tag ok">{n('free')} free</span><span className="tag accent">{n('occupied')} occupied</span><span className="tag warn">{n('cleaning')} cleaning</span><span className="tag">{n('blocked')} blocked</span></div>
      </div>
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
