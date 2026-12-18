import { useState } from 'react';
import { useOutletContext, Link, useNavigate } from 'react-router-dom';
import { api, deptCls, tvLinkProps, inr, today, fmtTime } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, Empty, DeptTag, StageTag } from '../components/ui.jsx';
import BillModal from '../components/BillModal.jsx';
import { StorageBar } from './Admin.jsx';

// Admin only: shown when the database passes 75 % of its plan limit
function StorageAlert() {
  const [s] = useLoad(() => api.get('/admin/storage-status').catch(() => null));
  if (!s || s.level === 'ok') return null;
  return <Link to="/admin" style={{ textDecoration: 'none', color: 'inherit' }}><StorageBar s={s} /></Link>;
}

// Reception's working view: money to collect, today's bookings, and who needs attention at the desk
function ReceptionToday() {
  const nav = useNavigate();
  // running in-patient bills are settled at discharge, so they are not listed here
  const [due, reloadDue] = useLoad(() => api.get('/bills?status=due').then((r) => r.filter((b) => b.kind !== 'IP' || b.status === 'final')));
  const [appts, reloadA] = useLoad(() => api.get(`/appointments?date=${today()}`));
  const [opd, reloadO] = useLoad(() => api.get('/opd/today'));
  const [ips] = useLoad(() => api.get('/encounters?kind=IP&active=1'));
  const [bill, setBill] = useState(null);
  useSocket(['queue:changed', 'counts:update', 'appointment:new', 'billing:due'], () => { reloadDue(); reloadA(); reloadO(); });
  const attention = (opd || []).filter((r) => ['registered', 'revisit_waiting', 'pharmacy'].includes(r.stage));
  const pendingAppts = (appts || []).filter((a) => ['requested', 'confirmed'].includes(a.status));
  const checkIn = (a) => nav(`/desk?phone=${a.phone}&appt=${a.id}&dept=${a.dept_id}${a.doctor_id ? `&doctor=${a.doctor_id}` : ''}`);
  const dueTotal = (due || []).reduce((s, b) => s + b.due, 0);
  return (
    <div className="grid-3" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(320px, 1fr))', gap: 18, alignItems: 'start' }}>
      <section className="panel">
        <div className="panel-h"><h2>Payments to collect</h2><span className="num" style={{ color: dueTotal ? 'var(--danger)' : undefined }}>{inr(dueTotal)}</span></div>
        {!due?.length ? <Empty title="Nothing pending" /> : due.slice(0, 8).map((b) => (
          <div key={b.id} className="panel-b row" style={{ borderTop: '1px solid var(--line-2)', padding: '10px 18px' }}>
            <div className="grow"><b>{b.full_name}</b><div className="small muted">{b.bill_no} · {b.kind === 'IP' ? 'in-patient' : b.kind === 'PHARMACY' ? 'pharmacy' : b.token_no ? `token ${b.token_no}` : 'OPD'}</div></div>
            <span className="num">{inr(b.due)}</span><button className="btn sm primary" onClick={() => setBill(b.id)}>Collect</button>
          </div>))}
      </section>
      <section className="panel">
        <div className="panel-h"><h2>Appointments today</h2><Link className="small" to="/appointments">All</Link></div>
        {!pendingAppts.length ? <Empty title="No bookings waiting">Website and portal bookings appear here.</Empty> : pendingAppts.map((a) => (
          <div key={a.id} className={`panel-b row ${deptCls(a.dept_code)}`} style={{ borderTop: '1px solid var(--line-2)', padding: '10px 18px' }}>
            <div className="grow"><b>{a.name}</b><div className="small muted">{a.dept} · {a.slot || 'any time'}{a.uhid ? '' : ' · new patient'}</div></div>
            <button className="btn sm" onClick={() => checkIn(a)}>Check in</button>
          </div>))}
      </section>
      <section className="panel">
        <div className="panel-h"><h2>Needs the desk</h2><span className="small muted">{ips?.length ?? 0} in-patients</span></div>
        {!attention.length ? <Empty title="All clear" /> : attention.map((r) => (
          <div key={r.id} className={`panel-b row ${deptCls(r.dept_code)}`} style={{ borderTop: '1px solid var(--line-2)', padding: '10px 18px' }}>
            <div className="token" style={{ width: 38, height: 38, fontSize: 15 }}>{r.token_no}</div>
            <div className="grow"><b>{r.full_name}</b><div className="small muted">{r.doctor} · since {fmtTime(r.opened_at)}</div></div>
            <StageTag stage={r.stage} />
          </div>))}
      </section>
      {bill && <BillModal billId={bill} onClose={() => { setBill(null); reloadDue(); reloadO(); }} />}
    </div>
  );
}

export default function Dashboard() {
  const { counts } = useOutletContext();
  const { user } = useAuth();
  const [queue, reloadQ] = useLoad(() => api.get('/queue'));
  useSocket(['queue:changed', 'counts:update'], () => reloadQ());

  const byDoc = {};
  for (const r of queue || []) (byDoc[r.doctor_id] ||= { doctor: r.doctor, dept_id: r.dept_id, rows: [] }).rows.push(r);
  const deptCode = (id) => counts?.byDept.find((d) => d.id === id)?.code;
  const hour = new Date().getHours();

  return (
    <div className="stack-l">
      <div className="page-head">
        <div>
          <h1>Good {hour < 12 ? 'morning' : hour < 17 ? 'afternoon' : 'evening'}, {user.full_name.replace(/\s*\(.*\)/, '').split(' ').slice(0, 2).join(' ')}</h1>
          <p>{new Date().toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'long' })}. Figures update live as patients move.</p>
        </div>
        <div className="row wrap">
          {user.role === 'receptionist' && <><Link className="btn primary" to="/desk">Register a patient</Link><Link className="btn" to="/desk?mode=er">Emergency admission</Link></>}
          {user.role === 'doctor' && <Link className="btn primary" to="/queue">Open my queue</Link>}
          {['lab_tech', 'radiology_tech'].includes(user.role) && <Link className="btn primary" to="/worklist">Open worklist</Link>}
          {user.role === 'pharmacist' && <Link className="btn primary" to="/pharmacy">Open pharmacy queue</Link>}
          <Link className="btn" to="/history">Look up a patient</Link>
          <Link className="btn" to="/reminders">Set a reminder</Link>
        </div>
      </div>

      {counts && (
        <div className="figures">
          <div><b>{counts.op_today}</b><span>OPD visits today</span></div>
          <div><b>{counts.waiting}</b><span>Waiting for doctor</span></div>
          <div><b>{counts.investigations}</b><span>At lab / imaging</span></div>
          <div><b>{counts.revisit}</b><span>Back for revisit</span></div>
          <div><b>{counts.pharmacy}</b><span>At pharmacy</span></div>
          <div><b>{counts.ip_current}</b><span>In-patients now</span></div>
          <div><b>{counts.beds.free}</b><span>Beds free of {counts.beds.total}</span></div>
        </div>
      )}

      {user.role === 'admin' && <StorageAlert />}
      {['receptionist', 'admin'].includes(user.role) && <ReceptionToday />}

      <div className="split-even">
        <section className="panel">
          <div className="panel-h"><h2>Departments</h2><span className="small muted">today</span></div>
          <table className="table">
            <thead><tr><th>Department</th><th>OPD</th><th>Waiting</th><th>Admitted</th></tr></thead>
            <tbody>{counts?.byDept.map((d) => (
              <tr key={d.id} className={`${deptCls(d.code)} dept-edge`}>
                <td><b>{d.name}</b></td><td className="num">{d.op_today}</td><td className="num">{d.waiting}</td><td className="num">{d.ip_current}</td>
              </tr>))}</tbody>
          </table>
          <div className="panel-b row wrap small">
            <span className="tag warn">{counts?.pending_investigations ?? 0} tests pending</span>
            <span className="tag accent">{counts?.pending_prescriptions ?? 0} prescriptions to dispense</span>
            <span className="tag">{counts?.admitted_today ?? 0} admitted · {counts?.discharged_today ?? 0} discharged today</span>
          </div>
        </section>

        <section className="panel">
          <div className="panel-h"><h2>Doctors' queues</h2><Link className="small" to="/display" {...tvLinkProps}>Open TV screen</Link></div>
          {!Object.keys(byDoc).length ? <Empty title="No one waiting right now">New OPD registrations appear here instantly.</Empty> : (
            <div>{Object.entries(byDoc).map(([id, d]) => {
              const now = d.rows.find((r) => ['in_consult', 'in_revisit'].includes(r.stage));
              const next = d.rows.filter((r) => r !== now);
              return (
                <div key={id} className={`panel-b row ${deptCls(deptCode(d.dept_id))}`} style={{ borderBottom: '1px solid var(--line-2)' }}>
                  <div className="token">{now?.token_no ?? '–'}</div>
                  <div className="grow">
                    <div className="spread"><b>{d.doctor}</b><DeptTag code={deptCode(d.dept_id)} /></div>
                    <div className="small muted">{now ? `With ${now.full_name}` : 'Doctor is free'} · {next.length} waiting
                      {next.length > 0 && ` · next ${next.slice(0, 5).map((r) => r.token_no + (r.is_revisit ? 'R' : '')).join(', ')}`}</div>
                  </div>
                </div>);
            })}</div>
          )}
        </section>
      </div>

    </div>
  );
}
