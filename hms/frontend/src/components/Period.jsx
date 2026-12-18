// Date-range filter + everything on the Overview that follows it: summary tiles, finance, departments,
// daily chart and the list of visits in the period.
import { useMemo, useState } from 'react';
import { Link } from 'react-router-dom';
import { api, inr, today, deptCls, fmtTime } from '../api.js';
import { useLoad, useLive, Empty, StageTag, DeptTag, FilterBar, rowMatches } from './ui.jsx';

const iso = (d) => new Date(d.getTime() - d.getTimezoneOffset() * 60000).toISOString().slice(0, 10);
const addDays = (s, n) => { const d = new Date(`${s}T12:00:00`); d.setDate(d.getDate() + n); return iso(d); };
export function presetRange(key) {
  const t = today();
  const d = new Date(`${t}T12:00:00`);
  switch (key) {
    case 'yesterday': return [addDays(t, -1), addDays(t, -1)];
    case '7d': return [addDays(t, -6), t];
    case '30d': return [addDays(t, -29), t];
    case 'month': return [iso(new Date(d.getFullYear(), d.getMonth(), 1, 12)), t];
    case 'lastmonth': return [iso(new Date(d.getFullYear(), d.getMonth() - 1, 1, 12)), iso(new Date(d.getFullYear(), d.getMonth(), 0, 12))];
    default: return [t, t];
  }
}
const PRESETS = [['today', 'Today'], ['yesterday', 'Yesterday'], ['7d', 'Last 7 days'], ['30d', 'Last 30 days'], ['month', 'This month'], ['lastmonth', 'Last month']];
export const rangeLabel = (from, to) => {
  const f = (s) => new Date(`${s}T12:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: from.slice(0, 4) !== to.slice(0, 4) ? 'numeric' : undefined });
  if (from === to) return from === today() ? 'Today' : f(from);
  return `${f(from)} – ${f(to)}`;
};

/** One row of preset chips plus from / to dates */
export function DateRange({ from, to, onChange }) {
  const active = PRESETS.find(([k]) => { const [a, b] = presetRange(k); return a === from && b === to; })?.[0];
  return (
    <div className="date-range" role="group" aria-label="Date range">
      <div className="chip-pick">{PRESETS.map(([k, l]) => (
        <button key={k} type="button" className={active === k ? 'on' : ''} onClick={() => onChange(...presetRange(k))}>{l}</button>))}</div>
      <label className="dr-field"><span>From</span><input className="input" type="date" value={from} max={to} onChange={(e) => e.target.value && onChange(e.target.value, to)} /></label>
      <label className="dr-field"><span>To</span><input className="input" type="date" value={to} min={from} max={today()} onChange={(e) => e.target.value && onChange(from, e.target.value)} /></label>
    </div>
  );
}

// Which activity tiles each role sees
const TILES = {
  doctor: ['op_visits', 'patients_seen', 'admissions', 'procedures_done', 'tests_ordered', 'prescriptions'],
  lab_tech: ['tests_ordered', 'tests_reported', 'lab_tests', 'imaging_tests'],
  radiology_tech: ['tests_ordered', 'tests_reported', 'imaging_tests', 'lab_tests'],
  pharmacist: ['prescriptions', 'dispensed', 'op_visits', 'admissions'],
  nurse: ['admissions', 'discharges', 'procedures_done', 'procedures_open', 'emergencies', 'avg_stay_days'],
  default: ['op_visits', 'patients_seen', 'new_patients', 'admissions', 'discharges', 'emergencies', 'tests_ordered', 'prescriptions'],
};
const TILE_LABEL = {
  op_visits: 'OPD visits', patients_seen: 'Patients seen', new_patients: 'New registrations', admissions: 'Admissions', discharges: 'Discharges',
  emergencies: 'Emergencies', tests_ordered: 'Tests ordered', tests_reported: 'Tests reported', lab_tests: 'Lab tests', imaging_tests: 'Imaging',
  prescriptions: 'Prescriptions', dispensed: 'Dispensed', procedures_done: 'Procedures done', procedures_open: 'Procedures open', avg_stay_days: 'Avg. stay (days)',
};
const MODE = { cash: 'Cash', upi: 'UPI', card: 'Card', insurance: 'Insurance', bank: 'Bank transfer' };
const KIND = { OP: 'OPD', IP: 'In-patient', PHARMACY: 'Pharmacy' };
const ITEM = { consult: 'Consultations', investigation: 'Tests', procedure: 'Procedures', package: 'Packages', bed: 'Bed charges', pharmacy: 'Medicines', misc: 'Other' };

/** Horizontal bars, one hue, value as text beside each bar (no legend needed: one series) */
function Bars({ rows, label, value, money = true, cls }) {
  const max = Math.max(1, ...rows.map(value));
  if (!rows.length) return <p className="small muted">Nothing in this period.</p>;
  return (
    <div className="hbars">{rows.map((r) => (
      <div key={label(r)} className={`hbar ${cls ? cls(r) : ''}`} title={`${label(r)}: ${money ? inr(value(r)) : value(r)}`}>
        <span className="hbar-l">{label(r)}</span>
        <span className="hbar-track"><i style={{ width: `${Math.max(1.5, (value(r) / max) * 100)}%` }} /></span>
        <span className="hbar-v num">{money ? inr(value(r)) : value(r)}</span>
      </div>))}</div>
  );
}

/** Columns per day, one hue; hover shows the day and value */
function DailyColumns({ rows, from, to, value, money }) {
  const days = [];
  for (let d = from; d <= to && days.length < 370; d = addDays(d, 1)) days.push(d);
  const map = Object.fromEntries(rows.map((r) => [r.day, value(r)]));
  const max = Math.max(1, ...days.map((d) => map[d] || 0));
  const [hover, setHover] = useState(null);
  if (days.length < 2) return null;
  const shown = hover ?? days[days.length - 1];
  return (
    <div className="cols-wrap">
      <div className="cols-readout small"><b>{new Date(`${shown}T12:00:00`).toLocaleDateString('en-IN', { weekday: 'short', day: 'numeric', month: 'short' })}</b> · {money ? inr(map[shown] || 0) : (map[shown] || 0)}</div>
      <div className="cols" onMouseLeave={() => setHover(null)}>{days.map((d) => (
        <button key={d} type="button" className={`col ${hover === d ? 'hi' : ''}`} onMouseEnter={() => setHover(d)} onFocus={() => setHover(d)}
          aria-label={`${d}: ${money ? inr(map[d] || 0) : map[d] || 0}`}><i style={{ height: `${((map[d] || 0) / max) * 100}%` }} /></button>))}</div>
      <div className="cols-axis small muted"><span>{new Date(`${days[0]}T12:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })}</span>
        <span>{new Date(`${days[days.length - 1]}T12:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })}</span></div>
    </div>
  );
}

export function PeriodSummary({ user, from, to }) {
  const [s, reload] = useLoad(() => api.get(`/dashboard/summary?from=${from}&to=${to}`), [from, to]);
  useLive(reload);
  if (!s) return <div className="panel panel-b muted">Loading figures…</div>;
  const keys = TILES[user.role] || TILES.default;
  const a = s.activity;
  const f = s.finance;
  const dayCount = Math.round((Date.parse(to) - Date.parse(from)) / 864e5) + 1;
  return (
    <div className="stack">
      {f && (
        <section className="panel finance">
          <div className="panel-h"><h3>Finance · {rangeLabel(from, to)}</h3><Link className="small" to="/billing">Open billing</Link></div>
          <div className="figures money fit" style={{ '--n': 7 }}>
            <div className="hl"><b>{inr(f.collected)}</b><span>Collected (after refunds)</span></div>
            <div><b>{inr(f.billed)}</b><span>Billed in period · {f.bills} bills</span></div>
            <div><b>{inr(f.discounts)}</b><span>Discounts</span></div>
            <div><b>{inr(f.refunds)}</b><span>Refunds</span></div>
            <div><b>{inr(f.advances)}</b><span>Advances taken</span></div>
            <Link to="/billing" className="fig-link warn-fig"><b>{inr(f.due_from_period)}</b><span>Still due on these bills</span></Link>
            <Link to="/billing" className="fig-link"><b>{inr(f.due_all_open)}</b><span>All dues now · {f.due_all_bills} bills</span></Link>
          </div>
          <div className="fin-grid">
            <div><h4>Collected by payment mode</h4><Bars rows={f.by_mode} label={(r) => MODE[r.mode] || r.mode} value={(r) => r.amount} /></div>
            <div><h4>Collected by bill type</h4><Bars rows={f.by_kind} label={(r) => KIND[r.kind] || r.kind} value={(r) => r.amount} /></div>
            <div><h4>Collected by department</h4><Bars rows={f.by_dept} label={(r) => r.name || r.code} value={(r) => r.amount} cls={(r) => `${deptCls(r.code)} dept-bar`} /></div>
            <div><h4>Billed by service</h4><Bars rows={f.by_item} label={(r) => ITEM[r.kind] || r.kind} value={(r) => r.amount} /></div>
          </div>
          {dayCount > 1 && <div className="panel-b"><h4>Collected per day</h4><DailyColumns rows={f.daily} from={from} to={to} value={(r) => r.amount} money /></div>}
        </section>)}

      <section className="panel">
        <div className="panel-h"><h3>{user.role === 'doctor' ? 'Your work' : 'Activity'} · {rangeLabel(from, to)}</h3></div>
        <div className="figures flat fit" style={{ '--n': keys.filter((k) => a[k] != null).length }}>{keys.filter((k) => a[k] != null).map((k) => (
          <div key={k}><b>{a[k]}</b><span>{TILE_LABEL[k]}</span></div>))}</div>
        {!['lab_tech', 'radiology_tech', 'pharmacist'].includes(user.role) && (
          <div className="fin-grid two">
            {user.role !== 'doctor' && <div><h4>By department</h4>
              <table className="table compact"><thead><tr><th>Department</th><th className="num">OPD</th><th className="num">Admitted</th><th className="num">Emergency</th></tr></thead>
                <tbody>{s.by_dept.map((d) => <tr key={d.id}><td><Link to={`/opd?dept=${d.id}`}><DeptTag code={d.code}>{d.name}</DeptTag></Link></td><td className="num">{d.op}</td><td className="num">{d.ip}</td><td className="num">{d.er}</td></tr>)}</tbody></table>
            </div>}
            {dayCount > 1 && <div><h4>OPD visits per day</h4><DailyColumns rows={s.daily} from={from} to={to} value={(r) => r.op} /></div>}
          </div>)}
      </section>
    </div>
  );
}

/** Every visit and admission in the period, newest first, with its own scroll */
export function PeriodVisits({ from, to }) {
  const [rows, reload] = useLoad(() => api.get(`/dashboard/visits?from=${from}&to=${to}`), [from, to]);
  useLive(reload);
  const [q, setQ] = useState('');
  const [kind, setKind] = useState('');
  const list = useMemo(() => (rows || []).filter((r) => (!kind || r.kind === kind) && rowMatches(r, q)), [rows, q, kind]);
  return (
    <section className="panel">
      <div className="panel-h"><h3>Visits and admissions · {rangeLabel(from, to)}</h3>
        <div className="seg">{[['', 'All'], ['OP', 'OPD'], ['IP', 'Admissions']].map(([k, l]) => <button key={k} type="button" className={kind === k ? 'on' : ''} onClick={() => { setKind(k); setQ(''); }}>{l}</button>)}</div></div>
      <div className="panel-b" style={{ paddingBottom: 0 }}><FilterBar q={q} onQ={setQ} shown={list.length} total={rows?.length || 0} /></div>
      <div className="table-wrap scroll-y">{!list.length ? <Empty title="No visits in this period" /> : (
        <table className="table"><thead><tr><th>Date</th><th>Patient</th><th>Type</th><th>Doctor</th><th>Status</th>{list.some((r) => r.billed != null) && <th className="num">Billed</th>}</tr></thead>
          <tbody>{list.map((r) => (
            <tr key={r.id} className={`${deptCls(r.dept_code)} dept-edge`}>
              <td className="small">{new Date(`${r.visit_date}T12:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })}<div className="muted">{fmtTime(r.opened_at)}</div></td>
              <td><Link to={`/history/${r.uhid}`}><b>{r.full_name}</b></Link><div className="small muted">{r.uhid}{r.token_no ? ` · token ${r.token_no}` : ''}</div></td>
              <td>{r.kind === 'IP' ? (r.is_emergency ? 'Emergency' : 'Admission') : 'OPD'}</td>
              <td className="small">{r.doctor || '—'}</td>
              <td><StageTag stage={r.stage} /></td>
              {r.billed != null && <td className="num">{inr(r.billed)}</td>}
            </tr>))}</tbody></table>)}</div>
    </section>
  );
}
