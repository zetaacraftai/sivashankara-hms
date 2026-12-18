// Builds the demo hospital: 2 doctors, 50 patients, a month of history and a busy "today".
// Everything goes through the real API (so every bill, stage and timeline is genuine),
// then history is moved back in time with SQL.
//   1) fresh DB:  node db/migrate.js && node db/seed.js --sample
//   2) API running on :4000
//   3) node scripts/sample-data.mjs
import { pool } from '../src/core.js';

const API = (process.env.API || 'http://localhost:4000') + '/api';
async function call(method, path, body, token) {
  const r = await fetch(API + path, { method, headers: { 'Content-Type': 'application/json', ...(token ? { Authorization: `Bearer ${token}` } : {}) },
    body: body ? JSON.stringify(body) : undefined });
  const d = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(`${method} ${path} → ${d.error}`);
  return d;
}
const login = async (l) => (await call('POST', '/auth/staff/login', { login: l, password: 'Shiva@123' })).token;
let seed = 7;
const rnd = () => ((seed = (seed * 16807) % 2147483647) / 2147483647);
const pick = (a) => a[Math.floor(rnd() * a.length)];
const mode = () => pick(['cash', 'upi', 'upi', 'card']);

const T = {
  rec: await login('9000000040'), ortho: await login('9000000010'), ivf: await login('9000000020'), lab: await login('9000000060'),
  emb: await login('9000000061'), rad: await login('9000000070'), pharm: await login('9000000080'), nurse: await login('9000000050'),
  nurseIvf: await login('9000000051'), admin: await login('9000000001'),
};
const depts = await call('GET', '/public/departments');
const D = Object.fromEntries(depts.map((d) => [d.code, d.id]));
const docs = await call('GET', '/public/doctors');
const DOC = { ORTHO: docs.find((d) => d.dept_code === 'ORTHO').id, IVF: docs.find((d) => d.dept_code === 'IVF').id };
const TOK = { ORTHO: T.ortho, IVF: T.ivf };
const cat = await call('GET', '/catalog/investigations', null, T.ortho);
const C = (code) => cat.find((c) => c.code === code).id;
const meds = await call('GET', '/medicines', null, T.ortho);
const M = (name) => meds.find((m) => m.name.startsWith(name)).id;

const RESULTS = {
  CBC: { v: { Hb: '12.8 g/dL', WBC: '7,400 /µL', Platelets: '2.6 L/µL' }, t: 'Within normal limits' },
  ESR: { v: { ESR: '28 mm/hr' }, t: 'Mildly raised' }, CRP: { v: { CRP: '9.2 mg/L' }, t: 'Raised' },
  VITD: { v: { '25-OH Vit D': '14.6 ng/mL' }, t: 'Deficient' }, RAF: { v: { 'RA factor': '8 IU/mL' }, t: 'Negative' },
  URIC: { v: { 'Uric acid': '6.1 mg/dL' }, t: 'Normal' }, RBS: { v: { RBS: '132 mg/dL' }, t: '' },
  VIRAL: { v: {}, t: 'HIV, HBsAg, HCV non-reactive' }, PTINR: { v: { INR: '1.02' }, t: 'Normal' }, ECG: { v: {}, t: 'Normal sinus rhythm, no ST-T changes' },
  AMH: { v: { AMH: '1.9 ng/mL' }, t: 'Adequate ovarian reserve' }, FSH: { v: { FSH: '6.8 mIU/mL' }, t: '' }, LH: { v: { LH: '5.1 mIU/mL' }, t: '' },
  TSH: { v: { TSH: '2.4 mIU/L' }, t: 'Euthyroid' }, PRL: { v: { Prolactin: '14 ng/mL' }, t: 'Normal' },
  SEMEN: { v: { Count: '38 M/mL', Motility: '46 %', Morphology: '5 %' }, t: 'Normozoospermia' },
  'USG-TVS': { v: {}, t: 'Uterus normal, AFC R 7 / L 6, endometrium 7 mm' }, 'USG-FOLL': { v: {}, t: 'Dominant follicle 18 mm right ovary' },
  'XR-KNEE': { v: {}, t: 'Reduced medial joint space, marginal osteophytes — Kellgren-Lawrence grade III' },
  'XR-LSS': { v: {}, t: 'Lumbar spondylosis, L4-L5 disc space narrowing' }, 'XR-SHLD': { v: {}, t: 'No fracture, mild AC joint arthrosis' },
  'XR-HIP': { v: {}, t: 'Undisplaced fracture neck of femur (left)' }, 'MRI-KNEE': { v: {}, t: 'Complete ACL tear with medial meniscus posterior horn tear' },
  'MRI-LSS': { v: {}, t: 'L4-L5 posterocentral disc protrusion indenting the thecal sac' },
};

// 50 patients
const PEOPLE = [
  ['Ramaiah Naidu', 'M', 64, 'Guntur'], ['Lakshmi Devi Koppula', 'F', 58, 'Vijayawada'], ['Srinivasa Rao Pothuri', 'M', 47, 'Tenali'], ['Venkata Ramana Chari', 'M', 69, 'Eluru'],
  ['Padmavathi Gudla', 'F', 52, 'Guntur'], ['Narasimha Murthy', 'M', 55, 'Ongole'], ['Kavitha Reddy', 'F', 31, 'Vijayawada'], ['Sravani Kandula', 'F', 29, 'Guntur'],
  ['Anusha Bommareddy', 'F', 34, 'Mangalagiri'], ['Divya Sree Tummala', 'F', 27, 'Vijayawada'], ['Harika Pinnamaneni', 'F', 33, 'Machilipatnam'], ['Satyanarayana Gupta', 'M', 61, 'Narasaraopet'],
  ['Manikanta Yadav', 'M', 24, 'Guntur'], ['Ravi Teja Allam', 'M', 28, 'Vijayawada'], ['Sai Kiran Vemuri', 'M', 19, 'Tenali'], ['Bhavani Shankar', 'M', 44, 'Guntur'],
  ['Sujatha Mandava', 'F', 49, 'Vijayawada'], ['Rajeswari Kolli', 'F', 66, 'Bapatla'], ['Prasad Babu Kakani', 'M', 51, 'Guntur'], ['Nagamani Peddireddy', 'F', 60, 'Chilakaluripet'],
  ['Mounika Chennupati', 'F', 30, 'Vijayawada'], ['Swapna Jasti', 'F', 36, 'Guntur'], ['Jyothi Lakkaraju', 'F', 32, 'Eluru'], ['Haritha Nallapaneni', 'F', 28, 'Vijayawada'],
  ['Krishna Mohan Ravuri', 'M', 57, 'Gudivada'], ['Chandrasekhar Reddy', 'M', 73, 'Guntur'], ['Vijaya Lakshmi Ponnam', 'F', 55, 'Tenali'], ['Suresh Babu Kanna', 'M', 39, 'Vijayawada'],
  ['Pavan Kalyan Gorantla', 'M', 22, 'Guntur'], ['Rama Devi Sunkara', 'F', 62, 'Ongole'], ['Ajay Kumar Vallabhaneni', 'M', 35, 'Vijayawada'], ['Madhavi Latha Uppalapati', 'F', 45, 'Guntur'],
  ['Gopala Krishna Kotha', 'M', 68, 'Repalle'], ['Saritha Achanta', 'F', 50, 'Vijayawada'], ['Naveen Chowdary', 'M', 26, 'Guntur'], ['Lalitha Kumari Bandi', 'F', 59, 'Tenali'],
  ['Sowmya Ganta', 'F', 29, 'Vijayawada'], ['Keerthi Mareddy', 'F', 35, 'Guntur'], ['Tulasi Ram Pendyala', 'M', 63, 'Vinukonda'], ['Anjaneyulu Bathula', 'M', 71, 'Guntur'],
  ['Hemalatha Velaga', 'F', 54, 'Vijayawada'], ['Bala Murali Krishna', 'M', 42, 'Eluru'], ['Shiva Parvathi Dasari', 'F', 48, 'Guntur'], ['Kiran Kumar Yarlagadda', 'M', 33, 'Vijayawada'],
  ['Durga Prasad Mutyala', 'M', 37, 'Tenali'], ['Revathi Komma', 'F', 30, 'Guntur'], ['Siva Nageswara Rao', 'M', 52, 'Narasaraopet'], ['Annapurna Vadlamudi', 'F', 67, 'Vijayawada'],
  ['Lokesh Varma', 'M', 21, 'Guntur'], ['Usha Rani Gutta', 'F', 46, 'Mangalagiri'],
];
// IVF male partners (registered with the couple, counted in the 50)
const PARTNERS = { 'Kavitha Reddy': ['Rajesh Reddy', 35], 'Sravani Kandula': ['Venu Kandula', 32], 'Anusha Bommareddy': ['Ravi Bommareddy', 38], 'Harika Pinnamaneni': ['Srikanth Pinnamaneni', 37] };
let phoneN = 9849010000;
const P = {};
let made = 0;
async function newPatient(name, opts = {}) {
  const [n, g, age, city] = PEOPLE.find((x) => x[0] === name);
  const phone = String(++phoneN);
  const body = { full_name: n, gender: g, age, phone, city, address: `${city}, Andhra Pradesh`, preferred_lang: rnd() < 0.75 ? 'te' : 'en',
    blood_group: pick(['O+', 'B+', 'A+', 'O+', 'AB+', 'B+', '']), allergies: rnd() < 0.1 ? pick(['Penicillin', 'Sulpha drugs', 'NSAIDs']) : '' };
  if (opts.couple) body.couple = { married_years: opts.couple.years, infertility_type: opts.couple.type, partner: opts.couple.partner ? { full_name: opts.couple.partner[0], age: opts.couple.partner[1] } : null };
  const r = await call('POST', '/patients', body, T.rec);
  made += 1 + (r.couple?.partner ? 1 : 0);
  return (P[name] = { ...r.patient, couple: r.couple });
}

async function register(p, dept, { pay = true, complaint } = {}) {
  const r = await call('POST', '/opd/register', { patient_id: p.id, dept_id: D[dept], doctor_id: DOC[dept], complaint, couple_id: p.couple?.id,
    payment: pay ? { mode: mode() } : null }, T.rec);
  return r.encounter.id;
}
async function consult(dept, encId, body) {
  await call('POST', `/encounters/${encId}/call`, {}, TOK[dept]);
  return call('POST', `/encounters/${encId}/consult`, body, TOK[dept]);
}
async function payDue(p) {
  for (const b of await call('GET', `/bills?patient_id=${p.id}&status=due`, null, T.rec)) if (b.kind !== 'IP' || b.status === 'final') await call('POST', `/bills/${b.id}/pay`, { mode: mode() }, T.rec);
}
async function reportAll(p, { leave = 0 } = {}) {
  const lab = (await call('GET', '/investigations/worklist?category=lab', null, T.lab)).filter((o) => o.uhid === p.uhid);
  const img = (await call('GET', '/investigations/worklist?category=usg,xray,ct,mri,ecg', null, T.rad)).filter((o) => o.uhid === p.uhid);
  const all = [...lab, ...img];
  for (const o of all.slice(0, all.length - leave)) {
    const res = RESULTS[o.code] || { v: {}, t: 'Reported' };
    const tok = o.category === 'lab' ? T.lab : T.rad;
    if (o.category === 'lab') await call('POST', `/investigations/${o.id}/status`, { status: 'sample_collected' }, tok);
    await call('POST', `/investigations/${o.id}/result`, { result_text: res.t || 'Reported', result_values: Object.keys(res.v).length ? res.v : undefined }, tok);
  }
  return all.slice(all.length - leave);
}
async function dispense(p, pay = true) {
  const rx = (await call('GET', '/pharmacy/queue', null, T.pharm)).filter((x) => x.uhid === p.uhid);
  for (const x of rx) await call('POST', `/pharmacy/prescriptions/${x.id}/dispense`, { items: x.items.map((i) => ({ item_id: i.id, qty: i.qty })), payment: pay ? { mode: mode() } : undefined }, T.pharm);
}
const rx = (items, advice, followDays) => ({ items: items.map(([name, dose, freq, days, ins]) => ({ medicine_id: M(name), drug_text: name, dose, frequency: freq, duration_days: days, instructions: ins || 'After food', qty: freq === 'SOS' ? 6 : Math.min(30, (freq.split('-').reduce((s, x) => s + Number(x || 0), 0) || 1) * days) })),
  advice, follow_up_on: followDays ? new Date(Date.now() + followDays * 86400000).toISOString().slice(0, 10) : undefined });

const ORTHO_RX = [['Aceclofenac', '1 tab', '1-0-1', 5], ['Pantoprazole', '1 tab', '1-0-0', 5, 'Before food'], ['Calcium', '1 tab', '0-1-0', 30]];
const IVF_RX = [['Folic Acid', '1 tab', '1-0-0', 30], ['Letrozole', '1 tab', '1-0-0', 5]];

// Move one patient's whole record back in time
async function backdate(pid, days) {
  const iv = `${days} days`;
  const encs = `(SELECT id FROM encounters WHERE patient_id=$1)`;
  const q = (sql) => pool.query(sql, [pid, iv]);
  await q(`UPDATE patients SET created_at=created_at-$2::interval WHERE id=$1`);
  await q(`UPDATE encounters SET visit_date=(visit_date-$2::interval)::date, opened_at=opened_at-$2::interval, closed_at=closed_at-$2::interval, queued_at=queued_at-$2::interval WHERE patient_id=$1`);
  await q(`UPDATE encounter_events SET at=at-$2::interval WHERE encounter_id IN ${encs}`);
  await q(`UPDATE clinical_notes SET created_at=created_at-$2::interval WHERE patient_id=$1`);
  await q(`UPDATE investigation_orders SET ordered_at=ordered_at-$2::interval, reported_at=reported_at-$2::interval WHERE patient_id=$1`);
  await q(`UPDATE prescriptions SET created_at=created_at-$2::interval, follow_up_on=(follow_up_on-$2::interval)::date WHERE patient_id=$1`);
  await q(`UPDATE bill_items SET created_at=created_at-$2::interval WHERE bill_id IN (SELECT id FROM bills WHERE patient_id=$1)`);
  await q(`UPDATE payments SET at=at-$2::interval WHERE bill_id IN (SELECT id FROM bills WHERE patient_id=$1)`);
  await q(`UPDATE bills SET created_at=created_at-$2::interval, finalized_at=finalized_at-$2::interval WHERE patient_id=$1`);
  await q(`UPDATE admissions SET admitted_at=admitted_at-$2::interval, discharged_at=discharged_at-$2::interval WHERE encounter_id IN ${encs}`);
  await q(`UPDATE bed_movements SET from_at=from_at-$2::interval, to_at=to_at-$2::interval WHERE encounter_id IN ${encs}`);
  await q(`UPDATE procedures SET scheduled_at=scheduled_at-$2::interval, started_at=started_at-$2::interval, ended_at=ended_at-$2::interval, created_at=created_at-$2::interval WHERE encounter_id IN ${encs}`);
  const cp = `(SELECT id FROM couples WHERE female_patient_id=$1 OR male_patient_id=$1)`;
  await q(`UPDATE couples SET created_at=created_at-$2::interval WHERE id IN ${cp}`);
  await q(`UPDATE ivf_cycles SET created_at=created_at-$2::interval, lmp=(lmp-$2::interval)::date, start_date=(start_date-$2::interval)::date WHERE couple_id IN ${cp}`);
  await q(`UPDATE ivf_cycle_events SET event_date=(event_date-$2::interval)::date, created_at=created_at-$2::interval WHERE cycle_id IN (SELECT id FROM ivf_cycles WHERE couple_id IN ${cp})`);
  await q(`UPDATE embryos SET frozen_on=(frozen_on-$2::interval)::date WHERE cycle_id IN (SELECT id FROM ivf_cycles WHERE couple_id IN ${cp})`);
  await q(`UPDATE audit_log SET at=at-$2::interval WHERE entity IN ('patient','encounter') AND entity_id IN (SELECT $1::bigint UNION SELECT id FROM encounters WHERE patient_id=$1)`);
}
// Lengthen a stay: admission starts `extra` days earlier (for a realistic bed-day bill)
async function lengthenStay(encId, extra) {
  await pool.query(`UPDATE admissions SET admitted_at=admitted_at-$2::interval WHERE encounter_id=$1`, [encId, `${extra} days`]);
  await pool.query(`UPDATE bed_movements SET from_at=from_at-$2::interval WHERE encounter_id=$1`, [encId, `${extra} days`]);
  await pool.query(`UPDATE encounter_events SET at=at-$2::interval WHERE encounter_id=$1 AND stage='admitted'`, [encId, `${extra} days`]);
}

const history = []; // [patient, daysAgo]
console.log('History…');

// A) OPD consult → home (8)
for (const [name, dept, comp, dx, ago] of [
  ['Padmavathi Gudla', 'ORTHO', 'Neck pain for 3 weeks', 'Cervical spondylosis', 26], ['Narasimha Murthy', 'ORTHO', 'Heel pain on waking', 'Plantar fasciitis', 24],
  ['Manikanta Yadav', 'ORTHO', 'Ankle twisted while playing', 'Grade I ankle sprain', 21],
  ['Sujatha Mandava', 'ORTHO', 'Shoulder pain lifting arm', 'Frozen shoulder (early)', 15], ['Divya Sree Tummala', 'IVF', 'Irregular periods, planning pregnancy', 'PCOS – lifestyle and ovulation induction plan', 12],
  ['Bhavani Shankar', 'ORTHO', 'Tennis elbow pain', 'Lateral epicondylitis', 9],
]) {
  const p = await newPatient(name);
  const e = await register(p, dept, { complaint: comp });
  await consult(dept, e, { note: { vitals: { bp: '124/80', pulse: 78 }, complaints: comp, diagnosis: dx, plan: 'Medicines and exercises' },
    prescription: rx(dept === 'IVF' ? IVF_RX.slice(0, 1) : ORTHO_RX.slice(0, 2), dept === 'IVF' ? 'Walk 30 min daily' : 'Hot fomentation, stretching'), decision: 'close' });
  history.push([p, ago]);
}

// B) OPD → tests → revisit → pharmacy → home (10)
for (const [name, dept, comp, tests, dx, ago] of [
  ['Lakshmi Devi Koppula', 'ORTHO', 'Both knees pain on climbing stairs', ['CBC', 'XR-KNEE', 'VITD'], 'Osteoarthritis both knees, Vit D deficiency', 27],
  ['Venkata Ramana Chari', 'ORTHO', 'Low back pain radiating to left leg', ['CBC', 'MRI-LSS'], 'L4-L5 disc prolapse – conservative', 25],
  ['Satyanarayana Gupta', 'ORTHO', 'Joint pains, morning stiffness', ['CBC', 'ESR', 'CRP', 'RAF', 'URIC'], 'Inflammatory arthritis – rule out RA', 22],
  ['Rajeswari Kolli', 'ORTHO', 'Back pain, height loss', ['XR-LSS', 'VITD', 'CBC'], 'Osteoporotic spine', 20],
  ['Prasad Babu Kakani', 'ORTHO', 'Shoulder pain at night', ['XR-SHLD', 'RBS'], 'Rotator cuff tendinitis', 17],
  ['Swapna Jasti', 'IVF', 'Unable to conceive 3 years', ['AMH', 'TSH', 'PRL', 'USG-TVS'], 'Primary infertility – evaluation complete, plan IUI', 16],
  ['Nagamani Peddireddy', 'ORTHO', 'Knee swelling', ['CBC', 'XR-KNEE', 'URIC'], 'Gouty arthritis knee', 13],
  ['Jyothi Lakkaraju', 'IVF', 'Secondary infertility 2 years', ['AMH', 'FSH', 'LH', 'USG-TVS'], 'Secondary infertility, tubal check advised', 11],
  ['Krishna Mohan Ravuri', 'ORTHO', 'Pain and clicking in knee after sports', ['MRI-KNEE'], 'ACL tear – planned for reconstruction later', 8],
  ['Vijaya Lakshmi Ponnam', 'ORTHO', 'Hand numbness at night', ['CBC', 'RBS'], 'Carpal tunnel syndrome', 4],
]) {
  const p = await newPatient(name);
  const e = await register(p, dept, { complaint: comp });
  await consult(dept, e, { note: { vitals: { bp: '130/84', pulse: 80 }, complaints: comp, findings: 'Examined', diagnosis: `${dx.split(' –')[0]}?` }, investigations: tests.map(C), decision: 'investigations' });
  await payDue(p); await reportAll(p);
  await consult(dept, e, { note: { diagnosis: dx, plan: 'Medicines, review in 2 weeks' }, prescription: rx(dept === 'IVF' ? IVF_RX : ORTHO_RX, 'Review with reports', 14), decision: 'pharmacy' });
  await dispense(p);
  history.push([p, ago]);
}

// C) Admitted, operated and discharged (3) — one referred
const admitted = [];
for (const [name, comp, tests, dx, procName, extraDays, ago, refer] of [
  ['Ramaiah Naidu', 'Right knee pain 2 years, unable to walk 200 m', ['CBC', 'XR-KNEE'], 'Primary OA right knee, grade IV', 'Total Knee Replacement', 4, 19, null],
  ['Chandrasekhar Reddy', 'Fall at home, unable to stand', ['XR-HIP', 'CBC'], 'Fracture neck of femur (left)', 'Total Hip Replacement', 5, 14, null],
  ['Anjaneyulu Bathula', 'Fall, hip pain, breathlessness', ['XR-HIP', 'ECG'], 'Fracture neck of femur with cardiac concerns', null, 1, 7, 'NIMS Hyderabad – cardiology clearance & surgery'],
]) {
  const p = await newPatient(name);
  const e = await register(p, 'ORTHO', { complaint: comp });
  await consult('ORTHO', e, { note: { complaints: comp, diagnosis: dx }, investigations: tests.map(C), decision: 'investigations' });
  await payDue(p); await reportAll(p);
  const beds = await call('GET', '/beds', null, T.rec);
  const bed = beds.find((b) => b.status === 'free' && b.ward === 'Ortho General Ward');
  const c2 = await consult('ORTHO', e, { note: { diagnosis: dx, plan: procName ? `Admit for ${procName}` : 'Admit, stabilise' }, decision: 'admit',
    admission: { bed_id: bed.bed_id, provisional_dx: dx, attendant_name: 'Son', attendant_phone: '98490' + String(10000 + made).slice(-5) },
    investigations: [C('VIRAL'), C('PTINR'), ...(procName ? [C('ECG')] : [])] });
  const ip = c2.admission.id;
  await call('POST', `/bills/encounter/${ip}/advance`, { amount: procName ? 50000 : 10000, mode: 'upi' }, T.rec);
  await reportAll(p);
  if (procName) {
    const pc = await call('GET', `/catalog/procedures?dept_id=${D.ORTHO}`, null, T.ortho);
    const pr = await call('POST', `/encounters/${ip}/procedures`, { catalog_id: pc.find((x) => x.name.startsWith(procName)).id, anaesthesia: 'Spinal', anaesthetist: 'Dr. M. Rao', scheduled_at: new Date().toISOString() }, T.ortho);
    await call('PATCH', `/procedures/${pr.id}`, { status: 'pre_op' }, T.nurse);
    await call('PATCH', `/procedures/${pr.id}`, { status: 'in_progress' }, T.ortho);
    await call('PATCH', `/procedures/${pr.id}`, { status: 'done', op_notes: `${procName} done under spinal anaesthesia. Uneventful.`, post_op_orders: 'IV antibiotics 48 h, DVT prophylaxis, physio from day 1' }, T.ortho);
    await call('POST', `/encounters/${ip}/notes`, { vitals: { bp: '128/78', pulse: 82, temp: 99.0 }, findings: 'POD1: comfortable, drain 90 ml, started physio', plan: 'Continue antibiotics' }, T.ortho);
    await call('POST', `/encounters/${ip}/notes`, { note_type: 'nursing', vitals: { bp: '122/76', pulse: 76, spo2: 98 }, findings: 'Wound dry, mobilised with walker' }, T.nurse);
    await call('POST', `/encounters/${ip}/prescriptions`, rx([['Enoxaparin', '40 mg', '0-0-1', 5, 'Subcutaneous'], ['Ceftriaxone', '1 g', '1-0-1', 3, 'Subcutaneous']]), T.ortho);
    await dispense(p, false);
  }
  await lengthenStay(ip, extraDays);
  const d = await call('POST', `/encounters/${ip}/discharge`, refer ? { type: 'referred', referred_to: refer, summary: 'Stabilised, referred with records' }
    : { type: 'home', final_diagnosis: dx, summary: `${procName} done. Walking with walker. Suture removal on day 14. Physio daily.` }, T.ortho);
  if (d.bill.due > 0) await call('POST', `/bills/${d.bill.id}/pay`, { amount: d.bill.due, mode: 'upi' }, T.rec);
  if (d.bill.due < 0) await call('POST', `/bills/${d.bill.id}/pay`, { amount: -d.bill.due, mode: 'cash', kind: 'refund' }, T.rec);
  await pool.query(`UPDATE beds SET status='free' WHERE status='cleaning'`);
  history.push([p, ago]);
}

// D) IVF couples with treatment cycles (4 couples = 8 people)
const ivfPlans = [
  ['Kavitha Reddy', 6, 'primary', 'antagonist', 'transfer', 'positive', 24],
  ['Sravani Kandula', 4, 'primary', 'antagonist', 'stimulation', null, 10],
  ['Anusha Bommareddy', 8, 'secondary', 'long agonist', 'beta_hcg', null, 20],
  ['Harika Pinnamaneni', 5, 'primary', 'FET', 'planned', null, 3],
];
for (const [name, years, type, protocol, status, outcome, ago] of ivfPlans) {
  const p = await newPatient(name, { couple: { years, type, partner: PARTNERS[name] } });
  const e = await register(p, 'IVF', { complaint: `Trying to conceive ${years} years` });
  await consult('IVF', e, { note: { complaints: `Infertility ${years} yrs`, diagnosis: `${type} infertility – evaluate` }, investigations: ['AMH', 'TSH', 'USG-TVS', 'SEMEN'].map(C), decision: 'investigations' });
  await payDue(p); await reportAll(p);
  await consult('IVF', e, { note: { diagnosis: `${type[0].toUpperCase() + type.slice(1)} infertility`, plan: `${protocol} protocol IVF` }, prescription: rx(IVF_RX.slice(0, 1)), decision: 'pharmacy' });
  await dispense(p);
  const cy = await call('POST', `/ivf/couples/${p.couple.id}/cycles`, { protocol, status: 'stimulation', lmp: new Date(Date.now() - 4 * 86400000).toISOString().slice(0, 10), start_date: new Date(Date.now() - 2 * 86400000).toISOString().slice(0, 10) }, T.ivf);
  await call('POST', `/ivf/cycles/${cy.id}/events`, { event_type: 'baseline_scan', data: { AFC: '13', endometrium_mm: '5' } }, T.ivf);
  if (status !== 'planned' && status !== 'stimulation') {
    await call('POST', `/ivf/cycles/${cy.id}/events`, { event_type: 'stim_scan', data: { right: '19, 17, 16, 14', left: '18, 15, 13', E2: '1850' } }, T.ivf);
    await call('POST', `/ivf/cycles/${cy.id}/events`, { event_type: 'opu', data: { eggs: '11', MII: '9' } }, T.ivf);
    await call('POST', `/ivf/cycles/${cy.id}/embryos`, [
      { day: 5, grade: '4AA', status: 'transferred' }, { day: 5, grade: '4AB', status: 'frozen', tank: 'T1', canister: 'C2', straw: `S${made}` },
      { day: 5, grade: '3BB', status: 'frozen', tank: 'T1', canister: 'C2', straw: `S${made + 1}` }, { day: 3, grade: '8c G2', status: 'discarded' }], T.emb);
    await call('POST', `/ivf/cycles/${cy.id}/events`, { event_type: 'transfer', data: { embryos: '1 × D5 4AA', endometrium_mm: '9.4' } }, T.ivf);
  } else {
    await call('POST', `/ivf/cycles/${cy.id}/events`, { event_type: 'stim_scan', data: { right: '12, 11, 10', left: '11, 10', E2: '420' } }, T.ivf);
  }
  if (status === 'planned') await pool.query(`UPDATE ivf_cycles SET status='planned', protocol='FET' WHERE id=$1`, [cy.id]);
  else await call('PATCH', `/ivf/cycles/${cy.id}`, outcome ? { status: 'completed', outcome } : { status }, T.ivf);
  history.push([p, ago]);
}

// E) Currently admitted, post-op (2)
for (const [name, comp, dx, procName, ago, done] of [
  ['Gopala Krishna Kotha', 'Severe left knee pain, deformity', 'Primary OA left knee', 'Total Knee Replacement', 3, true],
  ['Kiran Kumar Yarlagadda', 'Knee gave way playing cricket', 'ACL tear right knee', 'ACL Reconstruction', 1, false],
]) {
  const p = await newPatient(name);
  const e = await register(p, 'ORTHO', { complaint: comp });
  const beds = await call('GET', '/beds', null, T.rec);
  const bed = beds.find((b) => b.status === 'free' && b.ward === (done ? 'Ortho General Ward' : 'Semi-Private'));
  const c2 = await consult('ORTHO', e, { note: { complaints: comp, diagnosis: dx, plan: procName }, decision: 'admit',
    admission: { bed_id: bed.bed_id, provisional_dx: dx, attendant_name: 'Wife', attendant_phone: '98490' + String(20000 + made).slice(-5) },
    investigations: ['CBC', 'VIRAL', 'PTINR', 'ECG'].map(C) });
  const ip = c2.admission.id;
  await call('POST', `/bills/encounter/${ip}/advance`, { amount: 60000, mode: 'card' }, T.rec);
  await reportAll(p);
  const pc = await call('GET', `/catalog/procedures?dept_id=${D.ORTHO}`, null, T.ortho);
  const pr = await call('POST', `/encounters/${ip}/procedures`, { catalog_id: pc.find((x) => x.name.startsWith(procName)).id, anaesthesia: 'Spinal',
    scheduled_at: new Date(Date.now() + (done ? 0 : 1) * 86400000 + 3600000 * 2).toISOString() }, T.ortho);
  if (done) {
    for (const s of ['pre_op', 'in_progress']) await call('PATCH', `/procedures/${pr.id}`, { status: s }, s === 'pre_op' ? T.nurse : T.ortho);
    await call('PATCH', `/procedures/${pr.id}`, { status: 'done', op_notes: 'Cemented TKR, medial parapatellar approach. Tourniquet 70 min.', post_op_orders: 'IV antibiotics, enoxaparin, physio D1' }, T.ortho);
    await call('POST', `/encounters/${ip}/notes`, { vitals: { bp: '134/82', pulse: 84, temp: 99.2 }, findings: 'POD1: pain 4/10, drain 120 ml', plan: 'Remove drain tomorrow' }, T.ortho);
    await call('POST', `/encounters/${ip}/notes`, { note_type: 'nursing', vitals: { bp: '126/80', pulse: 78, spo2: 97 }, findings: 'Walked 10 m with walker' }, T.nurse);
    await call('POST', `/encounters/${ip}/prescriptions`, rx([['Enoxaparin', '40 mg', '0-0-1', 5, 'Subcutaneous'], ['Paracetamol', '1 tab', '1-1-1', 5]]), T.ortho);
    await dispense(p, false);
    await call('POST', `/encounters/${ip}/prescriptions`, rx([['Tramadol', '1 cap', 'SOS', 3]]), T.ortho);  // waiting at pharmacy
  } else {
    await call('POST', `/encounters/${ip}/notes`, { note_type: 'nursing', vitals: { bp: '118/74', pulse: 72 }, findings: 'NPO from midnight, consent signed' }, T.nurse);
  }
  history.push([p, ago]);
}

for (const [p, ago] of history) await backdate(p.id, ago);
await pool.query('DELETE FROM token_counters');
console.log('History patients:', made);

// ---------------- TODAY ----------------
console.log('Today…');
const today = {};
const at = async (name, dept, comp, opts) => { const p = await newPatient(name); return [p, await register(p, dept, { complaint: comp, ...opts })]; };

// closed home this morning (2)
for (const [n, comp, dx] of [['Suresh Babu Kanna', 'Low back pain after lifting', 'Mechanical low back pain'], ['Pavan Kalyan Gorantla', 'Finger injury', 'Finger sprain']]) {
  const [p, e] = await at(n, 'ORTHO', comp);
  await consult('ORTHO', e, { note: { complaints: comp, diagnosis: dx }, prescription: rx(ORTHO_RX.slice(0, 2), 'Rest 3 days'), decision: 'pharmacy' });
  await dispense(p);
}
// at pharmacy now (2)
for (const [n, dept, comp, dx] of [['Rama Devi Sunkara', 'ORTHO', 'Knee pain, review', 'OA knee – medical management'], ['Haritha Nallapaneni', 'IVF', 'PCOS follow-up', 'PCOS on ovulation induction']]) {
  const [, e] = await at(n, dept, comp);
  await consult(dept, e, { note: { complaints: comp, diagnosis: dx }, prescription: rx(dept === 'IVF' ? IVF_RX : ORTHO_RX, 'Review in 1 month', 30), decision: 'pharmacy' });
}
// revisit waiting – reports ready (2)
for (const [n, dept, comp, tests] of [['Ajay Kumar Vallabhaneni', 'ORTHO', 'Swollen knee after fall', ['CBC', 'XR-KNEE']], ['Keerthi Mareddy', 'IVF', 'Planning pregnancy, irregular cycles', ['TSH', 'PRL', 'USG-TVS']]]) {
  const [p, e] = await at(n, dept, comp);
  await consult(dept, e, { note: { complaints: comp }, investigations: tests.map(C), decision: 'investigations' });
  await payDue(p); await reportAll(p);
}
// at tests, paid (2) — one partly reported
for (const [n, dept, comp, tests, leave] of [['Madhavi Latha Uppalapati', 'ORTHO', 'Back pain with tingling', ['CBC', 'MRI-LSS'], 1], ['Sowmya Ganta', 'IVF', 'Infertility work-up', ['AMH', 'FSH', 'LH', 'USG-FOLL'], 4]]) {
  const [p, e] = await at(n, dept, comp);
  await consult(dept, e, { note: { complaints: comp }, investigations: tests.map(C), decision: 'investigations' });
  await payDue(p);
  const left = await reportAll(p, { leave });
  if (left[0]?.category === 'lab') await call('POST', `/investigations/${left[0].id}/status`, { status: 'sample_collected' }, T.lab);
}
// at tests, NOT yet paid (1) → shows in reception billing
{ const [, e] = await at('Siva Nageswara Rao', 'ORTHO', 'Hip pain on walking');
  await consult('ORTHO', e, { note: { complaints: 'Hip pain on walking' }, investigations: ['XR-HIP', 'CBC', 'ESR'].map(C), decision: 'investigations' }); }
// admitted today from OPD, procedure planned tomorrow (1)
{ const [p, e] = await at('Hemalatha Velaga', 'ORTHO', 'Wrist fracture after fall');
  const beds = await call('GET', '/beds', null, T.rec);
  const c2 = await consult('ORTHO', e, { note: { diagnosis: 'Distal radius fracture (right)', plan: 'ORIF' }, decision: 'admit',
    admission: { bed_id: beds.find((b) => b.status === 'free' && b.ward === 'Ortho General Ward').bed_id, provisional_dx: 'Distal radius fracture', attendant_name: 'Husband', attendant_phone: '9849088001' },
    investigations: ['CBC', 'VIRAL', 'PTINR'].map(C) });
  await call('POST', `/bills/encounter/${c2.admission.id}/advance`, { amount: 20000, mode: 'upi' }, T.rec);
  const pc = await call('GET', `/catalog/procedures?dept_id=${D.ORTHO}`, null, T.ortho);
  await call('POST', `/encounters/${c2.admission.id}/procedures`, { catalog_id: pc.find((x) => x.name.startsWith('Fracture Fixation')).id, anaesthesia: 'Regional block', scheduled_at: new Date(Date.now() + 86400000).toISOString() }, T.ortho);
  await reportAll(p, { leave: 1 }); }
// emergency (1)
{ const beds = await call('GET', '/beds', null, T.rec);
  await call('POST', '/emergency', { dept_id: D.ORTHO, doctor_id: DOC.ORTHO, patient: { full_name: 'Bala Murali Krishna', gender: 'M', age: 42, phone: '9849077001' },
    complaint: 'Road accident – suspected tibia fracture', provisional_dx: 'Closed fracture shaft of tibia (right)', attendant_name: 'Brother', attendant_phone: '9849077002',
    bed_id: beds.find((b) => b.status === 'free' && b.ward === 'Emergency').bed_id, advance: { amount: 10000, mode: 'cash' } }, T.rec);
  made++;
  const pid = (await pool.query(`SELECT id FROM patients WHERE full_name='Bala Murali Krishna'`)).rows[0].id;
  await pool.query(`UPDATE patients SET city='Eluru' WHERE id=$1`, [pid]);
  const er = (await pool.query(`SELECT id FROM encounters WHERE patient_id=$1`, [pid])).rows[0].id;
  await call('POST', `/encounters/${er}/investigations`, { items: ['XR-KNEE', 'CBC'].map(C) }, T.ortho);
  await call('POST', `/encounters/${er}/notes`, { note_type: 'nursing', vitals: { bp: '110/70', pulse: 104, spo2: 97 }, findings: 'Splint applied, IV line secured, analgesic given' }, T.nurse); }
// waiting in queue (6) — 3 Ortho, 3 IVF (one IVF couple)
for (const [n, dept, comp] of [['Tulasi Ram Pendyala', 'ORTHO', 'Knee pain both sides'], ['Lalitha Kumari Bandi', 'ORTHO', 'Shoulder stiffness'], ['Durga Prasad Mutyala', 'ORTHO', 'Back pain at work'],
  ['Revathi Komma', 'IVF', 'Trying to conceive 2 years'], ['Saritha Achanta', 'IVF', 'Heavy periods'], ['Usha Rani Gutta', 'IVF', 'Follow-up after IUI']]) {
  if (n === 'Revathi Komma') { const p = await newPatient(n, { couple: { years: 2, type: 'primary', partner: null } }); await register(p, dept, { complaint: comp }); }
  else await at(n, dept, comp);
}
// fee pending at reception (1)
await at('Naveen Chowdary', 'ORTHO', 'Ankle pain', { pay: false });
// with doctor now (2)
{ const [, e1] = await at('Annapurna Vadlamudi', 'ORTHO', 'Hip and knee pain, difficulty walking');
  await pool.query(`UPDATE encounters SET queued_at = queued_at - interval '2 hours' WHERE id=$1`, [e1]);
  await call('POST', `/encounters/${e1}/call`, {}, T.ortho);
  const [, e2] = await at('Shiva Parvathi Dasari', 'IVF', 'Recurrent pregnancy loss');
  await pool.query(`UPDATE encounters SET queued_at = queued_at - interval '2 hours' WHERE id=$1`, [e2]);
  await call('POST', `/encounters/${e2}/call`, {}, T.ivf); }
// Lokesh: registered patient only (portal user, no visit today)
await newPatient('Lokesh Varma');

// Spread today's visits over a normal OPD morning (08:30 onwards, every 12 minutes, in token order);
// each patient's whole record moves with their visit so bills, tests and notes stay consistent.
{
  const rows = (await pool.query(`SELECT patient_id, min(opened_at) AS t FROM encounters
    WHERE visit_date=(now() AT TIME ZONE 'Asia/Kolkata')::date GROUP BY patient_id ORDER BY min(id)`)).rows;
  const base = (await pool.query(`SELECT (date_trunc('day', now() AT TIME ZONE 'Asia/Kolkata') + interval '8 hours 30 minutes') AT TIME ZONE 'Asia/Kolkata' AS b`)).rows[0].b;
  for (const [i, r] of rows.entries()) {
    const target = new Date(base.getTime() + i * 12 * 60000);
    const mins = Math.round((new Date(r.t) - target) / 60000);   // positive = move earlier
    await backdate(r.patient_id, `${mins} minutes`);
  }
  await pool.query(`UPDATE encounters SET queued_at = opened_at + interval '75 minutes' WHERE stage='revisit_waiting'`);
  await pool.query(`UPDATE encounters SET queued_at = opened_at + interval '4 minutes' WHERE stage IN ('waiting','in_consult') AND visit_date=(now() AT TIME ZONE 'Asia/Kolkata')::date`);
}

// Website / portal appointments
const plus = (d) => new Date(Date.now() + d * 86400000 + 5.5 * 3600000).toISOString().slice(0, 10);
for (const [name, phone, dept, d, slot, reason] of [
  ['Ganesh Rao', '9701100001', 'ORTHO', 0, 'evening', 'Knee pain'], ['Pooja Sharma', '9701100002', 'IVF', 0, 'afternoon', 'Fertility consultation'],
  ['Kumari Devi', '9701100003', 'ORTHO', 1, 'morning', 'Back pain'], ['Ramya Krishna', '9701100004', 'IVF', 1, 'morning', 'IVF second opinion'],
  ['Sunil Kumar', '9701100005', 'ORTHO', 2, 'evening', 'Sports injury'], [P['Lokesh Varma'].full_name, P['Lokesh Varma'].phone, 'ORTHO', 1, 'morning', 'Shoulder dislocation follow-up'],
]) await call('POST', '/public/appointments', { name, phone, dept_code: dept, date: plus(d), slot, reason, doctor_id: DOC[dept] });

// Reminders
const iso = (h, m) => `${String(h).padStart(2, '0')}:${String(m).padStart(2, '0')}`;
await call('POST', '/reminders', { title: 'LN2 tank top-up', message: 'Check and top up liquid nitrogen in tanks T1 and T2', target_dept_id: D.IVF, recurrence: 'every_n_days', interval_days: 2, times_of_day: ['10:00'], sound: 'alarm', vibrate: true, whatsapp: true, priority: 2 }, T.ivf);
await call('POST', '/reminders', { title: 'Embryo culture check', message: 'Day-3 / Day-5 embryo assessment', target_dept_id: D.IVF, target_role: 'lab_tech', recurrence: 'cycle', cycle_on_days: 2, cycle_off_days: 1, times_of_day: ['09:30', '16:30'], sound: 'bell' }, T.ivf);
await call('POST', '/reminders', { title: 'Ortho ward round', message: 'Post-op patients first', target_dept_id: D.ORTHO, recurrence: 'daily', times_of_day: ['08:00', '18:00'], sound: 'chime' }, T.ortho);
await call('POST', '/reminders', { title: 'Cash counter closing', message: 'Tally cash, UPI and card', target_role: 'receptionist', recurrence: 'weekly', weekdays: 63, times_of_day: ['20:30'], sound: 'chime' }, T.admin);
// One-off alarm for the front desk (the demo boot moves it to 1 minute after you open the app)
await call('POST', '/reminders', { title: 'Call Ramaiah Naidu for suture removal', message: 'Day-14 review after knee replacement', recurrence: 'once', start_date: plus(1), times_of_day: ['11:00'], sound: 'alarm', priority: 2 }, T.rec);

await pool.query(`DELETE FROM demo_meta; INSERT INTO demo_meta VALUES ((now() AT TIME ZONE 'Asia/Kolkata')::date)`);
const n = (await pool.query('SELECT count(*)::int n FROM patients')).rows[0].n;
console.log(`Done: ${n} patients.`);
await pool.end();
