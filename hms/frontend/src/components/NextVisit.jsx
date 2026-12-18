// "Next visit" date: books a follow-up appointment and sends the patient a WhatsApp message now,
// plus a reminder the day before. Used by reception (Today's OPD, front desk) and doctors.
import { useState } from 'react';
import { api, today } from '../api.js';
import { Icon, useAction } from './ui.jsx';

const plus = (n) => { const d = new Date(`${today()}T12:00:00`); d.setDate(d.getDate() + n); return d.toISOString().slice(0, 10); };

export default function NextVisit({ patientId, encounterId, deptId, doctorId, compact, onBooked }) {
  const [date, setDate] = useState('');
  const [done, setDone] = useState(null);
  const [run, busy] = useAction();
  const book = async () => {
    const r = await run(() => api.post('/follow-ups', { patient_id: patientId, encounter_id: encounterId, dept_id: deptId, doctor_id: doctorId, date }),
      `Next visit booked for ${new Date(`${date}T12:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })} — WhatsApp sent to the patient`);
    if (r) { setDone(r); onBooked?.(r); }
  };
  return (
    <div className={`next-visit ${compact ? 'compact' : ''}`} onClick={(e) => e.stopPropagation()}>
      <span className="nv-l"><Icon name="cal" />Next visit</span>
      <div className="chip-pick">{[[7, '1 week'], [14, '2 weeks'], [30, '1 month']].map(([n, l]) => <button key={n} type="button" className={date === plus(n) ? 'on' : ''} onClick={() => setDate(plus(n))}>{l}</button>)}</div>
      <input className="input" type="date" min={today()} value={date} onChange={(e) => setDate(e.target.value)} aria-label="Next visit date" />
      <button type="button" className="btn sm primary" disabled={!date || busy} onClick={book}>Book &amp; WhatsApp</button>
      {done && <span className="small ok-text">Booked {new Date(`${String(done.appt_date).slice(0, 10)}T12:00:00`).toLocaleDateString('en-IN', { day: 'numeric', month: 'short' })} · reminder goes the day before</span>}
    </div>
  );
}
