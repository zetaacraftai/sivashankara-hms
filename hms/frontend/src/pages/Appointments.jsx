import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { api, today, deptCls } from '../api.js';
import { useLoad, useSocket, useAction, Empty, DeptTag, useLive, FilterBar, rowMatches, Select, useArrivals, NewTag } from '../components/ui.jsx';

export default function Appointments() {
  const [date, setDate] = useState(today());
  const [rows, reload] = useLoad(() => api.get(`/appointments?date=${date}`), [date]);
  const [run] = useAction();
  const [q, setQ] = useState(''); const [st, setSt] = useState('');
  const isNew = useArrivals(rows, (a) => a.id);
  const list = (rows || []).filter((a) => (!st || a.status === st) && rowMatches(a, q));
  const nav = useNavigate();
  useLive(reload, ['appointment:new']);
  const checkIn = (a) => nav(`/desk?phone=${a.phone}&appt=${a.id}&dept=${a.dept_id}${a.doctor_id ? `&doctor=${a.doctor_id}` : ''}`);
  const set = (a, s) => run(() => api.post(`/appointments/${a.id}/status`, { status: s })).then(reload);
  return (
    <div>
      <div className="page-head">
        <div><h1>Appointments</h1><p>Booked from the website and the patient portal</p></div>
        <input className="input" type="date" style={{ width: 180 }} value={date} onChange={(e) => setDate(e.target.value)} aria-label="Date" />
      </div>
      <FilterBar q={q} onQ={setQ} placeholder="Filter: name, mobile, department, doctor…" shown={list.length} total={rows?.length || 0}>
        <Select style={{ width: 170 }} value={st} onChange={(e) => setSt(e.target.value)} aria-label="Status"><option value="">Every status</option>{['requested', 'confirmed', 'checked_in', 'cancelled', 'no_show'].map((x) => <option key={x} value={x}>{x.replace('_', ' ')}</option>)}</Select>
      </FilterBar>
      <div className="panel table-wrap">{!list.length ? <Empty title="No appointments match" /> : (
        <table className="table"><thead><tr><th>Patient</th><th>Department</th><th>Slot</th><th>Reason</th><th>Status</th><th></th></tr></thead>
          <tbody>{list.map((a) => (
            <tr key={a.id} className={`${deptCls(a.dept_code)} dept-edge ${isNew(a) ? 'is-new' : ''}`}>
              <td><b>{a.name}</b>{isNew(a) && <NewTag />}<div className="small muted">{a.phone}{a.uhid ? ` · ${a.uhid}` : ' · new patient'}</div></td>
              <td><DeptTag code={a.dept_code}>{a.dept}</DeptTag><div className="small muted">{a.doctor || 'Any doctor'}</div></td>
              <td>{a.slot || '—'}</td><td className="small">{a.source === 'follow_up' ? <span className="tag accent">Doctor follow-up</span> : a.source === 'desk' ? <span className="tag accent">Next visit (desk)</span> : null} {a.reason}{a.reminded_at && <div className="muted">Reminder sent</div>}</td>
              <td><span className={`tag ${a.status === 'checked_in' ? 'ok' : a.status === 'cancelled' ? 'danger' : 'accent'}`}>{a.status.replace('_', ' ')}</span></td>
              <td><div className="row" style={{ justifyContent: 'flex-end' }}>
                {['requested', 'confirmed'].includes(a.status) && <>
                  {a.status === 'requested' && <button className="btn sm" onClick={() => set(a, 'confirmed')}>Confirm</button>}
                  <button className="btn sm primary" onClick={() => checkIn(a)}>Check in</button>
                  <button className="btn sm ghost danger" onClick={() => set(a, 'cancelled')}>Cancel</button></>}
              </div></td></tr>))}</tbody></table>)}</div>
    </div>
  );
}
