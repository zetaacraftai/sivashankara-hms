// Doctor's desk: live queue on the left, consultation on the right.
import { useEffect, useState } from 'react';
import { api, ageOf, fmtTime, deptCls } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useAction, Journey, Empty, Field, Modal, Seg, StageTag, Icon } from '../components/ui.jsx';
import { Vitals, InvestigationPicker, RxEditor, Results } from '../components/Clinical.jsx';
import PatientHistory from '../components/PatientHistory.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

const emptyNote = () => ({ vitals: {}, complaints: '', findings: '', diagnosis: '', plan: '' });

function AdmitModal({ dept, onClose, onConfirm }) {
  const [beds] = useLoad(() => api.get('/beds'));
  const [a, setA] = useState({});
  const free = (beds || []).filter((b) => b.status === 'free');
  return (
    <Modal title="Admit patient" onClose={onClose} footer={<><button className="btn" onClick={onClose}>Back</button><button className="btn primary" onClick={() => onConfirm(a)}>Admit</button></>}>
      <div className="stack">
        <Field label="Bed"><select className="input" value={a.bed_id || ''} onChange={(e) => setA({ ...a, bed_id: e.target.value })}>
          <option value="">Nursing will allocate</option>
          {free.map((b) => <option key={b.bed_id} value={b.bed_id}>{b.ward} – {b.bed_no}</option>)}</select></Field>
        <Field label="Provisional diagnosis"><input className="input" value={a.provisional_dx || ''} onChange={(e) => setA({ ...a, provisional_dx: e.target.value })} /></Field>
        <div className="grid-2">
          <Field label="Attendant name"><input className="input" value={a.attendant_name || ''} onChange={(e) => setA({ ...a, attendant_name: e.target.value })} /></Field>
          <Field label="Attendant mobile"><input className="input" value={a.attendant_phone || ''} onChange={(e) => setA({ ...a, attendant_phone: e.target.value })} /></Field>
        </div>
        <p className="small muted">Tests selected on the consultation screen will be ordered as pre-op investigations on the admission.</p>
      </div>
    </Modal>
  );
}

export default function DoctorQueue() {
  const { user } = useAuth();
  const [queue, reload] = useLoad(() => api.get(`/queue?doctor_id=${user.id}`));
  const [enc, setEnc] = useState(null);
  const [hist, setHist] = useState(null);
  const [tab, setTab] = useState('consult');
  const [note, setNote] = useState(emptyNote());
  const [tests, setTests] = useState([]);
  const [rx, setRx] = useState({ items: [] });
  const [admit, setAdmit] = useState(false);
  const [run, busy] = useAction();

  useSocket('queue:update', (d) => {
    if (d.doctorId !== user.id) return;
    if ((d.rows || []).length > (queue || []).length) playSound('chime');
    reload();
  });
  const current = (queue || []).find((r) => ['in_consult', 'in_revisit'].includes(r.stage));
  const waiting = (queue || []).filter((r) => r !== current);

  useEffect(() => {
    if (!current) { setEnc(null); setHist(null); return; }
    if (enc?.id === current.encounter_id) return;
    api.get(`/encounters/${current.encounter_id}`).then((e) => {
      setEnc(e); setNote(emptyNote()); setTests([]); setRx({ items: [] }); setTab('consult');
      api.get(`/patients/${e.uhid}/history`).then(setHist).catch(() => {});
    });
  }, [current?.encounter_id]); // eslint-disable-line

  const callNext = () => run(() => api.post('/queue/next')).then((r) => { if (r?.empty) alert('No one is waiting.'); reload(); });
  const callThis = (id) => run(() => api.post(`/encounters/${id}/call`)).then(reload);
  const finish = async (decision, admission) => {
    const body = { note, decision, investigations: tests, prescription: rx.items.length ? rx : undefined, admission };
    const r = await run(() => api.post(`/encounters/${enc.id}/consult`, body),
      { investigations: 'Sent for tests — you will be alerted when reports are ready', pharmacy: 'Sent to pharmacy', close: 'Visit completed', admit: 'Patient admitted' }[decision]);
    if (r) { setAdmit(false); setEnc(null); reload(); }
  };
  const isRevisit = enc?.stage === 'in_revisit';

  return (
    <div>
      <div className="page-head">
        <div><h1>My queue</h1><p>{waiting.length} waiting · revisits are marked R and join the line when all reports are ready</p></div>
        <button className="btn primary lg" disabled={!!current || busy || !waiting.length} onClick={callNext}>Call next patient</button>
      </div>
      <div className="split">
        <section className="panel sticky-col">
          <div className="panel-h"><h2>Waiting</h2><span className="tag ok">Live</span></div>
          {!queue?.length ? <Empty title="Queue is empty">New patients appear here the moment reception issues a token.</Empty> : (
            <div>{(queue || []).map((r) => (
              <div key={r.encounter_id} className={`panel-b row ${deptCls(user.dept_code)}`} style={{ borderTop: '1px solid var(--line-2)', background: r === current ? 'var(--accent-tint)' : undefined }}>
                <div className="token">{r.token_no}{r.is_revisit ? 'R' : ''}</div>
                <div className="grow"><b>{r.full_name}</b><div className="small muted">{r.gender} {r.age ?? ''} · {r.uhid} · since {fmtTime(r.queued_at)}</div></div>
                {r === current ? <StageTag stage={r.stage} /> : !current && <button className="btn sm" onClick={() => callThis(r.encounter_id)}>Call</button>}
              </div>))}</div>
          )}
        </section>

        <section>
          {!enc ? <div className="panel"><Empty title="No patient in the room">Press “Call next patient” — the token flashes on the waiting-room TV and the patient gets a WhatsApp message.</Empty></div> : (
            <div className="stack">
              <div className={`panel panel-b stack ${deptCls(enc.dept_code)}`}>
                <div className="spread">
                  <div className="row"><div className="token big">{enc.token_no}</div>
                    <div><h2>{enc.full_name}</h2><p className="muted">{enc.uhid} · {enc.gender} {ageOf(enc.dob) ?? ''} y · {enc.phone}</p>
                      {enc.chief_complaint && <p>Came for: {enc.chief_complaint}</p>}</div></div>
                  <div className="stack" style={{ justifyItems: 'end' }}>
                    {enc.allergies && <span className="tag danger">Allergy: {enc.allergies}</span>}
                    {isRevisit && <span className="tag accent">Revisit with reports</span>}
                    <button className="btn sm ghost" onClick={() => run(() => api.post(`/encounters/${enc.id}/requeue`), 'Sent back to waiting').then(() => { setEnc(null); reload(); })}>Not present — requeue</button>
                  </div>
                </div>
                <Journey kind="OP" stage={enc.stage} dept={enc.dept_code} />
              </div>

              <Seg value={tab} onChange={setTab} options={[['consult', isRevisit ? 'Revisit' : 'Consultation'], ['history', `Past history${hist ? ` (${hist.summary.visits + hist.summary.admissions})` : ''}`]]} />

              {tab === 'history' && hist && <PatientHistory data={hist} compact />}
              {tab === 'consult' && <>
                {enc.orders.length > 0 && <div className="panel"><div className="panel-h"><h3>Reports from this visit</h3></div><div className="table-wrap"><Results orders={enc.orders} /></div></div>}
                {enc.notes.length > 0 && <div className="panel panel-b small">{enc.notes.map((n) => <p key={n.id}><b>Earlier today:</b> {n.diagnosis || n.findings || n.complaints}</p>)}</div>}
                <div className="panel"><div className="panel-h"><h3>Vitals & notes</h3></div>
                  <div className="panel-b stack">
                    <Vitals value={note.vitals} onChange={(v) => setNote({ ...note, vitals: v })} />
                    <div className="grid-2">
                      <Field label="Complaints"><textarea className="input" value={note.complaints} onChange={(e) => setNote({ ...note, complaints: e.target.value })} /></Field>
                      <Field label="Examination findings"><textarea className="input" value={note.findings} onChange={(e) => setNote({ ...note, findings: e.target.value })} /></Field>
                    </div>
                    <div className="grid-2">
                      <Field label="Diagnosis"><input className="input" value={note.diagnosis} onChange={(e) => setNote({ ...note, diagnosis: e.target.value })} /></Field>
                      <Field label="Plan"><input className="input" value={note.plan} onChange={(e) => setNote({ ...note, plan: e.target.value })} /></Field>
                    </div>
                  </div></div>
                <div className="panel"><div className="panel-h"><h3>Investigations</h3><span className="small muted">Lab · USG · X-ray · CT · MRI</span></div>
                  <div className="panel-b"><InvestigationPicker value={tests} onChange={setTests} dept={enc.dept_code} /></div></div>
                <div className="panel"><div className="panel-h"><h3>Prescription</h3></div>
                  <div className="panel-b"><RxEditor value={rx} onChange={setRx} /></div></div>

                <div className="panel panel-b row wrap" style={{ position: 'sticky', bottom: 12, boxShadow: 'var(--shadow)' }}>
                  <span className="small muted grow">Finish this visit:</span>
                  <button className="btn" disabled={busy || !tests.length} onClick={() => finish('investigations')}><Icon name="flask" />Send for tests</button>
                  <button className="btn" disabled={busy || !rx.items.length} onClick={() => finish('pharmacy')}><Icon name="pill" />Send to pharmacy</button>
                  <button className="btn" disabled={busy || tests.length > 0} onClick={() => finish('close')}><Icon name="check" />Done — home</button>
                  <button className="btn primary" disabled={busy} onClick={() => setAdmit(true)}><Icon name="bed" />Admit</button>
                </div>
              </>}
            </div>
          )}
        </section>
      </div>
      {admit && <AdmitModal dept={enc?.dept_code} onClose={() => setAdmit(false)} onConfirm={(a) => finish('admit', a)} />}
    </div>
  );
}
