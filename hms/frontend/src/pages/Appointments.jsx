import { useState } from 'react';
import { useNavigate } from 'react-router-dom';
import { api, today, deptCls } from '../api.js';
import { useLoad, useSocket, useAction, Empty, DeptTag, useLive } from '../components/ui.jsx';

export default function Appointments() {
  const [date, setDate] = useState(today());
  const [rows, reload] = useLoad(() => api.get(`/appointments?date=${date}`), [date]);
  const [run] = useAction();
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
      <div className="panel table-wrap">{!rows?.length ? <Empty title="No appointments for this day" /> : (
        <table className="table"><thead><tr><th>Patient</th><th>Department</th><th>Slot</th><th>Reason</th><th>Status</th><th></th></tr></thead>
          <tbody>{rows.map((a) => (
            <tr key={a.id} className={`${deptCls(a.dept_code)} dept-edge`}>
              <td><b>{a.name}</b><div className="small muted">{a.phone}{a.uhid ? ` · ${a.uhid}` : ' · new patient'}</div></td>
              <td><DeptTag code={a.dept_code}>{a.dept}</DeptTag><div className="small muted">{a.doctor || 'Any doctor'}</div></td>
              <td>{a.slot || '—'}</td><td className="small">{a.reason}</td>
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
