// Master data: departments, staff (one login per role), catalogues, 100 beds. `npm run db:seed`
// Demo password for every account: Shiva@123  — change after first login!
import bcrypt from 'bcryptjs';
import { pool } from '../src/core.js';

const q = (t, p) => pool.query(t, p);
const P = (rupees) => rupees * 100;
const pass = await bcrypt.hash('Shiva@123', 10);

const already = await q('SELECT count(*)::int AS n FROM departments');
if (already.rows[0].n) { console.log('Already seeded.'); process.exit(0); }

const depts = [
  ['ORTHO', 'Orthopaedics', 'ఎముకల వైద్యం', '#0EA5E9', P(500)],
  ['IVF',   'IVF & Fertility', 'ఐవీఎఫ్ & సంతాన సాఫల్యం', '#EC4899', P(700)],
  ['PAED',  'Paediatrics', 'పిల్లల వైద్యం', '#8B5CF6', P(400)],
];
const D = {};
const PREFIX = { ORTHO: 'OR', IVF: 'IV', PAED: 'PD' };
for (const d of depts) D[d[0]] = (await q('INSERT INTO departments(code,name,name_te,theme_color,consult_fee,id_prefix) VALUES ($1,$2,$3,$4,$5,$6) RETURNING id', [...d, PREFIX[d[0]] || d[0].slice(0, 2)])).rows[0].id;

const staff = [
  ['admin', null, 'Hospital Admin', '9000000001', 'admin@shivashankara.in', null, null, 'Administrator'],
  ['doctor', 'ORTHO', 'Dr. Shivashankar Rao', '9000000010', 'ortho1@shivashankara.in', 'MS (Ortho), FIJR', 'KMC-45120', 'Chief Orthopaedic Surgeon'],
  ['doctor', 'ORTHO', 'Dr. Kiran Kumar', '9000000011', 'ortho2@shivashankara.in', 'DNB (Ortho)', 'APMC-77881', 'Consultant – Arthroscopy & Sports'],
  ['doctor', 'IVF', 'Dr. Lakshmi Priya', '9000000020', 'ivf1@shivashankara.in', 'MS (OBG), FRM', 'APMC-66210', 'Chief Fertility Specialist'],
  ['doctor', 'IVF', 'Dr. Swathi Reddy', '9000000021', 'ivf2@shivashankara.in', 'DGO, DNB, Fellowship IVF', 'TSMC-33201', 'Consultant – Reproductive Medicine'],
  ['doctor', 'PAED', 'Dr. Ravi Teja', '9000000030', 'paed1@shivashankara.in', 'MD (Paed)', 'APMC-55102', 'Consultant Paediatrician'],
  ['receptionist', null, 'Anitha (Front Desk)', '9000000040', 'reception@shivashankara.in', null, null, 'Front Office'],
  ['receptionist', null, 'Suresh (Front Desk)', '9000000041', 'reception2@shivashankara.in', null, null, 'Front Office'],
  ['nurse', 'ORTHO', 'Sr. Mary (Ortho Ward)', '9000000050', 'nurse.ortho@shivashankara.in', 'BSc Nursing', null, 'Ward In-charge'],
  ['nurse', 'IVF', 'Sr. Padma (IVF)', '9000000051', 'nurse.ivf@shivashankara.in', 'GNM', null, 'IVF Coordinator'],
  ['nurse', 'PAED', 'Sr. Kavya (Paeds)', '9000000052', 'nurse.paed@shivashankara.in', 'BSc Nursing', null, 'Staff Nurse'],
  ['lab_tech', null, 'Ramesh (Lab)', '9000000060', 'lab@shivashankara.in', 'DMLT', null, 'Lab Technician'],
  ['lab_tech', 'IVF', 'Divya (Embryology)', '9000000061', 'embryo@shivashankara.in', 'MSc Clinical Embryology', null, 'Embryologist'],
  ['radiology_tech', null, 'Venkat (Radiology)', '9000000070', 'radiology@shivashankara.in', 'BSc MIT', null, 'Radiographer'],
  ['pharmacist', null, 'Prasad (Pharmacy)', '9000000080', 'pharmacy@shivashankara.in', 'B.Pharm', null, 'Pharmacist'],
  ['billing', null, 'Neelima (Accounts)', '9000000090', 'billing@shivashankara.in', 'B.Com', null, 'Billing Executive'],
];
// --sample: the demo set asked for — two doctors (Ortho + IVF) plus one login for every other role
const SAMPLE = process.argv.includes('--sample');
const keep = SAMPLE ? staff.filter((s) => s[0] !== 'doctor' || ['9000000010', '9000000020'].includes(s[3])) : [...staff];
staff.length = 0; staff.push(...keep);
for (const s of staff)
  await q(`INSERT INTO staff(role,dept_id,full_name,phone,email,password_hash,qualification,reg_no,designation) VALUES ($1,$2,$3,$4,$5,$6,$7,$8,$9)`,
    [s[0], s[1] ? D[s[1]] : null, s[2], s[3], s[4], pass, s[5], s[6], s[7]]);

const inv = [
  // lab
  ['lab', 'CBC', 'Complete Blood Count', 300, 'Hb 12–16 g/dL'], ['lab', 'ESR', 'ESR', 150, '0–20 mm/hr'], ['lab', 'CRP', 'C-Reactive Protein', 450, '< 6 mg/L'],
  ['lab', 'RBS', 'Random Blood Sugar', 100, '70–140 mg/dL'], ['lab', 'HBA1C', 'HbA1c', 500, '< 5.7 %'], ['lab', 'LFT', 'Liver Function Test', 700, null],
  ['lab', 'RFT', 'Renal Function Test', 650, 'Creat 0.6–1.2'], ['lab', 'ELEC', 'Serum Electrolytes', 500, null], ['lab', 'VITD', 'Vitamin D (25-OH)', 1200, '30–100 ng/mL'],
  ['lab', 'CALC', 'Serum Calcium', 250, '8.5–10.5 mg/dL'], ['lab', 'URIC', 'Uric Acid', 250, '3.5–7.2 mg/dL'], ['lab', 'RAF', 'RA Factor', 400, '< 14 IU/mL'],
  ['lab', 'PTINR', 'PT / INR', 450, 'INR 0.8–1.2'], ['lab', 'BGRP', 'Blood Group & Rh', 150, null], ['lab', 'VIRAL', 'HIV, HBsAg, HCV (screen)', 900, 'Non-reactive'],
  ['lab', 'TSH', 'TSH', 350, '0.4–4.0 mIU/L'], ['lab', 'AMH', 'Anti-Müllerian Hormone', 1800, '1.0–3.5 ng/mL'], ['lab', 'FSH', 'FSH', 600, null],
  ['lab', 'LH', 'LH', 600, null], ['lab', 'PRL', 'Prolactin', 600, '< 25 ng/mL'], ['lab', 'E2', 'Estradiol (E2)', 800, null],
  ['lab', 'BHCG', 'Beta hCG (quantitative)', 900, null], ['lab', 'SEMEN', 'Semen Analysis (WHO 2021)', 700, 'Conc ≥ 16 M/mL'], ['lab', 'URINE', 'Urine Routine', 150, null],
  // imaging
  ['usg', 'USG-ABD', 'USG Abdomen', 1000, null], ['usg', 'USG-TVS', 'USG Pelvis (TVS)', 1000, null], ['usg', 'USG-FOLL', 'Follicular Study (per scan)', 600, null],
  ['usg', 'USG-OBS', 'USG Obstetric (early pregnancy)', 1200, null], ['usg', 'USG-MSK', 'USG Musculoskeletal', 1200, null],
  ['xray', 'XR-KNEE', 'X-Ray Knee AP/Lat', 450, null], ['xray', 'XR-LSS', 'X-Ray LS Spine AP/Lat', 550, null], ['xray', 'XR-CHEST', 'X-Ray Chest PA', 350, null],
  ['xray', 'XR-HIP', 'X-Ray Pelvis with Both Hips', 500, null], ['xray', 'XR-SHLD', 'X-Ray Shoulder', 450, null], ['xray', 'HSG', 'Hysterosalpingography (HSG)', 3500, null],
  ['ct', 'CT-KNEE', 'CT Knee', 4500, null], ['ct', 'CT-SPINE', 'CT Lumbar Spine', 5000, null], ['ct', 'CT-BRAIN', 'CT Brain (plain)', 3000, null],
  ['mri', 'MRI-KNEE', 'MRI Knee', 6500, null], ['mri', 'MRI-LSS', 'MRI LS Spine', 7000, null], ['mri', 'MRI-SHLD', 'MRI Shoulder', 6500, null], ['mri', 'MRI-PELV', 'MRI Pelvis', 7500, null],
  ['ecg', 'ECG', 'ECG (12-lead)', 300, null],
];
for (const i of inv) await q('INSERT INTO investigation_catalog(category,code,name,price,ref_range,tat_hours) VALUES ($1,$2,$3,$4,$5,$6)',
  [i[0], i[1], i[2], P(i[3]), i[4], ['ct', 'mri'].includes(i[0]) ? 6 : i[0] === 'lab' ? 4 : 2]);

const procs = [
  ['ORTHO', 'Total Knee Replacement (unilateral)', 185000, 5, 'Implant, OT, 5 bed-days, physio'], ['ORTHO', 'Total Hip Replacement', 210000, 5, 'Implant, OT, 5 bed-days'],
  ['ORTHO', 'ACL Reconstruction (arthroscopic)', 95000, 2, 'Graft fixation, OT, 2 bed-days'], ['ORTHO', 'Fracture Fixation – ORIF', 65000, 3, 'Plate/screws, OT, 3 bed-days'],
  ['ORTHO', 'Knee Arthroscopy (diagnostic)', 40000, 1, null], ['ORTHO', 'Lumbar Discectomy', 120000, 4, null], ['ORTHO', 'Closed Reduction & POP', 8000, 0, null],
  ['IVF', 'IVF / ICSI Cycle (OPU + Culture + ET)', 165000, 1, 'Retrieval, ICSI, culture to D5, transfer'], ['IVF', 'Frozen Embryo Transfer (FET)', 45000, 0, null],
  ['IVF', 'IUI', 8000, 0, null], ['IVF', 'Diagnostic Hysteroscopy', 25000, 1, null], ['IVF', 'Diagnostic Laparoscopy', 45000, 1, null],
  ['IVF', 'Embryo Freezing (vitrification, 1 yr storage)', 25000, 0, null],
  ['PAED', 'Paediatric Admission Package (3 days)', 15000, 3, 'Bed, nursing, consultant visits'], ['PAED', 'Nebulisation & Observation (day care)', 2500, 0, null],
];
for (const p of procs) await q('INSERT INTO procedure_catalog(dept_id,name,package_price,package_days,includes) VALUES ($1,$2,$3,$4,$5)', [D[p[0]], p[1], P(p[2]), p[3], p[4]]);

const meds = [
  ['Paracetamol', 'Paracetamol', 'tab', '650 mg', 2], ['Aceclofenac + Paracetamol', 'Aceclofenac', 'tab', '100/325 mg', 6], ['Etoricoxib', 'Etoricoxib', 'tab', '90 mg', 14],
  ['Pantoprazole', 'Pantoprazole', 'tab', '40 mg', 8], ['Calcium + Vit D3', 'Calcium carbonate', 'tab', '500 mg/250 IU', 7], ['Cholecalciferol', 'Vitamin D3', 'cap', '60000 IU', 35],
  ['Amoxicillin + Clavulanate', 'Co-amoxiclav', 'tab', '625 mg', 22], ['Cefuroxime', 'Cefuroxime', 'tab', '500 mg', 30], ['Ceftriaxone', 'Ceftriaxone', 'inj', '1 g', 65],
  ['Tramadol', 'Tramadol', 'cap', '50 mg', 9], ['Diclofenac Gel', 'Diclofenac', 'oint', '30 g', 95], ['Thiocolchicoside', 'Thiocolchicoside', 'cap', '4 mg', 12],
  ['Enoxaparin', 'Enoxaparin', 'inj', '40 mg', 420], ['Ondansetron', 'Ondansetron', 'inj', '4 mg', 18], ['Folic Acid', 'Folic acid', 'tab', '5 mg', 2],
  ['Progesterone (micronised)', 'Progesterone', 'cap', '200 mg', 38], ['Letrozole', 'Letrozole', 'tab', '2.5 mg', 15], ['Recombinant FSH', 'Follitropin', 'inj', '75 IU', 1450],
  ['hMG', 'Menotropin', 'inj', '75 IU', 850], ['Cetrorelix', 'Cetrorelix', 'inj', '0.25 mg', 1900], ['hCG Trigger', 'Choriogonadotropin', 'inj', '5000 IU', 650],
  ['Estradiol Valerate', 'Estradiol', 'tab', '2 mg', 9], ['Paracetamol Syrup', 'Paracetamol', 'syp', '250 mg/5 ml', 45], ['Amoxicillin Syrup', 'Amoxicillin', 'syp', '125 mg/5 ml', 60],
  ['ORS', 'Oral rehydration salts', 'sachet', '21 g', 20], ['Salbutamol Respules', 'Salbutamol', 'neb', '2.5 mg', 12], ['Cetirizine Syrup', 'Cetirizine', 'syp', '5 mg/5 ml', 40],
];
const exp = new Date(Date.now() + 400 * 86400000).toISOString().slice(0, 10);
for (const m of meds) {
  const id = (await q('INSERT INTO medicines(name,generic_name,form,strength,unit_price,stock) VALUES ($1,$2,$3,$4,$5,500) RETURNING id', [m[0], m[1], m[2], m[3], P(m[4])])).rows[0].id;
  await q('INSERT INTO medicine_batches(medicine_id,batch_no,expiry,qty) VALUES ($1,$2,$3,500)', [id, `B${1000 + id}`, exp]);
}

// 100 beds
const wards = [
  ['Ortho General Ward', 'general', 'ORTHO', 1200, 30, 'OG'], ['IVF & Women\'s Ward', 'general', 'IVF', 1500, 20, 'IW'],
  ['Paediatric Ward', 'general', 'PAED', 1000, 15, 'PW'], ['Semi-Private', 'semi', null, 2500, 12, 'SP'],
  ['Private Suite', 'private', null, 4500, 10, 'PR'], ['ICU', 'icu', null, 8000, 8, 'ICU'], ['Emergency', 'er', null, 1500, 5, 'ER'],
];
for (const w of wards) {
  const id = (await q('INSERT INTO wards(name,ward_type,dept_id,daily_rate) VALUES ($1,$2,$3,$4) RETURNING id', [w[0], w[1], w[2] ? D[w[2]] : null, P(w[3])])).rows[0].id;
  for (let i = 1; i <= w[4]; i++) await q('INSERT INTO beds(ward_id,bed_no) VALUES ($1,$2)', [id, `${w[5]}-${String(i).padStart(2, '0')}`]);
}

console.log('Seeded: 3 departments, %d staff, %d investigations, %d procedures, %d medicines, 100 beds.', staff.length, inv.length, procs.length, meds.length);
console.log('All logins use password: Shiva@123');
await pool.end();
