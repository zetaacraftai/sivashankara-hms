// Doctor's desk: live queue on the left, consultation on the right.
import { useEffect, useRef, useState } from 'react';
import { api, ageOf, fmtTime, fmtDate, deptCls } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useSocket, useLive, useAction, useConfirm, Journey, Empty, Field, Modal, Tabs, Icon, Select, FilterBar, rowMatches, useArrivals, NewTag } from '../components/ui.jsx';
import { RxPrintModal } from '../components/RxPrint.jsx';
import NextVisit from '../components/NextVisit.jsx';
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
        <Field label="Bed"><Select value={a.bed_id || ''} onChange={(e) => setA({ ...a, bed_id: e.target.value })}>
          <option value="">Nursing will allocate</option>
          {free.map((b) => <option key={b.bed_id} value={b.bed_id}>{b.ward} – {b.bed_no}</option>)}</Select></Field>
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

function SavedRx({ list, onPrint }) {
  if (!list?.length) return null;
  return (
    <div className="saved-rx">
      {list.map((r) => (
        <div key={r.id} className="saved-rx-item">
          <div className="grow">
            <div className="row wrap"><b>Prescription saved · {fmtTime(r.created_at)}</b>
              <span className={`tag ${r.dispensed ? 'ok' : 'accent'}`}>{r.dispensed ? 'Given by pharmacy' : 'In pharmacy list'}</span></div>
            <div className="small muted">{(r.items || []).map((i) => `${i.drug_text} (${i.frequency || ''}${i.duration_days ? ` × ${i.duration_days}d` : ''})`).join(' · ')}</div>
          </div>
          <button className="btn sm" onClick={() => onPrint(r.id)}><Icon name="print" />Print</button>
        </div>))}
    </div>
  );
}

function PastRx({ hist, onRepeat, onPrint }) {
  const list = (hist?.prescriptions || []);
  if (!list.length) return <div className="panel"><Empty title="No earlier prescriptions">Medicines written on any visit are kept here.</Empty></div>;
  return (
    <div className="panel">
      {list.map((r) => {
        const e = hist.encounters.find((x) => x.id === r.encounter_id);
        return (
          <div key={r.id} className="past-rx">
            <div className="spread">
              <div><b>{fmtDate(r.created_at)}</b> <span className="small muted">· {r.doctor}{e ? ` · ${e.kind === 'IP' ? 'Admission' : 'OPD'}${e.chief_complaint ? ` · ${e.chief_complaint}` : ''}` : ''}</span></div>
              <div className="row"><button className="btn sm ghost" onClick={() => onPrint(r.id)}><Icon name="print" />Print</button>
                <button className="btn sm" onClick={() => onRepeat(r)}><Icon name="copy" />Repeat</button></div>
            </div>
            <ol className="rx-list">{r.items.map((i, k) => <li key={k}><b>{i.drug}</b> <span className="muted">{i.frequency} × {i.days} days{i.instructions ? ` · ${i.instructions}` : ''}</span></li>)}</ol>
            {r.advice && <p className="small muted">Advice: {r.advice}</p>}
          </div>);
      })}
    </div>
  );
}

export default function DoctorQueue() {
  const { user } = useAuth();
  const confirm = useConfirm();
  const [queue, reload] = useLoad(() => api.get(`/queue?doctor_id=${user.id}`));
  const [enc, setEnc] = useState(null);
  const [hist, setHist] = useState(null);
  const [tab, setTab] = useState('consult');
  const [note, setNote] = useState(emptyNote());
  const [tests, setTests] = useState([]);
  const [rx, setRx] = useState({ items: [] });
  const [admit, setAdmit] = useState(false);
  const [printId, setPrintId] = useState(null);
  const [run, busy] = useAction();
  const rxRef = useRef(null);

  useSocket('queue:update', (d) => {
    if (d.doctorId !== user.id) return;
    if ((d.rows || []).length > (queue || []).length) playSound('chime');
    reload();
  });
  useLive(() => { reload(); if (enc) loadEnc(enc.id).catch(() => {}); });
  const [autoNext, setAutoNext] = useState(() => { try { return localStorage.getItem('hms.autoNext') === '1'; } catch { return false; } });
  const toggleAuto = (v) => { setAutoNext(v); try { localStorage.setItem('hms.autoNext', v ? '1' : '0'); } catch { /* storage blocked */ } };
  const current = (queue || []).find((r) => ['in_consult', 'in_revisit'].includes(r.stage));
  const waiting = (queue || []).filter((r) => r !== current);
  const revisits = waiting.filter((r) => r.is_revisit).length;
  const [q, setQ] = useState('');
  const isNew = useArrivals(queue, (r) => `${r.encounter_id}:${r.is_revisit ? 'R' : 'W'}`);

  const loadEnc = (id) => api.get(`/encounters/${id}`).then((e) => { setEnc(e); return e; });
  useEffect(() => {
    if (!current) { setEnc(null); setHist(null); return; }
    if (enc?.id === current.encounter_id) return;
    loadEnc(current.encounter_id).then((e) => {
      setNote(emptyNote()); setTests([]); setRx({ items: [] }); setTab('consult');
      api.get(`/patients/${e.uhid}/history`).then(setHist).catch(() => {});
    });
  }, [current?.encounter_id]); // eslint-disable-line

  const callNext = () => run(() => api.post('/queue/next')).then(async (r) => { if (r?.empty) await confirm({ title: 'No one is waiting', body: 'New patients appear here the moment reception issues a token.', notice: true }); reload(); });
  const callThis = (id) => run(() => api.post(`/encounters/${id}/call`)).then(reload);
  const rxReady = rx.items.some((i) => i.drug_text || i.medicine_id);
  const saved = enc?.prescriptions || [];
  const savedOpen = saved.filter((r) => !r.dispensed);

  const saveRx = async () => {
    const r = await run(() => api.post(`/encounters/${enc.id}/prescriptions`, rx), 'Prescription saved — the patient is now in the pharmacy list');
    if (r) { setRx({ items: [] }); await loadEnc(enc.id); setPrintId(r.id); }
  };
  const finish = async (decision, admission) => {
    if (rxReady && decision !== 'admit' && !(await confirm({ title: 'Save the prescription with this visit?', body: 'The medicines you wrote will be saved and sent to the pharmacy.', confirmText: 'Save and continue' }))) return;
    const body = { note, decision, investigations: tests, prescription: rxReady ? rx : undefined, admission };
    const r = await run(() => api.post(`/encounters/${enc.id}/consult`, body),
      { investigations: 'Sent for tests — you will be alerted when reports are ready', pharmacy: 'Sent to pharmacy', close: 'Visit completed', admit: 'Patient admitted' }[decision]);
    if (r) {
      if (autoNext && decision !== 'admit') setTimeout(() => api.post('/queue/next').then((n) => { if (!n?.empty) reload(); }).catch(() => {}), 300);
      if (r.encounter?.stage === 'pharmacy' && decision === 'close') setTimeout(() => run(async () => {}, 'Prescription pending — the patient goes to the pharmacy first'), 50);
      setAdmit(false); setEnc(null); reload();
    }
  };
  const repeat = (old) => {
    setRx({ advice: old.advice || '', items: old.items.map((i) => ({ drug_text: i.drug, medicine_id: i.medicine_id || null, dose: '', frequency: i.frequency, duration_days: i.days, instructions: i.instructions || 'After food', qty: i.qty || 1 })) });
    setTab('consult'); setTimeout(() => rxRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' }), 60);
  };
  const isRevisit = enc?.stage === 'in_revisit';
  // the button for the obvious next step is highlighted: tests chosen → tests; medicines → pharmacy; neither → home
  const next = tests.length ? 'tests' : (rxReady || savedOpen.length) ? 'pharmacy' : 'home';
  const pastRx = hist?.prescriptions?.length || 0;

  return (
    <div className={deptCls(user.dept_code)}>
      <div className="page-head">
        <div><h1>My queue</h1>
          <div className="head-stats"><span><b>{waiting.length}</b> waiting</span><span><b>{revisits}</b> back with reports</span>{current && <span className="on"><b>{current.token_no}</b> in the room</span>}</div></div>
        <div className="call-next">
          <button className="btn primary lg" disabled={!!current || busy || !waiting.length} onClick={callNext}>Call next patient</button>
          <span className="small muted">{current ? `Finish token ${current.token_no} to call the next one` : waiting.length ? `Next: token ${[...waiting].sort((a, b) => (b.is_emergency - a.is_emergency) || new Date(a.queued_at) - new Date(b.queued_at))[0].token_no}` : 'No one waiting'}</span>
        </div>
      </div>
      <div className="split">
        <section className="panel sticky-col">
          <div className="panel-h"><h3>Patients by token</h3><span className="live-pill">Live</span></div>
          {!queue?.length ? <Empty title="Queue is empty">New patients appear here the moment reception issues a token.</Empty> : (
            <div className="qlist">
              {queue.length > 5 && <div className="panel-b" style={{ padding: '8px 12px' }}><FilterBar q={q} onQ={setQ} placeholder="Filter: name, ID, token" /></div>}
              {[...(queue || [])].filter((r) => rowMatches(r, q)).sort((a, b) => (b === current) - (a === current) || a.token_no - b.token_no).map((r) => (
              <div key={r.encounter_id} className={`qrow ${r === current ? 'is-now' : ''} ${isNew(r) && r !== current ? 'is-new' : ''}`}>
                <div className="token">{r.token_no}{r.is_revisit ? <small>R</small> : null}</div>
                <div className="grow"><b>{r.full_name}</b><div className="small muted">{r.gender} {r.age ?? ''} · {r.uhid} · {fmtTime(r.queued_at)}</div></div>
                {r === current ? <span className="tag ok">In room</span> : r.is_revisit ? <span className="tag accent">Reports ready</span> : null}{isNew(r) && r !== current && <NewTag />}
                {r !== current && !current && <button className="btn sm" onClick={() => callThis(r.encounter_id)}>Call</button>}
              </div>))}</div>
          )}
        </section>

        <section>
          {!enc ? <div className="panel"><Empty title="No patient in the room">Press “Call next patient”. The token flashes on the waiting-room TV and the patient gets a WhatsApp message.</Empty></div> : (
            <div className="stack">
              <div className={`patient-card ${deptCls(enc.dept_code)}`}>
                <div className="token big">{enc.token_no}</div>
                <div className="grow">
                  <div className="row wrap"><h2>{enc.full_name}</h2>{isRevisit && <span className="tag accent">Revisit with reports</span>}{enc.allergies && <span className="tag danger">Allergy: {enc.allergies}</span>}</div>
                  <div className="pc-meta"><span>{enc.uhid}</span><span>{enc.gender === 'F' ? 'Female' : enc.gender === 'M' ? 'Male' : 'Other'}, {ageOf(enc.dob) ?? '—'} y</span><span>{enc.phone}</span>{enc.blood_group && <span>Blood {enc.blood_group}</span>}</div>
                  {enc.chief_complaint && <p className="pc-cc">Came for: {enc.chief_complaint}</p>}
                </div>
                <div className="pc-actions">
                  <button className="btn sm rx-cta" onClick={() => { setTab('consult'); rxRef.current?.scrollIntoView({ behavior: 'smooth', block: 'start' }); }}><Icon name="rx" />Write prescription</button>
                  <button className="btn sm" onClick={() => run(() => api.post(`/encounters/${enc.id}/recall`), `Ringing the front desk again for token ${enc.token_no}`)}><Icon name="bell" />Ring again</button>
                  <button className="btn sm ghost" onClick={() => run(() => api.post(`/encounters/${enc.id}/requeue`), 'Sent back to waiting').then(() => { setEnc(null); reload(); })}>Not present — requeue</button>
                </div>
                <div className="pc-journey"><Journey kind="OP" stage={enc.stage} dept={enc.dept_code} /></div>
              </div>

              <Tabs value={tab} onChange={setTab} options={[['consult', isRevisit ? 'Revisit' : 'Consultation'], ['rx', 'Prescriptions', pastRx], ['history', 'Visit history', hist ? hist.summary.visits + hist.summary.admissions : undefined]]} />

              {tab === 'history' && hist && <PatientHistory data={hist} compact />}
              {tab === 'rx' && <PastRx hist={hist} onRepeat={repeat} onPrint={setPrintId} />}
              {tab === 'consult' && <>
                {enc.orders.length > 0 && <div className="panel"><div className="panel-h"><h3>Reports from this visit</h3></div><div className="table-wrap"><Results orders={enc.orders} /></div></div>}
                {enc.notes.length > 0 && <div className="panel panel-b small">{enc.notes.map((n) => <p key={n.id}><b>Earlier today:</b> {n.diagnosis || n.findings || n.complaints}</p>)}</div>}
                <div className="consult-grid">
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
                </div>

                <div ref={rxRef} className={`panel rx-pad ${rxReady ? 'has-items' : ''}`}>
                  <div className="panel-h">
                    <div className="row"><span className="rx-glyph">℞</span><div><h3>Prescription</h3><span className="small muted">Saved prescriptions go straight to the pharmacy list and the patient’s history</span></div></div>
                    <div className="row">{pastRx > 0 && <button className="btn sm ghost" onClick={() => repeat(hist.prescriptions[0])}><Icon name="copy" />Repeat last</button>}
                      <button className="btn primary" disabled={busy || !rxReady} onClick={saveRx}><Icon name="check" />Save prescription</button></div>
                  </div>
                  <div className="panel-b stack"><SavedRx list={saved} onPrint={setPrintId} /><RxEditor value={rx} onChange={setRx} /></div>
                </div>

                <div className="panel panel-b"><NextVisit patientId={enc.patient_id} encounterId={enc.id} deptId={enc.dept_id} doctorId={enc.doctor_id} /></div>

                <div className="finish-bar">
                  <span className="small muted grow"><b className="next-hint">Next: {next === 'tests' ? 'send for tests' : next === 'pharmacy' ? 'send to pharmacy' : 'finish the visit (out)'}</b>{savedOpen.length ? ' · prescription is waiting at the pharmacy' : ''}
                    <label className="check auto-next"><input type="checkbox" checked={autoNext} onChange={(e) => toggleAuto(e.target.checked)} />Call the next patient when I finish</label></span>
                  <button className={`btn ${next === 'tests' ? 'primary go' : ''}`} disabled={busy || !tests.length} onClick={() => finish('investigations')}><Icon name="flask" />Send for tests{tests.length ? ` (${tests.length})` : ''}</button>
                  <button className={`btn ${next === 'pharmacy' ? 'primary go' : ''}`} disabled={busy || (!rxReady && !savedOpen.length) || tests.length > 0} onClick={() => finish('pharmacy')}><Icon name="pill" />Send to pharmacy</button>
                  <button className={`btn ${next === 'home' ? 'primary go' : ''}`} disabled={busy || tests.length > 0} onClick={() => finish('close')}><Icon name="check" />Done — out</button>
                  <button className="btn" disabled={busy} onClick={() => setAdmit(true)}><Icon name="bed" />Admit</button>
                </div>
              </>}
            </div>
          )}
        </section>
      </div>
      {admit && <AdmitModal dept={enc?.dept_code} onClose={() => setAdmit(false)} onConfirm={(a) => finish('admit', a)} />}
      {printId && <RxPrintModal id={printId} onClose={() => setPrintId(null)} />}
    </div>
  );
}
