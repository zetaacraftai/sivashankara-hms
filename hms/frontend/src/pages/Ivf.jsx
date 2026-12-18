// IVF: couples (either partner optional), cycles with stage rail, monitoring events, embryology & cryo
import { useEffect, useState } from 'react';
import { api, fmtDate, ageOf } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useAction, Empty, Seg, Field, Modal, SearchBox, Icon } from '../components/ui.jsx';

const STEPS = [['planned', 'Planned'], ['stimulation', 'Stimulation'], ['trigger', 'Trigger'], ['opu', 'Egg pick-up'], ['fertilization', 'Fertilisation'],
  ['culture', 'Culture'], ['transfer', 'Transfer'], ['luteal', 'Luteal support'], ['beta_hcg', 'Beta hCG'], ['completed', 'Outcome']];
const EVENTS = [['baseline_scan', 'Baseline scan'], ['stim_scan', 'Follicle scan'], ['trigger', 'Trigger given'], ['opu', 'Egg pick-up'],
  ['fertilization', 'Fertilisation check'], ['transfer', 'Embryo transfer'], ['fet', 'Frozen transfer'], ['beta_hcg', 'Beta hCG'], ['note', 'Note']];

function CycleRail({ status }) {
  const at = STEPS.findIndex(([k]) => k === status);
  return <div className="journey d-ivf">{STEPS.map(([k, l], i) => <div key={k} className={`stop ${i < at || status === 'completed' ? 'done' : i === at ? 'now' : ''}`}><div className="dot" />{l}</div>)}</div>;
}

function Cycle({ y, reload, canEdit }) {
  const [ev, setEv] = useState(null);
  const [emb, setEmb] = useState(null);
  const [run] = useAction();
  const patch = (b) => run(() => api.patch(`/ivf/cycles/${y.id}`, b), 'Cycle updated').then(reload);
  return (
    <div className="panel d-ivf" style={{ borderTop: '4px solid var(--d)' }}>
      <div className="panel-h">
        <div><h3>Cycle {y.cycle_no} · {y.protocol || 'protocol not set'}</h3><div className="small muted">{y.doctor} · LMP {fmtDate(y.lmp) || '—'}{y.outcome ? ` · outcome: ${y.outcome}` : ''}</div></div>
        {canEdit && y.status !== 'completed' && y.status !== 'cancelled' && (
          <select className="input" style={{ width: 170 }} value={y.status} onChange={(e) => patch({ status: e.target.value })} aria-label="Cycle stage">
            {STEPS.map(([k, l]) => <option key={k} value={k}>{l}</option>)}<option value="cancelled">Cancelled</option></select>)}
      </div>
      <div className="panel-b stack">
        <CycleRail status={y.status} />
        {y.events.length > 0 && <table className="table"><thead><tr><th>Date</th><th>Event</th><th>Details</th></tr></thead>
          <tbody>{y.events.map((e) => <tr key={e.id}><td>{fmtDate(e.event_date)}</td><td>{EVENTS.find(([k]) => k === e.event_type)?.[1] || e.event_type}</td>
            <td className="small">{e.data && Object.entries(e.data).map(([k, v]) => `${k.replace('_', ' ')}: ${Array.isArray(v) ? v.join(', ') : v}`).join(' · ')}</td></tr>)}</tbody></table>}
        {y.embryos.length > 0 && <table className="table"><thead><tr><th>Embryo</th><th>Day</th><th>Grade</th><th>Status</th><th>Storage</th></tr></thead>
          <tbody>{y.embryos.map((e) => <tr key={e.id}><td>#{e.embryo_no}</td><td>D{e.day}</td><td>{e.grade}</td>
            <td>{canEdit ? <select className="input" style={{ width: 130 }} value={e.status} onChange={(x) => run(() => api.patch(`/ivf/embryos/${e.id}`, { status: x.target.value })).then(reload)}>
              {['culturing', 'transferred', 'frozen', 'thawed', 'discarded'].map((s) => <option key={s}>{s}</option>)}</select> : e.status}</td>
            <td className="small">{e.tank ? `${e.tank} / ${e.canister} / ${e.straw}` : '—'}</td></tr>)}</tbody></table>}
        {canEdit && <div className="row wrap">
          <button className="btn sm" onClick={() => setEv({ event_type: 'stim_scan', event_date: new Date().toISOString().slice(0, 10) })}><Icon name="plus" />Add event</button>
          <button className="btn sm" onClick={() => setEmb({ day: 5, status: 'culturing' })}><Icon name="plus" />Add embryo</button>
          {['beta_hcg', 'luteal', 'transfer'].includes(y.status) && <select className="input" style={{ width: 200 }} value="" onChange={(e) => patch({ outcome: e.target.value, status: 'completed' })} aria-label="Record outcome">
            <option value="">Record outcome…</option>{['positive', 'negative', 'biochemical', 'clinical', 'ongoing', 'miscarriage', 'live_birth'].map((o) => <option key={o}>{o}</option>)}</select>}
        </div>}
      </div>
      {ev && <Modal title="Add cycle event" onClose={() => setEv(null)} footer={<button className="btn primary" onClick={async () => {
        const data = {}; (ev.raw || '').split(',').forEach((p) => { const [k, v] = p.split(':').map((s) => s?.trim()); if (k && v) data[k] = v; });
        if (await run(() => api.post(`/ivf/cycles/${y.id}/events`, { event_type: ev.event_type, event_date: ev.event_date, data, advance_status: ev.advance || undefined }), 'Event added')) { setEv(null); reload(); }
      }}>Save</button>}>
        <div className="stack">
          <div className="grid-2"><Field label="Event"><select className="input" value={ev.event_type} onChange={(e) => setEv({ ...ev, event_type: e.target.value })}>{EVENTS.map(([k, l]) => <option key={k} value={k}>{l}</option>)}</select></Field>
            <Field label="Date"><input className="input" type="date" value={ev.event_date} onChange={(e) => setEv({ ...ev, event_date: e.target.value })} /></Field></div>
          <Field label="Findings (key: value, comma separated)"><input className="input" value={ev.raw || ''} onChange={(e) => setEv({ ...ev, raw: e.target.value })} placeholder="right: 18 16 14, left: 17 15, endometrium_mm: 9, E2: 1450" /></Field>
          <Field label="Move cycle to"><select className="input" value={ev.advance || ''} onChange={(e) => setEv({ ...ev, advance: e.target.value })}><option value="">Keep current stage</option>{STEPS.map(([k, l]) => <option key={k} value={k}>{l}</option>)}</select></Field>
        </div>
      </Modal>}
      {emb && <Modal title="Add embryo" onClose={() => setEmb(null)} footer={<button className="btn primary" onClick={async () => { if (await run(() => api.post(`/ivf/cycles/${y.id}/embryos`, emb), 'Embryo recorded')) { setEmb(null); reload(); } }}>Save</button>}>
        <div className="stack">
          <div className="grid-3"><Field label="Day"><select className="input" value={emb.day} onChange={(e) => setEmb({ ...emb, day: Number(e.target.value) })}>{[1, 2, 3, 5, 6].map((d) => <option key={d}>{d}</option>)}</select></Field>
            <Field label="Grade"><input className="input" value={emb.grade || ''} onChange={(e) => setEmb({ ...emb, grade: e.target.value })} placeholder="4AA" /></Field>
            <Field label="Status"><select className="input" value={emb.status} onChange={(e) => setEmb({ ...emb, status: e.target.value })}>{['culturing', 'transferred', 'frozen', 'discarded'].map((s) => <option key={s}>{s}</option>)}</select></Field></div>
          {emb.status === 'frozen' && <div className="grid-3"><Field label="Tank"><input className="input" value={emb.tank || ''} onChange={(e) => setEmb({ ...emb, tank: e.target.value, frozen_on: new Date().toISOString().slice(0, 10) })} /></Field>
            <Field label="Canister"><input className="input" value={emb.canister || ''} onChange={(e) => setEmb({ ...emb, canister: e.target.value })} /></Field>
            <Field label="Straw / device"><input className="input" value={emb.straw || ''} onChange={(e) => setEmb({ ...emb, straw: e.target.value })} /></Field></div>}
        </div>
      </Modal>}
    </div>
  );
}

function LinkCouple({ onClose, onSaved }) {
  const [f, setF] = useState({});
  const [q, setQ] = useState({ f: '', m: '' });
  const [opts, setOpts] = useState({ f: [], m: [] });
  const [run, busy] = useAction();
  const search = (side, v) => { setQ({ ...q, [side]: v }); if (v.length > 1) api.get(`/patients?q=${encodeURIComponent(v)}`).then((r) => setOpts((o) => ({ ...o, [side]: r }))); };
  const pick = (side, p) => { setF({ ...f, [side === 'f' ? 'female_patient_id' : 'male_patient_id']: p.id }); setQ({ ...q, [side]: `${p.full_name} (${p.uhid})` }); setOpts({ ...opts, [side]: [] }); };
  return (
    <Modal title="Link IVF couple" onClose={onClose} footer={<button className="btn primary" disabled={busy || (!f.female_patient_id && !f.male_patient_id)} onClick={async () => { if (await run(() => api.post('/ivf/couples', f), 'Couple linked')) onSaved(); }}>Save couple</button>}>
      <div className="stack">
        <p className="small muted">Register the patients at the front desk first. Either partner may be left empty.</p>
        {[['f', 'Female partner'], ['m', 'Male partner']].map(([s, l]) => (
          <Field key={s} label={l}><SearchBox value={q[s]} onChange={(v) => search(s, v)} placeholder="UHID / mobile / name" />
            {opts[s].map((p) => <button key={p.id} type="button" className="btn ghost sm" style={{ justifyContent: 'flex-start' }} onClick={() => pick(s, p)}>{p.full_name} · {p.uhid}</button>)}</Field>))}
        <div className="grid-2"><Field label="Years married"><input className="input" type="number" onChange={(e) => setF({ ...f, married_years: e.target.value })} /></Field>
          <Field label="Infertility"><select className="input" onChange={(e) => setF({ ...f, infertility_type: e.target.value })}><option value="">—</option><option value="primary">Primary</option><option value="secondary">Secondary</option></select></Field></div>
      </div>
    </Modal>
  );
}

export default function Ivf() {
  const { user } = useAuth();
  const [tab, setTab] = useState('couples');
  const [q, setQ] = useState('');
  const [couples, reloadC] = useLoad(() => api.get(`/ivf/couples?q=${encodeURIComponent(q)}`), [q]);
  const [sel, setSel] = useState(null);
  const [c, setC] = useState(null);
  const [cryo] = useLoad(() => api.get('/ivf/cryo'), [tab]);
  const [link, setLink] = useState(false);
  const [newCycle, setNewCycle] = useState(null);
  const [run] = useAction();
  const load = () => sel && api.get(`/ivf/couples/${sel}`).then(setC);
  useEffect(() => { load(); }, [sel]); // eslint-disable-line
  const canEdit = ['doctor', 'lab_tech', 'admin', 'nurse'].includes(user.role);

  return (
    <div className="theme-ivf">
      <div className="page-head">
        <div><h1>IVF & embryology</h1><p>Couples, treatment cycles, monitoring and frozen embryo inventory</p></div>
        <div className="row"><Seg value={tab} onChange={setTab} options={[['couples', 'Couples'], ['cryo', `Cryo store (${cryo?.length ?? 0})`]]} />
          <button className="btn" onClick={() => setLink(true)}><Icon name="plus" />Link couple</button></div>
      </div>
      {tab === 'cryo' ? (
        <div className="panel table-wrap">{!cryo?.length ? <Empty title="No frozen embryos" /> : (
          <table className="table"><thead><tr><th>Tank / canister / straw</th><th>Patient</th><th>Cycle</th><th>Embryo</th><th>Frozen on</th></tr></thead>
            <tbody>{cryo.map((e) => <tr key={e.id}><td className="num">{e.tank} / {e.canister} / {e.straw}</td><td>{e.female_name}<div className="small muted">{e.female_uhid}</div></td>
              <td>#{e.cycle_no}</td><td>D{e.day} · {e.grade}</td><td>{fmtDate(e.frozen_on)}</td></tr>)}</tbody></table>)}</div>
      ) : (
        <div className="split">
          <section className="panel sticky-col">
            <div className="panel-b"><SearchBox value={q} onChange={setQ} placeholder="Name, UHID or mobile" /></div>
            {!couples?.length ? <Empty title="No couples yet">Tick “Register as IVF couple” at the front desk.</Empty> : couples.map((x) => (
              <button key={x.id} onClick={() => setSel(x.id)} className="panel-b" style={{ display: 'block', width: '100%', textAlign: 'left', border: 0, borderTop: '1px solid var(--line-2)', cursor: 'pointer', background: sel === x.id ? 'var(--blush-tint)' : '#fff' }}>
                <b>{x.female_name || '—'}{x.male_name ? ` & ${x.male_name}` : ''}</b>
                <div className="small muted">{x.female_uhid || x.male_uhid} · {x.cycles} cycle{x.cycles === 1 ? '' : 's'}{x.current_status ? ` · ${x.current_status}` : ''}</div>
              </button>))}
          </section>
          <section>{!c ? <div className="panel"><Empty title="Choose a couple" /></div> : (
            <div className="stack">
              <div className="panel panel-b grid-2">
                <div><span className="small muted">Female partner</span><h3>{c.female_name || 'Not registered'}</h3><p className="small muted">{c.female_uhid} {ageOf(c.female_dob) ? `· ${ageOf(c.female_dob)} y` : ''}</p></div>
                <div><span className="small muted">Male partner</span><h3>{c.male_name || 'Not registered'}</h3><p className="small muted">{c.male_uhid} {ageOf(c.male_dob) ? `· ${ageOf(c.male_dob)} y` : ''}</p></div>
                <p className="small">{c.married_years ? `Married ${c.married_years} years` : ''}{c.infertility_type ? ` · ${c.infertility_type} infertility` : ''}</p>
                {user.role === 'doctor' && <button className="btn primary sm" style={{ justifySelf: 'end' }} onClick={() => setNewCycle({ protocol: 'antagonist' })}>Start new cycle</button>}
              </div>
              {!c.cycles.length ? <div className="panel"><Empty title="No treatment cycles yet" /></div> : c.cycles.map((y) => <Cycle key={y.id} y={y} reload={load} canEdit={canEdit} />)}
            </div>)}</section>
        </div>
      )}
      {link && <LinkCouple onClose={() => setLink(false)} onSaved={() => { setLink(false); reloadC(); }} />}
      {newCycle && <Modal title="Start a new cycle" onClose={() => setNewCycle(null)} footer={<button className="btn primary" onClick={async () => { if (await run(() => api.post(`/ivf/couples/${c.id}/cycles`, newCycle), 'Cycle started')) { setNewCycle(null); load(); reloadC(); } }}>Start cycle</button>}>
        <div className="grid-2">
          <Field label="Protocol"><select className="input" value={newCycle.protocol} onChange={(e) => setNewCycle({ ...newCycle, protocol: e.target.value })}>{['antagonist', 'long agonist', 'short agonist', 'natural', 'mild stimulation', 'FET', 'IUI'].map((p) => <option key={p}>{p}</option>)}</select></Field>
          <Field label="LMP"><input className="input" type="date" onChange={(e) => setNewCycle({ ...newCycle, lmp: e.target.value })} /></Field>
          <Field label="Start date"><input className="input" type="date" onChange={(e) => setNewCycle({ ...newCycle, start_date: e.target.value })} /></Field>
          <Field label="Notes"><input className="input" onChange={(e) => setNewCycle({ ...newCycle, notes: e.target.value })} /></Field>
        </div>
      </Modal>}
    </div>
  );
}
