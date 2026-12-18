import { useState } from 'react';
import { useOutletContext, Link, useNavigate, useSearchParams } from 'react-router-dom';
import { api, deptCls, tvLinkProps, inr, today, fmtTime, figureLink } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useLive, Empty, DeptTag, StageTag, Icon, FilterBar, rowMatches, useArrivals, NewTag } from '../components/ui.jsx';
import { RxPrintModal } from '../components/RxPrint.jsx';
import BillModal from '../components/BillModal.jsx';
import { DateRange, PeriodSummary, PeriodVisits, presetRange } from '../components/Period.jsx';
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
  useLive(() => { reloadDue(); reloadA(); reloadO(); }, ['appointment:new', 'billing:due']);
  const [printId, setPrintId] = useState(null);
  const attention = (opd || []).filter((r) => ['registered', 'revisit_waiting', 'pharmacy'].includes(r.stage));
  const isNewA = useArrivals(opd ? attention : null, (r) => `${r.id}:${r.stage}`);   // null until loaded, so the first load is not marked new
  const pendingAppts = (appts || []).filter((a) => ['requested', 'confirmed'].includes(a.status));
  const checkIn = (a) => nav(`/desk?phone=${a.phone}&appt=${a.id}&dept=${a.dept_id}${a.doctor_id ? `&doctor=${a.doctor_id}` : ''}`);
  const dueTotal = (due || []).reduce((s, b) => s + b.due, 0);
  return (
    <div className="dash-3">
      <section className="panel">
        <div className="panel-h"><h3><Link to="/billing">Payments to collect</Link></h3><span className="num" style={{ color: dueTotal ? 'var(--danger)' : undefined }}>{inr(dueTotal)}</span></div>
        {!due?.length ? <Empty title="Nothing pending" /> : due.slice(0, 8).map((b) => (
          <div key={b.id} className="lrow click-row" onClick={(e) => { if (!e.target.closest('button')) setBill(b.id); }}>
            <div className="grow"><b>{b.full_name}</b><div className="small muted">{b.bill_no} · {b.kind === 'IP' ? 'in-patient' : b.kind === 'PHARMACY' ? 'pharmacy' : b.token_no ? `token ${b.token_no}` : 'OPD'}</div></div>
            <span className="num">{inr(b.due)}</span><button className="btn sm primary" onClick={() => setBill(b.id)}>Collect</button>
          </div>))}
      </section>
      <section className="panel">
        <div className="panel-h"><h3>Appointments today</h3><Link className="small" to="/appointments">All</Link></div>
        {!pendingAppts.length ? <Empty title="No bookings waiting">Website and portal bookings appear here.</Empty> : pendingAppts.map((a) => (
          <div key={a.id} className={`lrow edge click-row ${deptCls(a.dept_code)}`} onClick={(e) => { if (!e.target.closest('button')) nav('/appointments'); }}>
            <div className="grow"><b>{a.name}</b><div className="small muted">{a.dept} · {a.slot || 'any time'}{a.uhid ? '' : ' · new patient'}</div></div>
            <button className="btn sm" onClick={() => checkIn(a)}>Check in</button>
          </div>))}
      </section>
      <section className="panel">
        <div className="panel-h"><h3><Link to="/opd">Needs the desk</Link></h3><span className="small muted">{ips?.length ?? 0} in-patients</span></div>
        {!attention.length ? <Empty title="All clear" /> : attention.map((r) => (
          <div key={r.id} className={`lrow click-row ${deptCls(r.dept_code)} ${isNewA(r) ? 'is-new' : ''}`}
            onClick={(e) => { if (!e.target.closest('button')) nav(`/opd?status=${r.stage === 'pharmacy' ? 'pharmacy' : 'waiting'}`); }}>
            <div className="token sm">{r.token_no}</div>
            <div className="grow"><b>{r.full_name}</b>{isNewA(r) && <NewTag />}<div className="small muted">{r.doctor} · since {fmtTime(r.opened_at)}</div></div>
            <StageTag stage={r.stage} />
            {r.rx_ids?.length > 0 && <button className="btn sm ghost" title="Print prescription" onClick={() => setPrintId(r.rx_ids[r.rx_ids.length - 1])}><Icon name="print" /></button>}
          </div>))}
      </section>
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
      {bill && <BillModal billId={bill} onClose={() => { setBill(null); reloadDue(); reloadO(); }} />}
    </div>
  );
}

// Roles that look after the whole hospital see the hospital-wide live panels; others see only their own work
const HOSPITAL_VIEW = ['receptionist', 'nurse', 'admin'];

// Each role sees its own patient list first on the Overview
const ROLE_LIST = {
  doctor: { title: 'My patients today', link: ['/queue', 'Open my queue'], load: (u) => api.get(`/queue?doctor_id=${u.id}`) },
  pharmacist: { title: 'Prescriptions to dispense', link: ['/pharmacy', 'Open pharmacy'], load: () => api.get('/pharmacy/queue') },
  lab_tech: { title: 'Tests to do', link: ['/worklist', 'Open worklist'], load: () => api.get('/investigations/worklist?category=lab') },
  radiology_tech: { title: 'Scans to do', link: ['/worklist', 'Open worklist'], load: () => api.get('/investigations/worklist') },
  nurse: { title: 'In-patients on my ward', link: ['/ip', 'Open in-patients'], load: (u) => api.get(`/encounters?kind=IP&active=1${u.dept_id ? `&dept_id=${u.dept_id}` : ''}`) },
  billing: { title: 'Bills to collect', link: ['/billing', 'Open billing'], load: () => api.get('/bills?status=due') },
};
function RoleToday({ user }) {
  const cfg = ROLE_LIST[user.role];
  const nav = useNavigate();
  const [rows, reload] = useLoad(() => (cfg ? cfg.load(user) : Promise.resolve(null)));
  const [printId, setPrintId] = useState(null);
  useLive(reload, ['queue:update', 'pharmacy:changed', 'worklist:changed']);
  const [q, setQ] = useState('');
  const keyOf = (r) => `${r.encounter_id || r.id}:${r.stage || r.status || ''}`;
  const isNew = useArrivals(rows, keyOf);
  if (!cfg) return null;
  const all = rows || [];
  const list = all.filter((r) => rowMatches(r, q));
  const row = (r) => {
    switch (user.role) {
      case 'doctor': return { key: r.encounter_id, token: r.token_no + (r.is_revisit ? 'R' : ''), name: r.full_name, sub: `${r.uhid} · ${r.gender} ${r.age ?? ''} · since ${fmtTime(r.queued_at)}`, tag: <StageTag stage={r.stage} />, now: ['in_consult', 'in_revisit'].includes(r.stage) };
      case 'pharmacist': return { key: r.id, token: r.kind === 'IP' ? 'IP' : r.token_no, name: r.full_name, sub: `${r.uhid} · ${r.doctor} · ${r.items.map((i) => i.drug).join(', ')}`, tag: <span className={`tag ${r.stage === 'pharmacy' || r.kind === 'IP' ? 'ok' : 'warn'}`}>{r.stage === 'pharmacy' || r.kind === 'IP' ? 'Ready' : 'Coming later'}</span>, print: r.id };
      case 'lab_tech': case 'radiology_tech': return { key: r.id, token: r.kind === 'IP' ? 'IP' : 'OP', name: r.full_name, sub: `${r.uhid} · ${r.name} · ${fmtTime(r.ordered_at)}`, tag: r.status === 'ordered' ? <span className="tag warn">Awaiting payment</span> : <span className="tag accent">{r.status.replace('_', ' ')}</span> };
      case 'nurse': return { to: `/ip/${r.id}`, key: r.id, token: r.bed_no || '—', name: r.full_name, sub: `${r.uhid} · ${r.ward || 'no bed yet'} · ${r.doctor || ''}`, tag: <StageTag stage={r.stage} /> };
      default: return { key: r.id, token: '₹', name: r.full_name, sub: `${r.bill_no} · ${r.kind}`, tag: <span className="num">{inr(r.due)}</span> };
    }
  };
  return (
    <section className="panel role-today">
      <div className="panel-h"><div className="row"><h3>{cfg.title}</h3><span className="tab-n">{list.length}</span><span className="live-pill">Live</span></div><Link className="btn sm primary" to={cfg.link[0]}>{cfg.link[1]}</Link></div>
      {!list.length ? <Empty title="Nothing waiting">New patients appear here the moment they reach you.</Empty> : (
        <div className="role-list">{all.length > 5 && <div className="panel-b" style={{ padding: '8px 16px' }}><FilterBar q={q} onQ={setQ} shown={list.length} total={all.length} /></div>}
          {list.map((r) => ({ ...row(r), fresh: isNew(r) })).map((x) => (
          <div key={x.key} role="link" tabIndex={0} className={`qrow click-row ${x.now ? 'is-now' : ''} ${x.fresh && !x.now ? 'is-new' : ''}`}
            onClick={(e) => { if (!e.target.closest('button')) nav(x.to || cfg.link[0]); }} onKeyDown={(e) => e.key === 'Enter' && nav(x.to || cfg.link[0])}>
            <div className="token sm">{x.token}</div>
            <div className="grow"><b>{x.name}</b>{x.fresh && <NewTag />}<div className="small muted">{x.sub}</div></div>
            {x.tag}
            {x.print && <button className="btn sm ghost" title="Print prescription" onClick={() => setPrintId(x.print)}><Icon name="print" /></button>}
          </div>))}</div>)}
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
    </section>
  );
}

export default function Dashboard() {
  const { counts } = useOutletContext();
  const { user } = useAuth();
  // date filter: kept in the address (?from=&to=) so a filtered view can be reloaded or shared
  const [sp, setSp] = useSearchParams();
  const [dFrom, dTo] = presetRange('today');
  const from = sp.get('from') || dFrom, to = sp.get('to') || dTo;
  const setRange = (f, t) => setSp(f === dFrom && t === dTo ? {} : { from: f, to: t }, { replace: true });
  const live = to >= today();                       // live panels only when the range reaches today
  const [queue, reloadQ] = useLoad(() => api.get('/queue'));
  useLive(reloadQ);

  const byDoc = {};
  for (const r of queue || []) (byDoc[r.doctor_id] ||= { doctor: r.doctor, dept_id: r.dept_id, rows: [] }).rows.push(r);
  const deptCode = (id) => counts?.byDept.find((d) => d.id === id)?.code;
  const hour = new Date().getHours();

  return (
    <div className="stack">
      <div className="page-head">
        <div>
          <h1>Good {hour < 12 ? 'morning' : hour < 17 ? 'afternoon' : 'evening'}, {user.full_name.replace(/\s*\(.*\)/, '').split(' ').slice(0, 2).join(' ')}</h1>
          <p>{new Date().toLocaleDateString('en-IN', { weekday: 'long', day: 'numeric', month: 'long' })}. Choose dates below; every figure updates live as patients move.</p>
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

      <div className="period-bar">
        <DateRange from={from} to={to} onChange={setRange} />
        <span className="small muted">{live ? 'Live lists below show right now; totals follow the dates.' : 'Showing a past period: totals and the visits list follow the dates.'}</span>
      </div>

      <PeriodSummary user={user} from={from} to={to} />

      {live && <>
        <h2 className="section-h">Right now <span className="live-pill">Live</span></h2>
        <RoleToday user={user} />

        {counts && HOSPITAL_VIEW.includes(user.role) && (
          <div className="figures fit" style={{ '--n': 6 }}>{[
            ['waiting', counts.waiting, 'Waiting for doctor', 'hl'], ['tests', counts.investigations, 'At lab / imaging'],
            ['revisit', counts.revisit, 'Back for revisit'], ['pharmacy', counts.pharmacy, 'At pharmacy'], ['admitted', counts.ip_current, 'In-patients now'],
            ['beds', counts.beds.free, `Beds free of ${counts.beds.total}`],
          ].map(([k, n, l, cls]) => { const to = figureLink(k, user.role); return to
            ? <Link key={k} to={to} className={`fig-link ${cls || ''}`}><b>{n}</b><span>{l}</span></Link>
            : <div key={k} className={cls || ''}><b>{n}</b><span>{l}</span></div>; })}
          </div>
        )}

      </>}
      {user.role === 'admin' && <StorageAlert />}
      {live && ['receptionist', 'admin'].includes(user.role) && <ReceptionToday />}

      {live && HOSPITAL_VIEW.includes(user.role) && <div className="split-even">
        <section className="panel">
          <div className="panel-h"><h3><Link to="/opd">Departments today</Link></h3>
            <div className="row wrap"><span className="tag warn">{counts?.pending_investigations ?? 0} tests pending</span><span className="tag accent">{counts?.pending_prescriptions ?? 0} to dispense</span></div></div>
          <div className="dept-cards">{counts?.byDept.map((d) => (
            <Link key={d.id} to={`/opd?dept=${d.id}`} className={`dept-card ${deptCls(d.code)}`}>
              <b>{d.name}</b>
              <div className="dc-figs"><div><span className="num">{d.op_today}</span>OPD</div><div><span className="num">{d.waiting}</span>waiting</div><div><span className="num">{d.ip_current}</span>admitted</div></div>
            </Link>))}</div>
          <div className="panel-b small muted">{counts?.admitted_today ?? 0} admitted · {counts?.discharged_today ?? 0} discharged today</div>
        </section>

        {user.role !== 'doctor' && <section className="panel">
          <div className="panel-h"><h3>Doctors' queues</h3><Link className="small" to="/display" {...tvLinkProps}>Open TV screen</Link></div>
          {!Object.keys(byDoc).length ? <Empty title="No one waiting right now">New OPD registrations appear here instantly.</Empty> : (
            <div>{Object.entries(byDoc).map(([id, d]) => {
              const now = d.rows.find((r) => ['in_consult', 'in_revisit'].includes(r.stage));
              const next = d.rows.filter((r) => r !== now).sort((a, b) => a.token_no - b.token_no);
              return (
                <div key={id} className={`lrow ${deptCls(deptCode(d.dept_id))}`}>
                  <div className="token">{now?.token_no ?? '–'}</div>
                  <div className="grow">
                    <div className="spread"><b>{d.doctor}</b><DeptTag code={deptCode(d.dept_id)} /></div>
                    <div className="small muted">{now ? `With ${now.full_name}` : 'Doctor is free'} · {next.length} waiting</div>
                    {next.length > 0 && <div className="next-tokens">{next.slice(0, 8).map((r) => <span key={r.encounter_id}>{r.token_no}{r.is_revisit ? 'R' : ''}</span>)}</div>}
                  </div>
                </div>);
            })}</div>
          )}
        </section>}
      </div>}

      {!['lab_tech', 'radiology_tech', 'pharmacist'].includes(user.role) && <PeriodVisits from={from} to={to} />}
    </div>
  );
}
