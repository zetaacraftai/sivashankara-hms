// Reception: find or register patient → OPD token (with fee) or Emergency admission
import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import { api, inr, ageOf, deptCls } from '../api.js';
import { Field, Modal, Empty, Seg, SearchBox, DeptTag, useLoad, useAction, Icon } from '../components/ui.jsx';

export function PatientForm({ onClose, onSaved, initial = {} }) {
  const [f, setF] = useState({ gender: 'F', preferred_lang: 'te', ...initial });
  const [ivf, setIvf] = useState(false);
  const [partner, setPartner] = useState({});
  const [run, busy] = useAction();
  const set = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const save = async () => {
    const body = { ...f };
    if (ivf) body.couple = { married_years: f.married_years, infertility_type: f.infertility_type, partner: partner.full_name ? { ...partner, gender: f.gender === 'F' ? 'M' : 'F' } : null };
    const r = await run(() => api.post('/patients', body), 'Patient registered');
    if (r) onSaved(r.patient, r.couple);
  };
  return (
    <Modal title="New patient" onClose={onClose} footer={<><button className="btn" onClick={onClose}>Cancel</button>
      <button className="btn primary" disabled={busy || !f.full_name || !f.phone} onClick={save}>Register patient</button></>}>
      <div className="stack">
        <Field label="Full name"><input className="input" value={f.full_name || ''} onChange={set('full_name')} autoFocus /></Field>
        <div className="grid-3">
          <Field label="Gender"><select className="input" value={f.gender} onChange={set('gender')}><option value="F">Female</option><option value="M">Male</option><option value="O">Other</option></select></Field>
          <Field label="Age (years)"><input className="input" type="number" min="0" max="120" value={f.age || ''} onChange={set('age')} /></Field>
          <Field label="or date of birth"><input className="input" type="date" value={f.dob || ''} onChange={set('dob')} /></Field>
        </div>
        <div className="grid-2">
          <Field label="Mobile (WhatsApp)"><input className="input" inputMode="numeric" maxLength={10} value={f.phone || ''} onChange={set('phone')} /></Field>
          <Field label="Alternate mobile"><input className="input" inputMode="numeric" maxLength={10} value={f.alt_phone || ''} onChange={set('alt_phone')} /></Field>
        </div>
        <div className="grid-2">
          <Field label="Town / city"><input className="input" value={f.city || ''} onChange={set('city')} /></Field>
          <Field label="Blood group"><select className="input" value={f.blood_group || ''} onChange={set('blood_group')}><option value="">Unknown</option>{['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'].map((b) => <option key={b}>{b}</option>)}</select></Field>
        </div>
        <Field label="Address"><input className="input" value={f.address || ''} onChange={set('address')} /></Field>
        <div className="grid-2">
          <Field label="Known allergies"><input className="input" value={f.allergies || ''} onChange={set('allergies')} placeholder="None known" /></Field>
          <Field label="Messages in"><select className="input" value={f.preferred_lang} onChange={set('preferred_lang')}><option value="te">Telugu</option><option value="en">English</option></select></Field>
        </div>
        <label className="check"><input type="checkbox" checked={ivf} onChange={(e) => setIvf(e.target.checked)} />Register as IVF couple</label>
        {ivf && (
          <div className="panel panel-b stack d-ivf" style={{ background: 'var(--blush-tint)', borderColor: 'transparent' }}>
            <p className="small">Partner details are optional — you can add them on a later visit.</p>
            <div className="grid-2">
              <Field label="Partner name"><input className="input" value={partner.full_name || ''} onChange={(e) => setPartner({ ...partner, full_name: e.target.value })} /></Field>
              <Field label="Partner age"><input className="input" type="number" value={partner.age || ''} onChange={(e) => setPartner({ ...partner, age: e.target.value })} /></Field>
            </div>
            <div className="grid-2">
              <Field label="Years married"><input className="input" type="number" value={f.married_years || ''} onChange={set('married_years')} /></Field>
              <Field label="Infertility"><select className="input" value={f.infertility_type || ''} onChange={set('infertility_type')}><option value="">—</option><option value="primary">Primary</option><option value="secondary">Secondary</option></select></Field>
            </div>
          </div>
        )}
      </div>
    </Modal>
  );
}

export function TokenSlip({ data, onClose }) {
  return (
    <Modal title="Token issued" onClose={onClose} footer={<><button className="btn" onClick={() => window.print()}>Print slip</button><button className="btn primary" onClick={onClose}>Next patient</button></>}>
      <div className={`stack ${deptCls(data.dept_code)}`} style={{ textAlign: 'center', justifyItems: 'center' }}>
        <div className="token big">{data.token}</div>
        <h2>{data.patient.full_name}</h2>
        <p className="muted">{data.patient.uhid} · {data.doctor}</p>
        <p>{data.paid ? `Consultation fee ${inr(data.fee)} received` : data.fee > 0 ? `Fee ${inr(data.fee)} pending — token joins the queue after payment` : 'Follow-up visit — no fee'}</p>
        <p className="small muted">The token and live queue position have been sent on WhatsApp.</p>
      </div>
    </Modal>
  );
}

export default function FrontDesk() {
  const [params] = useSearchParams();
  const [mode, setMode] = useState(params.get('mode') === 'er' ? 'er' : 'opd');
  const [q, setQ] = useState(params.get('phone') || '');
  const [results, setResults] = useState([]);
  const [patient, setPatient] = useState(null);
  const [showNew, setShowNew] = useState(false);
  const [slip, setSlip] = useState(null);
  const [depts] = useLoad(() => api.get('/admin/departments'));
  const [doctors] = useLoad(() => api.get('/admin/staff?role=doctor'));
  const [beds, reloadBeds] = useLoad(() => api.get('/beds'));
  const [opd, setOpd] = useState({ dept_id: params.get('dept') || '', doctor_id: params.get('doctor') || '', complaint: '', pay: 'cash' });
  const [er, setEr] = useState({ unknown: false, gender: 'M', advance_mode: 'cash' });
  const [run, busy] = useAction();

  useEffect(() => {
    if (q.trim().length < 2) { setResults([]); return; }
    const t = setTimeout(() => api.get(`/patients?q=${encodeURIComponent(q.trim())}`).then(setResults).catch(() => {}), 220);
    return () => clearTimeout(t);
  }, [q]);

  const deptDocs = (doctors || []).filter((d) => d.is_active && String(d.dept_id) === String(opd.dept_id));
  const dept = depts?.find((d) => String(d.id) === String(opd.dept_id));
  const doc = deptDocs.find((d) => String(d.id) === String(opd.doctor_id));
  const fee = doc?.consult_fee ?? dept?.consult_fee ?? 0;

  const registerOpd = async () => {
    const r = await run(() => api.post('/opd/register', { patient_id: patient.id, dept_id: opd.dept_id, doctor_id: opd.doctor_id, complaint: opd.complaint,
      appointment_id: params.get('appt') || undefined, payment: opd.pay === 'later' ? null : { mode: opd.pay, ref_no: opd.ref_no } }));
    if (r) {
      setSlip({ token: r.token, patient, doctor: doc?.full_name, fee: r.fee, paid: r.encounter.stage === 'waiting' && r.fee > 0, dept_code: dept?.code });
      setPatient(null); setQ(''); setOpd({ ...opd, complaint: '', ref_no: '' });
    }
  };
  const registerEr = async () => {
    const body = { dept_id: er.dept_id, doctor_id: er.doctor_id || undefined, bed_id: er.bed_id || undefined, complaint: er.complaint,
      provisional_dx: er.dx, attendant_name: er.att_name, attendant_phone: er.att_phone,
      advance: er.advance ? { amount: er.advance, mode: er.advance_mode } : undefined };
    if (er.unknown || !patient) body.patient = { full_name: er.name || 'Unknown', gender: er.gender, age: er.age, phone: er.att_phone };
    else body.patient_id = patient.id;
    const r = await run(() => api.post('/emergency', body), 'Emergency admission done — doctor alerted');
    if (r) { setEr({ unknown: false, gender: 'M', advance_mode: 'cash' }); setPatient(null); reloadBeds(); }
  };
  const freeBeds = (beds || []).filter((b) => b.status === 'free');

  return (
    <div>
      <div className="page-head">
        <div><h1>Front desk</h1><p>Find the patient by UHID, mobile or name — or register them.</p></div>
        <Seg value={mode} onChange={setMode} options={[['opd', 'OPD registration'], ['er', 'Emergency']]} />
      </div>
      <div className="split">
        <section className="panel sticky-col">
          <div className="panel-b stack">
            <SearchBox value={q} onChange={setQ} placeholder="UHID, mobile or name" autoFocus />
            <button className="btn" onClick={() => setShowNew(true)}><Icon name="plus" />New patient</button>
          </div>
          <div style={{ maxHeight: 460, overflow: 'auto' }}>
            {results.map((p) => (
              <button key={p.id} className="panel-b row" onClick={() => setPatient(p)}
                style={{ width: '100%', border: 0, borderTop: '1px solid var(--line-2)', background: patient?.id === p.id ? 'var(--accent-tint)' : '#fff', textAlign: 'left', cursor: 'pointer' }}>
                <div className="grow"><b>{p.full_name}</b><div className="small muted">{p.uhid} · {p.gender} {ageOf(p.dob) ?? ''} · {p.phone}</div></div>
              </button>))}
            {q.length >= 2 && !results.length && <Empty title="No match">Check the number, or register a new patient.</Empty>}
          </div>
        </section>

        <section className="stack">
          {patient && (
            <div className="panel panel-b spread">
              <div><h2>{patient.full_name}</h2><p className="muted">{patient.uhid} · {patient.gender} {ageOf(patient.dob) ? `${ageOf(patient.dob)} y` : ''} · {patient.phone}{patient.city ? ` · ${patient.city}` : ''}</p>
                {patient.allergies && <span className="tag danger" style={{ marginTop: 6 }}>Allergy: {patient.allergies}</span>}</div>
              <Link className="btn sm" to={`/history/${patient.uhid}`}>History</Link>
            </div>
          )}

          {mode === 'opd' ? (
            <div className="panel">
              <div className="panel-h"><h2>OPD registration</h2>{fee > 0 && <span className="num" style={{ fontSize: 20 }}>{inr(fee)}</span>}</div>
              <div className="panel-b stack">
                {!patient && <p className="muted">Select or register a patient first.</p>}
                <Field label="Department">
                  <div className="chip-pick">{depts?.filter((d) => d.is_active).map((d) => (
                    <button key={d.id} type="button" className={`${String(opd.dept_id) === String(d.id) ? 'on' : ''} ${deptCls(d.code)}`}
                      onClick={() => setOpd({ ...opd, dept_id: d.id, doctor_id: '' })}>{d.name}</button>))}</div>
                </Field>
                {opd.dept_id && <Field label="Doctor">
                  <div className="chip-pick">{deptDocs.map((d) => <button key={d.id} type="button" className={String(opd.doctor_id) === String(d.id) ? 'on' : ''} onClick={() => setOpd({ ...opd, doctor_id: d.id })}>{d.full_name}</button>)}</div>
                </Field>}
                <Field label="Reason for visit"><input className="input" value={opd.complaint} onChange={(e) => setOpd({ ...opd, complaint: e.target.value })} placeholder="e.g. knee pain for 2 months" /></Field>
                <Field label="Consultation fee">
                  <Seg value={opd.pay} onChange={(v) => setOpd({ ...opd, pay: v })} options={[['cash', 'Cash'], ['upi', 'UPI'], ['card', 'Card'], ['later', 'Collect later']]} />
                </Field>
                {['upi', 'card'].includes(opd.pay) && <Field label="Transaction reference"><input className="input" value={opd.ref_no || ''} onChange={(e) => setOpd({ ...opd, ref_no: e.target.value })} /></Field>}
                <p className="small muted">Follow-ups with the same doctor within the free-revisit window are charged ₹0 automatically.</p>
                <button className="btn primary lg" disabled={!patient || !opd.doctor_id || busy} onClick={registerOpd}>Issue token</button>
              </div>
            </div>
          ) : (
            <div className="panel" style={{ borderColor: 'var(--danger)' }}>
              <div className="panel-h"><h2 style={{ color: 'var(--danger)' }}>Emergency admission</h2><span className="small muted">Skips OPD — goes straight to a bed</span></div>
              <div className="panel-b stack">
                {(!patient || er.unknown) ? (
                  <div className="grid-3">
                    <Field label="Patient name (if known)"><input className="input" value={er.name || ''} onChange={(e) => setEr({ ...er, name: e.target.value })} /></Field>
                    <Field label="Gender"><select className="input" value={er.gender} onChange={(e) => setEr({ ...er, gender: e.target.value })}><option value="M">Male</option><option value="F">Female</option><option value="O">Other</option></select></Field>
                    <Field label="Approx. age"><input className="input" type="number" value={er.age || ''} onChange={(e) => setEr({ ...er, age: e.target.value })} /></Field>
                  </div>
                ) : <label className="check"><input type="checkbox" checked={er.unknown} onChange={(e) => setEr({ ...er, unknown: e.target.checked })} />Different / unidentified patient</label>}
                <div className="grid-2">
                  <Field label="Department"><select className="input" value={er.dept_id || ''} onChange={(e) => setEr({ ...er, dept_id: e.target.value, doctor_id: '' })}><option value="">Choose…</option>{depts?.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}</select></Field>
                  <Field label="Doctor on call"><select className="input" value={er.doctor_id || ''} onChange={(e) => setEr({ ...er, doctor_id: e.target.value })}><option value="">Assign later</option>{(doctors || []).filter((d) => String(d.dept_id) === String(er.dept_id)).map((d) => <option key={d.id} value={d.id}>{d.full_name}</option>)}</select></Field>
                </div>
                <Field label="What happened"><input className="input" value={er.complaint || ''} onChange={(e) => setEr({ ...er, complaint: e.target.value })} placeholder="e.g. road accident, suspected femur fracture" /></Field>
                <div className="grid-2">
                  <Field label="Bed"><select className="input" value={er.bed_id || ''} onChange={(e) => setEr({ ...er, bed_id: e.target.value })}><option value="">Allocate later</option>
                    {freeBeds.sort((a, b) => (a.ward_type === 'er' ? -1 : 1) - (b.ward_type === 'er' ? -1 : 1)).map((b) => <option key={b.bed_id} value={b.bed_id}>{b.ward} – {b.bed_no}</option>)}</select></Field>
                  <Field label="Provisional diagnosis"><input className="input" value={er.dx || ''} onChange={(e) => setEr({ ...er, dx: e.target.value })} /></Field>
                </div>
                <div className="grid-2">
                  <Field label="Attendant name"><input className="input" value={er.att_name || ''} onChange={(e) => setEr({ ...er, att_name: e.target.value })} /></Field>
                  <Field label="Attendant mobile"><input className="input" maxLength={10} value={er.att_phone || ''} onChange={(e) => setEr({ ...er, att_phone: e.target.value })} /></Field>
                </div>
                <div className="grid-2">
                  <Field label="Advance (₹, optional)"><input className="input" type="number" value={er.advance || ''} onChange={(e) => setEr({ ...er, advance: e.target.value })} /></Field>
                  <Field label="Paid by"><select className="input" value={er.advance_mode} onChange={(e) => setEr({ ...er, advance_mode: e.target.value })}><option value="cash">Cash</option><option value="upi">UPI</option><option value="card">Card</option></select></Field>
                </div>
                <button className="btn lg" style={{ background: 'var(--danger)', color: '#fff', borderColor: 'var(--danger)' }} disabled={!er.dept_id || busy} onClick={registerEr}>Admit as emergency</button>
              </div>
            </div>
          )}
        </section>
      </div>
      {showNew && <PatientForm initial={/^\d{10}$/.test(q) ? { phone: q } : { full_name: q }} onClose={() => setShowNew(false)} onSaved={(p) => { setShowNew(false); setPatient(p); setResults([p]); }} />}
      {slip && <TokenSlip data={slip} onClose={() => setSlip(null)} />}
    </div>
  );
}
