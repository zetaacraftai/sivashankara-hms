// Reusable clinical inputs: vitals, investigation picker, prescription editor, results view
import { useEffect, useMemo, useState } from 'react';
import { api, inr, fmtDT, openFile } from '../api.js';
import { Field, Icon, useLoad, useAction, Select } from './ui.jsx';

export function Vitals({ value, onChange }) {
  const set = (k) => (e) => onChange({ ...value, [k]: e.target.value });
  return (
    <div className="grid-4" style={{ gridTemplateColumns: 'repeat(auto-fit, minmax(90px,1fr))' }}>
      {[['bp', 'BP (mmHg)', '120/80'], ['pulse', 'Pulse', '/min'], ['temp', 'Temp °F', ''], ['spo2', 'SpO₂ %', ''], ['wt', 'Weight kg', ''], ['ht', 'Height cm', '']].map(([k, l, ph]) =>
        <Field key={k} label={l}><input className="input" value={value[k] || ''} onChange={set(k)} placeholder={ph} /></Field>)}
    </div>
  );
}

const CAT_LABEL = { lab: 'Lab', usg: 'Ultrasound', xray: 'X-ray', ct: 'CT', mri: 'MRI', ecg: 'ECG', other: 'Other' };
const FAVS = {
  ORTHO: ['CBC', 'ESR', 'CRP', 'XR-KNEE', 'XR-LSS', 'VITD', 'MRI-KNEE', 'RAF', 'URIC'],
  IVF: ['AMH', 'FSH', 'LH', 'TSH', 'PRL', 'USG-TVS', 'USG-FOLL', 'SEMEN', 'BHCG', 'HSG'],
  PAED: ['CBC', 'CRP', 'URINE', 'XR-CHEST', 'ELEC'],
};
const TEST_TYPES = [['lab', 'Lab'], ['usg', 'Ultrasound'], ['xray', 'X-ray'], ['ct', 'CT'], ['mri', 'MRI'], ['ecg', 'ECG'], ['other', 'Other']];

/** Add a test that is not in the list yet; it is saved to the catalogue for everyone */
export function AddTest({ name = '', onAdded, onCancel }) {
  const [f, setF] = useState({ name, category: 'lab', price: '' });
  const [run, busy] = useAction();
  const [tried, setTried] = useState(false);
  const errs = { name: f.name.trim().length < 2 && 'Enter the test name', price: (f.price === '' || Number(f.price) < 0) && 'Enter the price (0 if free)' };
  const save = async () => {
    setTried(true);
    if (errs.name || errs.price) return;
    const r = await run(() => api.post('/catalog/investigations', { ...f, price: Number(f.price) }), `“${f.name.trim()}” added to the test list`);
    if (r) onAdded(r);
  };
  return (
    <div className="add-test">
      <div className="grid-3" style={{ gridTemplateColumns: '2fr 1fr 1fr' }}>
        <Field label="New test name" required error={tried ? errs.name || undefined : undefined}><input className="input" value={f.name} onChange={(e) => setF({ ...f, name: e.target.value })} autoFocus /></Field>
        <Field label="Type" required><Select value={f.category} onChange={(e) => setF({ ...f, category: e.target.value })}>{TEST_TYPES.map(([k, l]) => <option key={k} value={k}>{l}</option>)}</Select></Field>
        <Field label="Price (₹)" required error={tried ? errs.price || undefined : undefined}><input className="input" type="number" min="0" value={f.price} onChange={(e) => setF({ ...f, price: e.target.value })} /></Field>
      </div>
      <div className="row"><button type="button" className="btn primary sm" disabled={busy} onClick={save}><Icon name="plus" />Add and select</button>
        <button type="button" className="btn ghost sm" onClick={onCancel}>Cancel</button></div>
    </div>
  );
}

export function InvestigationPicker({ value, onChange, dept }) {
  const [cat, , , setCat] = useLoad(() => api.get('/catalog/investigations'));
  const [q, setQ] = useState('');
  const [tab, setTab] = useState('fav');
  const [adding, setAdding] = useState(false);
  const list = useMemo(() => {
    if (!cat) return [];
    if (q) return cat.filter((c) => (c.name + c.code).toLowerCase().includes(q.toLowerCase()));
    if (tab === 'fav') return (FAVS[dept] || FAVS.ORTHO).map((code) => cat.find((c) => c.code === code)).filter(Boolean);
    return cat.filter((c) => c.category === tab);
  }, [cat, q, tab, dept]);
  const toggle = (id) => onChange(value.includes(id) ? value.filter((x) => x !== id) : [...value, id]);
  const chosen = (cat || []).filter((c) => value.includes(c.id));
  const total = chosen.reduce((s, c) => s + Number(c.price), 0);
  const allOn = list.length > 0 && list.every((c) => value.includes(c.id));
  const toggleAll = () => onChange(allOn ? value.filter((id) => !list.some((c) => c.id === id)) : [...new Set([...value, ...list.map((c) => c.id)])]);
  return (
    <div className="stack">
      <div className="row wrap">
        <input className="input" style={{ maxWidth: 260 }} placeholder="Search tests" value={q} onChange={(e) => setQ(e.target.value)} />
        <div className="seg">{[['fav', 'Common'], ...Object.entries(CAT_LABEL).slice(0, 6)].map(([k, l]) =>
          <button key={k} type="button" className={tab === k && !q ? 'on' : ''} onClick={() => { setTab(k); setQ(''); }}>{l}</button>)}</div>
      </div>
      {list.length > 1 && <label className="check small"><input type="checkbox" checked={allOn} onChange={toggleAll} />Select all {list.length} shown</label>}
      <div className="chip-pick test-pick">{list.map((c) => <button key={c.id} type="button" className={value.includes(c.id) ? 'on' : ''} aria-pressed={value.includes(c.id)} onClick={() => toggle(c.id)}>
        <i className="tick">{value.includes(c.id) ? '✓' : ''}</i>{c.name}<small>₹{Number(c.price)}</small></button>)}</div>
      {q && !list.length && !adding && <p className="small muted">No test called “{q}”.</p>}
      {adding ? <AddTest name={q} onCancel={() => setAdding(false)} onAdded={(t) => { setCat([...(cat || []).filter((c) => c.id !== t.id), t]); onChange([...new Set([...value, t.id])]); setAdding(false); setQ(''); }} />
        : <button type="button" className="btn sm rx-add" onClick={() => setAdding(true)}><Icon name="plus" />{q && !list.length ? `Add “${q}” as a new test` : 'Test not in the list? Add it'}</button>}
      {chosen.length > 0 && <p className="small"><b>{chosen.length} selected</b> · {chosen.map((c) => c.name).join(', ')} · <span className="num">{inr(total)}</span></p>}
    </div>
  );
}

const FREQ = ['1-0-1', '1-1-1', '1-0-0', '0-0-1', '0-1-0', 'SOS', 'Stat'];
const perDay = (f) => (/^\d-\d-\d$/.test(f) ? f.split('-').reduce((s, x) => s + Number(x), 0) : 1);
const blank = () => ({ drug_text: '', medicine_id: null, dose: '', frequency: '1-0-1', duration_days: 5, instructions: 'After food', qty: 10 });

function MedInput({ row, onPick }) {
  const [q, setQ] = useState(row.drug_text);
  const [opts, setOpts] = useState([]);
  const [show, setShow] = useState(false);
  useEffect(() => setQ(row.drug_text), [row.drug_text]);
  useEffect(() => {
    if (q.length < 2 || !show) return;
    const t = setTimeout(() => api.get(`/medicines?q=${encodeURIComponent(q)}`).then(setOpts).catch(() => {}), 200);
    return () => clearTimeout(t);
  }, [q, show]);
  return (
    <div style={{ position: 'relative' }}>
      <input className="input" placeholder="Medicine name — type 2 letters to search stock" value={q} onFocus={() => setShow(true)} onBlur={() => setTimeout(() => setShow(false), 150)}
        onChange={(e) => { setQ(e.target.value); onPick({ drug_text: e.target.value, medicine_id: null }); }} />
      {show && opts.length > 0 && (
        <div className="med-list">
          {opts.map((m) => (
            <button key={m.id} type="button"
              onMouseDown={() => { onPick({ drug_text: `${m.name} ${m.strength || ''}`.trim(), medicine_id: m.id }); setShow(false); }}>
              <b>{m.name}</b> {m.strength} <span className="small muted">{m.form} · stock {m.stock} · {inr(m.unit_price)}</span>
            </button>))}
        </div>)}
    </div>
  );
}

export function RxEditor({ value, onChange }) {
  const items = value.items?.length ? value.items : [];
  const setItem = (i, patch) => {
    const next = items.map((r, k) => (k === i ? { ...r, ...patch } : r));
    const r = next[i];
    if (('frequency' in patch || 'duration_days' in patch) && !patch.qty) r.qty = perDay(r.frequency) * (Number(r.duration_days) || 1);
    onChange({ ...value, items: next });
  };
  return (
    <div className="stack">
      {items.length === 0 && <p className="small muted">No medicines yet. Add the first one below.</p>}
      {items.map((r, i) => (
        <div key={i} className="rx-row">
          <span className="rx-n">{i + 1}</span>
          <div className="rx-main">
            <div className="row"><div className="grow"><MedInput row={r} onPick={(p) => setItem(i, p)} /></div>
              <input className="input" style={{ width: 120 }} placeholder="Dose (e.g. 1 tab)" value={r.dose || ''} onChange={(e) => setItem(i, { dose: e.target.value })} aria-label="Dose" />
              <button type="button" className="btn ghost sm" aria-label="Remove medicine" onClick={() => onChange({ ...value, items: items.filter((_, k) => k !== i) })}><Icon name="x" /></button></div>
            <div className="row wrap rx-opts">
              <div className="chip-pick">{FREQ.map((f) => <button key={f} type="button" className={r.frequency === f ? 'on' : ''} onClick={() => setItem(i, { frequency: f })}>{f}</button>)}</div>
              <label className="rx-mini"><input className="input" type="number" min="1" value={r.duration_days} onChange={(e) => setItem(i, { duration_days: e.target.value })} aria-label="Days" /><span>days</span></label>
              <Select style={{ width: 150 }} value={r.instructions} onChange={(e) => setItem(i, { instructions: e.target.value })} aria-label="When to take">
                {['After food', 'Before food', 'At bedtime', 'Empty stomach', 'Apply locally', 'Subcutaneous'].map((x) => <option key={x}>{x}</option>)}</Select>
              <label className="rx-mini"><input className="input" type="number" min="1" value={r.qty} onChange={(e) => setItem(i, { qty: e.target.value })} aria-label="Quantity" /><span>qty</span></label>
            </div>
          </div>
        </div>
      ))}
      <button type="button" className="btn sm rx-add" onClick={() => onChange({ ...value, items: [...items, blank()] })}><Icon name="plus" />Add medicine</button>
      {items.length > 0 && (
        <div className="grid-2">
          <Field label="Advice"><input className="input" value={value.advice || ''} onChange={(e) => onChange({ ...value, advice: e.target.value })} placeholder="e.g. ice packs, avoid squatting" /></Field>
          <Field label="Review on"><input className="input" type="date" value={value.follow_up_on || ''} onChange={(e) => onChange({ ...value, follow_up_on: e.target.value })} /></Field>
        </div>
      )}
    </div>
  );
}

export function Results({ orders }) {
  if (!orders?.length) return null;
  return (
    <table className="table">
      <thead><tr><th>Test</th><th>Result</th><th>Status</th></tr></thead>
      <tbody>{orders.map((o) => (
        <tr key={o.id}>
          <td><b>{o.name}</b><div className="small muted">{o.phase === 'pre_op' ? 'Pre-op · ' : ''}{fmtDT(o.reported_at || o.ordered_at)}</div></td>
          <td>{o.result_values && <div className="small">{Object.entries(o.result_values).map(([k, v]) => <span key={k} style={{ marginRight: 12 }}><b>{k}</b> {v}</span>)}</div>}
            {o.result_text}{o.ref_range && <div className="small muted">Ref: {o.ref_range}</div>}
            {o.report_key && <button type="button" className="btn sm ghost" onClick={() => openFile(o.report_key)}>Open report file</button>}</td>
          <td><span className={`tag ${o.status === 'reported' ? 'ok' : 'warn'}`}>{o.status.replace('_', ' ')}</span></td>
        </tr>))}</tbody>
    </table>
  );
}
