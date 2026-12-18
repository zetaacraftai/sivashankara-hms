import { useState } from 'react';
import { api, inr, fmtDT, today } from '../api.js';
import { useLoad, useSocket, Empty, Seg, useLive, FilterBar, rowMatches, Select, useArrivals, NewTag } from '../components/ui.jsx';
import BillModal from '../components/BillModal.jsx';

export default function Billing() {
  const [filter, setFilter] = useState('due');
  const [bills, reload] = useLoad(() => api.get(`/bills?${filter === 'due' ? 'status=due' : filter === 'ip' ? 'kind=IP&status=open' : `date=${today()}`}`), [filter]);
  const [sum, reloadSum] = useLoad(() => api.get('/bills/summary/today'));
  const [sel, setSel] = useState(null);
  const [q, setQ] = useState(''); const [kind, setKind] = useState('');
  const isNew = useArrivals(bills, (b) => b.id);
  const list = (bills || []).filter((b) => (!kind || b.kind === kind) && rowMatches(b, q));
  useLive(() => { reload(); reloadSum(); }, ['billing:due']);
  return (
    <div>
      <div className="page-head">
        <div><h1>Billing</h1><p>OPD is paid step by step; in-patient bills stay open until discharge.</p></div>
        <Seg value={filter} onChange={setFilter} options={[['due', 'Payment due'], ['ip', 'Open IP bills'], ['today', "Today's bills"]]} />
      </div>
      {sum && <div className="figures" style={{ marginBottom: 18 }}>
        <div><b>{inr(sum.collected)}</b><span>Collected today</span></div><div><b>{inr(sum.cash)}</b><span>Cash</span></div>
        <div><b>{inr(sum.upi)}</b><span>UPI</span></div><div><b>{inr(sum.card)}</b><span>Card</span></div><div><b>{sum.txns}</b><span>Transactions</span></div></div>}
      <FilterBar q={q} onQ={setQ} placeholder="Filter: bill no., patient, ID…" shown={list.length} total={bills?.length || 0}>
        <Select style={{ width: 160 }} value={kind} onChange={(e) => setKind(e.target.value)} aria-label="Bill type"><option value="">All bill types</option><option value="OP">OPD</option><option value="IP">In-patient</option><option value="PHARMACY">Pharmacy</option></Select>
      </FilterBar>
      <div className="panel table-wrap">{!list.length ? <Empty title="Nothing here">No bills match this filter.</Empty> : (
        <table className="table"><thead><tr><th>Bill</th><th>Patient</th><th>Type</th><th>Net</th><th>Paid</th><th>Due</th></tr></thead>
          <tbody>{list.map((b) => (
            <tr key={b.id} className={`click ${isNew(b) ? 'is-new' : ''}`} onClick={() => setSel(b.id)}>
              <td><b>{b.bill_no}</b><div className="small muted">{fmtDT(b.created_at)}</div></td>
              <td>{b.full_name}{isNew(b) && <NewTag />}<div className="small muted">{b.uhid}{b.token_no ? ` · token ${b.token_no}` : ''}</div></td>
              <td><span className="tag">{b.kind}</span></td><td className="num">{inr(b.net)}</td><td className="num">{inr(b.paid)}</td>
              <td className="num" style={{ color: b.due > 0 ? 'var(--danger)' : undefined }}>{b.due > 0 ? inr(b.due) : '—'}</td></tr>))}</tbody></table>)}</div>
      {sel && <BillModal billId={sel} onClose={() => { setSel(null); reload(); reloadSum(); }} />}
    </div>
  );
}
