// Lab / Radiology worklist: only PAID OPD orders and all IP orders appear here.
import { useState } from 'react';
import { api, fmtTime, ageOf, deptCls, session } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction, Modal, Field, Empty, Tabs, DeptTag, Icon, useLive, FilterBar, rowMatches, useArrivals, NewTag } from '../components/ui.jsx';
import { playSound } from '../components/AlarmCenter.jsx';
import { AddTest } from '../components/Clinical.jsx';

const IMG = 'usg,xray,ct,mri,ecg';

function ResultModal({ o, onClose, onDone }) {
  const [text, setText] = useState('');
  const [vals, setVals] = useState([['', '']]);
  const [file, setFile] = useState(null);
  const [run, busy] = useAction();
  const save = async () => {
    let report_key;
    if (file) {
      const t = session.get()?.token;
      const r = await fetch(`${import.meta.env.VITE_API_URL || ''}/api/investigations/${o.id}/upload`, { method: 'POST', headers: { Authorization: `Bearer ${t}`, 'Content-Type': file.type }, body: file });
      report_key = (await r.json()).report_key;
    }
    const result_values = Object.fromEntries(vals.filter(([k, v]) => k && v));
    const r = await run(() => api.post(`/investigations/${o.id}/result`, { result_text: text, result_values: Object.keys(result_values).length ? result_values : undefined, report_key }));
    if (r) { onDone(r.revisit ? 'Reported — all tests done, patient is back in the doctor\'s queue' : 'Reported'); }
  };
  return (
    <Modal title={`Result: ${o.name}`} onClose={onClose} footer={<><button className="btn" onClick={onClose}>Cancel</button><button className="btn primary" disabled={busy || (!text && !file && !vals[0][0])} onClick={save}>Save & report</button></>}>
      <div className="stack">
        <p className="muted">{o.full_name} · {o.uhid} · {o.gender} {ageOf(o.dob)} y{o.ref_range ? ` · Ref: ${o.ref_range}` : ''}</p>
        {o.category === 'lab' && <div className="stack"><span className="small"><b>Values</b></span>
          {vals.map(([k, v], i) => <div className="grid-2" key={i}><input className="input" placeholder="Parameter (e.g. Hb)" value={k} onChange={(e) => setVals(vals.map((x, j) => j === i ? [e.target.value, x[1]] : x))} />
            <input className="input" placeholder="Value with unit" value={v} onChange={(e) => setVals(vals.map((x, j) => j === i ? [x[0], e.target.value] : x))} /></div>)}
          <button className="btn sm" style={{ justifySelf: 'start' }} onClick={() => setVals([...vals, ['', '']])}>Add parameter</button></div>}
        <Field label={o.category === 'lab' ? 'Remarks' : 'Impression / report'}><textarea className="input" rows="5" value={text} onChange={(e) => setText(e.target.value)} /></Field>
        <Field label="Attach report (PDF / image, optional)"><input type="file" accept="application/pdf,image/*" onChange={(e) => setFile(e.target.files[0])} /></Field>
      </div>
    </Modal>
  );
}

// Several tests at once (e.g. a whole blood panel for one patient): one form, saved test by test
function MultiResultModal({ orders, onClose, onDone }) {
  const [f, setF] = useState(Object.fromEntries(orders.map((o) => [o.id, { vals: [['', '']], text: '' }])));
  const [run, busy] = useAction();
  const set = (id, patch) => setF({ ...f, [id]: { ...f[id], ...patch } });
  const filled = orders.filter((o) => f[o.id].text.trim() || f[o.id].vals.some(([k, v]) => k && v));
  const save = async () => {
    let n = 0, revisit = false;
    for (const o of filled) {
      const vals = Object.fromEntries(f[o.id].vals.filter(([k, v]) => k && v));
      const r = await run(() => api.post(`/investigations/${o.id}/result`, { result_text: f[o.id].text || undefined, result_values: Object.keys(vals).length ? vals : undefined }));
      if (r) { n++; revisit = revisit || r.revisit; }
    }
    if (n) onDone(`${n} result${n > 1 ? 's' : ''} reported${revisit ? ' — patient is back in the doctor’s queue' : ''}`);
  };
  return (
    <Modal wide title={`Enter results for ${orders.length} tests`} onClose={onClose} footer={<>
      <span className="small muted grow">{filled.length} of {orders.length} filled · empty ones stay on the worklist</span>
      <button className="btn" onClick={onClose}>Cancel</button><button className="btn primary" disabled={busy || !filled.length} onClick={save}>Save {filled.length || ''} result{filled.length === 1 ? '' : 's'}</button></>}>
      <div className="stack">{orders.map((o) => (
        <div key={o.id} className="multi-res">
          <div className="spread"><div><b>{o.name}</b><div className="small muted">{o.full_name} · {o.uhid}{o.ref_range ? ` · Ref: ${o.ref_range}` : ''}</div></div></div>
          {f[o.id].vals.map(([k, v], i) => <div className="grid-2" key={i}>
            <input className="input" placeholder="Parameter (e.g. Hb)" value={k} onChange={(e) => set(o.id, { vals: f[o.id].vals.map((x, j) => j === i ? [e.target.value, x[1]] : x) })} />
            <input className="input" placeholder="Value with unit" value={v} onChange={(e) => set(o.id, { vals: f[o.id].vals.map((x, j) => j === i ? [x[0], e.target.value] : x) })} /></div>)}
          <div className="row"><button type="button" className="btn sm ghost" onClick={() => set(o.id, { vals: [...f[o.id].vals, ['', '']] })}><Icon name="plus" />Parameter</button>
            <input className="input grow" placeholder={o.category === 'lab' ? 'Remarks' : 'Impression / report'} value={f[o.id].text} onChange={(e) => set(o.id, { text: e.target.value })} /></div>
        </div>))}</div>
    </Modal>
  );
}

export default function Worklist() {
  const { user } = useAuth();
  const [cat, setCat] = useState(user.role === 'radiology_tech' ? IMG : user.role === 'lab_tech' ? 'lab' : 'lab');
  const [rows, reload] = useLoad(() => api.get(`/investigations/worklist?category=${cat}`), [cat]);
  const [sel, setSel] = useState(null);
  const [run] = useAction();
  useSocket('worklist:changed', () => { reload(); });
  useLive(reload);
  const [q, setQ] = useState('');
  const isNew = useArrivals(rows, (o) => `${o.id}:${o.status === 'ordered' ? 'o' : 'b'}`);
  const list = (rows || []).filter((o) => rowMatches(o, q));
  const status = (o, s) => run(() => api.post(`/investigations/${o.id}/status`, { status: s })).then(reload);
  // multi-select: tick several tests, then act on all of them together
  const [picked, setPicked] = useState([]);
  const [addT, setAddT] = useState(false);
  const [multi, setMulti] = useState(null);
  const pickable = list.filter((o) => o.status !== 'ordered');
  const isPicked = (o) => picked.includes(o.id);
  const togglePick = (o) => setPicked(isPicked(o) ? picked.filter((x) => x !== o.id) : [...picked, o.id]);
  const allPicked = pickable.length > 0 && pickable.every(isPicked);
  const pickedRows = (rows || []).filter((o) => picked.includes(o.id) && o.status !== 'ordered');
  const bulkStart = async () => {
    const todo = pickedRows.filter((o) => o.status === 'billed');
    for (const o of todo) await run(() => api.post(`/investigations/${o.id}/status`, { status: o.category === 'lab' ? 'sample_collected' : 'in_progress' }));
    run(async () => {}, `${todo.length} test${todo.length === 1 ? '' : 's'} started`); reload();
  };
  const samePatient = (o) => setPicked(pickable.filter((x) => x.uhid === o.uhid).map((x) => x.id));
  return (
    <div>
      <div className="page-head">
        <div><h1>{cat === 'lab' ? 'Laboratory' : 'Imaging'} worklist</h1><p>Tests appear as soon as the doctor orders them. OPD tests can start once the bill is paid.</p></div>
        <button className="btn" onClick={() => setAddT(true)}><Icon name="plus" />Add a test to the list</button>
        <Tabs value={cat} onChange={(v) => { setCat(v); setQ(''); setPicked([]); }} options={[['lab', 'Lab'], [IMG, 'All imaging'], ['usg', 'USG'], ['xray', 'X-ray'], ['ct', 'CT'], ['mri', 'MRI']]} />
      </div>
      <FilterBar q={q} onQ={setQ} placeholder="Filter: patient, ID, test, doctor…" shown={list.length} total={rows?.length || 0} />
      {pickedRows.length > 0 && <div className="bulk-bar"><b>{pickedRows.length} selected</b>
        <button className="btn sm" onClick={bulkStart} disabled={!pickedRows.some((o) => o.status === 'billed')}>{cat === 'lab' ? 'Mark samples collected' : 'Start scans'}</button>
        <button className="btn sm primary" onClick={() => setMulti(pickedRows)}>Enter results together</button>
        <button className="btn sm ghost" onClick={() => setPicked([])}>Clear</button></div>}
      <div className="panel table-wrap">{!list.length ? <Empty title="Worklist is clear">New orders appear here instantly.</Empty> : (
        <table className="table"><thead><tr><th style={{ width: 36 }}><input type="checkbox" aria-label="Select all" checked={allPicked} onChange={() => setPicked(allPicked ? [] : pickable.map((o) => o.id))} /></th><th>Ordered</th><th>Patient</th><th>Test</th><th className="hide-sm">From</th><th>Status</th><th></th></tr></thead>
          <tbody>{list.map((o) => (
            <tr key={o.id} className={`${deptCls(o.dept_code)} dept-edge ${isNew(o) ? 'is-new' : ''} ${isPicked(o) ? 'sel' : ''}`}>
              <td><input type="checkbox" aria-label={`Select ${o.name}`} disabled={o.status === 'ordered'} checked={isPicked(o)} onChange={() => togglePick(o)} /></td>
              <td>{fmtTime(o.ordered_at)}{o.is_urgent && <div><span className="tag danger">Urgent</span></div>}</td>
              <td><b>{o.full_name}</b>{isNew(o) && <NewTag />}{o.status !== 'ordered' && <button className="btn ghost sm link-btn" onClick={() => samePatient(o)}>select all for patient</button>}<div className="small muted">{o.uhid} · {o.gender} {ageOf(o.dob)} y</div></td>
              <td><b>{o.name}</b>{o.phase === 'pre_op' && <div><span className="tag warn">Pre-op</span></div>}{o.clinical_note && <div className="small muted">{o.clinical_note}</div>}</td>
              <td className="hide-sm">{o.ordered_by_name}<div className="row"><DeptTag code={o.dept_code} />{o.kind === 'IP' && <span className="tag">IP</span>}</div></td>
              <td>{o.status === 'ordered' ? <span className="tag warn">Awaiting payment</span> : <span className="tag accent">{o.status.replace('_', ' ')}</span>}</td>
              <td>{o.status === 'ordered' ? <span className="small muted">Starts after billing</span> : <div className="row" style={{ justifyContent: 'flex-end' }}>
                {o.status === 'billed' && <button className="btn sm" onClick={() => status(o, o.category === 'lab' ? 'sample_collected' : 'in_progress')}>{o.category === 'lab' ? 'Sample collected' : 'Start scan'}</button>}
                <button className="btn sm primary" onClick={() => setSel(o)}>Enter result</button></div>}</td>
            </tr>))}</tbody></table>)}</div>
      {addT && <Modal title="Add a test to the list" onClose={() => setAddT(false)}><p className="small muted" style={{ marginBottom: 10 }}>Doctors can then order it; it is billed at this price.</p><AddTest onCancel={() => setAddT(false)} onAdded={() => setAddT(false)} /></Modal>}
      {multi && <MultiResultModal orders={multi} onClose={() => setMulti(null)} onDone={(m) => { setMulti(null); setPicked([]); reload(); run(async () => {}, m); playSound('chime'); }} />}
      {sel && <ResultModal o={sel} onClose={() => setSel(null)} onDone={(m) => { setSel(null); reload(); run(async () => {}, m); playSound('chime'); }} />}
    </div>
  );
}
