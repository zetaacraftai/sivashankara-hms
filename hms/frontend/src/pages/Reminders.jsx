import { useState } from 'react';
import { api, fmtDT, today } from '../api.js';
import { useAuth } from '../auth.jsx';
import { useLoad, useAction, useConfirm, Field, Seg, Empty, Icon, Modal, Select, FilterBar, rowMatches } from '../components/ui.jsx';
import { playSound } from '../components/AlarmCenter.jsx';

const DAYS = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
const describe = (r) => {
  const t = r.times_of_day.join(', ');
  switch (r.recurrence) {
    case 'once': return `Once on ${r.start_date} at ${t}`;
    case 'daily': return `Every day at ${t}`;
    case 'weekly': return `${DAYS.filter((_, i) => r.weekdays & (1 << i)).join(', ')} at ${t}`;
    case 'every_n_days': return `${r.interval_days === 2 ? 'Alternate days' : `Every ${r.interval_days} days`} at ${t}`;
    case 'cycle': return `${r.cycle_on_days} days on, ${r.cycle_off_days} days off, at ${t}`;
    default: return t;
  }
};
const whoOf = (r) => r.target_staff_name || (r.dept_name && `${r.dept_name}${r.target_role ? ` · ${r.target_role}` : ''}`) || (r.target_role ? `All ${r.target_role}s` : 'Only me');

function Editor({ onClose, onSaved }) {
  const { user } = useAuth();
  const [depts] = useLoad(() => api.get('/admin/departments'));
  const [staff] = useLoad(() => api.get('/admin/staff'));
  const [f, setF] = useState({ recurrence: 'daily', times_of_day: ['09:00'], weekdays: 31, interval_days: 2, cycle_on_days: 2, cycle_off_days: 1,
    start_date: today(), sound: 'chime', vibrate: true, whatsapp: false, priority: 1, who: user.dept_id ? 'dept' : 'me', target_dept_id: user.dept_id || '' });
  const [run, busy] = useAction();
  const set = (k, v) => setF({ ...f, [k]: v });
  const save = async () => {
    const b = { ...f };
    if (b.who === 'me') { b.target_dept_id = null; b.target_staff_id = null; b.target_role = null; }
    if (b.who === 'dept') b.target_staff_id = null;
    if (b.who === 'person') { b.target_dept_id = null; b.target_role = null; }
    if (b.end_mode !== 'date') b.end_date = null;
    if (b.end_mode !== 'count') b.max_occurrences = null;
    delete b.who; delete b.end_mode;
    if (await run(() => api.post('/reminders', b), 'Reminder set')) onSaved();
  };
  return (
    <Modal title="New reminder" onClose={onClose} footer={<><button className="btn" onClick={onClose}>Cancel</button><button className="btn primary" disabled={busy || !f.title} onClick={save}>Save reminder</button></>}>
      <div className="stack">
        <Field label="What to remind"><input className="input" value={f.title || ''} onChange={(e) => set('title', e.target.value)} placeholder="e.g. LN2 tank top-up, ward round, embryo check" autoFocus /></Field>
        <Field label="Details (optional)"><input className="input" value={f.message || ''} onChange={(e) => set('message', e.target.value)} /></Field>
        <Field label="Who gets it">
          <Seg value={f.who} onChange={(v) => set('who', v)} options={[['me', 'Only me'], ['dept', 'A department'], ['person', 'A person']]} />
        </Field>
        {f.who === 'dept' && <div className="grid-2">
          <Select value={f.target_dept_id || ''} onChange={(e) => set('target_dept_id', e.target.value)} aria-label="Department">{depts?.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}</Select>
          <Select value={f.target_role || ''} onChange={(e) => set('target_role', e.target.value || null)} aria-label="Role"><option value="">Everyone in it</option><option value="doctor">Doctors</option><option value="nurse">Nurses</option><option value="lab_tech">Lab / embryology</option></Select></div>}
        {f.who === 'person' && <Select value={f.target_staff_id || ''} onChange={(e) => set('target_staff_id', e.target.value)} aria-label="Person"><option value="">Choose…</option>{staff?.filter((s) => s.is_active).map((s) => <option key={s.id} value={s.id}>{s.full_name} ({s.role})</option>)}</Select>}

        <Field label="Repeat">
          <Seg value={f.recurrence} onChange={(v) => set('recurrence', v)} options={[['once', 'Once'], ['daily', 'Daily'], ['weekly', 'Weekdays'], ['every_n_days', 'Every few days'], ['cycle', 'On / off cycle']]} />
        </Field>
        {f.recurrence === 'weekly' && <div className="chip-pick">{DAYS.map((d, i) => <button key={d} type="button" className={f.weekdays & (1 << i) ? 'on' : ''} onClick={() => set('weekdays', f.weekdays ^ (1 << i))}>{d}</button>)}</div>}
        {f.recurrence === 'every_n_days' && <div className="row"><span>Every</span><input className="input" style={{ width: 80 }} type="number" min="2" value={f.interval_days} onChange={(e) => set('interval_days', Number(e.target.value))} /><span>days {f.interval_days === 2 && <span className="muted">(alternate days)</span>}</span></div>}
        {f.recurrence === 'cycle' && <div className="row wrap"><span>Run</span><input className="input" style={{ width: 70 }} type="number" min="1" value={f.cycle_on_days} onChange={(e) => set('cycle_on_days', Number(e.target.value))} /><span>days, then pause</span>
          <input className="input" style={{ width: 70 }} type="number" min="0" value={f.cycle_off_days} onChange={(e) => set('cycle_off_days', Number(e.target.value))} /><span>days, and repeat</span></div>}
        <Field label="At">
          <div className="row wrap">{f.times_of_day.map((t, i) => (
            <div key={i} className="row" style={{ gap: 4 }}><input className="input" type="time" style={{ width: 120 }} value={t} onChange={(e) => set('times_of_day', f.times_of_day.map((x, j) => (j === i ? e.target.value : x)))} />
              {f.times_of_day.length > 1 && <button type="button" className="btn ghost sm" aria-label="Remove time" onClick={() => set('times_of_day', f.times_of_day.filter((_, j) => j !== i))}><Icon name="x" /></button>}</div>))}
            <button type="button" className="btn sm" onClick={() => set('times_of_day', [...f.times_of_day, '18:00'])}>Add time</button></div>
        </Field>
        <div className="grid-2">
          <Field label={f.recurrence === 'once' ? 'Date' : 'Starting'}><input className="input" type="date" value={f.start_date} onChange={(e) => set('start_date', e.target.value)} /></Field>
          {f.recurrence !== 'once' && <Field label="Ends">
            <Select value={f.end_mode || 'never'} onChange={(e) => set('end_mode', e.target.value)}><option value="never">Never</option><option value="date">On a date</option><option value="count">After a number of times</option></Select></Field>}
        </div>
        {f.end_mode === 'date' && <Field label="End date"><input className="input" type="date" value={f.end_date || ''} onChange={(e) => set('end_date', e.target.value)} /></Field>}
        {f.end_mode === 'count' && <Field label="Number of times"><input className="input" type="number" min="1" value={f.max_occurrences || ''} onChange={(e) => set('max_occurrences', Number(e.target.value))} /></Field>}
        <Field label="Sound">
          <div className="row wrap"><Seg value={f.sound} onChange={(v) => { set('sound', v); playSound(v); }} options={[['chime', 'Chime'], ['bell', 'Bell'], ['alarm', 'Alarm'], ['none', 'Silent']]} /></div>
        </Field>
        <div className="row wrap" style={{ gap: 18 }}>
          <label className="check"><input type="checkbox" checked={f.vibrate} onChange={(e) => set('vibrate', e.target.checked)} />Vibrate</label>
          <label className="check"><input type="checkbox" checked={f.whatsapp} onChange={(e) => set('whatsapp', e.target.checked)} />Also send on WhatsApp</label>
          <label className="check"><input type="checkbox" checked={f.priority > 1} onChange={(e) => set('priority', e.target.checked ? 2 : 1)} />Keep ringing until answered</label>
        </div>
      </div>
    </Modal>
  );
}

export default function Reminders() {
  const confirm = useConfirm();
  const { user } = useAuth();
  const [rows, reload] = useLoad(() => api.get('/reminders'));
  const [edit, setEdit] = useState(false);
  const [run] = useAction();
  const [q, setQ] = useState('');
  const list = (rows || []).filter((r) => rowMatches(r, q));
  const act = (r, what) => run(() => (what === 'delete' ? api.del(`/reminders/${r.id}`) : api.post(`/reminders/${r.id}/${what}`)), { pause: 'Paused', resume: 'Resumed', delete: 'Deleted' }[what]).then(reload);
  return (
    <div>
      <div className="page-head">
        <div><h1>Reminders & alarms</h1><p>Ring with sound and vibration on every device of the people you choose. Snooze from 15 minutes to tomorrow, or any time.</p></div>
        <button className="btn primary" onClick={() => setEdit(true)}><Icon name="plus" />New reminder</button>
      </div>
      <FilterBar q={q} onQ={setQ} placeholder="Filter: title, message, person, department…" shown={list.length} total={rows?.length || 0} />
      <div className="panel table-wrap">{!list.length ? <Empty title="No reminders here">Set ward rounds, medicine times, embryo checks or LN2 top-ups.</Empty> : (
        <table className="table"><thead><tr><th>Reminder</th><th>Schedule</th><th>For</th><th>Next</th><th></th></tr></thead>
          <tbody>{list.map((r) => (
            <tr key={r.id} style={{ opacity: r.is_paused ? .55 : 1 }}>
              <td><b>{r.title}</b>{r.message && <div className="small muted">{r.message}</div>}<div className="row small" style={{ gap: 6, marginTop: 4 }}>
                <span className="tag">{r.sound}</span>{r.vibrate && <span className="tag">vibrate</span>}{r.whatsapp && <span className="tag ok">WhatsApp</span>}{r.priority > 1 && <span className="tag danger">until answered</span>}</div></td>
              <td className="small">{describe(r)}{r.end_date && ` · until ${r.end_date}`}{r.max_occurrences && ` · ${r.fired_count}/${r.max_occurrences} times`}</td>
              <td className="small">{whoOf(r)}<div className="muted">by {r.created_by_name}</div></td>
              <td className="small">{r.is_paused ? <span className="tag warn">Paused</span> : r.next_fire_at ? fmtDT(r.next_fire_at) : <span className="tag">Finished</span>}</td>
              <td>{(r.created_by === user.id || user.role === 'admin') && <div className="row" style={{ justifyContent: 'flex-end' }}>
                {r.is_paused ? <button className="btn sm" onClick={() => act(r, 'resume')}>Resume</button> : r.next_fire_at && <button className="btn sm" onClick={() => act(r, 'pause')}>Pause</button>}
                <button className="btn sm ghost danger" onClick={async () => (await confirm({ title: `Delete “${r.title}”?`, body: 'The alarm stops for everyone in the department.', confirmText: 'Delete reminder', danger: true })) && act(r, 'delete')}>Delete</button></div>}</td>
            </tr>))}</tbody></table>)}</div>
      {edit && <Editor onClose={() => setEdit(false)} onSaved={() => { setEdit(false); reload(); }} />}
    </div>
  );
}
