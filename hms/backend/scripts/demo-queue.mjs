// Puts a few patients into today's queues so the dashboards have something to show.
const API = (process.argv[2] || 'http://localhost:4000') + '/api';
const call = async (m, p, b, t) => { const r = await fetch(API + p, { method: m, headers: { 'Content-Type': 'application/json', ...(t ? { Authorization: `Bearer ${t}` } : {}) }, body: b ? JSON.stringify(b) : undefined }); const d = await r.json(); if (!r.ok) throw new Error(p + ' ' + d.error); return d; };
const rec = (await call('POST', '/auth/staff/login', { login: '9000000040', password: 'Shiva@123' })).token;
const docs = await call('GET', '/public/doctors');
const people = [['Lakshmi Devi', 'F', 54, 'ORTHO', 'Lower back pain'], ['Srinivas Rao', 'M', 41, 'ORTHO', 'Shoulder stiffness'], ['Kavitha M', 'F', 29, 'IVF', 'Trying to conceive 4 yrs'],
  ['Anusha & Ravi', 'F', 33, 'IVF', 'Follicular study'], ['Venkatesh P', 'M', 67, 'ORTHO', 'Hip pain after fall'], ['Baby Harini', 'F', 3, 'PAED', 'Fever and cough'], ['Divya S', 'F', 27, 'IVF', 'PCOS follow-up']];
let i = 0;
for (const [n, g, a, d, c] of people) {
  const { patient } = await call('POST', '/patients', { full_name: n, gender: g, age: a, phone: `98480${String(10000 + i++).slice(-5)}`, city: 'Vijayawada' }, rec);
  const doc = docs.filter((x) => x.dept_code === d)[i % docs.filter((x) => x.dept_code === d).length];
  const dept = (await call('GET', '/public/departments')).find((x) => x.code === d);
  await call('POST', '/opd/register', { patient_id: patient.id, dept_id: dept.id, doctor_id: doc.id, complaint: c, payment: i === 3 ? null : { mode: i % 2 ? 'upi' : 'cash' } }, rec);
}
console.log('demo queue ready');
