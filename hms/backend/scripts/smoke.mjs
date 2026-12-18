// End-to-end walk through the doctor's flow against a running API.
//   node scripts/smoke.mjs [http://localhost:4000]
// OPD: register → pay → queue → consult → tests → pay → lab result → auto revisit → admit
// IP : procedure reg → pre-op → OT → post-op → pharmacy → discharge/refer
// Also: emergency admission, IVF couple+cycle, reminder + snooze, patient portal OTP.
const API = (process.argv[2] || 'http://localhost:4000') + '/api';
let ok = 0;
const step = (m) => console.log(`✔ ${++ok}. ${m}`);
async function call(method, path, body, token) {
  const res = await fetch(API + path, { method, headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined });
  const data = await res.json().catch(() => ({}));
  if (!res.ok) throw new Error(`${method} ${path} → ${res.status} ${data.error}`);
  return data;
}
const login = async (l) => (await call('POST', '/auth/staff/login', { login: l, password: 'Shiva@123' })).token;
const assert = (c, m) => { if (!c) throw new Error('ASSERT: ' + m); };

const [rec, doc, lab, rad, pharm, nurse, admin] = await Promise.all(
  ['9000000040', '9000000010', '9000000060', '9000000070', '9000000080', '9000000050', '9000000001'].map(login));
step('All roles can log in');

const depts = await call('GET', '/public/departments');
const ortho = depts.find(d => d.code === 'ORTHO');
const docs = await call('GET', '/public/doctors?dept=ORTHO');
const drId = docs[0].id;

const appt = await call('POST', '/public/appointments', { name: 'Website Visitor', phone: '9876500001', dept_code: 'ORTHO', doctor_id: drId,
  date: new Date().toISOString().slice(0, 10), slot: 'morning', reason: 'Knee pain' });
step(`Website booking #${appt.appointment.id}`);

const { patient } = await call('POST', '/patients', { full_name: 'Ramaiah Naidu', gender: 'M', age: 62, phone: '9876500001', city: 'Guntur', preferred_lang: 'te' }, rec);
step(`Registered ${patient.uhid}`);

const reg = await call('POST', '/opd/register', { patient_id: patient.id, dept_id: ortho.id, doctor_id: drId, complaint: 'Right knee pain 6 months',
  appointment_id: appt.appointment.id }, rec);
assert(reg.encounter.stage === 'registered', 'unpaid visit waits for fee');
await call('POST', `/bills/${reg.bill.id}/pay`, { mode: 'upi', ref_no: 'UPI123' }, rec);
let q = await call('GET', `/queue?doctor_id=${drId}`, null, doc);
assert(q.some(x => x.encounter_id === reg.encounter.id && x.stage === 'waiting'), 'in queue after payment');
step(`OPD token ${reg.token}, fee ₹${reg.fee} paid → in live queue`);

const called = await call('POST', '/queue/next', {}, doc);
assert(called.stage === 'in_consult', 'called in');
const cat = await call('GET', '/catalog/investigations', null, doc);
const tests = ['CBC', 'XR-KNEE'].map(c => cat.find(x => x.code === c).id);
const c1 = await call('POST', `/encounters/${reg.encounter.id}/consult`, {
  note: { vitals: { bp: '140/90', pulse: 82 }, complaints: 'Knee pain on walking', findings: 'Crepitus, varus', diagnosis: 'OA knee (R)?' },
  investigations: tests }, doc);
assert(c1.encounter.stage === 'investigations', 'sent for tests');
step('Consultation → investigations ordered (CBC, X-ray)');

const bills = await call('GET', `/bills?patient_id=${patient.id}&status=due`, null, rec);
await call('POST', `/bills/${bills[0].id}/pay`, { mode: 'cash' }, rec);
const wlLab = await call('GET', '/investigations/worklist', null, lab);
const wlRad = await call('GET', '/investigations/worklist', null, rad);
const oLab = wlLab.find(o => o.uhid === patient.uhid), oRad = wlRad.find(o => o.uhid === patient.uhid);
assert(oLab && oRad, 'orders reach lab + radiology after payment');
step('Investigation bill paid → orders appear in Lab and Radiology worklists');

await call('POST', `/investigations/${oLab.id}/status`, { status: 'sample_collected' }, lab);
const r1 = await call('POST', `/investigations/${oLab.id}/result`, { result_values: { Hb: '13.1 g/dL', WBC: '7600' }, result_text: 'Within normal limits' }, lab);
assert(!r1.revisit, 'still waiting for x-ray');
const r2 = await call('POST', `/investigations/${oRad.id}/result`, { result_text: 'Reduced medial joint space, osteophytes – Grade IV OA' }, rad);
assert(r2.revisit, 'auto revisit');
q = await call('GET', `/queue?doctor_id=${drId}`, null, doc);
assert(q.find(x => x.encounter_id === reg.encounter.id)?.stage === 'revisit_waiting', 'revisit in queue');
step('All reports done → patient automatically back in queue as REVISIT');

await call('POST', '/queue/next', {}, doc);
const beds = await call('GET', '/beds', null, rec);
const bed = beds.find(b => b.status === 'free' && b.ward === 'Ortho General Ward');
const c2 = await call('POST', `/encounters/${reg.encounter.id}/consult`, {
  note: { diagnosis: 'Grade IV OA right knee', plan: 'TKR' }, decision: 'admit',
  admission: { bed_id: bed.bed_id, provisional_dx: 'OA knee – for TKR', attendant_name: 'Son', attendant_phone: '9876500002' },
  investigations: [cat.find(x => x.code === 'VIRAL').id, cat.find(x => x.code === 'ECG').id] }, doc);
const ipId = c2.admission.id;
step(`Revisit → ADMITTED (IP #${ipId}, bed ${bed.bed_no}) with pre-op investigations`);

await call('POST', `/bills/encounter/${ipId}/advance`, { amount: 50000, mode: 'card' }, rec);
const pc = await call('GET', `/catalog/procedures?dept_id=${ortho.id}`, null, doc);
const proc = await call('POST', `/encounters/${ipId}/procedures`, { catalog_id: pc.find(p => p.name.startsWith('Total Knee')).id,
  scheduled_at: new Date(Date.now() + 86400000).toISOString(), anaesthesia: 'Spinal' }, doc);
step('Advance ₹50,000 collected; Procedure registered (TKR package on IP bill)');

for (const o of (await call('GET', '/investigations/worklist', null, lab)).filter(o => o.uhid === patient.uhid))
  await call('POST', `/investigations/${o.id}/result`, { result_text: 'Non-reactive' }, lab);
for (const o of (await call('GET', '/investigations/worklist?category=ecg', null, rad)).filter(o => o.uhid === patient.uhid))
  await call('POST', `/investigations/${o.id}/result`, { result_text: 'Normal sinus rhythm' }, rad);
await call('PATCH', `/procedures/${proc.id}`, { status: 'pre_op' }, nurse);
await call('PATCH', `/procedures/${proc.id}`, { status: 'in_progress' }, doc);
await call('PATCH', `/procedures/${proc.id}`, { status: 'done', op_notes: 'Cemented TKR, medial parapatellar approach. Uneventful.', post_op_orders: 'IV antibiotics 48h, DVT prophylaxis, physio D1' }, doc);
await call('POST', `/encounters/${ipId}/notes`, { vitals: { bp: '130/80', pulse: 76, temp: 98.6 }, findings: 'POD1, drain 80 ml, comfortable' }, doc);
step('Pre-op INV reported → Pre-op → In theatre → Post-op notes → IP daily note');

const meds = await call('GET', '/medicines?q=Enox', null, doc);
await call('POST', `/encounters/${ipId}/prescriptions`, { items: [{ medicine_id: meds[0].id, dose: '40 mg', frequency: '0-0-1', duration_days: 5, route: 'SC', qty: 5 }] }, doc);
const pq = await call('GET', '/pharmacy/queue', null, pharm);
const rx = pq.find(x => x.uhid === patient.uhid);
await call('POST', `/pharmacy/prescriptions/${rx.id}/dispense`, { items: rx.items.map(i => ({ item_id: i.id, qty: i.qty })) }, pharm);
step('IP pharmacy dispensed (added to running IP bill, FEFO stock)');

const prev = await call('GET', `/encounters/${ipId}/discharge-preview`, null, rec);
const dis = await call('POST', `/encounters/${ipId}/discharge`, { type: 'home', summary: 'TKR right knee done. Stable. Walker mobilisation.', final_diagnosis: 'Primary OA right knee' }, doc);
assert(dis.encounter.stage === 'discharged', 'discharged');
await call('POST', `/bills/${dis.bill.id}/pay`, { amount: dis.bill.due, mode: 'upi' }, rec);
step(`Discharged home — final bill ₹${dis.bill.net}, advance ₹50,000, settled ₹${dis.bill.due} (preview was ₹${prev.total})`);

// OPD → pharmacy → home
const { patient: p2 } = await call('POST', '/patients', { full_name: 'Baby Sai', gender: 'M', age: 4, phone: '9876500003' }, rec);
const paed = depts.find(d => d.code === 'PAED');
const paedDoc = (await call('GET', '/public/doctors?dept=PAED'))[0];
const reg2 = await call('POST', '/opd/register', { patient_id: p2.id, dept_id: paed.id, doctor_id: paedDoc.id, payment: { mode: 'cash' } }, rec);
const docP = await login('9000000030');
await call('POST', '/queue/next', {}, docP);
const syr = (await call('GET', '/medicines?q=Paracetamol S', null, docP))[0];
await call('POST', `/encounters/${reg2.encounter.id}/consult`, { note: { diagnosis: 'Viral fever' }, decision: 'pharmacy',
  prescription: { items: [{ medicine_id: syr.id, dose: '5 ml', frequency: '1-1-1', duration_days: 3, qty: 1 }], advice: 'Fluids' } }, docP);
const rx2 = (await call('GET', '/pharmacy/queue', null, pharm)).find(x => x.uhid === p2.uhid);
const d2 = await call('POST', `/pharmacy/prescriptions/${rx2.id}/dispense`, { items: rx2.items.map(i => ({ item_id: i.id })), payment: { mode: 'cash' } }, pharm);
assert(d2.closed, 'visit closed after pharmacy');
step('Paeds OPD: consult → pharmacy → paid → visit closed (home)');

// Emergency
const er = await call('POST', '/emergency', { dept_id: ortho.id, doctor_id: drId, patient: { full_name: 'Unknown Male', gender: 'M', age: 35 },
  complaint: 'RTA – # femur', attendant_phone: '9876500009', bed_id: beds.find(b => b.ward === 'Emergency' && b.status === 'free').bed_id,
  advance: { amount: 10000, mode: 'cash' } }, rec);
assert(er.kind === 'IP' && er.is_emergency, 'emergency admitted');
const ref = await call('POST', `/encounters/${er.id}/discharge`, { type: 'referred', referred_to: 'NIMS Hyderabad – polytrauma', summary: 'Stabilised and referred' }, doc);
assert(ref.encounter.stage === 'referred', 'referred');
step('Emergency → straight to admission → referred to higher centre');

// History by ID
const hist = await call('GET', `/patients/${patient.uhid}/history`, null, doc);
assert(hist.encounters.length === 2 && hist.investigations.length >= 4 && hist.procedures.length === 1, 'history complete');
step(`History by UHID: ${hist.summary.visits} OP, ${hist.summary.admissions} IP, ${hist.investigations.length} tests, ${hist.notes.length} notes`);

// IVF couple, female only
const ivf = depts.find(d => d.code === 'IVF');
const { patient: wife, couple } = await call('POST', '/patients', { full_name: 'Sravani K', gender: 'F', age: 31, phone: '9876500004',
  couple: { married_years: 6, infertility_type: 'primary' } }, rec);
const ivfDoc = await login('9000000020');
const cyc = await call('POST', `/ivf/couples/${couple.id}/cycles`, { protocol: 'antagonist', lmp: '2026-12-10', status: 'stimulation' }, ivfDoc);
await call('POST', `/ivf/cycles/${cyc.id}/events`, { event_type: 'stim_scan', data: { right: [14, 12], left: [13], endometrium_mm: 8.2 } }, ivfDoc);
const emb = await login('9000000061');
await call('POST', `/ivf/cycles/${cyc.id}/embryos`, [{ day: 5, grade: '4AA', status: 'frozen', tank: 'T1', canister: 'C2', straw: 'S14' }, { day: 5, grade: '3BB', status: 'culturing' }], emb);
const cr = await call('GET', '/ivf/cryo', null, emb);
assert(cr.length >= 1, 'cryo inventory');
step(`IVF couple (wife only, ${wife.uhid}), cycle #${cyc.cycle_no}, scan event, embryos + cryo inventory`);

// Reminder + snooze
const rem = await call('POST', '/reminders', { title: 'LN2 tank top-up', message: 'Check level in T1 & T2', target_dept_id: ivf.id,
  recurrence: 'every_n_days', interval_days: 2, times_of_day: ['10:00'], sound: 'alarm', whatsapp: true }, ivfDoc);
assert(rem.next_fire_at, 'next fire computed');
const soon = await call('POST', '/reminders', { title: 'Smoke test alarm', recurrence: 'once',
  times_of_day: [new Date(Date.now() + 60000).toLocaleTimeString('en-GB', { timeZone: 'Asia/Kolkata', hour: '2-digit', minute: '2-digit' })] }, rec);
step(`Reminders: alternate-day IVF dept alarm (next ${new Date(rem.next_fire_at).toISOString()}), one-off #${soon.id}`);

// Patient portal via OTP
const otp = await call('POST', '/auth/patient/otp', { phone: '9876500001' });
const pv = await call('POST', '/auth/patient/verify', { phone: '9876500001', code: otp.devCode });
const ov = await call('GET', `/me/${pv.profiles[0].id}/overview`, null, pv.token);
assert(ov.reports.length >= 4 && ov.bills.length >= 3, 'portal data');
step(`Patient portal OTP login → ${ov.reports.length} reports, ${ov.bills.length} bills`);

const counts = await call('GET', '/dashboard/counts', null, admin);
step(`Live counts: OP today ${counts.op_today}, IP now ${counts.ip_current}, beds free ${counts.beds.free}/${counts.beds.total}`);
console.log('\nAll flow checks passed.');
