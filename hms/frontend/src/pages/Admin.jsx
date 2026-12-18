import { useState, useEffect } from 'react';
import { api, inr, fmtDT, ROLE_LABEL } from '../api.js';
import { useLoad, useAction, Seg, Tabs, Field, Modal, Empty, Icon, DeptTag, Select, FilterBar, rowMatches } from '../components/ui.jsx';
import { DateRange, presetRange, rangeLabel } from '../components/Period.jsx';
import { loadDeptColors } from '../api.js';

function StaffForm({ s, depts, onClose, onSaved }) {
  const [f, setF] = useState(s || { role: 'doctor' });
  const [run, busy] = useAction();
  const set = (k) => (e) => setF({ ...f, [k]: e.target.value });
  const save = async () => {
    const body = { ...f, dept_id: f.dept_id || null };
    const r = await run(() => (s ? api.patch(`/admin/staff/${s.id}`, body) : api.post('/admin/staff', body)), s ? 'Saved' : 'Account created');
    if (r) onSaved();
  };
  return (
    <Modal title={s ? `Edit ${s.full_name}` : 'New staff account'} onClose={onClose} footer={<button className="btn primary" disabled={busy} onClick={save}>Save</button>}>
      <div className="stack">
        <div className="grid-2">
          <Field label="Role"><Select value={f.role} onChange={set('role')}>{Object.entries(ROLE_LABEL).map(([k, l]) => <option key={k} value={k}>{l}</option>)}</Select></Field>
          <Field label="Department"><Select value={f.dept_id || ''} onChange={set('dept_id')}><option value="">Hospital-wide</option>{depts?.map((d) => <option key={d.id} value={d.id}>{d.name}</option>)}</Select></Field>
        </div>
        <Field label="Full name"><input className="input" value={f.full_name || ''} onChange={set('full_name')} /></Field>
        <div className="grid-2">
          <Field label="Mobile (login)"><input className="input" value={f.phone || ''} onChange={set('phone')} /></Field>
          <Field label="Email"><input className="input" value={f.email || ''} onChange={set('email')} /></Field>
        </div>
        {f.role === 'doctor' && <div className="grid-3">
          <Field label="Qualification"><input className="input" value={f.qualification || ''} onChange={set('qualification')} /></Field>
          <Field label="Reg. no."><input className="input" value={f.reg_no || ''} onChange={set('reg_no')} /></Field>
          <Field label="Own fee ₹ (optional)"><input className="input" type="number" value={f.consult_fee ?? ''} onChange={set('consult_fee')} /></Field></div>}
        <Field label="Designation"><input className="input" value={f.designation || ''} onChange={set('designation')} /></Field>
        <Field label={s ? 'New password (leave blank to keep)' : 'Password (min 8)'}><input className="input" type="password" value={f.password || ''} onChange={set('password')} /></Field>
        {s && <label className="check"><input type="checkbox" checked={f.is_active} onChange={(e) => setF({ ...f, is_active: e.target.checked })} />Account active</label>}
      </div>
    </Modal>
  );
}

function DataTables() {
  const [tables] = useLoad(() => api.get('/admin/tables'));
  const [sel, setSel] = useState('patients');
  const [page, setPage] = useState(0);
  const [q, setQ] = useState(''), [qq, setQq] = useState('');
  useEffect(() => { const t = setTimeout(() => { setQq(q.trim()); setPage(0); }, 350); return () => clearTimeout(t); }, [q]);
  const [data] = useLoad(() => api.get(`/admin/tables/${sel}?limit=50&offset=${page * 50}${qq ? `&q=${encodeURIComponent(qq)}` : ''}`), [sel, page, qq]);
  const show = (v) => v === null || v === undefined ? '' : typeof v === 'object' ? JSON.stringify(v) : String(v);
  return (
    <div className="split" style={{ gridTemplateColumns: 'minmax(220px, 260px) 1fr' }}>
      <section className="panel sticky-col" style={{ maxHeight: '80vh', overflow: 'auto' }}>
        {tables?.map((t) => (
          <button key={t.name} onClick={() => { setSel(t.name); setPage(0); setQ(''); setQq(''); }} className="panel-b spread"
            style={{ width: '100%', border: 0, borderTop: '1px solid var(--line-2)', background: sel === t.name ? 'var(--accent-tint)' : '#fff', cursor: 'pointer', padding: '9px 14px' }}>
            <span className="small" style={{ fontWeight: 600 }}>{t.name}</span><span className="num small muted">{t.rows}</span></button>))}
      </section>
      <section className="panel">
        <div className="panel-b" style={{ paddingBottom: 0 }}><FilterBar q={q} onQ={setQ} placeholder={`Filter ${sel}: any value in any column`} /></div>
        <div className="panel-h"><div><h2>{sel}</h2><span className="small muted">{data ? `${data.total} rows${qq ? ` matching “${qq}”` : ''} · newest first · live from the database` : ''}</span></div>
          {data && data.total > 50 && <div className="row"><button className="btn sm" disabled={!page} onClick={() => setPage(page - 1)}>Previous</button>
            <span className="small">{page * 50 + 1}–{Math.min(data.total, (page + 1) * 50)}</span>
            <button className="btn sm" disabled={(page + 1) * 50 >= data.total} onClick={() => setPage(page + 1)}>Next</button></div>}</div>
        {data && <div className="table-wrap" style={{ maxHeight: '70vh' }}><table className="table" style={{ fontSize: 12.5 }}>
          <thead><tr>{data.columns.map((c) => <th key={c.column_name} title={c.data_type} style={{ position: 'sticky', top: 0, whiteSpace: 'nowrap' }}>{c.column_name}</th>)}</tr></thead>
          <tbody>{data.rows.map((r, i) => <tr key={i}>{data.columns.map((c) => <td key={c.column_name} style={{ whiteSpace: 'nowrap', maxWidth: 320, overflow: 'hidden', textOverflow: 'ellipsis' }} title={show(r[c.column_name])}>{show(r[c.column_name])}</td>)}</tr>)}</tbody>
        </table></div>}
      </section>
    </div>
  );
}

export function StorageBar({ s }) {
  const color = s.level === 'critical' ? 'var(--danger)' : s.level === 'warning' ? 'var(--warn)' : 'var(--ok)';
  return (
    <div className="panel panel-b stack">
      <div className="spread"><h3>Database space</h3><span className="num">{s.used_mb} MB of {s.limit_mb} MB ({s.used_pct}%)</span></div>
      <div style={{ height: 10, borderRadius: 5, background: 'var(--line-2)', overflow: 'hidden' }}>
        <div style={{ height: '100%', width: `${Math.min(100, s.used_pct)}%`, background: color }} /></div>
      {s.level !== 'ok' && <p style={{ color }}>{s.level === 'critical'
        ? 'Almost full. Upgrade the database plan now (Supabase Pro), or new patients and bills will stop saving.'
        : 'Getting full. Plan the upgrade to Supabase Pro within the next few weeks.'}</p>}
    </div>
  );
}

// Common departments a multi-speciality hospital adds; the admin can also type any other
const COMMON_DEPTS = [
  ['GENMED', 'General Medicine', 'జనరల్ మెడిసిన్', 'GM', '#0F766E'], ['GENSURG', 'General Surgery', 'జనరల్ సర్జరీ', 'GS', '#B45309'],
  ['OBG', 'Obstetrics & Gynaecology', 'ప్రసూతి & స్త్రీ వ్యాధులు', 'OG', '#BE185D'], ['ENT', 'ENT', 'చెవి, ముక్కు, గొంతు', 'EN', '#4D7C0F'],
  ['DERM', 'Dermatology', 'చర్మ వ్యాధులు', 'DE', '#A16207'], ['CARDIO', 'Cardiology', 'హృద్రోగ విభాగం', 'CA', '#B91C1C'],
  ['NEURO', 'Neurology', 'నరాల విభాగం', 'NE', '#4338CA'], ['PHYSIO', 'Physiotherapy', 'ఫిజియోథెరపీ', 'PT', '#0E7490'],
  ['DENTAL', 'Dental', 'దంత విభాగం', 'DN', '#475569'], ['OPHTH', 'Ophthalmology', 'కంటి విభాగం', 'OP', '#7C3AED'],
];
function AddDepartment({ existing, onClose, onDone }) {
  const [f, setF] = useState({ code: '', name: '', name_te: '', id_prefix: '', theme_color: '#0F766E', consult_fee: 500, revisit_free_days: 7 });
  const [run, busy] = useAction();
  const [tried, setTried] = useState(false);
  const used = new Set(existing.map((d) => d.code)), usedP = new Set(existing.map((d) => d.id_prefix));
  const pick = ([code, name, te, pre, col]) => setF({ ...f, code, name, name_te: te, id_prefix: pre, theme_color: col });
  const errs = {
    name: !f.name.trim() && 'Enter the department name',
    code: (!/^[A-Za-z]{2,12}$/.test(f.code) && 'Letters only, 2 to 12') || (used.has(f.code.toUpperCase()) && 'This code is already used'),
    id_prefix: (!/^[A-Za-z]{2}$/.test(f.id_prefix) && 'Exactly 2 letters') || (usedP.has(f.id_prefix.toUpperCase()) && 'This prefix is already used'),
  };
  const save = async () => { setTried(true); if (Object.values(errs).some(Boolean)) return;
    if (await run(() => api.post('/admin/departments', { ...f, consult_fee: Number(f.consult_fee), revisit_free_days: Number(f.revisit_free_days) }), `${f.name} added`)) onDone(); };
  const err = (k) => (tried ? errs[k] || undefined : undefined);
  const prefix = (f.id_prefix || '??').toUpperCase();
  return (
    <Modal wide title="Add a department" onClose={onClose} footer={<><span className="small muted grow">Patient IDs will look like <b className="num">{prefix}0000001</b></span>
      <button className="btn" onClick={onClose}>Cancel</button><button className="btn primary" disabled={busy} onClick={save}>Add department</button></>}>
      <div className="stack">
        <Field label="Quick pick"><div className="chip-pick">{COMMON_DEPTS.filter((d) => !used.has(d[0])).map((d) => <button key={d[0]} type="button" className={f.code === d[0] ? 'on' : ''} onClick={() => pick(d)}>{d[1]}</button>)}</div></Field>
        <div className="grid-2">
          <Field label="Department name" required error={err('name')}><input className="input" value={f.name} onChange={(e) => setF({ ...f, name: e.target.value })} /></Field>
          <Field label="Telugu name"><input className="input te" value={f.name_te} onChange={(e) => setF({ ...f, name_te: e.target.value })} /></Field>
        </div>
        <div className="grid-3">
          <Field label="Short code" required error={err('code')}><input className="input" value={f.code} maxLength={12} onChange={(e) => setF({ ...f, code: e.target.value.toUpperCase().replace(/[^A-Z]/g, '') })} placeholder="e.g. ENT" /></Field>
          <Field label="Patient-ID prefix" required error={err('id_prefix')}><input className="input" value={f.id_prefix} maxLength={2} onChange={(e) => setF({ ...f, id_prefix: e.target.value.toUpperCase().replace(/[^A-Z]/g, '') })} placeholder="e.g. EN" /></Field>
          <Field label="Colour"><div className="row"><input type="color" className="color-in" value={f.theme_color} onChange={(e) => setF({ ...f, theme_color: e.target.value })} /><span className="tag" style={{ background: `${f.theme_color}22`, color: f.theme_color }}>{f.name || 'Preview'}</span></div></Field>
        </div>
        <div className="grid-2">
          <Field label="Consultation fee (₹)" required><input className="input" type="number" min="0" value={f.consult_fee} onChange={(e) => setF({ ...f, consult_fee: e.target.value })} /></Field>
          <Field label="Free revisit within (days)"><input className="input" type="number" min="0" value={f.revisit_free_days} onChange={(e) => setF({ ...f, revisit_free_days: e.target.value })} /></Field>
        </div>
        <p className="small muted">Next: add the department's doctors under Staff (role Doctor, this department). The prefix cannot be changed once patients are registered.</p>
      </div>
    </Modal>
  );
}

export default function Admin() {
  const [tab, setTab] = useState('reports');
  const [staff, reloadS] = useLoad(() => api.get('/admin/staff'));
  const [depts, reloadD] = useLoad(() => api.get('/admin/departments'));
  const [[rFrom, rTo], setRRange] = useState(() => presetRange('30d'));
  const [rep] = useLoad(() => api.get(`/admin/reports/daily?from=${rFrom}&to=${rTo}`), [tab, rFrom, rTo]);
  const [store, reloadStore] = useLoad(() => (tab === 'storage' ? api.get('/admin/maintenance/storage') : Promise.resolve(null)), [tab]);
  const [audit] = useLoad(() => (tab === 'audit' ? api.get('/admin/audit') : Promise.resolve(null)), [tab]);
  const [edit, setEdit] = useState(null);
  const [newDept, setNewDept] = useState(null);
  const [run] = useAction();
  const [sq, setSq] = useState(''), [srole, setSrole] = useState('');
  const staffList = (staff || []).filter((s) => (!srole || s.role === srole) && rowMatches(s, sq));
  const [aq, setAq] = useState('');
  const auditList = (audit || []).filter((a) => rowMatches(a, aq));

  const days = {};
  for (const r of rep?.footfall || []) { const d = (days[r.day] ||= { op: 0, ip: 0, er: 0, rev: 0 }); d.op += r.op; d.ip += r.ip; d.er += r.er; }
  for (const r of rep?.revenue || []) (days[r.day] ||= { op: 0, ip: 0, er: 0, rev: 0 }).rev += Number(r.amount);
  const dayRows = Object.entries(days).sort().reverse();
  const maxRev = Math.max(1, ...dayRows.map(([, d]) => d.rev));
  const totalRev = dayRows.reduce((s, [, d]) => s + d.rev, 0);

  return (
    <div>
      <div className="page-head">
        <div><h1>Admin & reports</h1><p>Staff accounts, department settings, revenue and data housekeeping</p></div>
        <Tabs value={tab} onChange={(v) => { setTab(v); setSq(''); setAq(''); }} options={[['reports', 'Reports'], ['data', 'Data tables'], ['staff', 'Staff'], ['depts', 'Departments'], ['storage', 'Storage'], ['audit', 'Audit log']]} />
      </div>

      {tab === 'reports' && rep && <div className="stack-l">
        <div className="period-bar"><DateRange from={rFrom} to={rTo} onChange={(f, t) => setRRange([f, t])} /></div>
        <div className="figures">
          <div><b>{inr(totalRev)}</b><span>Collected, {rangeLabel(rFrom, rTo)}</span></div>
          <div><b>{dayRows.reduce((s, [, d]) => s + d.op, 0)}</b><span>OPD visits</span></div>
          <div><b>{dayRows.reduce((s, [, d]) => s + d.ip, 0)}</b><span>Admissions</span></div>
          <div><b>{rep.ip.avg_los_days ?? '—'}</b><span>Avg. stay (days)</span></div>
        </div>
        <div className="panel table-wrap scroll-y">{!dayRows.length ? <Empty title="No activity in this period" /> : <table className="table">
          <thead><tr><th>Day</th><th>OPD</th><th>Admissions</th><th>Emergency</th><th style={{ width: '40%' }}>Collected</th></tr></thead>
          <tbody>{dayRows.map(([d, v]) => <tr key={d}><td>{d}</td><td className="num">{v.op}</td><td className="num">{v.ip}</td><td className="num">{v.er}</td>
            <td><div className="row"><div style={{ height: 8, borderRadius: 4, background: 'var(--sky)', width: `${(v.rev / maxRev) * 70}%`, minWidth: 2 }} /><span className="num small">{inr(v.rev)}</span></div></td></tr>)}</tbody></table>}</div>
      </div>}

      {tab === 'data' && <DataTables />}

      {tab === 'staff' && <div className="stack">
        <button className="btn primary" style={{ justifySelf: 'start' }} onClick={() => setEdit({})}><Icon name="plus" />Add staff</button>
        <FilterBar q={sq} onQ={setSq} placeholder="Filter: name, mobile, email, department…" shown={staffList.length} total={staff?.length || 0}>
          <Select style={{ width: 170 }} value={srole} onChange={(e) => setSrole(e.target.value)} aria-label="Role"><option value="">Every role</option>{Object.entries(ROLE_LABEL).map(([k, l]) => <option key={k} value={k}>{l}</option>)}</Select>
        </FilterBar>
        <div className="panel table-wrap"><table className="table"><thead><tr><th>Name</th><th>Role</th><th>Department</th><th>Login</th><th></th></tr></thead>
          <tbody>{staffList.map((s) => <tr key={s.id} style={{ opacity: s.is_active ? 1 : .5 }}><td><b>{s.full_name}</b><div className="small muted">{s.designation}</div></td>
            <td>{ROLE_LABEL[s.role]}</td><td>{s.dept_code ? <DeptTag code={s.dept_code}>{s.dept_name}</DeptTag> : <span className="muted">All</span>}</td>
            <td className="small">{s.phone}<div className="muted">{s.email}</div></td>
            <td style={{ textAlign: 'right' }}><button className="btn sm" onClick={() => setEdit(s)}>Edit</button></td></tr>)}</tbody></table></div>
      </div>}

      {tab === 'depts' && <div className="stack">
        <div className="row wrap"><button className="btn primary" onClick={() => setNewDept({})}><Icon name="plus" />Add department</button>
          <span className="small muted">Each department gets its own patient-ID prefix, colour, fee, queue, tabs and TV column.</span></div>
        <div className="panel table-wrap"><table className="table"><thead><tr><th>Department</th><th>ID prefix</th><th>Telugu name</th><th>Colour</th><th>Consultation fee (₹)</th><th>Free revisit within</th><th>Shown</th></tr></thead>
        <tbody>{depts?.map((d) => <tr key={d.id} style={{ opacity: d.is_active ? 1 : .55 }}><td><DeptTag code={d.code}>{d.name}</DeptTag><div className="small muted">{d.code}</div></td>
          <td><span className="pid-badge num">{d.id_prefix || '—'}</span></td>
          <td><input className="input te" style={{ width: 150 }} defaultValue={d.name_te || ''} onBlur={(e) => e.target.value !== (d.name_te || '') && run(() => api.patch(`/admin/departments/${d.id}`, { name_te: e.target.value }), 'Saved').then(reloadD)} /></td>
          <td><input type="color" className="color-in" defaultValue={d.theme_color || '#0EA5E9'} aria-label={`Colour of ${d.name}`} onChange={(e) => { const v = e.target.value; clearTimeout(window.__dc); window.__dc = setTimeout(() => run(() => api.patch(`/admin/departments/${d.id}`, { theme_color: v }), 'Colour saved').then(() => { reloadD(); loadDeptColors(true); }), 400); }} /></td>
          <td><input className="input" style={{ width: 110 }} type="number" defaultValue={d.consult_fee} onBlur={(e) => Number(e.target.value) !== d.consult_fee && run(() => api.patch(`/admin/departments/${d.id}`, { consult_fee: Number(e.target.value) }), 'Fee updated').then(reloadD)} /></td>
          <td><div className="row"><input className="input" style={{ width: 80 }} type="number" defaultValue={d.revisit_free_days} onBlur={(e) => run(() => api.patch(`/admin/departments/${d.id}`, { revisit_free_days: Number(e.target.value) }), 'Saved').then(reloadD)} /> days</div></td>
          <td><label className="check"><input type="checkbox" checked={d.is_active} onChange={(e) => run(() => api.patch(`/admin/departments/${d.id}`, { is_active: e.target.checked }), e.target.checked ? `${d.name} shown` : `${d.name} hidden from desks`).then(reloadD)} />{d.is_active ? 'Active' : 'Hidden'}</label></td></tr>)}</tbody></table></div>
      </div>}
      {newDept && <AddDepartment existing={depts || []} onClose={() => setNewDept(null)} onDone={() => { setNewDept(null); reloadD(); loadDeptColors(true); }} />}

      {tab === 'storage' && <div className="stack">
        {store && <StorageBar s={store} />}
        <p className="muted">Timeline, notes, audit and WhatsApp logs are split by month. Old months can be detached and archived as compressed files without slowing the live system.</p>
        <button className="btn" style={{ justifySelf: 'start' }} onClick={() => run(() => api.post('/admin/maintenance/partitions'), 'Next 6 months prepared').then(reloadStore)}>Prepare next 6 months</button>
        <div className="panel table-wrap"><table className="table"><thead><tr><th>Table</th><th>Size</th><th>Rows (approx.)</th></tr></thead>
          <tbody>{store?.tables?.map((t) => <tr key={t.table}><td>{t.table}</td><td className="num">{t.size}</td><td className="num">{t.approx_rows < 0 ? '—' : t.approx_rows}</td></tr>)}</tbody></table></div>
      </div>}

      {tab === 'audit' && <FilterBar q={aq} onQ={setAq} placeholder="Filter: person, action, record…" shown={auditList.length} total={audit?.length || 0} />}
      {tab === 'audit' && <div className="panel table-wrap"><table className="table"><thead><tr><th>When</th><th>Who</th><th>Action</th><th>Record</th></tr></thead>
        <tbody>{auditList.map((a) => <tr key={a.id}><td className="small">{fmtDT(a.at)}</td><td>{a.full_name}</td><td>{a.action.replace('_', ' ')}</td><td className="small muted">{a.entity} #{a.entity_id}</td></tr>)}</tbody></table></div>}

      {edit && <StaffForm s={edit.id ? edit : null} depts={depts} onClose={() => setEdit(null)} onSaved={() => { setEdit(null); reloadS(); }} />}
    </div>
  );
}
