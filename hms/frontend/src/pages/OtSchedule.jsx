import { useState } from 'react';
import { Link } from 'react-router-dom';
import { api, fmtDT, deptCls } from '../api.js';
import { useLoad, useSocket, Empty, DeptTag, FilterBar, rowMatches } from '../components/ui.jsx';

export default function OtSchedule() {
  const [rows, reload] = useLoad(() => api.get('/ot/schedule'));
  const [q, setQ] = useState('');
  const list = (rows || []).filter((r) => rowMatches(r, q));
  useSocket('ot:changed', reload);
  return (
    <div>
      <div className="page-head"><div><h1>OT schedule</h1><p>Planned, pre-op and running procedures</p></div></div>
      <FilterBar q={q} onQ={setQ} placeholder="Filter: patient, procedure, surgeon…" shown={list.length} total={rows?.length || 0} />
      <div className="panel table-wrap">{!rows?.length ? <Empty title="No procedures scheduled" /> : (
        <table className="table"><thead><tr><th>When</th><th>Patient</th><th>Procedure</th><th>Surgeon</th><th>Status</th></tr></thead>
          <tbody>{list.map((r) => (
            <tr key={r.id} className={`${deptCls(r.dept_code)} dept-edge`}>
              <td>{r.scheduled_at ? fmtDT(r.scheduled_at) : <span className="muted">Not set</span>}</td>
              <td><Link to={`/ip/${r.encounter_id}`}><b>{r.full_name}</b></Link><div className="small muted">{r.uhid}</div></td>
              <td>{r.name}<div><DeptTag code={r.dept_code} /></div></td><td>{r.surgeon}</td>
              <td><span className={`tag ${r.status === 'in_progress' ? 'danger' : 'accent'}`}>{{ planned: 'Planned', pre_op: 'Pre-op', in_progress: 'In theatre' }[r.status]}</span></td>
            </tr>))}</tbody></table>)}</div>
    </div>
  );
}
