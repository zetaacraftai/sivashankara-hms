// Printable prescription: hospital header, full patient details, vitals & diagnosis, medicines, advice, tests.
import { useEffect, useState } from 'react';
import { createPortal } from 'react-dom';
import { api, ageOf, fmtDate, fmtDT, deptCls } from '../api.js';
import { Modal, Icon, Cross, useToast } from './ui.jsx';

const ADDRESS = import.meta.env.VITE_HOSPITAL_ADDRESS || '';
const PHONE = import.meta.env.VITE_HOSPITAL_PHONE || '';
const genderOf = (g) => (g === 'F' ? 'Female' : g === 'M' ? 'Male' : 'Other');

export function RxSheet({ rx }) {
  const v = rx.note?.vitals || {};
  const vit = Object.entries(v).filter(([, x]) => x !== '' && x != null);
  return (
    <article className={`rx-sheet ${deptCls(rx.dept_code)}`}>
      <header className="rx-head">
        <div className="rx-brand"><div className="brand-mark"><Cross /></div>
          <div><b>{rx.hospital || 'Shivashankara Hospital'}</b><span>Orthopaedics · IVF &amp; Fertility · Paediatrics</span>
            {(ADDRESS || PHONE) && <span>{[ADDRESS, PHONE].filter(Boolean).join('  |  ')}</span>}</div></div>
        <div className="rx-doc"><b>{rx.doctor}</b>{rx.qualification && <span>{rx.qualification}</span>}
          <span>{rx.designation || rx.dept}</span>{rx.reg_no && <span>Reg. no. {rx.reg_no}</span>}</div>
      </header>

      <section className="rx-patient">
        <div><span>Patient</span><b>{rx.full_name}</b></div>
        <div><span>Patient ID</span><b>{rx.uhid}</b></div>
        <div><span>Age / Sex</span><b>{ageOf(rx.dob) ?? '—'} y / {genderOf(rx.gender)}</b></div>
        <div><span>Mobile</span><b>{rx.phone}</b></div>
        <div><span>Date</span><b>{fmtDT(rx.created_at)}</b></div>
        <div><span>{rx.kind === 'IP' ? 'Ward / bed' : 'Token'}</span><b>{rx.kind === 'IP' ? `${rx.ward || ''} ${rx.bed_no || ''}`.trim() || 'IP' : rx.token_no || '—'}</b></div>
        <div><span>Department</span><b>{rx.dept}</b></div>
        {rx.city && <div><span>Town</span><b>{rx.city}</b></div>}
      </section>
      {rx.allergies && <p className="rx-allergy">Allergy: {rx.allergies}</p>}

      {(vit.length > 0 || rx.note?.complaints || rx.note?.diagnosis || rx.chief_complaint) && (
        <section className="rx-clin">
          {vit.length > 0 && <p><b>Vitals:</b> {vit.map(([k, x]) => `${k.toUpperCase()} ${x}`).join('   ·   ')}</p>}
          {(rx.note?.complaints || rx.chief_complaint) && <p><b>Complaints:</b> {rx.note?.complaints || rx.chief_complaint}</p>}
          {rx.note?.findings && <p><b>Findings:</b> {rx.note.findings}</p>}
          {rx.note?.diagnosis && <p><b>Diagnosis:</b> {rx.note.diagnosis}</p>}
        </section>)}

      <section className="rx-meds">
        <div className="rx-symbol">℞</div>
        <table>
          <thead><tr><th>#</th><th>Medicine</th><th>Dose / when</th><th>Days</th><th>Qty</th></tr></thead>
          <tbody>{(rx.items || []).map((i, k) => (
            <tr key={i.id || k}><td>{k + 1}</td><td><b>{i.drug_text || i.drug}</b>{i.dose && <div className="muted">{i.dose}</div>}</td>
              <td>{i.frequency || '—'}{i.instructions ? ` · ${i.instructions}` : ''}</td><td>{i.duration_days || i.days || '—'}</td><td>{i.qty || '—'}</td></tr>))}</tbody>
        </table>
      </section>

      {(rx.advice || rx.follow_up_on || rx.orders?.length > 0) && (
        <section className="rx-foot">
          {rx.orders?.length > 0 && <p><b>Investigations:</b> {rx.orders.map((o) => o.name).join(', ')}</p>}
          {rx.advice && <p><b>Advice:</b> {rx.advice}</p>}
          {rx.follow_up_on && <p><b>Review on:</b> {fmtDate(rx.follow_up_on)}</p>}
        </section>)}

      <footer className="rx-sign">
        <span>Show this prescription at the pharmacy. Medicines will be given as written.</span>
        <div><div className="rx-line" />{rx.doctor}</div>
      </footer>
    </article>
  );
}

/** Preview + print one prescription. Pass `id` (loads it) or a ready `rx`. */
export function RxPrintModal({ id, rx: given, onClose }) {
  const [rx, setRx] = useState(given || null);
  const toast = useToast();
  useEffect(() => { if (!given && id) api.get(`/prescriptions/${id}`).then(setRx).catch((e) => { toast(e.message, 'error'); onClose(); }); }, [id]); // eslint-disable-line
  useEffect(() => {
    document.body.classList.add('print-sheet-on');
    return () => document.body.classList.remove('print-sheet-on');
  }, []);
  return (
    <>
      <Modal wide title="Prescription" onClose={onClose}
        footer={<><button className="btn" onClick={onClose}>Close</button><button className="btn primary" disabled={!rx} onClick={() => window.print()}><Icon name="print" />Print prescription</button></>}>
        {rx ? <div className="rx-preview"><RxSheet rx={rx} /></div> : <p className="muted">Loading…</p>}
      </Modal>
      {rx && createPortal(<div className="print-sheet"><RxSheet rx={rx} /></div>, document.body)}
    </>
  );
}
