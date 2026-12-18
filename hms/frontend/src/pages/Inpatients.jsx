// IP workspace: Admission → Procedure reg. → Pre-op INV → Procedure → Post-op → IP notes → Pharmacy → Discharge / Refer
import { useEffect, useState } from 'react';
import { Link, useNavigate, useParams, useSearchParams } from 'react-router-dom';
import { api, inr, fmtDT, fmtDate, ageOf, deptCls, STAGE_LABEL } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction, useConfirm, Journey, Empty, Field, Seg, Tabs, DeptTabs, StageTag, DeptTag, SearchBox, Select, Icon, useLive, useArrivals } from '../components/ui.jsx';
import { RxPrintModal } from '../components/RxPrint.jsx';
import { Vitals, InvestigationPicker, RxEditor, Results } from '../components/Clinical.jsx';
import BillModal from '../components/BillModal.jsx';

function Notes({ enc, reload, role }) {
  const [n, setN] = useState({ vitals: {} });
  const [run, busy] = useAction();
  const save = async () => { if (await run(() => api.post(`/encounters/${enc.id}/notes`, n), 'Note saved')) { setN({ vitals: {} }); reload(); } };
  return (
    <div className="stack">
      <div className="panel panel-b stack">
        <h3>{role === 'nurse' ? 'Nursing note & vitals' : 'Daily progress note'}</h3>
        <Vitals value={n.vitals} onChange={(v) => setN({ ...n, vitals: v })} />
        <Field label="Findings / progress"><textarea className="input" value={n.findings || ''} onChange={(e) => setN({ ...n, findings: e.target.value })} /></Field>
        <div className="grid-2">
          <Field label="Diagnosis"><input className="input" value={n.diagnosis || ''} onChange={(e) => setN({ ...n, diagnosis: e.target.value })} /></Field>
          <Field label="Plan / orders"><input className="input" value={n.plan || ''} onChange={(e) => setN({ ...n, plan: e.target.value })} /></Field>
        </div>
        <button className="btn primary" style={{ justifySelf: 'start' }} disabled={busy} onClick={save}>Save note</button>
      </div>
      {[...enc.notes].reverse().map((x) => (
        <div key={x.id} className="panel panel-b">
          <div className="small muted">{x.note_type.replace('_', ' ')} · {x.author} · {fmtDT(x.created_at)}</div>
          {x.vitals && <div className="small">{Object.entries(x.vitals).filter(([, v]) => v).map(([k, v]) => `${k.toUpperCase()} ${v}`).join(' · ')}</div>}
          {x.complaints && <p>{x.complaints}</p>}{x.findings && <p>{x.findings}</p>}
          {x.diagnosis && <p><b>Dx:</b> {x.diagnosis}</p>}{x.plan && <p><b>Plan:</b> {x.plan}</p>}
        </div>))}
    </div>
  );
}

function Procedures({ enc, reload, role }) {
  const [cat] = useLoad(() => api.get(`/catalog/procedures?dept_id=${enc.dept_id}`), [enc.dept_id]);
  const [f, setF] = useState({});
  const [notes, setNotes] = useState({});
  const [run, busy] = useAction();
  const register = async () => { if (await run(() => api.post(`/encounters/${enc.id}/procedures`, f), 'Procedure registered')) { setF({}); reload(); } };
  const move = async (p, status) => { if (await run(() => api.patch(`/procedures/${p.id}`, { status, ...(notes[p.id] || {}) }), 'Updated')) reload(); };
  return (
    <div className="stack">
      {enc.procedures.map((p) => (
        <div key={p.id} className="panel panel-b stack">
          <div className="spread"><div><h3>{p.name}</h3><p className="small muted">{p.surgeon} · {p.scheduled_at ? fmtDT(p.scheduled_at) : 'not scheduled'} {p.anaesthesia ? `· ${p.anaesthesia}` : ''}</p></div>
            <span className={`tag ${p.status === 'done' ? 'ok' : p.status === 'in_progress' ? 'danger' : 'accent'}`}>{{ planned: 'Planned', pre_op: 'Pre-op', in_progress: 'In theatre', done: 'Done', cancelled: 'Cancelled' }[p.status]}</span></div>
          {p.status === 'in_progress' && role === 'doctor' && (
            <div className="grid-2">
              <Field label="Operation notes"><textarea className="input" onChange={(e) => setNotes({ ...notes, [p.id]: { ...notes[p.id], op_notes: e.target.value } })} /></Field>
              <Field label="Post-op orders"><textarea className="input" onChange={(e) => setNotes({ ...notes, [p.id]: { ...notes[p.id], post_op_orders: e.target.value } })} /></Field>
            </div>)}
          {p.op_notes && <p><b>Op notes:</b> {p.op_notes}</p>}{p.post_op_orders && <p><b>Post-op:</b> {p.post_op_orders}</p>}
          {p.status === 'pre_op' && <p className={`small ${p.pre_op_done_at ? 'ok-text' : 'muted'}`}>{p.pre_op_done_at ? `Pre-op completed ${fmtDT(p.pre_op_done_at)} — ready for theatre` : 'Pre-op under way: tests, consent, fasting, site marking'}</p>}
          <div className="row wrap">
            {p.status === 'planned' && <button className="btn sm primary" disabled={busy} onClick={() => move(p, 'pre_op')}>Finish registration → start pre-op</button>}
            {p.status === 'pre_op' && !p.pre_op_done_at && <button className="btn sm primary" disabled={busy} onClick={async () => { if (await run(() => api.patch(`/procedures/${p.id}`, { pre_op_done: true }), 'Pre-op completed — the doctor has been alerted')) reload(); }}>Pre-op completed</button>}
            {['planned', 'pre_op'].includes(p.status) && role === 'doctor' && <button className={`btn sm ${p.pre_op_done_at ? 'primary' : ''}`} disabled={busy} onClick={() => move(p, 'in_progress')}>Start procedure</button>}
            {p.status === 'in_progress' && role === 'doctor' && <button className="btn sm primary" disabled={busy} onClick={() => move(p, 'done')}>Complete — move to post-op</button>}
            {['planned', 'pre_op'].includes(p.status) && <button className="btn sm ghost danger" onClick={() => move(p, 'cancelled')}>Cancel</button>}
          </div>
        </div>))}
      {role === 'doctor' && !['discharged', 'referred'].includes(enc.stage) && (
        <div className="panel panel-b stack">
          <h3>Register a procedure</h3>
          <Field label="Procedure / package"><Select value={f.catalog_id || ''} onChange={(e) => setF({ ...f, catalog_id: e.target.value })}>
            <option value="">Choose…</option>{cat?.map((c) => <option key={c.id} value={c.id}>{c.name} — {inr(c.package_price)}</option>)}</Select></Field>
          <div className="grid-3">
            <Field label="Scheduled"><input className="input" type="datetime-local" value={f.scheduled_at || ''} onChange={(e) => setF({ ...f, scheduled_at: e.target.value })} /></Field>
            <Field label="Anaesthesia"><Select value={f.anaesthesia || ''} onChange={(e) => setF({ ...f, anaesthesia: e.target.value })}><option value="">—</option>{['Spinal', 'General', 'Regional block', 'Local', 'Sedation'].map((x) => <option key={x}>{x}</option>)}</Select></Field>
            <Field label="Anaesthetist"><input className="input" value={f.anaesthetist || ''} onChange={(e) => setF({ ...f, anaesthetist: e.target.value })} /></Field>
          </div>
          <button className="btn primary" style={{ justifySelf: 'start' }} disabled={!f.catalog_id || busy} onClick={register}>Register procedure</button>
        </div>)}
    </div>
  );
}

// "Finish current stage": the one obvious next step for this admission, wherever the patient is in the flow
function StageBar({ enc, reload, role, setTab }) {
  const [run, busy] = useAction();
  const open = enc.procedures.filter((p) => !['done', 'cancelled'].includes(p.status));
  const proc = open[0];
  const move = (body, msg) => run(() => api.patch(`/procedures/${proc.id}`, body), msg).then((r) => r && reload());
  const doc = role === 'doctor' || role === 'admin';
  const steps = {
    admitted: [{ label: 'Admission work-up finished → register procedure', on: () => setTab('proc'), who: doc },
      { label: 'No procedure → start discharge', on: () => setTab('dis'), who: doc, quiet: true }],
    procedure_planned: proc && [{ label: 'Finish procedure registration → start pre-op', on: () => move({ status: 'pre_op' }, 'Pre-op started — the doctor has been told') }],
    pre_op: proc && (proc.pre_op_done_at
      ? [{ label: 'Pre-op done → start procedure', on: () => move({ status: 'in_progress' }, 'Procedure started'), who: doc }]
      : [{ label: 'Pre-op completed', on: () => move({ pre_op_done: true }, 'Pre-op completed — the doctor has been alerted') }]),
    in_procedure: proc && [{ label: 'Procedure finished → post-op', on: () => { setTab('proc'); move({ status: 'done' }, 'Moved to post-op'); }, who: doc }],
    post_op: [{ label: 'Post-op care finished → start discharge', on: () => setTab('dis'), who: doc },
      { label: 'Another procedure', on: () => setTab('proc'), who: doc, quiet: true }],
    discharge_initiated: [{ label: 'Finish discharge', on: () => setTab('dis'), who: doc }],
  }[enc.stage];
  const list = (steps || []).filter((x) => x.who !== false);
  if (['discharged', 'referred'].includes(enc.stage)) return null;
  return (
    <div className="stage-bar">
      <div><span className="small muted">Now</span><b>{STAGE_LABEL[enc.stage] || enc.stage}</b>{proc && <span className="small muted"> · {proc.name}</span>}</div>
      <div className="row wrap">{list.length ? list.map((x) => <button key={x.label} className={`btn ${x.quiet ? '' : 'primary'}`} disabled={busy} onClick={x.on}><Icon name="check" />{x.label}</button>)
        : <span className="small muted">Waiting for the doctor</span>}</div>
    </div>
  );
}

function Tests({ enc, reload, role }) {
  const [sel, setSel] = useState([]);
  const [run, busy] = useAction();
  const order = async () => { if (await run(() => api.post(`/encounters/${enc.id}/investigations`, { items: sel, phase: 'pre_op' }), 'Sent to lab / imaging')) { setSel([]); reload(); } };
  return (
    <div className="stack">
      <div className="panel table-wrap">{enc.orders.length ? <Results orders={enc.orders} /> : <Empty title="No investigations on this admission" />}</div>
      {role === 'doctor' && <div className="panel panel-b stack"><h3>Order pre-op / further investigations</h3>
        <InvestigationPicker value={sel} onChange={setSel} dept={enc.dept_code} />
        <button className="btn primary" style={{ justifySelf: 'start' }} disabled={!sel.length || busy} onClick={order}>Order {sel.length || ''} test{sel.length === 1 ? '' : 's'}</button></div>}
    </div>
  );
}

function Medicines({ enc, reload, role }) {
  const [rx, setRx] = useState({ items: [] });
  const [printId, setPrintId] = useState(null);
  const [run, busy] = useAction();
  const save = async () => { if (await run(() => api.post(`/encounters/${enc.id}/prescriptions`, rx), 'Sent to pharmacy')) { setRx({ items: [] }); reload(); } };
  return (
    <div className="stack">
      {enc.prescriptions.map((p) => (
        <div key={p.id} className="panel panel-b"><div className="spread"><b>{fmtDT(p.created_at)}</b><div className="row"><span className={`tag ${p.dispensed ? 'ok' : 'warn'}`}>{p.dispensed ? 'Dispensed' : 'At pharmacy'}</span><button className="btn sm ghost" onClick={() => setPrintId(p.id)}><Icon name="print" />Print</button></div></div>
          <ul style={{ margin: '6px 0 0', paddingLeft: 18 }}>{(p.items || []).map((i) => <li key={i.id}>{i.drug_text} — {i.frequency} × {i.duration_days} d · qty {i.qty}</li>)}</ul></div>))}
      {role === 'doctor' && <div className="panel panel-b stack"><h3>New medication order</h3><RxEditor value={rx} onChange={setRx} />
        {rx.items.length > 0 && <button className="btn primary" style={{ justifySelf: 'start' }} disabled={busy} onClick={save}>Save & send to pharmacy</button>}</div>}
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
    </div>
  );
}

function Discharge({ enc, reload, role }) {
  const [prev] = useLoad(() => api.get(`/encounters/${enc.id}/discharge-preview`).catch(() => null), [enc.id]);
  const [d, setD] = useState({ type: 'home' });
  const [bill, setBill] = useState(null);
  const [run, busy] = useAction();
  const confirm = useConfirm();
  const done = ['discharged', 'referred'].includes(enc.stage);
  const ipBill = enc.bills.find((b) => b.kind === 'IP');
  const go = async () => {
    const ok = await confirm(d.type === 'referred'
      ? { title: `Refer ${enc.full_name} to ${d.referred_to || 'a higher centre'}?`, body: 'The admission will be closed as referred and the bed released.', confirmText: 'Refer patient' }
      : { title: `Discharge ${enc.full_name}?`, body: 'Bed charges will be posted and the bill finalised. The bed is released for cleaning.', confirmText: 'Discharge' });
    if (!ok) return;
    if (await run(() => api.post(`/encounters/${enc.id}/discharge`, d), d.type === 'referred' ? 'Referred' : 'Discharged')) reload();
  };
  return (
    <div className="stack">
      {prev && <div className="figures"><div><b>{inr(prev.charges + prev.bed_charges)}</b><span>Estimated total (incl. beds so far)</span></div>
        <div><b>{inr(prev.paid)}</b><span>Advance & payments</span></div><div><b style={{ color: prev.due > 0 ? 'var(--danger)' : undefined }}>{inr(prev.due)}</b><span>Balance</span></div></div>}
      {ipBill && <button className="btn" style={{ justifySelf: 'start' }} onClick={() => setBill(ipBill.id)}>Open IP bill {ipBill.bill_no}</button>}
      {done ? <div className="panel panel-b"><b>{enc.stage === 'referred' ? `Referred to ${enc.referred_to}` : 'Discharged'}</b> on {fmtDT(enc.admission?.discharged_at)}
        {enc.admission?.discharge_summary && <p style={{ marginTop: 8 }}>{enc.admission.discharge_summary}</p>}</div>
        : role === 'doctor' && (
          <div className="panel panel-b stack">
            <h3>Discharge</h3>
            <Seg value={d.type} onChange={(v) => setD({ ...d, type: v })} options={[['home', 'Out (to home)'], ['referred', 'Refer to higher centre'], ['lama', 'LAMA'], ['death', 'Death']]} />
            {d.type === 'referred' && <Field label="Referred to (hospital & reason)"><input className="input" value={d.referred_to || ''} onChange={(e) => setD({ ...d, referred_to: e.target.value })} /></Field>}
            <Field label="Final diagnosis"><input className="input" value={d.final_diagnosis || ''} onChange={(e) => setD({ ...d, final_diagnosis: e.target.value })} /></Field>
            <Field label="Discharge summary & advice"><textarea className="input" rows="5" value={d.summary || ''} onChange={(e) => setD({ ...d, summary: e.target.value })} /></Field>
            <button className="btn primary" style={{ justifySelf: 'start' }} disabled={busy || (d.type === 'referred' && !d.referred_to)} onClick={go}>{d.type === 'referred' ? 'Refer out' : 'Discharge'}</button>
          </div>)}
      {bill && <BillModal billId={bill} onClose={() => { setBill(null); reload(); }} />}
    </div>
  );
}

export default function Inpatients() {
  const { user } = useAuth();
  const { id } = useParams();
  const nav = useNavigate();
  const [mine, setMine] = useState(user.role === 'doctor');
  const [q, setQ] = useState('');
  const [sp] = useSearchParams();
  const emergencyOnly = sp.get('filter') === 'emergency';
  const [dept, setDeptRaw] = useState('');
  const setDept = (v) => { setDeptRaw(v); setQ(''); };
  const [depts] = useLoad(() => api.get('/admin/departments'));
  const [list, reloadList] = useLoad(() => api.get(`/encounters?kind=IP&active=1${mine ? `&doctor_id=${user.id}` : user.role === 'nurse' && user.dept_id ? `&dept_id=${user.dept_id}` : ''}`), [mine]);
  const [enc, setEnc] = useState(null);
  const [tab, setTab] = useState('notes');
  const load = () => id && api.get(`/encounters/${id}`).then(setEnc).catch(() => setEnc(null));
  useEffect(() => { setEnc(null); load(); }, [id]); // eslint-disable-line
  useLive(() => { reloadList(); load(); }, ['beds:changed', 'encounter:note', 'ot:changed']);
  const reload = () => { load(); reloadList(); };
  const rows = (list || []).filter((r) => (!emergencyOnly || r.is_emergency) && (!dept || String(r.dept_id) === dept) && (!q || (r.full_name + r.uhid + (r.bed_no || '')).toLowerCase().includes(q.toLowerCase())));
  const isNew = useArrivals(list, (r) => `${r.id}:${r.stage}`);
  const byDept = (list || []).reduce((m, r) => ({ ...m, [r.dept_id]: (m[r.dept_id] || 0) + 1 }), {});

  return (
    <div>
      <div className="page-head">
        <div><h1>In-patients</h1><p>{list?.length ?? 0} currently admitted{user.role === 'doctor' ? ' under your care' : ''}</p></div>

      </div>
      {emergencyOnly && <div className="hint-box" style={{ marginBottom: 10 }}>Showing emergency admissions only · <Link to="/ip">show all in-patients</Link></div>}
      {user.role !== 'doctor' && <div className="tab-stack"><DeptTabs depts={depts} value={dept} onChange={setDept} counts={byDept} /></div>}
      <div className="split">
        <section className="panel sticky-col">
          <div className="panel-b"><SearchBox value={q} onChange={setQ} placeholder="Name, UHID or bed" /></div>
          {!rows.length ? <Empty title="No admitted patients" /> : rows.map((r) => (
            <button key={r.id} onClick={() => nav(`/ip/${r.id}`)} className={`qrow as-btn edge ${deptCls(r.dept_code)} ${String(r.id) === id ? 'is-sel' : ''} ${isNew(r) ? 'is-new' : ''}`}>
              <div className="grow"><b>{r.full_name}</b>{r.is_emergency && <span className="tag danger" style={{ marginLeft: 6 }}>Emergency</span>}
                <div className="small muted">{r.bed_no ? `${r.ward} ${r.bed_no}` : 'No bed yet'} · day {Math.max(1, Math.ceil((Date.now() - new Date(r.admitted_at)) / 86400000))} · {r.doctor || 'unassigned'}</div></div>
              <StageTag stage={r.stage} />
            </button>))}
        </section>
        <section>
          {!enc ? <div className="panel"><Empty title="Choose a patient">Select someone on the left to see notes, procedures, tests, medicines and discharge.</Empty></div> : (
            <div className="stack">
              <div className={`panel panel-b stack ${deptCls(enc.dept_code)}`}>
                <div className="spread">
                  <div><h2>{enc.full_name}</h2><p className="muted">{enc.uhid} · {enc.gender} {ageOf(enc.dob) ?? ''} y · {enc.admission?.ward ? `${enc.admission.ward} ${enc.admission.bed_no}` : 'bed not allocated'} · admitted {fmtDate(enc.admission?.admitted_at)}</p>
                    {enc.admission?.provisional_dx && <p>Provisional: {enc.admission.provisional_dx}</p>}</div>
                  <div className="stack" style={{ justifyItems: 'end' }}><DeptTag code={enc.dept_code}>{enc.dept}</DeptTag>{enc.allergies && <span className="tag danger">Allergy: {enc.allergies}</span>}
                    <Link className="btn sm" to={`/history/${enc.uhid}`}>Full history</Link></div>
                </div>
                <Journey kind="IP" stage={enc.stage} dept={enc.dept_code} />
                <StageBar enc={enc} reload={reload} role={user.role} setTab={setTab} />
              </div>
              <Tabs value={tab} onChange={setTab} options={[['notes', 'IP notes', enc.notes.length], ['proc', 'Procedures', enc.procedures.length], ['tests', 'Investigations', enc.orders.length], ['meds', 'Medicines', enc.prescriptions.length], ['dis', 'Bill & discharge']]} />
              {tab === 'notes' && <Notes enc={enc} reload={reload} role={user.role} />}
              {tab === 'proc' && <Procedures enc={enc} reload={reload} role={user.role === 'admin' ? 'doctor' : user.role} />}
              {tab === 'tests' && <Tests enc={enc} reload={reload} role={user.role} />}
              {tab === 'meds' && <Medicines enc={enc} reload={reload} role={user.role} />}
              {tab === 'dis' && <Discharge enc={enc} reload={reload} role={user.role} />}
            </div>
          )}
        </section>
      </div>
    </div>
  );
}
