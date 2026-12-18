import { useEffect, useState } from 'react';
import { useNavigate, useSearchParams } from 'react-router-dom';
import { api, fmtDate } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useAction, useConfirm, useLive, FilterBar, rowMatches, Select, Modal, Field, SearchBox, Empty, Icon } from '../components/ui.jsx';

// Book a free room / bed for a patient (planned surgery, IVF day-care…). Reception and admin only.
function BookBed({ bed, onClose, onDone }) {
  const [q, setQ] = useState('');
  const [found, setFound] = useState([]);
  const [p, setP] = useState(null);
  const [f, setF] = useState({ from_date: new Date().toISOString().slice(0, 10), note: '' });
  const [run, busy] = useAction();
  const [tried, setTried] = useState(false);
  useEffect(() => {
    if (q.trim().length < 2) { setFound([]); return; }
    const t = setTimeout(() => api.get(`/patients?q=${encodeURIComponent(q.trim())}`).then(setFound).catch(() => setFound([])), 250);
    return () => clearTimeout(t);
  }, [q]);
  const save = async () => {
    setTried(true);
    if (!p) return;
    const r = await run(() => api.post(`/beds/${bed.bed_id}/book`, { patient_id: p.id, ...f }), `${bed.ward} ${bed.bed_no} booked for ${p.full_name}`);
    if (r) onDone();
  };
  return (
    <Modal title={`Book ${bed.ward} · bed ${bed.bed_no}`} onClose={onClose} footer={<>
      <span className="small muted grow">The bed is held for this patient and used automatically when they are admitted.</span>
      <button className="btn" onClick={onClose}>Cancel</button><button className="btn primary" disabled={busy} onClick={save}>Book bed</button></>}>
      <div className="stack">
        <Field label="Patient" required error={tried && !p ? 'Choose the patient' : undefined}>
          {p ? <div className="booked-pt"><span className="pid-badge num">{p.uhid}</span><b className="grow">{p.full_name}</b><span className="small muted">{p.phone}</span>
            <button type="button" className="btn sm ghost" onClick={() => setP(null)}>Change</button></div>
            : <SearchBox value={q} onChange={setQ} placeholder="Patient ID, mobile or name" autoFocus />}
        </Field>
        {!p && found.length > 0 && <div className="panel">{found.slice(0, 6).map((x) => (
          <button key={x.id} type="button" className="qrow as-btn" onClick={() => setP(x)}><div className="pid">{x.uhid.slice(0, 2)}</div>
            <div className="grow"><b>{x.full_name}</b><div className="small muted">{x.uhid} · {x.phone}</div></div></button>))}</div>}
        {!p && q.trim().length >= 2 && !found.length && <p className="small muted">No patient found — register them at the front desk first.</p>}
        <div className="grid-2">
          <Field label="Admission date"><input className="input" type="date" value={f.from_date} onChange={(e) => setF({ ...f, from_date: e.target.value })} /></Field>
          <Field label="Note"><input className="input" value={f.note} onChange={(e) => setF({ ...f, note: e.target.value })} placeholder="e.g. TKR surgery, private room requested" /></Field>
        </div>
      </div>
    </Modal>
  );
}

export default function Beds() {
  const { user } = useAuth();
  const [beds, reload] = useLoad(() => api.get('/beds'));
  const [run] = useAction();
  const confirm = useConfirm();
  const nav = useNavigate();
  const [book, setBook] = useState(null);
  useLive(reload, ['beds:changed']);
  const canBook = ['receptionist', 'admin'].includes(user.role);
  const [sp] = useSearchParams();
  const [q, setQ] = useState(''), [st, setStRaw] = useState(sp.get('status') || '');
  useEffect(() => { setStRaw(sp.get('status') || ''); setQ(''); }, [sp]);
  const setSt = (v) => { setStRaw(v); setQ(''); };
  const isBooked = (b) => !!b.reserved_patient_id;
  const status = (b) => (isBooked(b) ? 'booked' : b.status);
  const shown = (beds || []).filter((b) => (!st || status(b) === st) && rowMatches(b, q));
  const wards = {};
  for (const b of shown) (wards[b.ward] ||= []).push(b);
  const n = (s) => (beds || []).filter((b) => status(b) === s).length;
  const click = async (b) => {
    if (b.status === 'occupied') return b.encounter_id ? nav(`/ip/${b.encounter_id}`) : undefined;
    if (isBooked(b)) {
      if (!canBook) return;
      if (await confirm({ title: `Cancel the booking of ${b.ward} ${b.bed_no}?`, body: `It is held for ${b.reserved_name} (${b.reserved_uhid})${b.reserved_from ? ` from ${fmtDate(b.reserved_from)}` : ''}. The bed becomes free.`, confirmText: 'Cancel booking', cancelText: 'Keep booking', danger: true }))
        run(() => api.post(`/beds/${b.bed_id}/unbook`), 'Booking cancelled').then(reload);
      return;
    }
    if (b.status === 'free' && canBook) return setBook(b);
    if (b.status === 'cleaning' && ['nurse', 'receptionist', 'admin'].includes(user.role))
      run(() => api.post(`/beds/${b.bed_id}/status`, { status: 'free' }), `Bed ${b.bed_no} is ready`).then(reload);
  };
  return (
    <div>
      <div className="page-head">
        <div><h1>Bed board</h1><p>Occupied bed: open the patient · {canBook ? 'free bed: book it for a patient · booked bed: cancel the booking · ' : ''}bed being cleaned: mark it ready</p></div>
        <div className="row wrap"><span className="tag ok">{n('free')} free</span><span className="tag booked-tag">{n('booked')} booked</span><span className="tag accent">{n('occupied')} occupied</span><span className="tag warn">{n('cleaning')} cleaning</span><span className="tag">{n('blocked')} blocked</span></div>
      </div>
      <FilterBar q={q} onQ={setQ} placeholder="Filter: bed, ward, patient…" shown={shown.length} total={beds?.length || 0}>
        <Select style={{ width: 150 }} value={st} onChange={(e) => setSt(e.target.value)} aria-label="Bed status"><option value="">Every bed</option><option value="free">Free</option><option value="booked">Booked</option><option value="occupied">Occupied</option><option value="cleaning">Cleaning</option><option value="blocked">Blocked</option></Select>
      </FilterBar>
      {!shown.length && <div className="panel"><Empty title="No beds match" /></div>}
      <div className="stack-l">{Object.entries(wards).map(([w, list]) => (
        <section key={w} className="panel">
          <div className="panel-h"><h2>{w}</h2><span className="small muted">{list.filter((b) => status(b) === 'free').length} of {list.length} free</span></div>
          <div className="panel-b beds">{list.map((b) => (
            <button key={b.bed_id} className={`bed bed-${status(b)}`} onClick={() => click(b)} title={b.full_name || b.reserved_name || b.status}>
              <b>{b.bed_no}</b>
              <span>{b.status === 'occupied' ? b.full_name : isBooked(b) ? b.reserved_name : b.status === 'cleaning' ? 'Cleaning' : b.status === 'blocked' ? 'Blocked' : canBook ? 'Free · book' : 'Free'}</span>
              {b.admitted_at && <small>since {fmtDate(b.admitted_at)}</small>}
              {isBooked(b) && <small><Icon name="cal" /> {b.reserved_from ? fmtDate(b.reserved_from) : 'booked'}</small>}
            </button>))}</div>
        </section>))}</div>
      {book && <BookBed bed={book} onClose={() => setBook(null)} onDone={() => { setBook(null); reload(); }} />}
    </div>
  );
}
