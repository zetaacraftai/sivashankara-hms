import { useState } from 'react';
import { api, inr, fmtDT, today } from '../api.js';
import { useLoad, useSocket, Empty, Seg } from '../components/ui.jsx';
import BillModal from '../components/BillModal.jsx';

export default function Billing() {
  const [filter, setFilter] = useState('due');
  const [bills, reload] = useLoad(() => api.get(`/bills?${filter === 'due' ? 'status=due' : filter === 'ip' ? 'kind=IP&status=open' : `date=${today()}`}`), [filter]);
  const [sum, reloadSum] = useLoad(() => api.get('/bills/summary/today'));
  const [sel, setSel] = useState(null);
  useSocket(['queue:changed', 'billing:due', 'pharmacy:changed'], () => { reload(); reloadSum(); });
  return (
    <div>
      <div className="page-head">
        <div><h1>Billing</h1><p>OPD is paid step by step; in-patient bills stay open until discharge.</p></div>
        <Seg value={filter} onChange={setFilter} options={[['due', 'Payment due'], ['ip', 'Open IP bills'], ['today', "Today's bills"]]} />
      </div>
      {sum && <div className="figures" style={{ marginBottom: 18 }}>
        <div><b>{inr(sum.collected)}</b><span>Collected today</span></div><div><b>{inr(sum.cash)}</b><span>Cash</span></div>
        <div><b>{inr(sum.upi)}</b><span>UPI</span></div><div><b>{inr(sum.card)}</b><span>Card</span></div><div><b>{sum.txns}</b><span>Transactions</span></div></div>}
      <div className="panel table-wrap">{!bills?.length ? <Empty title="Nothing here">No bills match this filter.</Empty> : (
        <table className="table"><thead><tr><th>Bill</th><th>Patient</th><th>Type</th><th>Net</th><th>Paid</th><th>Due</th></tr></thead>
          <tbody>{bills.map((b) => (
            <tr key={b.id} className="click" onClick={() => setSel(b.id)}>
              <td><b>{b.bill_no}</b><div className="small muted">{fmtDT(b.created_at)}</div></td>
              <td>{b.full_name}<div className="small muted">{b.uhid}{b.token_no ? ` · token ${b.token_no}` : ''}</div></td>
              <td><span className="tag">{b.kind}</span></td><td className="num">{inr(b.net)}</td><td className="num">{inr(b.paid)}</td>
              <td className="num" style={{ color: b.due > 0 ? 'var(--danger)' : undefined }}>{b.due > 0 ? inr(b.due) : '—'}</td></tr>))}</tbody></table>)}</div>
      {sel && <BillModal billId={sel} onClose={() => { setSel(null); reload(); reloadSum(); }} />}
    </div>
  );
}
