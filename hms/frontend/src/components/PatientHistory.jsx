// Full patient history (by UHID) — visits with their journey, notes, reports, medicines, procedures, IVF, bills
import { useState } from 'react';
import { inr, fmtDate, fmtDT, ageOf, deptCls } from '../api.js';
import { Journey, Tabs, DeptTag, StageTag, Empty, Icon, FilterBar, rowMatches } from './ui.jsx';
import { RxPrintModal } from './RxPrint.jsx';
import { Results } from './Clinical.jsx';

export default function PatientHistory({ data, compact }) {
  const [tab, setTab] = useState('visits');
  const [printId, setPrintId] = useState(null);
  const [q, setQ] = useState('');
  const f = (list) => list.filter((x) => rowMatches(x, q));
  const encs = f(data.encounters), invs = f(data.investigations), rxs = f(data.prescriptions), procs = f(data.procedures), bills = f(data.bills);
  const rxFor = (id) => data.prescriptions.filter((r) => r.encounter_id === id);
  const testsFor = (id) => data.investigations.filter((o) => o.encounter_id === id);
  const { patient: p, summary } = data;
  const notesFor = (id) => data.notes.filter((n) => n.encounter_id === id);
  return (
    <div className="stack-l">
      {!compact && (
        <div className="panel panel-b spread">
          <div>
            <h1>{p.full_name}</h1>
            <p className="muted">{p.uhid} · {p.gender === 'F' ? 'Female' : p.gender === 'M' ? 'Male' : 'Other'}{ageOf(p.dob) != null ? `, ${ageOf(p.dob)} years` : ''} · {p.phone}{p.city ? ` · ${p.city}` : ''}</p>
            <div className="row wrap" style={{ marginTop: 8 }}>
              {p.blood_group && <span className="tag">Blood {p.blood_group}</span>}
              {p.allergies && <span className="tag danger">Allergy: {p.allergies}</span>}
              {summary.last_diagnosis && <span className="tag accent">Last diagnosis: {summary.last_diagnosis}</span>}
            </div>
          </div>
          <div className="row" style={{ gap: 24 }}>
            <div><div className="num" style={{ fontSize: 26 }}>{summary.visits}</div><span className="small muted">OPD visits</span></div>
            <div><div className="num" style={{ fontSize: 26 }}>{summary.admissions}</div><span className="small muted">admissions</span></div>
            <div><div className="num" style={{ fontSize: 26, color: summary.due > 0 ? 'var(--danger)' : undefined }}>{inr(summary.due)}</div><span className="small muted">due</span></div>
          </div>
        </div>
      )}
      <Tabs value={tab} onChange={(v) => { setTab(v); setQ(''); }} options={[['visits', 'Visits', data.encounters.length], ['rx', 'Prescriptions', data.prescriptions.length], ['reports', 'Reports', data.investigations.length],
        ['proc', 'Procedures', data.procedures.length], ...(data.couples.length ? [['ivf', 'IVF']] : []), ['bills', 'Bills', data.bills.length]]} />
      {tab !== 'ivf' && <FilterBar q={q} onQ={setQ} placeholder="Filter: diagnosis, medicine, test, doctor, date…" />}

      {tab === 'visits' && (encs.length ? encs.map((e) => (
        <div key={e.id} className={`panel ${deptCls(e.dept_code)}`} style={{ borderLeft: '4px solid var(--d)' }}>
          <div className="panel-h">
            <div><h3>{e.kind === 'IP' ? `Admission${e.is_emergency ? ' (emergency)' : ''}` : 'OPD visit'} · {fmtDate(e.opened_at)}</h3>
              <div className="small muted">{e.doctor || 'Doctor not assigned'} · {e.chief_complaint || '—'}{e.ward ? ` · ${e.ward} ${e.bed_no}` : ''}</div></div>
            <div className="row"><DeptTag code={e.dept_code}>{e.dept}</DeptTag><StageTag stage={e.stage} /></div>
          </div>
          <div className="panel-b stack">
            <Journey kind={e.kind} stage={e.stage} outcome={e.outcome} dept={e.dept_code} />
            {e.referred_to && <p><b>Referred to:</b> {e.referred_to}</p>}
            {notesFor(e.id).map((n) => (
              <div key={n.id} style={{ borderTop: '1px solid var(--line-2)', paddingTop: 10 }}>
                <div className="small muted">{n.note_type.replace('_', ' ')} · {n.author} · {fmtDT(n.created_at)}</div>
                {n.vitals && <div className="small">{Object.entries(n.vitals).filter(([, v]) => v).map(([k, v]) => `${k.toUpperCase()} ${v}`).join(' · ')}</div>}
                {n.complaints && <p><b>C/o:</b> {n.complaints}</p>}
                {n.findings && <p><b>Findings:</b> {n.findings}</p>}
                {n.diagnosis && <p><b>Diagnosis:</b> {n.diagnosis}</p>}
                {n.plan && <p><b>Plan:</b> {n.plan}</p>}
              </div>))}
            {e.discharge_summary && !notesFor(e.id).some((n) => n.note_type === 'discharge_summary') && <p><b>Discharge summary:</b> {e.discharge_summary}</p>}
            {testsFor(e.id).length > 0 && <p className="small"><b>Tests:</b> {testsFor(e.id).map((o) => `${o.name}${o.status === 'reported' ? ' ✓' : ''}`).join(', ')}</p>}
            {rxFor(e.id).map((r) => (
              <div key={r.id} className="visit-rx">
                <div className="spread"><b>℞ Prescription · {fmtDT(r.created_at)}</b><button className="btn sm ghost" onClick={() => setPrintId(r.id)}><Icon name="print" />Print</button></div>
                <ol className="rx-list">{r.items.map((i, k) => <li key={k}><b>{i.drug}</b> <span className="muted">{i.frequency} × {i.days} days{i.instructions ? ` · ${i.instructions}` : ''}</span></li>)}</ol>
                {r.advice && <p className="small muted">Advice: {r.advice}</p>}
              </div>))}
          </div>
        </div>)) : <Empty title="No visits yet" />)}

      {tab === 'reports' && <div className="panel table-wrap">{invs.length ? <Results orders={invs} /> : <Empty title="No tests yet" />}</div>}

      {tab === 'rx' && (rxs.length ? rxs.map((r) => (
        <div key={r.id} className="panel panel-b">
          <div className="spread"><b>{fmtDate(r.created_at)} · {r.doctor}</b><div className="row">{r.follow_up_on && <span className="tag accent">Review {fmtDate(r.follow_up_on)}</span>}<span className={`tag ${r.dispensed ? 'ok' : 'warn'}`}>{r.dispensed ? 'Dispensed' : 'Not yet dispensed'}</span>
            <button className="btn sm ghost" onClick={() => setPrintId(r.id)}><Icon name="print" />Print</button></div></div>
          <ul style={{ margin: '8px 0 0', paddingLeft: 18 }}>{r.items.map((i, k) => <li key={k}>{i.drug} — {i.frequency} × {i.days} days {i.instructions ? `(${i.instructions})` : ''}</li>)}</ul>
          {r.advice && <p className="small muted" style={{ marginTop: 6 }}>Advice: {r.advice}</p>}
        </div>)) : <Empty title="No prescriptions yet" />)}

      {tab === 'proc' && (procs.length ? procs.map((p2) => (
        <div key={p2.id} className="panel panel-b"><div className="spread"><b>{p2.name}</b><span className="tag">{p2.status}</span></div>
          <p className="small muted">{p2.surgeon} · {fmtDT(p2.ended_at || p2.scheduled_at)} {p2.anaesthesia ? `· ${p2.anaesthesia}` : ''}</p>
          {p2.op_notes && <p style={{ marginTop: 6 }}>{p2.op_notes}</p>}</div>)) : <Empty title="No procedures" />)}

      {tab === 'ivf' && data.couples.map((c) => (
        <div key={c.id} className="panel panel-b d-ivf stack">
          <b>Couple: {c.female_name || '—'} {c.female_uhid ? `(${c.female_uhid})` : ''} & {c.male_name || 'partner not registered'} {c.male_uhid ? `(${c.male_uhid})` : ''}</b>
          <span className="small muted">{c.married_years ? `${c.married_years} years married · ` : ''}{c.infertility_type || ''} infertility</span>
          {c.cycles.map((y) => <div key={y.id} className="row"><span className="tag dept-tag">Cycle {y.cycle_no}</span>{y.protocol} · {y.status}{y.outcome ? ` · ${y.outcome}` : ''}</div>)}
        </div>))}

      {tab === 'bills' && <div className="panel table-wrap"><table className="table"><thead><tr><th>Bill</th><th>Type</th><th>Net</th><th>Paid</th><th>Due</th></tr></thead>
        <tbody>{bills.map((b) => <tr key={b.id}><td>{b.bill_no}<div className="small muted">{fmtDate(b.created_at)}</div></td><td>{b.kind}</td><td className="num">{inr(b.net)}</td><td className="num">{inr(b.paid)}</td><td className="num">{b.due > 0 ? inr(b.due) : '—'}</td></tr>)}</tbody></table></div>}
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
    </div>
  );
}
