import { useSearchParams } from 'react-router-dom';
import { Fragment, useState, useEffect } from 'react';
import { api, inr, fmtTime, deptCls } from '../api.js';
import { useAuth } from '../auth.jsx';
import { RxPrintModal } from '../components/RxPrint.jsx';
import { useLoad, useSocket, useAction, useConfirm, Tabs, DeptTabs, StageTag, DeptTag, Journey, Empty, Icon, useLive, FilterBar, rowMatches, useArrivals, NewTag } from '../components/ui.jsx';
import BillModal from '../components/BillModal.jsx';
import NextVisit from '../components/NextVisit.jsx';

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
  const [sp] = useSearchParams();
  const [group, setGroupRaw] = useState(sp.get('status') || 'all');
  const [dept, setDeptRaw] = useState(sp.get('dept') || (user.role === 'doctor' || user.role === 'nurse' ? String(user.dept_id || '') : ''));
  useEffect(() => { if (sp.get('status')) setGroupRaw(sp.get('status')); if (sp.get('dept')) setDeptRaw(sp.get('dept')); setQ(''); }, [sp]); // eslint-disable-line
  const setGroup = (v) => { setGroupRaw(v); setQ(''); };
  const setDept = (v) => { setDeptRaw(v); setQ(''); };
  const [all, reload] = useLoad(() => api.get('/opd/today'));
  const rows = (all || []).filter((r) => !dept || String(r.dept_id) === String(dept));
  const confirm = useConfirm();
  const [depts] = useLoad(() => api.get('/admin/departments'));
  const [open, setOpen] = useState(null);
  const [bill, setBill] = useState(null);
  const [run] = useAction();
  const [printId, setPrintId] = useState(null);
  const roomBusy = (docId) => (all || []).some((x) => x.doctor_id === docId && ['in_consult', 'in_revisit'].includes(x.stage));
  useLive(reload);

  const [q, setQ] = useState('');
  const isNew = useArrivals(all, (r) => `${r.id}:${r.stage}`);
  const inGroup = rows.filter((r) => !GROUPS[group] || GROUPS[group].includes(r.stage));
  const list = inGroup.filter((r) => rowMatches(r, q));
  const n = (g) => rows.filter((r) => !GROUPS[g] || GROUPS[g].includes(r.stage)).length;
  const byDept = (all || []).reduce((m, r) => ({ ...m, [r.dept_id]: (m[r.dept_id] || 0) + 1 }), {});
  const collect = async (r) => {
    const bills = await api.get(`/bills?patient_id=${r.patient_id}&status=due`);
    const b = bills.find((x) => x.encounter_id === r.id) || bills[0];
    if (b) setBill(b.id);
  };
  const isDesk = ['receptionist', 'admin'].includes(user.role);

  return (
    <div>
      <div className="page-head">
        <div><h1>Today's OPD</h1><p>{rows.length} {user.role === 'doctor' ? 'of your' : ''} visits in token order · tap a row to see where the patient is in the flow</p></div>
      </div>
      <div className="tab-stack">
        {user.role !== 'doctor' && <DeptTabs depts={depts} value={dept} onChange={setDept} counts={byDept} />}
        <Tabs value={group} onChange={setGroup} options={[['all', 'All', n('all')], ['waiting', 'Waiting', n('waiting')], ['doctor', 'With doctor', n('doctor')], ['tests', 'At tests', n('tests')], ['pharmacy', 'Pharmacy', n('pharmacy')], ['done', 'Done', n('done')]]} />
      </div>
      <FilterBar q={q} onQ={setQ} shown={list.length} total={inGroup.length} />
      <div className="panel table-wrap">
        {!list.length ? <Empty title="No visits here yet">Registrations from the front desk appear instantly.</Empty> : (
          <table className="table">
            <thead><tr><th>Token</th><th>Patient</th><th className="hide-sm">Doctor</th><th>Status</th><th>Due</th><th></th></tr></thead>
            <tbody>{list.map((r) => (<Fragment key={r.id}>
              <tr className={`click ${deptCls(r.dept_code)} dept-edge ${isNew(r) ? 'is-new' : ''}`} onClick={() => setOpen(open === r.id ? null : r.id)}>
                <td><span className="token sm">{r.token_no ?? '—'}</span></td>
                <td><b>{r.full_name}</b>{r.has_rx && <span className="tag accent" style={{ marginLeft: 6 }}>Prescription</span>}{isNew(r) && <NewTag />}<div className="small muted">{r.uhid} · in at {fmtTime(r.opened_at)}</div></td>
                <td className="hide-sm">{r.doctor}<div><DeptTag code={r.dept_code} /></div></td>
                <td><StageTag stage={r.stage} /></td>
                <td className="num">{r.due > 0 ? inr(r.due) : '—'}</td>
                <td onClick={(e) => e.stopPropagation()} style={{ textAlign: 'right' }}>
                  <div className="row" style={{ justifyContent: 'flex-end' }}>
                    {isDesk && r.due > 0 && <button className="btn sm primary" onClick={() => collect(r)}>Collect</button>}
                    {r.rx_ids?.length > 0 && <button className="btn sm ghost" onClick={() => setPrintId(r.rx_ids[r.rx_ids.length - 1])}><Icon name="print" />Print prescription</button>}
                    {isDesk && ['waiting', 'revisit_waiting'].includes(r.stage) && (roomBusy(r.doctor_id)
                      ? <span className="small muted">Doctor busy</span>
                      : <button className="btn sm" onClick={() => run(() => api.post(`/encounters/${r.id}/call`), `Token ${r.token_no} sent in to ${r.doctor}`).then(reload)}>Send in</button>)}
                    {isDesk && r.stage === 'investigations' && <button className="btn sm" onClick={() => run(() => api.post(`/encounters/${r.id}/revisit`), 'Back in the doctor\'s queue').then(reload)}>Back with reports</button>}
                    {isDesk && ['registered', 'waiting'].includes(r.stage) && <button className="btn sm ghost danger" onClick={async () => (await confirm({ title: `Cancel ${r.full_name}'s visit?`, body: `Token ${r.token_no} will be removed from the queue.`, confirmText: 'Cancel visit', cancelText: 'Keep visit', danger: true })) && run(() => api.post(`/encounters/${r.id}/cancel`, { reason: 'Left' }), 'Visit cancelled').then(reload)}>Cancel</button>}
                  </div>
                </td>
              </tr>
              {open === r.id && <tr><td colSpan="6" className={deptCls(r.dept_code)}><Journey kind="OP" stage={r.stage} outcome={r.outcome} dept={r.dept_code} />
                {['receptionist', 'admin', 'doctor'].includes(user.role) && r.stage !== 'cancelled' && <NextVisit compact patientId={r.patient_id} encounterId={r.id} deptId={r.dept_id} doctorId={r.doctor_id} />}</td></tr>}
            </Fragment>))}</tbody>
          </table>
        )}
      </div>
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
      {bill && <BillModal billId={bill} onClose={() => setBill(null)} onPaid={reload} />}
    </div>
  );
}
