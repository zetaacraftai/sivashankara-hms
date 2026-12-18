import { Fragment, useState } from 'react';
import { api, inr, fmtTime, deptCls } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction, Seg, StageTag, DeptTag, Journey, Empty } from '../components/ui.jsx';
import BillModal from '../components/BillModal.jsx';

const GROUPS = {
  all: null,
  waiting: ['registered', 'waiting', 'revisit_waiting'],
  doctor: ['in_consult', 'in_revisit'],
  tests: ['investigations'],
  pharmacy: ['pharmacy'],
  done: ['closed', 'cancelled'],
};

export default function OpdToday() {
  const { user } = useAuth();
  const [group, setGroup] = useState('all');
  const [dept, setDept] = useState(user.role === 'doctor' || user.role === 'nurse' ? String(user.dept_id || '') : '');
  const [rows, reload] = useLoad(() => api.get(`/opd/today${dept ? `?dept_id=${dept}` : ''}`), [dept]);
  const [depts] = useLoad(() => api.get('/admin/departments'));
  const [open, setOpen] = useState(null);
  const [bill, setBill] = useState(null);
  const [run] = useAction();
  useSocket(['queue:changed', 'counts:update'], reload);

  const list = (rows || []).filter((r) => !GROUPS[group] || GROUPS[group].includes(r.stage));
  const collect = async (r) => {
    const bills = await api.get(`/bills?patient_id=${r.patient_id}&status=due`);
    const b = bills.find((x) => x.encounter_id === r.id) || bills[0];
    if (b) setBill(b.id);
  };
  const isDesk = ['receptionist', 'admin'].includes(user.role);

  return (
    <div>
      <div className="page-head">
        <div><h1>Today's OPD</h1><p>{rows?.length ?? 0} visits · tap a row to see where the patient is in the flow</p></div>
        <div className="row wrap">
          <select className="input" style={{ width: 180 }} value={dept} onChange={(e) => setDept(e.target.value)} aria-label="Department">
            <option value="">All departments</option>{depts?.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}</select>
          <Seg value={group} onChange={setGroup} options={[['all', 'All'], ['waiting', 'Waiting'], ['doctor', 'With doctor'], ['tests', 'At tests'], ['pharmacy', 'Pharmacy'], ['done', 'Done']]} />
        </div>
      </div>
      <div className="panel table-wrap">
        {!list.length ? <Empty title="No visits here yet">Registrations from the front desk appear instantly.</Empty> : (
          <table className="table">
            <thead><tr><th>Token</th><th>Patient</th><th className="hide-sm">Doctor</th><th>Status</th><th>Due</th><th></th></tr></thead>
            <tbody>{list.map((r) => (<Fragment key={r.id}>
              <tr className={`click ${deptCls(r.dept_code)} dept-edge`} onClick={() => setOpen(open === r.id ? null : r.id)}>
                <td><span className="num" style={{ fontSize: 18 }}>{r.token_no}</span></td>
                <td><b>{r.full_name}</b><div className="small muted">{r.uhid} · in at {fmtTime(r.opened_at)}</div></td>
                <td className="hide-sm">{r.doctor}<div><DeptTag code={r.dept_code} /></div></td>
                <td><StageTag stage={r.stage} /></td>
                <td className="num">{r.due > 0 ? inr(r.due) : '—'}</td>
                <td onClick={(e) => e.stopPropagation()} style={{ textAlign: 'right' }}>
                  <div className="row" style={{ justifyContent: 'flex-end' }}>
                    {isDesk && r.due > 0 && <button className="btn sm primary" onClick={() => collect(r)}>Collect</button>}
                    {isDesk && r.stage === 'investigations' && <button className="btn sm" onClick={() => run(() => api.post(`/encounters/${r.id}/revisit`), 'Back in the doctor\'s queue').then(reload)}>Back with reports</button>}
                    {isDesk && ['registered', 'waiting'].includes(r.stage) && <button className="btn sm ghost danger" onClick={() => confirm('Cancel this visit?') && run(() => api.post(`/encounters/${r.id}/cancel`, { reason: 'Left' }), 'Visit cancelled').then(reload)}>Cancel</button>}
                  </div>
                </td>
              </tr>
              {open === r.id && <tr><td colSpan="6" className={deptCls(r.dept_code)}><Journey kind="OP" stage={r.stage} outcome={r.outcome} dept={r.dept_code} /></td></tr>}
            </Fragment>))}</tbody>
          </table>
        )}
      </div>
      {bill && <BillModal billId={bill} onClose={() => setBill(null)} onPaid={reload} />}
    </div>
  );
}
