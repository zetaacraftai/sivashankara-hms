import { useState } from 'react';
import { api, inr, fmtTime } from '../api.js';
import { useLoad, useSocket, useAction, Empty, Seg, Modal, Field } from '../components/ui.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

function Dispense({ rx, onClose, onDone }) {
  const [qty, setQty] = useState(Object.fromEntries(rx.items.map((i) => [i.id, i.medicine_id ? i.qty : 0])));
  const [mode, setMode] = useState('cash');
  const [run, busy] = useAction();
  const total = rx.items.reduce((s, i) => s + (i.unit_price || 0) * (qty[i.id] || 0), 0);
  const go = async () => {
    const r = await run(() => api.post(`/pharmacy/prescriptions/${rx.id}/dispense`, { items: rx.items.map((i) => ({ item_id: i.id, qty: Number(qty[i.id] || 0) })),
      payment: rx.kind === 'OP' && total > 0 ? { mode } : undefined }), rx.kind === 'IP' ? 'Dispensed — added to IP bill' : 'Dispensed & paid — visit closed');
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

export default function Pharmacy() {
  const [tab, setTab] = useState('queue');
  const [rows, reload] = useLoad(() => api.get('/pharmacy/queue'));
  const [alerts, reloadA] = useLoad(() => api.get('/pharmacy/alerts'));
  const [sel, setSel] = useState(null);
  useSocket('pharmacy:changed', () => { playSound('chime'); reload(); reloadA(); });
  return (
    <div>
      <div className="page-head">
        <div><h1>Pharmacy</h1><p>OPD prescriptions and in-patient medication orders</p></div>
        <Seg value={tab} onChange={setTab} options={[['queue', `To dispense (${rows?.length ?? 0})`], ['stock', `Stock alerts (${(alerts?.low.length || 0) + (alerts?.expiring.length || 0)})`]]} />
      </div>
      {tab === 'queue' ? (
        <div className="panel table-wrap">{!rows?.length ? <Empty title="Nothing to dispense" /> : (
          <table className="table"><thead><tr><th>Patient</th><th>From</th><th>Items</th><th>Time</th><th></th></tr></thead>
            <tbody>{rows.map((r) => (
              <tr key={r.id}><td><b>{r.full_name}</b><div className="small muted">{r.uhid}</div></td>
                <td>{r.kind === 'IP' ? <span className="tag accent">Ward {r.bed_no || ''}</span> : <span className="tag">OPD token {r.token_no}</span>}<div className="small muted">{r.doctor}</div></td>
                <td className="small">{r.items.map((i) => i.drug).join(', ')}</td><td>{fmtTime(r.created_at)}</td>
                <td style={{ textAlign: 'right' }}><button className="btn sm primary" onClick={() => setSel(r)}>Dispense</button></td></tr>))}</tbody></table>)}</div>
      ) : (
        <div className="split-even">
          <div className="panel"><div className="panel-h"><h2>Low stock</h2></div>{!alerts?.low.length ? <Empty title="All stocked" /> :
            <table className="table"><tbody>{alerts.low.map((m) => <tr key={m.id}><td>{m.name} {m.strength}</td><td className="num">{m.stock}</td><td className="small muted">reorder at {m.reorder_level}</td></tr>)}</tbody></table>}</div>
          <div className="panel"><div className="panel-h"><h2>Expiring within 60 days</h2></div>{!alerts?.expiring.length ? <Empty title="Nothing expiring soon" /> :
            <table className="table"><tbody>{alerts.expiring.map((b) => <tr key={b.id}><td>{b.name}</td><td>{b.batch_no}</td><td>{b.expiry}</td><td className="num">{b.qty}</td></tr>)}</tbody></table>}</div>
        </div>
      )}
      {sel && <Dispense rx={sel} onClose={() => setSel(null)} onDone={() => { setSel(null); reload(); reloadA(); }} />}
    </div>
  );
}
