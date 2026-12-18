// Lab / Radiology worklist: only PAID OPD orders and all IP orders appear here.
import { useState } from 'react';
import { api, fmtTime, ageOf, deptCls, session } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction, Modal, Field, Empty, Tabs, DeptTag } from '../components/ui.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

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

export default function Worklist() {
  const { user } = useAuth();
  const [cat, setCat] = useState(user.role === 'radiology_tech' ? IMG : user.role === 'lab_tech' ? 'lab' : 'lab');
  const [rows, reload] = useLoad(() => api.get(`/investigations/worklist?category=${cat}`), [cat]);
  const [sel, setSel] = useState(null);
  const [run] = useAction();
  useSocket('worklist:changed', () => { reload(); });
  useSocket(['counts:update', 'queue:changed'], () => reload());
  const status = (o, s) => run(() => api.post(`/investigations/${o.id}/status`, { status: s })).then(reload);
  return (
    <div>
      <div className="page-head">
        <div><h1>{cat === 'lab' ? 'Laboratory' : 'Imaging'} worklist</h1><p>Tests appear as soon as the doctor orders them. OPD tests can start once the bill is paid.</p></div>
        <Tabs value={cat} onChange={setCat} options={[['lab', 'Lab'], [IMG, 'All imaging'], ['usg', 'USG'], ['xray', 'X-ray'], ['ct', 'CT'], ['mri', 'MRI']]} />
      </div>
      <div className="panel table-wrap">{!rows?.length ? <Empty title="Worklist is clear">New orders appear here instantly.</Empty> : (
        <table className="table"><thead><tr><th>Ordered</th><th>Patient</th><th>Test</th><th className="hide-sm">From</th><th>Status</th><th></th></tr></thead>
          <tbody>{rows.map((o) => (
            <tr key={o.id} className={`${deptCls(o.dept_code)} dept-edge`}>
              <td>{fmtTime(o.ordered_at)}{o.is_urgent && <div><span className="tag danger">Urgent</span></div>}</td>
              <td><b>{o.full_name}</b><div className="small muted">{o.uhid} · {o.gender} {ageOf(o.dob)} y</div></td>
              <td><b>{o.name}</b>{o.phase === 'pre_op' && <div><span className="tag warn">Pre-op</span></div>}{o.clinical_note && <div className="small muted">{o.clinical_note}</div>}</td>
              <td className="hide-sm">{o.ordered_by_name}<div className="row"><DeptTag code={o.dept_code} />{o.kind === 'IP' && <span className="tag">IP</span>}</div></td>
              <td>{o.status === 'ordered' ? <span className="tag warn">Awaiting payment</span> : <span className="tag accent">{o.status.replace('_', ' ')}</span>}</td>
              <td>{o.status === 'ordered' ? <span className="small muted">Starts after billing</span> : <div className="row" style={{ justifyContent: 'flex-end' }}>
                {o.status === 'billed' && <button className="btn sm" onClick={() => status(o, o.category === 'lab' ? 'sample_collected' : 'in_progress')}>{o.category === 'lab' ? 'Sample collected' : 'Start scan'}</button>}
                <button className="btn sm primary" onClick={() => setSel(o)}>Enter result</button></div>}</td>
            </tr>))}</tbody></table>)}</div>
      {sel && <ResultModal o={sel} onClose={() => setSel(null)} onDone={(m) => { setSel(null); reload(); run(async () => {}, m); playSound('chime'); }} />}
    </div>
  );
}
