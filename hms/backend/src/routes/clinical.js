// Investigations (Lab / USG / X-ray / CT / MRI) and Pharmacy (OPD + IPD)
import { Router } from 'express';
import express from 'express';
import { doctorOf, encMine } from '../services/scope.js';
import fs from 'node:fs/promises';
import path from 'node:path';
import { db, tx, auth, bad, notFound, toPaise, toRupees, audit } from '../core.js';
import { setStage, getEncounter, createBill, addItem, addPayment, ipBill } from '../services/flow.js';
import { broadcastQueue, emitTo } from '../realtime.js';
import { sendWhatsApp } from '../services/whatsapp.js';
import { onBillPaid } from './billing.js';

const r = Router();
const STORAGE = process.env.FILE_STORAGE_DIR || path.resolve('storage');
const IMAGING = ['usg', 'xray', 'ct', 'mri', 'ecg'];

// ---------- Catalog ----------
// A test that is not in the list yet can be added by the doctor, lab, radiology or front desk (admin can edit it later)
const CATS = ['lab', 'usg', 'xray', 'ct', 'mri', 'ecg', 'other'];
r.post('/catalog/investigations', auth('doctor', 'lab_tech', 'radiology_tech', 'receptionist'), async (req, res) => {
  const b = req.body || {};
  const name = String(b.name || '').trim();
  if (name.length < 2) throw bad('Enter the test name');
  if (!CATS.includes(b.category)) throw bad('Choose the test type');
  if (!(Number(b.price) >= 0)) throw bad('Enter the price (0 if free)');
  const dup = await db.one('SELECT * FROM investigation_catalog WHERE lower(name)=lower($1)', [name]);
  if (dup) {
    if (!dup.is_active) await db.q('UPDATE investigation_catalog SET is_active=true WHERE id=$1', [dup.id]);
    return res.json({ ...dup, is_active: true, price: toRupees(dup.price), existed: true });
  }
  const base = name.toUpperCase().replace(/[^A-Z0-9]+/g, '').slice(0, 9) || 'TEST';
  let code = `X-${base}`, n = 1;
  while (await db.one('SELECT 1 FROM investigation_catalog WHERE code=$1', [code])) code = `X-${base.slice(0, 7)}${++n}`;
  const row = await db.one(`INSERT INTO investigation_catalog(category,code,name,price,tat_hours,ref_range) VALUES ($1,$2,$3,$4,$5,$6) RETURNING *`,
    [b.category, code, name, toPaise(b.price), b.tat_hours || 4, b.ref_range || null]);
  audit(req.user.sub, 'add_test', 'investigation_catalog', row.id, { name, by: req.user.role });
  res.status(201).json({ ...row, price: toRupees(row.price) });
});
r.get('/catalog/investigations', auth(), async (_req, res) => {
  const rows = await db.many('SELECT * FROM investigation_catalog WHERE is_active ORDER BY category, name');
  res.json(rows.map(x => ({ ...x, price: toRupees(x.price) })));
});

// ---------- Worklist for lab / radiology ----------
r.get('/investigations/worklist', auth('lab_tech', 'radiology_tech', 'doctor', 'nurse'), async (req, res) => {
  let cats = req.query.category ? String(req.query.category).split(',') : null;
  if (!cats && req.user.role === 'lab_tech') cats = ['lab'];
  if (!cats && req.user.role === 'radiology_tech') cats = IMAGING;
  const rows = await db.many(`SELECT o.id,o.encounter_id,o.category,o.phase,o.status,o.is_urgent,o.clinical_note,o.ordered_at,
      c.name,c.code,c.ref_range,c.tat_hours, p.uhid,p.full_name,p.gender,p.dob, e.kind, d.code AS dept_code, s.full_name AS ordered_by_name
    FROM investigation_orders o JOIN investigation_catalog c ON c.id=o.item_id JOIN patients p ON p.id=o.patient_id
    JOIN encounters e ON e.id=o.encounter_id JOIN departments d ON d.id=e.dept_id JOIN staff s ON s.id=o.ordered_by
    WHERE o.status IN ('ordered','billed','sample_collected','in_progress') AND (o.status<>'ordered' OR o.ordered_at > now() - interval '1 day') AND ($1::inv_category[] IS NULL OR o.category = ANY($1))
      AND ($2::int IS NULL OR ${encMine('e', 2, 3)})
    ORDER BY (o.status='ordered'), o.is_urgent DESC, (e.kind='IP') DESC, o.ordered_at`, [cats, doctorOf(req)?.id ?? null, doctorOf(req)?.dept ?? null]);
  res.json(rows);
});

r.get('/investigations/reported', auth('lab_tech', 'radiology_tech', 'doctor'), async (req, res) => {
  res.json(await db.many(`SELECT o.id,o.category,o.reported_at,o.result_text,c.name,p.uhid,p.full_name FROM investigation_orders o
    JOIN investigation_catalog c ON c.id=o.item_id JOIN patients p ON p.id=o.patient_id JOIN encounters e ON e.id=o.encounter_id
    WHERE o.status='reported' AND o.reported_at > now() - interval '24 hours' AND ($1::int IS NULL OR ${encMine('e', 1, 2)})
    ORDER BY o.reported_at DESC LIMIT 100`, [doctorOf(req)?.id ?? null, doctorOf(req)?.dept ?? null]));
});

r.post('/investigations/:id/status', auth('lab_tech', 'radiology_tech'), async (req, res) => {
  if (!['sample_collected', 'in_progress'].includes(req.body.status)) throw bad('Invalid status');
  const o = await db.one(`UPDATE investigation_orders SET status=$2 WHERE id=$1 AND status NOT IN ('reported','cancelled','ordered') RETURNING *`, [req.params.id, req.body.status]);
  if (!o) throw bad('Order not payable/active yet');
  emitTo('role:lab_tech', 'worklist:changed', {}); emitTo('role:radiology_tech', 'worklist:changed', {});
  res.json(o);
});

// Enter result. When the LAST pending test of an OPD visit is reported, the patient is
// automatically put back in the doctor's queue as a REVISIT and told on WhatsApp.
r.post('/investigations/:id/result', auth('lab_tech', 'radiology_tech', 'doctor'), async (req, res) => {
  const { result_text, result_values, report_key } = req.body || {};
  if (!result_text && !result_values && !report_key) throw bad('Enter the result or attach the report');
  const out = await tx(async (c) => {
    const o = await db.one(`UPDATE investigation_orders SET status='reported', result_text=$2, result_values=$3,
        report_key=COALESCE($4,report_key), reported_by=$5, reported_at=now()
      WHERE id=$1 AND status IN ('billed','sample_collected','in_progress') RETURNING *`,
      [req.params.id, result_text || null, result_values ? JSON.stringify(result_values) : null, report_key || null, req.user.sub], c);
    if (!o) throw bad('Order is not payable/active (unpaid or already reported)');
    const e = await getEncounter(c, o.encounter_id, true);
    const pending = await db.one(`SELECT count(*) AS n FROM investigation_orders WHERE encounter_id=$1 AND status NOT IN ('reported','cancelled')`, [e.id], c);
    let moved = null;
    if (pending.n === 0 && e.kind === 'OP' && e.stage === 'investigations')
      moved = await setStage(c, e, 'revisit_waiting', req.user.sub, 'All reports ready', { queued_at: new Date() });
    return { o, e, moved, pending: pending.n };
  });
  const p = await db.one('SELECT full_name,phone,preferred_lang FROM patients WHERE id=$1', [out.e.patient_id]);
  emitTo(`patient:${out.e.patient_id}`, 'portal:report', { orderId: out.o.id });
  if (out.e.doctor_id) emitTo(`doctor:${out.e.doctor_id}`, 'alert', { level: out.o.is_urgent ? 'high' : 'info', text: `Report ready for ${p.full_name}`, encounterId: out.e.id });
  if (out.moved) {
    const doc = await db.one('SELECT full_name FROM staff WHERE id=$1', [out.e.doctor_id]);
    sendWhatsApp(p.phone, 'reports_ready', [p.full_name, doc?.full_name || 'doctor'], p.preferred_lang);
    await broadcastQueue(out.e.doctor_id);
  }
  emitTo('role:lab_tech', 'worklist:changed', {}); emitTo('role:radiology_tech', 'worklist:changed', {});
  res.json({ order: out.o, pending: out.pending, revisit: !!out.moved });
});

// Report file (PDF / JPG / DICOM export). Local disk in dev; point FILE_STORAGE_DIR to a mounted bucket in prod.
r.post('/investigations/:id/upload', auth('lab_tech', 'radiology_tech'), express.raw({ type: '*/*', limit: '25mb' }), async (req, res) => {
  if (!req.body?.length) throw bad('Empty file');
  const ext = ({ 'application/pdf': 'pdf', 'image/jpeg': 'jpg', 'image/png': 'png' })[req.headers['content-type']] || 'bin';
  const key = `reports/${new Date().toISOString().slice(0, 7)}/${req.params.id}-${Date.now()}.${ext}`;
  await fs.mkdir(path.join(STORAGE, path.dirname(key)), { recursive: true });
  await fs.writeFile(path.join(STORAGE, key), req.body);
  await db.q('UPDATE investigation_orders SET report_key=$2 WHERE id=$1', [req.params.id, key]);
  res.json({ report_key: key });
});
r.get('/files/*key', auth(), async (req, res) => {
  const key = [].concat(req.params.key).join('/');
  if (key.includes('..')) throw bad('Bad path');
  res.sendFile(path.join(STORAGE, key));
});

// ---------- Pharmacy ----------
r.get('/medicines', auth(), async (req, res) => {
  const q = String(req.query.q || '').trim();
  const rows = await db.many(`SELECT * FROM medicines WHERE is_active AND ($1='' OR lower(name) LIKE lower($1)||'%' OR lower(generic_name) LIKE lower($1)||'%')
    ORDER BY name LIMIT 40`, [q]);
  res.json(rows.map(m => ({ ...m, unit_price: toRupees(m.unit_price) })));
});

r.post('/medicines', auth('pharmacist'), async (req, res) => {
  const b = req.body;
  const m = await db.one(`INSERT INTO medicines(name,generic_name,form,strength,unit_price,gst_rate,reorder_level) VALUES ($1,$2,$3,$4,$5,$6,$7) RETURNING *`,
    [b.name, b.generic_name, b.form, b.strength, toPaise(b.unit_price), b.gst_rate ?? 12, b.reorder_level ?? 20]);
  res.status(201).json(m);
});

// Stock in (new batch)
r.post('/medicines/:id/batches', auth('pharmacist'), async (req, res) => {
  const { batch_no, expiry, qty } = req.body;
  if (!(qty > 0)) throw bad('Quantity must be positive');
  await tx(async (c) => {
    await db.q('INSERT INTO medicine_batches(medicine_id,batch_no,expiry,qty) VALUES ($1,$2,$3,$4)', [req.params.id, batch_no, expiry, qty], c);
    await db.q('UPDATE medicines SET stock=stock+$2 WHERE id=$1', [req.params.id, qty], c);
  });
  res.status(201).json({ ok: true });
});

r.get('/pharmacy/alerts', auth('pharmacist'), async (_req, res) => {
  const [low, expiring] = await Promise.all([
    db.many('SELECT id,name,strength,stock,reorder_level FROM medicines WHERE is_active AND stock <= reorder_level ORDER BY stock'),
    db.many(`SELECT b.*, m.name FROM medicine_batches b JOIN medicines m ON m.id=b.medicine_id WHERE b.qty>0 AND b.expiry < current_date + 60 ORDER BY b.expiry`),
  ]);
  res.json({ low, expiring });
});

r.get('/pharmacy/queue', auth('pharmacist', 'nurse'), async (_req, res) => {
  res.json(await db.many(`SELECT rx.id,rx.encounter_id,rx.created_at,rx.advice,rx.follow_up_on, e.kind,e.stage,e.token_no, p.uhid,p.full_name,p.phone,p.gender,p.dob,p.allergies,
      s.full_name AS doctor, b.bed_no,
      (SELECT json_agg(json_build_object('id',i.id,'medicine_id',i.medicine_id,'drug',i.drug_text,'dose',i.dose,'frequency',i.frequency,
         'days',i.duration_days,'qty',i.qty,'stock',m.stock,'unit_price',m.unit_price/100.0) ORDER BY i.id)
       FROM prescription_items i LEFT JOIN medicines m ON m.id=i.medicine_id WHERE i.prescription_id=rx.id) AS items
    FROM prescriptions rx JOIN encounters e ON e.id=rx.encounter_id JOIN patients p ON p.id=rx.patient_id JOIN staff s ON s.id=rx.prescribed_by
    LEFT JOIN admissions a ON a.encounter_id=e.id LEFT JOIN beds b ON b.id=a.bed_id
    WHERE NOT rx.dispensed AND e.closed_at IS NULL
    ORDER BY (e.stage='pharmacy') DESC, (e.kind='IP') DESC, rx.created_at`));
});

/** Dispense: FEFO stock deduction; OPD → pharmacy bill (pay now closes the visit); IPD → added to the running IP bill. */
r.post('/pharmacy/prescriptions/:id/dispense', auth('pharmacist'), async (req, res) => {
  const lines = req.body?.items || [];
  const out = await tx(async (c) => {
    const rx = await db.one('SELECT * FROM prescriptions WHERE id=$1 FOR UPDATE', [req.params.id], c);
    if (!rx) throw notFound();
    if (rx.dispensed) throw bad('Already dispensed');
    const e = await getEncounter(c, rx.encounter_id, true);
    const bill = e.kind === 'IP' ? await ipBill(c, e.id) : await createBill(c, { patientId: e.patient_id, encounterId: e.id, kind: 'PHARMACY', staffId: req.user.sub });
    for (const ln of lines) {
      const it = await db.one('SELECT * FROM prescription_items WHERE id=$1 AND prescription_id=$2', [ln.item_id, rx.id], c);
      if (!it) throw bad('Item does not belong to this prescription');
      const medId = ln.medicine_id || it.medicine_id;
      const qty = Number(ln.qty ?? it.qty);
      if (!medId || qty <= 0) continue;                         // not stocked / patient buys outside
      const m = await db.one('SELECT * FROM medicines WHERE id=$1 FOR UPDATE', [medId], c);
      if (m.stock < qty) throw bad(`Only ${m.stock} of ${m.name} in stock`);
      let left = qty;
      const batches = await db.many('SELECT * FROM medicine_batches WHERE medicine_id=$1 AND qty>0 ORDER BY expiry FOR UPDATE', [medId], c);
      for (const bt of batches) {
        if (!left) break;
        const take = Math.min(left, bt.qty);
        await db.q('UPDATE medicine_batches SET qty=qty-$2 WHERE id=$1', [bt.id, take], c);
        left -= take;
      }
      await db.q('UPDATE medicines SET stock=stock-$2 WHERE id=$1', [medId, qty], c);
      await db.q('UPDATE prescription_items SET dispensed_qty=$2 WHERE id=$1', [it.id, qty], c);
      await addItem(c, bill.id, { kind: 'pharmacy', refId: it.id, description: `${m.name} ${m.strength || ''}`.trim(), qty, unitPrice: m.unit_price });
    }
    await db.q('UPDATE prescriptions SET dispensed=true WHERE id=$1', [rx.id], c);
    let nb = await db.one('SELECT * FROM bills WHERE id=$1', [bill.id], c);
    let effects = [];
    if (e.kind === 'OP') {
      if (nb.net === 0) effects = await onBillPaid(c, nb, req.user.sub);           // nothing bought here → visit closes
      else if (req.body.payment?.mode) {
        await addPayment(c, nb.id, { amount: nb.net, mode: req.body.payment.mode, refNo: req.body.payment.ref_no, staffId: req.user.sub });
        nb = await db.one('SELECT * FROM bills WHERE id=$1', [bill.id], c);
        effects = await onBillPaid(c, nb, req.user.sub);
      }
    }
    return { bill: nb, effects, e };
  });
  for (const ef of out.effects) if (ef.queue) await broadcastQueue(ef.queue);
  emitTo('role:pharmacist', 'pharmacy:changed', {});
  audit(req.user.sub, 'dispense', 'prescription', Number(req.params.id));
  res.json({ bill: { ...out.bill, net: toRupees(out.bill.net), paid: toRupees(out.bill.paid) }, closed: out.effects.length > 0 });
});

export default r;
