import { useState } from 'react';
import { api, inr, fmtDT } from '../api.js';
import { Modal, Field, Seg, useLoad, useAction } from './ui.jsx';

export default function BillModal({ billId, onClose, onPaid }) {
  const [b, reload] = useLoad(() => api.get(`/bills/${billId}`), [billId]);
  const [mode, setMode] = useState('cash');
  const [amount, setAmount] = useState('');
  const [ref, setRef] = useState('');
  const [run, busy] = useAction();
  if (!b) return null;
  const pay = async (kind = 'payment') => {
    const r = await run(() => api.post(`/bills/${b.id}/pay`, { amount: amount === '' ? undefined : Number(amount), mode, ref_no: ref || undefined, kind }),
      kind === 'refund' ? 'Refund recorded' : 'Payment received');
    if (r) { setAmount(''); setRef(''); reload(); onPaid?.(r); }
  };
  return (
    <Modal wide title={`Bill ${b.bill_no}`} onClose={onClose}
      footer={<><button className="btn" onClick={() => window.print()}>Print</button><button className="btn primary" onClick={onClose}>Close</button></>}>
      <div className="stack-l">
        <div className="spread">
          <div><h3>{b.full_name}</h3><p className="small muted">{b.uhid} · {b.phone} · {b.kind} bill · {b.status}</p></div>
          <div style={{ textAlign: 'right' }}><div className="num" style={{ fontSize: 26 }}>{inr(b.due)}</div><span className="small muted">due</span></div>
        </div>
        <div className="table-wrap panel"><table className="table">
          <thead><tr><th>Item</th><th style={{ textAlign: 'right' }}>Qty</th><th style={{ textAlign: 'right' }}>Rate</th><th style={{ textAlign: 'right' }}>Amount</th></tr></thead>
          <tbody>
            {b.items.map((i) => <tr key={i.id}><td>{i.description}</td><td className="num" style={{ textAlign: 'right' }}>{i.qty}</td><td className="num" style={{ textAlign: 'right' }}>{inr(i.unit_price)}</td><td className="num" style={{ textAlign: 'right' }}>{inr(i.amount)}</td></tr>)}
            <tr><td colSpan="3" style={{ textAlign: 'right' }}>Gross</td><td className="num" style={{ textAlign: 'right' }}>{inr(b.gross)}</td></tr>
            {b.discount > 0 && <tr><td colSpan="3" style={{ textAlign: 'right' }}>Discount</td><td className="num" style={{ textAlign: 'right' }}>− {inr(b.discount)}</td></tr>}
            <tr><td colSpan="3" style={{ textAlign: 'right' }}><b>Net</b></td><td className="num" style={{ textAlign: 'right' }}><b>{inr(b.net)}</b></td></tr>
            <tr><td colSpan="3" style={{ textAlign: 'right' }}>Paid (incl. advance)</td><td className="num" style={{ textAlign: 'right' }}>{inr(b.paid)}</td></tr>
          </tbody></table></div>
        {b.payments.length > 0 && (
          <div className="small muted">{b.payments.map((p) => <div key={p.id}>{fmtDT(p.at)} — {p.kind} {inr(p.amount)} by {p.mode}{p.ref_no ? ` (${p.ref_no})` : ''}{p.received_by_name ? `, ${p.received_by_name}` : ''}</div>)}</div>
        )}
        {b.status !== 'cancelled' && (b.due > 0 || b.kind === 'IP') && (
          <div className="panel panel-b stack no-print">
            <h3>{b.due > 0 ? 'Collect payment' : 'Record advance / refund'}</h3>
            <Seg value={mode} onChange={setMode} options={[['cash', 'Cash'], ['upi', 'UPI'], ['card', 'Card'], ['insurance', 'Insurance'], ['bank', 'Bank transfer']]} />
            <div className="grid-2">
              <Field label={`Amount (blank = full due ${inr(b.due)})`}><input className="input" type="number" value={amount} onChange={(e) => setAmount(e.target.value)} /></Field>
              <Field label="Reference"><input className="input" value={ref} onChange={(e) => setRef(e.target.value)} /></Field>
            </div>
            <div className="row">
              {b.due > 0 && <button className="btn primary" disabled={busy} onClick={() => pay('payment')}>Receive {amount ? inr(amount) : inr(b.due)}</button>}
              {b.kind === 'IP' && b.status === 'open' && <button className="btn" disabled={busy || !amount} onClick={() => pay('advance')}>Record as advance</button>}
              {b.due < 0 && <button className="btn" disabled={busy || !amount} onClick={() => pay('refund')}>Refund</button>}
            </div>
          </div>
        )}
      </div>
    </Modal>
  );
}
