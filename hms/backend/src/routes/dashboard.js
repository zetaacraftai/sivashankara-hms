// Overview figures for a date range (?from=YYYY-MM-DD&to=YYYY-MM-DD, India time).
// Activity counts for everyone (a doctor's are limited to their own patients); money only for admin and billing.
import express from 'express';
import { db, auth, bad, todayLocal } from '../core.js';
import { doctorOf, encMine } from '../services/scope.js';

const r = express.Router();
const IST = `AT TIME ZONE 'Asia/Kolkata'`;
const day = (s) => /^\d{4}-\d{2}-\d{2}$/.test(String(s || ''));
const rupees = (p) => Math.round(Number(p || 0)) / 100;

r.get('/summary', auth(), async (req, res) => {
  const to = day(req.query.to) ? req.query.to : todayLocal();
  const from = day(req.query.from) ? req.query.from : to;
  if (from > to) throw bad('The start date is after the end date');
  if ((Date.parse(to) - Date.parse(from)) / 864e5 > 366) throw bad('Choose a range of one year or less');
  const d = doctorOf(req);
  // encounter filter: a doctor only counts their own patients
  const mine = (a) => (d ? `AND ${encMine(a, 3, 4)}` : '');
  const P = d ? [from, to, d.id, d.dept] : [from, to];

  const [act, byDept, daily, tests, rx, procs, newPts] = await Promise.all([
    db.one(`SELECT count(*) FILTER (WHERE e.kind='OP')::int AS op_visits,
        count(*) FILTER (WHERE e.kind='OP' AND e.stage='closed')::int AS op_completed,
        count(*) FILTER (WHERE e.kind='OP' AND e.stage='cancelled')::int AS op_cancelled,
        count(*) FILTER (WHERE e.kind='IP')::int AS admissions,
        count(*) FILTER (WHERE e.is_emergency)::int AS emergencies,
        count(DISTINCT e.patient_id)::int AS patients_seen
      FROM encounters e WHERE e.visit_date BETWEEN $1 AND $2 ${mine('e')}`, P),
    db.many(`SELECT dp.id, dp.code, dp.name, count(*) FILTER (WHERE e.kind='OP')::int AS op, count(*) FILTER (WHERE e.kind='IP')::int AS ip,
        count(*) FILTER (WHERE e.is_emergency)::int AS er
      FROM departments dp LEFT JOIN encounters e ON e.dept_id=dp.id AND e.visit_date BETWEEN $1 AND $2 ${mine('e')}
      WHERE dp.is_active ${d ? 'AND dp.id = $4' : ''} GROUP BY dp.id ORDER BY dp.id`, P),
    db.many(`SELECT e.visit_date::text AS day, count(*) FILTER (WHERE e.kind='OP')::int AS op, count(*) FILTER (WHERE e.kind='IP')::int AS ip
      FROM encounters e WHERE e.visit_date BETWEEN $1 AND $2 ${mine('e')} GROUP BY 1 ORDER BY 1`, P),
    db.one(`SELECT count(*)::int AS ordered, count(*) FILTER (WHERE o.status='reported')::int AS reported,
        count(*) FILTER (WHERE o.category='lab')::int AS lab, count(*) FILTER (WHERE o.category<>'lab')::int AS imaging
      FROM investigation_orders o JOIN encounters e ON e.id=o.encounter_id
      WHERE (o.ordered_at ${IST})::date BETWEEN $1 AND $2 ${mine('e')}`, P),
    db.one(`SELECT count(*)::int AS written, count(*) FILTER (WHERE x.dispensed)::int AS dispensed
      FROM prescriptions x JOIN encounters e ON e.id=x.encounter_id WHERE (x.created_at ${IST})::date BETWEEN $1 AND $2 ${mine('e')}`, P),
    db.one(`SELECT count(*) FILTER (WHERE pr.status='done')::int AS done, count(*) FILTER (WHERE pr.status IN ('planned','pre_op','in_progress'))::int AS open
      FROM procedures pr JOIN encounters e ON e.id=pr.encounter_id WHERE (pr.created_at ${IST})::date BETWEEN $1 AND $2 ${mine('e')}`, P),
    d ? Promise.resolve(null) : db.one(`SELECT count(*)::int AS n FROM patients WHERE (created_at ${IST})::date BETWEEN $1 AND $2`, [from, to]),
  ]);
  const discharges = await db.one(`SELECT count(*)::int AS n, round(avg(extract(epoch FROM (a.discharged_at-a.admitted_at))/86400)::numeric,1) AS avg_days
    FROM admissions a JOIN encounters e ON e.id=a.encounter_id WHERE (a.discharged_at ${IST})::date BETWEEN $1 AND $2 ${mine('e')}`, P);

  const out = { from, to, activity: { ...act, new_patients: newPts?.n ?? null, discharges: discharges.n, avg_stay_days: discharges.avg_days,
    tests_ordered: tests.ordered, tests_reported: tests.reported, lab_tests: tests.lab, imaging_tests: tests.imaging,
    prescriptions: rx.written, dispensed: rx.dispensed, procedures_done: procs.done, procedures_open: procs.open }, by_dept: byDept, daily };

  if (['admin', 'billing'].includes(req.user.role)) {
    const [money, modes, kinds, itemKinds, dueNow, deptMoney, dailyMoney] = await Promise.all([
      db.one(`SELECT COALESCE(sum(amount) FILTER (WHERE kind<>'refund'),0) AS received, COALESCE(sum(amount) FILTER (WHERE kind='refund'),0) AS refunds,
          COALESCE(sum(amount) FILTER (WHERE kind='advance'),0) AS advances, count(*)::int AS receipts
        FROM payments WHERE (at ${IST})::date BETWEEN $1 AND $2`, [from, to]),
      db.many(`SELECT mode, sum(CASE WHEN kind='refund' THEN -amount ELSE amount END) AS amount, count(*)::int AS n
        FROM payments WHERE (at ${IST})::date BETWEEN $1 AND $2 GROUP BY 1 ORDER BY 2 DESC`, [from, to]),
      db.many(`SELECT b.kind, sum(CASE WHEN p.kind='refund' THEN -p.amount ELSE p.amount END) AS amount
        FROM payments p JOIN bills b ON b.id=p.bill_id WHERE (p.at ${IST})::date BETWEEN $1 AND $2 GROUP BY 1 ORDER BY 1`, [from, to]),
      db.many(`SELECT i.kind, sum(i.amount) AS amount, count(*)::int AS n FROM bill_items i JOIN bills b ON b.id=i.bill_id
        WHERE b.status<>'cancelled' AND (i.created_at ${IST})::date BETWEEN $1 AND $2 GROUP BY 1 ORDER BY 2 DESC`, [from, to]),
      db.one(`SELECT COALESCE(sum(net-paid),0) AS due, count(*)::int AS bills, COALESCE(sum(gross),0) AS billed_gross, COALESCE(sum(discount),0) AS discount,
          COALESCE(sum(net),0) AS billed_net
        FROM bills WHERE status<>'cancelled' AND (created_at ${IST})::date BETWEEN $1 AND $2`, [from, to]),
      db.many(`SELECT dp.code, dp.name, sum(CASE WHEN p.kind='refund' THEN -p.amount ELSE p.amount END) AS amount
        FROM payments p JOIN bills b ON b.id=p.bill_id JOIN encounters e ON e.id=b.encounter_id JOIN departments dp ON dp.id=e.dept_id
        WHERE (p.at ${IST})::date BETWEEN $1 AND $2 GROUP BY 1,2`, [from, to]),
      db.many(`SELECT (at ${IST})::date::text AS day, sum(CASE WHEN kind='refund' THEN -amount ELSE amount END) AS amount
        FROM payments WHERE (at ${IST})::date BETWEEN $1 AND $2 GROUP BY 1 ORDER BY 1`, [from, to]),
    ]);
    const dueOpen = await db.one(`SELECT COALESCE(sum(net-paid),0) AS due, count(*)::int AS bills FROM bills WHERE status<>'cancelled' AND paid<net`);
    out.finance = {
      collected: rupees(money.received - money.refunds), received: rupees(money.received), refunds: rupees(money.refunds), advances: rupees(money.advances),
      receipts: money.receipts, billed: rupees(dueNow.billed_net), billed_gross: rupees(dueNow.billed_gross), discounts: rupees(dueNow.discount),
      bills: dueNow.bills, due_from_period: rupees(dueNow.due), due_all_open: rupees(dueOpen.due), due_all_bills: dueOpen.bills,
      by_mode: modes.map((m) => ({ mode: m.mode, amount: rupees(m.amount), n: m.n })),
      by_kind: kinds.map((k) => ({ kind: k.kind, amount: rupees(k.amount) })),
      by_item: itemKinds.map((k) => ({ kind: k.kind, amount: rupees(k.amount), n: k.n })),
      by_dept: deptMoney.map((k) => ({ code: k.code, name: k.name, amount: rupees(k.amount) })),
      daily: dailyMoney.map((k) => ({ day: k.day, amount: rupees(k.amount) })),
    };
  }
  res.json(out);
});

// Visits and admissions in the range, for the Overview list (doctor: own patients)
r.get('/visits', auth(), async (req, res) => {
  const to = day(req.query.to) ? req.query.to : todayLocal();
  const from = day(req.query.from) ? req.query.from : to;
  const d = doctorOf(req);
  res.json(await db.many(`SELECT e.id, e.kind, e.stage, e.token_no, e.visit_date::text AS visit_date, e.is_emergency, e.opened_at, e.closed_at,
      p.uhid, p.full_name, p.phone, dp.code AS dept_code, s.full_name AS doctor,
      ${d ? 'NULL' : "(SELECT COALESCE(sum(b.net),0)/100.0 FROM bills b WHERE b.encounter_id=e.id AND b.status<>'cancelled')"} AS billed
    FROM encounters e JOIN patients p ON p.id=e.patient_id JOIN departments dp ON dp.id=e.dept_id LEFT JOIN staff s ON s.id=e.doctor_id
    WHERE e.visit_date BETWEEN $1 AND $2 ${d ? `AND ${encMine('e', 3, 4)}` : ''}
    ORDER BY e.visit_date DESC, e.opened_at DESC LIMIT 500`, d ? [from, to, d.id, d.dept] : [from, to]));
});

export default r;
