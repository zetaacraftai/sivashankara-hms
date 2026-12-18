import { useState } from 'react';
import { api, inr, fmtTime, ageOf } from '../api.js';
import { useLoad, useSocket, useAction, Empty, Seg, Tabs, Modal, Field, Icon, useLive, FilterBar, rowMatches, useArrivals, NewTag } from '../components/ui.jsx';
import { RxPrintModal } from '../components/RxPrint.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

function Dispense({ rx, onClose, onDone }) {
  const [qty, setQty] = useState(Object.fromEntries(rx.items.map((i) => [i.id, i.medicine_id ? i.qty : 0])));
  const [mode, setMode] = useState('cash');
  const [run, busy] = useAction();
  const total = rx.items.reduce((s, i) => s + (i.unit_price || 0) * (qty[i.id] || 0), 0);
  const go = async () => {
    const r = await run(() => api.post(`/pharmacy/prescriptions/${rx.id}/dispense`, { items: rx.items.map((i) => ({ item_id: i.id, qty: Number(qty[i.id] || 0) })),
      payment: rx.kind === 'OP' && total > 0 ? { mode } : undefined }), rx.kind === 'IP' ? 'Dispensed — added to IP bill' : rx.stage === 'pharmacy' ? 'Dispensed & paid — visit closed' : 'Dispensed & paid');
    if (r) onDone();
  };
  return (
    <Modal wide title={`Dispense for ${rx.full_name}`} onClose={onClose} footer={<><button className="btn" onClick={onClose}>Cancel</button>
      <button className="btn primary" disabled={busy} onClick={go}>{rx.kind === 'IP' ? 'Dispense to ward' : total > 0 ? `Receive ${inr(total)} & hand over` : 'Close — nothing bought here'}</button></>}>
      <div className="stack">
        <p className="muted">{rx.uhid} · {rx.doctor} · {rx.kind === 'IP' ? `In-patient, bed ${rx.bed_no || '—'}` : `OPD token ${rx.token_no}`}</p>
        <table className="table"><thead><tr><th>Medicine</th><th>Directions</th><th>Stock</th><th>Qty to give</th><th style={{ textAlign: 'right' }}>Amount</th></tr></thead>
          <tbody>{rx.items.map((i) => (
            <tr key={i.id}><td><b>{i.drug}</b>{!i.medicine_id && <div className="small muted">Not stocked — patient buys outside</div>}</td>
              <td className="small">{i.dose} {i.frequency} × {i.days} d</td><td className="num">{i.stock ?? '—'}</td>
              <td><input className="input" style={{ width: 80 }} type="number" min="0" disabled={!i.medicine_id} value={qty[i.id]} onChange={(e) => setQty({ ...qty, [i.id]: e.target.value })} /></td>
              <td className="num" style={{ textAlign: 'right' }}>{inr((i.unit_price || 0) * (qty[i.id] || 0))}</td></tr>))}</tbody></table>
        {rx.advice && <p className="small">Advice: {rx.advice}</p>}
        {rx.kind === 'OP' && total > 0 && <Field label="Payment"><Seg value={mode} onChange={setMode} options={[['cash', 'Cash'], ['upi', 'UPI'], ['card', 'Card']]} /></Field>}
      </div>
    </Modal>
  );
}

const WHERE = (r) => r.kind === 'IP' ? ['accent', `Ward · bed ${r.bed_no || '—'}`]
  : r.stage === 'pharmacy' ? ['ok', 'At pharmacy now'] : ['investigations', 'revisit_waiting'].includes(r.stage) ? ['warn', 'At tests — comes later'] : ['', 'With doctor'];

export default function Pharmacy() {
  const [tab, setTab] = useState('now');
  const [rows, reload] = useLoad(() => api.get('/pharmacy/queue'));
  const [alerts, reloadA] = useLoad(() => api.get('/pharmacy/alerts'));
  const [sel, setSel] = useState(null);
  const [printId, setPrintId] = useState(null);
  useSocket('pharmacy:changed', () => { playSound('chime'); reload(); reloadA(); });
  useLive(() => { reload(); reloadA(); });
  const now = (rows || []).filter((r) => r.kind === 'IP' || r.stage === 'pharmacy');
  const later = (rows || []).filter((r) => !(r.kind === 'IP' || r.stage === 'pharmacy'));
  const [q, setQ] = useState('');
  const isNew = useArrivals(rows, (r) => `${r.id}:${r.stage}`);
  const base = tab === 'now' ? now : later;
  const list = base.filter((r) => rowMatches(r, q));
  return (
    <div>
      <div className="page-head">
        <div><h1>Pharmacy</h1><p>Every saved prescription appears here the moment the doctor saves it</p></div>
      </div>
      <Tabs value={tab} onChange={(v) => { setTab(v); setQ(''); }} options={[['now', 'Ready to dispense', now.length], ['later', 'Coming later', later.length], ['stock', 'Stock alerts', (alerts?.low.length || 0) + (alerts?.expiring.length || 0)]]} />
      {tab !== 'stock' && <div style={{ marginTop: 12 }}><FilterBar q={q} onQ={setQ} placeholder="Filter: patient, ID, doctor, medicine…" shown={list.length} total={base.length} /></div>}
      {tab !== 'stock' ? (
        <div className="panel table-wrap">{!list.length ? <Empty title={tab === 'now' ? 'Nothing to dispense right now' : 'No prescriptions waiting'}>{tab === 'now' ? 'Patients sent to the pharmacy appear here instantly.' : 'Prescriptions for patients still with the doctor or at tests are listed here.'}</Empty> : (
          <table className="table"><thead><tr><th>Token</th><th>Patient</th><th>Doctor</th><th>Medicines</th><th>Status</th><th></th></tr></thead>
            <tbody>{list.map((r) => { const [k, l] = WHERE(r); return (
              <tr key={r.id} className={isNew(r) ? 'is-new' : ''}>
                <td><span className="token sm">{r.kind === 'IP' ? 'IP' : r.token_no ?? '—'}</span></td>
                <td><b>{r.full_name}</b>{isNew(r) && <NewTag />}<div className="small muted">{r.uhid} · {r.gender} {ageOf(r.dob) ?? ''} · {fmtTime(r.created_at)}</div>{r.allergies && <span className="tag danger">Allergy: {r.allergies}</span>}</td>
                <td className="small">{r.doctor}</td>
                <td className="small">{r.items.map((i) => <div key={i.id}>{i.drug} <span className="muted">{i.frequency} × {i.days}d</span></div>)}</td>
                <td><span className={`tag ${k}`}>{l}</span></td>
                <td style={{ textAlign: 'right' }}><div className="row" style={{ justifyContent: 'flex-end' }}>
                  <button className="btn sm ghost" onClick={() => setPrintId(r.id)}><Icon name="print" />Print</button>
                  <button className="btn sm primary" onClick={() => setSel(r)}>Dispense</button></div></td></tr>); })}</tbody></table>)}</div>
      ) : (
        <div className="split-even" style={{ marginTop: 12 }}>
          <div className="panel"><div className="panel-h"><h3>Low stock</h3></div>{!alerts?.low.length ? <Empty title="All stocked" /> :
            <table className="table"><tbody>{alerts.low.map((m) => <tr key={m.id}><td>{m.name} {m.strength}</td><td className="num">{m.stock}</td><td className="small muted">reorder at {m.reorder_level}</td></tr>)}</tbody></table>}</div>
          <div className="panel"><div className="panel-h"><h3>Expiring within 60 days</h3></div>{!alerts?.expiring.length ? <Empty title="Nothing expiring soon" /> :
            <table className="table"><tbody>{alerts.expiring.map((b) => <tr key={b.id}><td>{b.name}</td><td>{b.batch_no}</td><td>{b.expiry}</td><td className="num">{b.qty}</td></tr>)}</tbody></table>}</div>
        </div>
      )}
      {sel && <Dispense rx={sel} onClose={() => setSel(null)} onDone={() => { setSel(null); reload(); reloadA(); }} />}
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
    </div>
  );
}
