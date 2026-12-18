// Reception: find or register patient → OPD token (with fee) or Emergency admission
import { useEffect, useState } from 'react';
import { Link, useSearchParams } from 'react-router-dom';
import NextVisit from '../components/NextVisit.jsx';
import { api, inr, ageOf, deptCls, fmtTime } from '../api.js';
import { Field, Modal, Empty, Seg, SearchBox, DeptTag, StageTag, Choice, useLoad, useAction, useSocket, Icon, Select, useLive, useArrivals, useConfirm } from '../components/ui.jsx';

const BLOOD = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];

export function PatientForm({ onClose, onSaved, initial = {}, defaultDept }) {
  const [depts] = useLoad(() => api.get('/admin/departments'));
  const [f, setF] = useState({ gender: 'F', preferred_lang: 'te', dept_id: defaultDept || '', ...initial });
  const [ivf, setIvf] = useState(false);
  const [partner, setPartner] = useState({});
  const [run, busy] = useAction();
  const [tried, setTried] = useState(false);
  const [nextId, setNextId] = useState(null);
  useEffect(() => { setNextId(null); if (f.dept_id) api.get(`/patients/next-id?dept_id=${f.dept_id}`).then((r) => setNextId(r.next)).catch(() => {}); }, [f.dept_id]);
  const set = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const active = (depts || []).filter((d) => d.is_active);
  const dept = active.find((d) => String(d.id) === String(f.dept_id));
  const ivfDept = active.find((d) => d.code === 'IVF');
  const toggleIvf = (on) => { setIvf(on); if (on && ivfDept) setF({ ...f, dept_id: ivfDept.id }); };
  const errs = {
    dept_id: !f.dept_id && 'Choose the department',
    full_name: !f.full_name?.trim() && 'Enter the patient’s name',
    phone: !/^\d{10}$/.test(f.phone || '') && (f.phone ? 'Mobile number must be 10 digits' : 'Enter the mobile number'),
    age: f.age && (Number(f.age) < 0 || Number(f.age) > 120) && 'Age must be between 0 and 120',
  };
  const bad = Object.values(errs).filter(Boolean);
  const err = (k) => (tried ? errs[k] || undefined : undefined);
  const save = async () => {
    setTried(true);
    if (bad.length) return;
    const body = { ...f };
    if (ivf) body.couple = { married_years: f.married_years, infertility_type: f.infertility_type, partner: partner.full_name ? { ...partner, gender: f.gender === 'F' ? 'M' : 'F' } : null };
    const r = await run(() => api.post('/patients', body), 'Patient registered');
    if (r) onSaved(r.patient, r.couple);
  };
  return (
    <Modal title="New patient" onClose={onClose} footer={<>
      <span className={`small grow ${tried && bad.length ? 'err-text' : 'muted'}`}>{tried && bad.length ? `Fill the ${bad.length} field${bad.length > 1 ? 's' : ''} marked in red` : dept ? <>Patient ID will be <b className="num pid-preview">{nextId || `${dept.id_prefix || dept.code.slice(0, 2)}…`}</b></> : <><i className="req">*</i> marks a required field</>}</span>
      <button className="btn" onClick={onClose}>Cancel</button>
      <button className="btn primary" disabled={busy} onClick={save}>{busy ? 'Registering…' : 'Register patient'}</button></>}>
      <div className="stack">
        <Field label="Department" required error={err('dept_id')}>
          <div className="dept-pick">{active.map((d) => (
            <button key={d.id} type="button" className={`${deptCls(d.code)} ${String(f.dept_id) === String(d.id) ? 'on' : ''}`}
              onClick={() => { setF({ ...f, dept_id: d.id }); if (d.code !== 'IVF') setIvf(false); }}>
              <i />{d.name}<small>IDs start {d.id_prefix || d.code.slice(0, 2)}…</small></button>))}</div>
        </Field>
        <Field label="Full name" required error={err('full_name')}><input className="input" value={f.full_name || ''} onChange={set('full_name')} autoFocus /></Field>
        <div className="grid-3">
          <Field label="Gender" required><Choice value={f.gender} onChange={(v) => setF({ ...f, gender: v })} options={[['F', 'Female'], ['M', 'Male'], ['O', 'Other']]} /></Field>
          <Field label="Age (years)" error={err('age')}><input className="input" type="number" min="0" max="120" value={f.age || ''} onChange={set('age')} /></Field>
          <Field label="or date of birth"><input className="input" type="date" value={f.dob || ''} onChange={set('dob')} /></Field>
        </div>
        <div className="grid-2">
          <Field label="Mobile (WhatsApp)" required error={err('phone')}><input className="input" inputMode="numeric" maxLength={10} value={f.phone || ''} onChange={(e) => setF({ ...f, phone: e.target.value.replace(/\D/g, '') })} placeholder="10 digits" /></Field>
          <Field label="Alternate mobile"><input className="input" inputMode="numeric" maxLength={10} value={f.alt_phone || ''} onChange={(e) => setF({ ...f, alt_phone: e.target.value.replace(/\D/g, '') })} /></Field>
        </div>
        <div className="grid-2">
          <Field label="Town / city"><input className="input" value={f.city || ''} onChange={set('city')} /></Field>
          <Field label="Messages in"><Choice value={f.preferred_lang} onChange={(v) => setF({ ...f, preferred_lang: v })} options={[['te', 'తెలుగు Telugu'], ['en', 'English']]} /></Field>
        </div>
        <Field label="Address"><input className="input" value={f.address || ''} onChange={set('address')} /></Field>
        <Field label="Blood group"><Choice cls="compact" value={f.blood_group || ''} onChange={(v) => setF({ ...f, blood_group: v })} options={[['', 'Unknown'], ...BLOOD.map((b) => [b, b])]} /></Field>
        <Field label="Known allergies"><input className="input" value={f.allergies || ''} onChange={set('allergies')} placeholder="None known" /></Field>
        <label className="check"><input type="checkbox" checked={ivf} onChange={(e) => toggleIvf(e.target.checked)} />Register as IVF couple</label>
        {ivf && (
          <div className="panel panel-b stack d-ivf" style={{ background: 'var(--blush-tint)', borderColor: 'transparent' }}>
            <p className="small">Partner details are optional — you can add them on a later visit. The partner gets an IV patient ID too.</p>
            <div className="grid-2">
              <Field label="Partner name"><input className="input" value={partner.full_name || ''} onChange={(e) => setPartner({ ...partner, full_name: e.target.value })} /></Field>
              <Field label="Partner age"><input className="input" type="number" value={partner.age || ''} onChange={(e) => setPartner({ ...partner, age: e.target.value })} /></Field>
            </div>
            <div className="grid-2">
              <Field label="Years married"><input className="input" type="number" value={f.married_years || ''} onChange={set('married_years')} /></Field>
              <Field label="Infertility"><Choice value={f.infertility_type || ''} onChange={(v) => setF({ ...f, infertility_type: v })} options={[['', 'Not known'], ['primary', 'Primary'], ['secondary', 'Secondary']]} /></Field>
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
        <p className="muted"><b className="num">{data.patient.uhid}</b> · {data.doctor}</p>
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
  const confirm = useConfirm();
  const [today, reloadToday] = useLoad(() => api.get('/opd/today'));
  useLive(reloadToday);
  const isNew = useArrivals(today, (t) => `${t.id}:${t.stage}`);
  useEffect(() => { if (patient?.reg_dept_id && !opd.dept_id) setOpd((o) => ({ ...o, dept_id: patient.reg_dept_id, doctor_id: '' })); }, [patient?.id]); // eslint-disable-line

  useEffect(() => {
    if (q.trim().length < 2) { setResults([]); return; }
    const t = setTimeout(() => api.get(`/patients?q=${encodeURIComponent(q.trim())}`).then(setResults).catch(() => {}), 220);
    return () => clearTimeout(t);
  }, [q]);

  const deptDocs = (doctors || []).filter((d) => d.is_active && String(d.dept_id) === String(opd.dept_id));
  const dept = depts?.find((d) => String(d.id) === String(opd.dept_id));
  const doc = deptDocs.find((d) => String(d.id) === String(opd.doctor_id));
  useEffect(() => { if (deptDocs.length === 1 && !opd.doctor_id) setOpd((o) => ({ ...o, doctor_id: deptDocs[0].id })); }, [opd.dept_id, deptDocs.length]); // eslint-disable-line
  const fee = doc?.consult_fee ?? dept?.consult_fee ?? 0;

  const registerOpd = async () => {
    const r = await run(() => api.post('/opd/register', { patient_id: patient.id, dept_id: opd.dept_id, doctor_id: opd.doctor_id, complaint: opd.complaint,
      appointment_id: params.get('appt') || undefined, payment: opd.pay === 'later' ? null : { mode: opd.pay, ref_no: opd.ref_no } }));
    if (r) {
      setSlip({ token: r.token, patient, doctor: doc?.full_name, fee: r.fee, paid: r.encounter.stage === 'waiting' && r.fee > 0, dept_code: dept?.code });
      setPatient(null); setQ(''); setOpd({ ...opd, complaint: '', ref_no: '' }); reloadToday();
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
        <div><h1>Front desk</h1><p>Find the patient by patient ID, mobile or name — or register them.</p></div>
        <Seg value={mode} onChange={(v) => { setMode(v); setQ(''); setResults([]); setPatient(null); }} options={[['opd', 'OPD registration'], ['er', 'Emergency']]} />
      </div>
      <div className="split">
        <section className="panel sticky-col">
          <div className="panel-b stack">
            <div className="who-pick">
              <button type="button" className="on" onClick={() => document.getElementById('pt-search')?.focus()}><Icon name="search" /><span><b>Existing patient</b><small>Search by ID, mobile or name</small></span></button>
              <button type="button" onClick={() => setShowNew(true)}><Icon name="plus" /><span><b>New patient</b><small>Register and get an ID</small></span></button>
            </div>
            <SearchBox id="pt-search" value={q} onChange={setQ} placeholder="Patient ID (e.g. OR0000023), mobile or name" autoFocus />
          </div>
          <div className="scroll-list">
            {results.map((p) => (
              <button key={p.id} className={`qrow as-btn ${patient?.id === p.id ? 'is-sel' : ''}`} onClick={() => setPatient(p)}>
                <div className="pid">{p.uhid.slice(0, 2)}</div>
                <div className="grow"><b>{p.full_name}</b><div className="small muted">{p.uhid} · {p.gender} {ageOf(p.dob) ?? ''} · {p.phone}</div></div>
              </button>))}
            {q.length >= 2 && !results.length && <Empty title="No match">Check the number, or register a new patient.</Empty>}
            {q.trim().length < 2 && <>
              <div className="list-h"><span>Today's tokens</span><b>{today?.length || 0}</b></div>
              {!today?.length ? <Empty title="No tokens yet today">Issued tokens are listed here in order.</Empty> :
                today.filter((t) => t.token_no).map((t) => (
                  <button key={t.id} className={`qrow as-btn ${deptCls(t.dept_code)} ${patient?.id === t.patient_id ? 'is-sel' : ''} ${isNew(t) ? 'is-new' : ''}`}
                    onClick={() => setPatient({ id: t.patient_id, uhid: t.uhid, full_name: t.full_name, gender: t.gender, dob: t.dob, phone: t.phone })}>
                    <div className="token">{t.token_no}</div>
                    <div className="grow"><b className="one-line">{t.full_name}</b><div className="small muted one-line">{t.uhid} · {fmtTime(t.opened_at)}</div></div>
                    <StageTag stage={t.stage} />
                  </button>))}
            </>}
          </div>
        </section>

        <section className="stack">
          {patient && (
            <div className="panel panel-b spread">
              <div><div className="row"><span className="pid-badge num">{patient.uhid}</span><h2>{patient.full_name}</h2></div><p className="muted">{patient.gender} {ageOf(patient.dob) ? `${ageOf(patient.dob)} y` : ''} · {patient.phone}{patient.city ? ` · ${patient.city}` : ''}</p>
                {patient.allergies && <span className="tag danger" style={{ marginTop: 6 }}>Allergy: {patient.allergies}</span>}</div>
              <Link className="btn sm" to={`/history/${patient.uhid}`}>History</Link>
            </div>
          )}
          {patient && <div className="panel panel-b"><NextVisit patientId={patient.id} deptId={opd.dept_id || patient.reg_dept_id} doctorId={opd.doctor_id || undefined} /></div>}

          {mode === 'opd' ? (
            <div className="panel">
              <div className="panel-h"><h2>OPD registration</h2>{fee > 0 && <span className="num" style={{ fontSize: 20 }}>{inr(fee)}</span>}</div>
              <div className="panel-b stack">
                {!patient && <p className="hint-box"><i className="req">*</i> Select a patient from the list, search above, or press “New patient”.</p>}
                <Field label="Department" required>
                  <div className="dept-pick">{depts?.filter((d) => d.is_active).map((d) => (
                    <button key={d.id} type="button" className={`${String(opd.dept_id) === String(d.id) ? 'on' : ''} ${deptCls(d.code)}`}
                      onClick={() => setOpd({ ...opd, dept_id: d.id, doctor_id: '' })}><i />{d.name}<small>{inr(d.consult_fee)} consultation</small></button>))}</div>
                </Field>
                {opd.dept_id && <Field label="Doctor" required>
                  <Choice value={opd.doctor_id} onChange={(v) => setOpd({ ...opd, doctor_id: v })} options={deptDocs.map((d) => [d.id, d.full_name])} />
                </Field>}
                <Field label="Reason for visit"><input className="input" value={opd.complaint} onChange={(e) => setOpd({ ...opd, complaint: e.target.value })} placeholder="e.g. knee pain for 2 months" /></Field>
                <Field label="Consultation fee" required>
                  <Choice value={opd.pay} onChange={(v) => setOpd({ ...opd, pay: v })} options={[['cash', 'Cash'], ['upi', 'UPI'], ['card', 'Card'], ['later', 'Collect later']]} />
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
                    <Field label="Gender" required><Select value={er.gender} onChange={(e) => setEr({ ...er, gender: e.target.value })}><option value="M">Male</option><option value="F">Female</option><option value="O">Other</option></Select></Field>
                    <Field label="Approx. age"><input className="input" type="number" value={er.age || ''} onChange={(e) => setEr({ ...er, age: e.target.value })} /></Field>
                  </div>
                ) : <label className="check"><input type="checkbox" checked={er.unknown} onChange={(e) => setEr({ ...er, unknown: e.target.checked })} />Different / unidentified patient</label>}
                <div className="grid-2">
                  <Field label="Department" required><Select value={er.dept_id || ''} onChange={(e) => setEr({ ...er, dept_id: e.target.value, doctor_id: '' })}><option value="">Choose…</option>{depts?.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}</Select></Field>
                  <Field label="Doctor on call"><Select value={er.doctor_id || ''} onChange={(e) => setEr({ ...er, doctor_id: e.target.value })}><option value="">Assign later</option>{(doctors || []).filter((d) => String(d.dept_id) === String(er.dept_id)).map((d) => <option key={d.id} value={d.id}>{d.full_name}</option>)}</Select></Field>
                </div>
                <Field label="What happened"><input className="input" value={er.complaint || ''} onChange={(e) => setEr({ ...er, complaint: e.target.value })} placeholder="e.g. road accident, suspected femur fracture" /></Field>
                <div className="grid-2">
                  <Field label="Bed"><Select value={er.bed_id || ''} onChange={(e) => setEr({ ...er, bed_id: e.target.value })}><option value="">Allocate later</option>
                    {freeBeds.sort((a, b) => (a.ward_type === 'er' ? -1 : 1) - (b.ward_type === 'er' ? -1 : 1)).map((b) => <option key={b.bed_id} value={b.bed_id}>{b.ward} – {b.bed_no}</option>)}</Select></Field>
                  <Field label="Provisional diagnosis"><input className="input" value={er.dx || ''} onChange={(e) => setEr({ ...er, dx: e.target.value })} /></Field>
                </div>
                <div className="grid-2">
                  <Field label="Attendant name"><input className="input" value={er.att_name || ''} onChange={(e) => setEr({ ...er, att_name: e.target.value })} /></Field>
                  <Field label="Attendant mobile"><input className="input" maxLength={10} value={er.att_phone || ''} onChange={(e) => setEr({ ...er, att_phone: e.target.value })} /></Field>
                </div>
                <div className="grid-2">
                  <Field label="Advance (₹, optional)"><input className="input" type="number" value={er.advance || ''} onChange={(e) => setEr({ ...er, advance: e.target.value })} /></Field>
                  <Field label="Paid by"><Select value={er.advance_mode} onChange={(e) => setEr({ ...er, advance_mode: e.target.value })}><option value="cash">Cash</option><option value="upi">UPI</option><option value="card">Card</option></Select></Field>
                </div>
                <button className="btn lg" style={{ background: 'var(--danger)', color: '#fff', borderColor: 'var(--danger)' }} disabled={!er.dept_id || busy} onClick={registerEr}>Admit as emergency</button>
              </div>
            </div>
          )}
        </section>
      </div>
      {showNew && <PatientForm defaultDept={opd.dept_id} initial={/^\d{10}$/.test(q) ? { phone: q } : q ? { full_name: q } : {}} onClose={() => setShowNew(false)}
        onSaved={(p, couple) => { setShowNew(false); setPatient(p); setResults([p]); if (p.reg_dept_id) setOpd((o) => ({ ...o, dept_id: p.reg_dept_id, doctor_id: '' }));
          confirm({ notice: true, icon: 'check', title: `Registered — patient ID ${p.uhid}`, body: `${p.full_name} is selected. Write this ID on the file${couple?.partner ? `; partner ${couple.partner.full_name} got ${couple.partner.uhid}` : ''}. Next: choose the doctor and issue the token.`, confirmText: 'OK' }); }} />}
      {slip && <TokenSlip data={slip} onClose={() => setSlip(null)} />}
    </div>
  );
}
