// Billing: OPD pays per step; IP keeps one running bill (advance → charges → final settlement)
import { Router } from 'express';
import { db, tx, auth, bad, notFound, toPaise, toRupees, audit, todayLocal } from '../core.js';
import { addPayment, addItem, setStage, getEncounter } from '../services/flow.js';
import { broadcastQueue, emitTo } from '../realtime.js';

const r = Router();
const money = (b) => b && ({ ...b, gross: toRupees(b.gross), discount: toRupees(b.discount), net: toRupees(b.net), paid: toRupees(b.paid), due: toRupees(b.net - b.paid) });

r.get('/', auth('receptionist', 'billing', 'pharmacist'), async (req, res) => {
  const { status, date, patient_id, kind } = req.query;
  const rows = await db.many(`SELECT b.*, p.uhid, p.full_name, p.phone, e.stage, e.token_no, d.code AS dept_code
    FROM bills b JOIN patients p ON p.id=b.patient_id LEFT JOIN encounters e ON e.id=b.encounter_id LEFT JOIN departments d ON d.id=e.dept_id
    WHERE b.status <> 'cancelled'
      AND ($1::text IS NULL OR ($1='due' AND b.paid < b.net) OR ($1='open' AND b.status='open'))
      AND ($2::date IS NULL OR b.created_at::date = $2) AND ($3::bigint IS NULL OR b.patient_id=$3) AND ($4::bill_kind IS NULL OR b.kind=$4)
    ORDER BY b.created_at DESC LIMIT 300`, [status || null, date || null, patient_id || null, kind || null]);
  res.json(rows.map(money));
});

r.get('/summary/today', auth('receptionist', 'billing'), async (_req, res) => {
  const s = await db.one(`SELECT COALESCE(sum(amount) FILTER (WHERE kind<>'refund'),0) AS collected,
      COALESCE(sum(amount) FILTER (WHERE kind='refund'),0) AS refunded,
      COALESCE(sum(amount) FILTER (WHERE mode='cash' AND kind<>'refund'),0) AS cash,
      COALESCE(sum(amount) FILTER (WHERE mode='upi' AND kind<>'refund'),0) AS upi,
      COALESCE(sum(amount) FILTER (WHERE mode='card' AND kind<>'refund'),0) AS card, count(*) AS txns
    FROM payments WHERE (at AT TIME ZONE 'Asia/Kolkata')::date = $1`, [todayLocal()]);
  res.json(Object.fromEntries(Object.entries(s).map(([k, v]) => [k, k === 'txns' ? v : toRupees(v)])));
});

r.get('/:id', auth(), async (req, res) => {
  const b = await db.one(`SELECT b.*, p.uhid, p.full_name, p.phone, p.address FROM bills b JOIN patients p ON p.id=b.patient_id WHERE b.id=$1`, [req.params.id]);
  if (!b) throw notFound();
  const [items, payments] = await Promise.all([
    db.many('SELECT * FROM bill_items WHERE bill_id=$1 ORDER BY id', [b.id]),
    db.many('SELECT p.*, s.full_name AS received_by_name FROM payments p LEFT JOIN staff s ON s.id=p.received_by WHERE bill_id=$1 ORDER BY at', [b.id]),
  ]);
  res.json({ ...money(b), items: items.map(i => ({ ...i, unit_price: toRupees(i.unit_price), amount: toRupees(i.amount) })),
    payments: payments.map(p => ({ ...p, amount: toRupees(p.amount) })) });
});

// Collect money. OP bills: paying in full unlocks the next step automatically.
r.post('/:id/pay', auth('receptionist', 'billing', 'pharmacist'), async (req, res) => {
  const { amount, mode = 'cash', ref_no, kind = 'payment' } = req.body || {};
  const out = await tx(async (c) => {
    const b = await db.one('SELECT * FROM bills WHERE id=$1 FOR UPDATE', [req.params.id], c);
    if (!b) throw notFound();
    if (b.status === 'cancelled') throw bad('Bill is cancelled');
    const due = b.net - b.paid;
    const amt = amount === undefined ? due : toPaise(amount);
    if (amt <= 0) throw bad('Nothing to pay');
    if (kind === 'payment' && b.kind !== 'IP' && amt > due) throw bad(`Amount is more than due (₹${toRupees(due)})`);
    await addPayment(c, b.id, { amount: amt, mode, kind, refNo: ref_no, staffId: req.user.sub });
    const nb = await db.one('SELECT * FROM bills WHERE id=$1', [b.id], c);
    const effects = nb.paid >= nb.net ? await onBillPaid(c, nb, req.user.sub) : [];
    return { bill: nb, effects };
  });
  for (const ef of out.effects) {
    if (ef.queue) await broadcastQueue(ef.queue);
    if (ef.lab) { emitTo('role:lab_tech', 'worklist:changed', {}); emitTo('role:radiology_tech', 'worklist:changed', {}); }
  }
  audit(req.user.sub, 'payment', 'bill', out.bill.id, { amount, mode });
  res.json({ bill: money(out.bill), effects: out.effects });
});

/** Side effects when an OP/Pharmacy bill is fully paid. */
export async function onBillPaid(c, bill, staffId) {
  const effects = [];
  if (!bill.encounter_id) return effects;
  const e = await getEncounter(c, bill.encounter_id, true);
  const items = await db.many('SELECT kind, ref_id FROM bill_items WHERE bill_id=$1', [bill.id], c);
  if (bill.kind === 'OP' && e.stage === 'registered' && items.some(i => i.kind === 'consult')) {
    await setStage(c, e, 'waiting', staffId, 'Fee paid', { queued_at: new Date() });
    effects.push({ queue: e.doctor_id });
  }
  const invIds = items.filter(i => i.kind === 'investigation').map(i => i.ref_id);
  if (invIds.length) {
    await db.q(`UPDATE investigation_orders SET status='billed' WHERE id = ANY($1::bigint[]) AND status='ordered'`, [invIds], c);
    effects.push({ lab: true });
  }
  if (bill.kind === 'PHARMACY' && e.kind === 'OP' && e.stage === 'pharmacy') {
    await setStage(c, e, 'closed', staffId, 'Medicines collected', { outcome: 'home' });
    await db.q(`UPDATE bills SET status='final', finalized_at=now() WHERE id=$1`, [bill.id], c);
    effects.push({ queue: e.doctor_id });
  }
  if (bill.kind !== 'IP') await db.q(`UPDATE bills SET status='final', finalized_at=COALESCE(finalized_at,now()) WHERE id=$1`, [bill.id], c);
  return effects;
}

r.post('/:id/discount', auth('billing', 'admin'), async (req, res) => {
  const b = await db.one(`UPDATE bills SET discount=$2, net=GREATEST(gross-$2,0) WHERE id=$1 AND status='open' RETURNING *`, [req.params.id, toPaise(req.body.amount)]);
  if (!b) throw bad('Only open bills can be discounted');
  audit(req.user.sub, 'discount', 'bill', b.id, req.body);
  res.json(money(b));
});

r.post('/:id/items', auth('billing', 'receptionist', 'nurse'), async (req, res) => {
  const b = await db.one(`SELECT * FROM bills WHERE id=$1 AND status='open'`, [req.params.id]);
  if (!b) throw bad('Bill is closed');
  const it = await addItem(undefined, b.id, { kind: req.body.kind || 'misc', description: req.body.description, qty: req.body.qty || 1, unitPrice: toPaise(req.body.unit_price) });
  res.status(201).json(it);
});

// IP advance deposit
r.post('/encounter/:encId/advance', auth('receptionist', 'billing'), async (req, res) => {
  const b = await db.one(`SELECT * FROM bills WHERE encounter_id=$1 AND kind='IP' AND status='open'`, [req.params.encId]);
  if (!b) throw bad('No open IP bill');
  await addPayment(undefined, b.id, { amount: toPaise(req.body.amount), mode: req.body.mode || 'cash', kind: 'advance', refNo: req.body.ref_no, staffId: req.user.sub });
  res.json(money(await db.one('SELECT * FROM bills WHERE id=$1', [b.id])));
});

export default r;
