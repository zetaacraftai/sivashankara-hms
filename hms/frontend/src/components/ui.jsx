import { Children, createContext, isValidElement, useCallback, useContext, useEffect, useLayoutEffect, useRef, useState } from 'react';
import { createPortal } from 'react-dom';
import { getSocket, STAGE_LABEL, deptCls } from '../api.js';

// ---------- Icons (inline, stroke) ----------
const P = {
  home: 'M3 11l9-7 9 7v9a1 1 0 01-1 1h-5v-6H9v6H4a1 1 0 01-1-1z',
  desk: 'M4 7h16v4H4zM6 11v9M18 11v9M9 4h6v3H9z',
  queue: 'M4 6h16M4 12h10M4 18h7M18 15v6M15 18h6',
  bed: 'M3 18v-8M3 14h18v4M21 18v-5a3 3 0 00-3-3h-7v4M7 12a2 2 0 100-4 2 2 0 000 4z',
  flask: 'M9 3h6M10 3v6L4.5 18.5A1.6 1.6 0 006 21h12a1.6 1.6 0 001.5-2.5L14 9V3M7 15h10',
  pill: 'M10.5 20.5a5 5 0 01-7-7l6-6a5 5 0 017 7zM8.5 8.5l7 7',
  bill: 'M6 3h12v18l-3-2-3 2-3-2-3 2zM9 8h6M9 12h6M9 16h3',
  heart: 'M12 20s-7-4.4-7-10a4 4 0 017-2.6A4 4 0 0119 10c0 5.6-7 10-7 10z',
  bell: 'M6 8a6 6 0 1112 0c0 7 3 8 3 8H3s3-1 3-8M10 20a2 2 0 004 0',
  search: 'M11 18a7 7 0 100-14 7 7 0 000 14zM21 21l-5-5',
  users: 'M16 20v-1a4 4 0 00-4-4H6a4 4 0 00-4 4v1M9 11a4 4 0 100-8 4 4 0 000 8zM22 20v-1a4 4 0 00-3-3.9M16 3.1a4 4 0 010 7.8',
  chart: 'M4 20V10M10 20V4M16 20v-7M22 20H2',
  cal: 'M4 6h16v15H4zM4 10h16M8 3v4M16 3v4',
  plus: 'M12 5v14M5 12h14',
  x: 'M6 6l12 12M18 6L6 18',
  menu: 'M4 6h16M4 12h16M4 18h16',
  tv: 'M3 5h18v12H3zM8 21h8M12 17v4',
  siren: 'M7 18v-6a5 5 0 0110 0v6M5 18h14v3H5zM12 2v2M4.2 5.2l1.4 1.4M19.8 5.2l-1.4 1.4',
  scalpel: 'M14 4l6 6-9 9H5v-6zM12 6l6 6',
  history: 'M3 12a9 9 0 109-9 9.7 9.7 0 00-6.7 2.8L3 8M3 3v5h5M12 7v5l3 3',
  logout: 'M15 4h4a1 1 0 011 1v14a1 1 0 01-1 1h-4M10 17l5-5-5-5M15 12H3',
  check: 'M5 12l5 5L20 7',
  phone: 'M5 4h4l2 5-2.5 1.5a11 11 0 005 5L15 13l5 2v4a2 2 0 01-2 2A16 16 0 013 6a2 2 0 012-2',
  chev: 'M6 9l6 6 6-6',
  print: 'M7 9V3h10v6M7 17H4v-7h16v7h-3M7 14h10v7H7z',
  rx: 'M5 3v14M5 3h6a4 4 0 010 8H5M9 11l9 10M18 13l-6 8',
  alert: 'M12 3l10 18H2zM12 10v5M12 18v.5',
  copy: 'M9 9h11v11H9zM5 15H4V4h11v1',
};
export function Icon({ name, ...p }) {
  return <svg viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.8" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true" {...p}><path d={P[name]} /></svg>;
}
export const Cross = () => <svg viewBox="0 0 24 24" fill="#fff" aria-hidden="true"><path d="M9 3h6v6h6v6h-6v6H9v-6H3V9h6z" /></svg>;

// ---------- Toasts ----------
const ToastCtx = createContext(() => {});
export function ToastProvider({ children }) {
  const [items, set] = useState([]);
  const push = useCallback((text, kind = 'info') => {
    const id = Math.random();
    set((x) => [...x, { id, text, kind }]);
    setTimeout(() => set((x) => x.filter((t) => t.id !== id)), kind === 'error' ? 6000 : 3500);
  }, []);
  return (
    <ToastCtx.Provider value={push}>
      {children}
      <div className="toasts" role="status">{items.map((t) => <div key={t.id} className={`toast ${t.kind}`}>{t.text}</div>)}</div>
    </ToastCtx.Provider>
  );
}
export const useToast = () => useContext(ToastCtx);

// ---------- Data hooks ----------
/** Load data; reload() to refresh. Errors are shown via toast. */
export function useLoad(fn, deps = []) {
  const [data, setData] = useState(null);
  const [loading, setLoading] = useState(true);
  const toast = useToast();
  const ref = useRef(fn); ref.current = fn;
  const reload = useCallback(async () => {
    try { setData(await ref.current()); } catch (e) { toast(e.message, 'error'); } finally { setLoading(false); }
  }, []); // eslint-disable-line
  useEffect(() => { setLoading(true); reload(); }, deps); // eslint-disable-line
  return [data, reload, loading, setData];
}
/** Wrap an action: shows success / error toast, returns result. */
export function useAction() {
  const toast = useToast();
  const [busy, setBusy] = useState(false);
  const run = useCallback(async (fn, okText) => {
    setBusy(true);
    try { const r = await fn(); if (okText) toast(okText); return r; } catch (e) { toast(e.message, 'error'); return undefined; } finally { setBusy(false); }
  }, [toast]);
  return [run, busy];
}
export function useSocket(event, handler) {
  const h = useRef(handler); h.current = handler;
  useEffect(() => {
    const s = getSocket();
    const fn = (d) => h.current(d);
    const evs = [].concat(event);
    evs.forEach((e) => s.on(e, fn));
    return () => evs.forEach((e) => s.off(e, fn));
  }, [String(event)]); // eslint-disable-line
}

/** Keep a screen current: refresh on any change anywhere in the hospital, plus every 20 s as a safety net. */
export function useLive(fn, extra = []) {
  const f = useRef(fn); f.current = fn;
  useSocket(['flow:changed', ...[].concat(extra)], () => f.current());
  useEffect(() => {
    const t = setInterval(() => { if (document.visibilityState === 'visible') f.current(); }, 20000);
    return () => clearInterval(t);
  }, []);
}

// ---------- Building blocks ----------
export function Modal({ title, onClose, children, footer, wide }) {
  useEffect(() => {
    const k = (e) => e.key === 'Escape' && onClose?.();
    window.addEventListener('keydown', k);
    return () => window.removeEventListener('keydown', k);
  }, [onClose]);
  return (
    <div className="overlay" onMouseDown={(e) => e.target === e.currentTarget && onClose?.()}>
      <div className={`modal ${wide ? 'wide' : ''}`} role="dialog" aria-modal="true" aria-label={typeof title === 'string' ? title : undefined}>
        <div className="modal-h"><h2>{title}</h2><button className="btn ghost sm" onClick={onClose} aria-label="Close"><Icon name="x" /></button></div>
        <div className="modal-b">{children}</div>
        {footer && <div className="modal-f">{footer}</div>}
      </div>
    </div>
  );
}
export const Field = ({ label, children, className = '', required, error }) => (
  <label className={`field ${error ? 'invalid' : ''} ${className}`}>
    <span>{label}{required && <i className="req" aria-hidden="true">*</i>}</span>{children}
    {error && <em className="field-err">{error}</em>}
  </label>);
export const Empty = ({ title, children }) => <div className="empty"><b>{title}</b>{children}</div>;
export const DeptTag = ({ code, children }) => <span className={`tag dept-tag ${deptCls(code)}`}>{children || code}</span>;

export function StageTag({ stage }) {
  const kind = { registered: 'warn', investigations: 'warn', revisit_waiting: 'accent', in_consult: 'ok', in_revisit: 'ok', in_procedure: 'danger',
    pharmacy: 'accent', closed: '', discharged: 'ok', referred: 'warn', cancelled: 'danger' }[stage] ?? 'accent';
  return <span className={`tag ${kind}`}>{STAGE_LABEL[stage] || stage}</span>;
}
export function Seg({ value, onChange, options }) {
  return <div className="seg" role="tablist">{options.map(([v, l]) =>
    <button key={v} type="button" role="tab" aria-selected={value === v} className={value === v ? 'on' : ''} onClick={() => onChange(v)}>{l}</button>)}</div>;
}

// ---------- Journey rail: the doctor's flow on every visit ----------
const OP_STOPS = ['Reception', 'Consultation', 'Tests', 'Revisit', 'Pharmacy', 'Home'];
const OP_AT = { registered: 0, waiting: 1, in_consult: 1, investigations: 2, revisit_waiting: 3, in_revisit: 3, pharmacy: 4, closed: 5, cancelled: 0 };
const IP_STOPS = ['Admitted', 'Procedure reg.', 'Pre-op tests', 'Procedure', 'Post-op', 'Discharge'];
const IP_AT = { admitted: 0, procedure_planned: 1, pre_op: 2, in_procedure: 3, post_op: 4, discharge_initiated: 5, discharged: 5, referred: 5 };

export function Journey({ kind, stage, outcome, dept, labels }) {
  const stops = [...(labels || (kind === 'IP' ? IP_STOPS : OP_STOPS))];
  const at = (kind === 'IP' ? IP_AT : OP_AT)[stage] ?? 0;
  const finished = ['closed', 'discharged', 'referred'].includes(stage);
  if (kind !== 'IP' && outcome === 'admitted') stops[5] = 'Admitted';
  if (stage === 'referred') stops[5] = 'Referred out';
  return (
    <div className={`journey ${deptCls(dept)}`} aria-label={`Patient journey: ${stops[at]}`}>
      {stops.map((s, i) => (
        <div key={s} className={`stop ${i < at || (finished && i === at) ? 'done' : i === at ? 'now' : ''}`}>
          <div className="dot" />{s}
        </div>
      ))}
    </div>
  );
}

export function SearchBox({ value, onChange, placeholder, autoFocus, id }) {
  return (
    <div style={{ position: 'relative' }}>
      <Icon name="search" style={{ position: 'absolute', left: 12, top: 11, width: 18, color: 'var(--ink-3)' }} />
      <input id={id} className="input" style={{ paddingLeft: 38 }} value={value} autoFocus={autoFocus} placeholder={placeholder}
        onChange={(e) => onChange(e.target.value)} />
    </div>
  );
}

// ---------- Select: a styled dropdown that takes <option> children like a native <select> ----------
const textOf = (c) => Array.isArray(c) ? c.map(textOf).join('') : c == null || c === false ? '' : isValidElement(c) ? textOf(c.props.children) : String(c);
function optionsOf(children) {
  const out = [];
  Children.toArray(children).forEach((el) => {
    if (!isValidElement(el)) return;
    if (el.type === 'option') out.push({ value: String(el.props.value ?? textOf(el.props.children)), label: textOf(el.props.children), disabled: el.props.disabled });
    else if (el.props?.children) out.push(...optionsOf(el.props.children));
  });
  return out;
}
export function Select({ value, onChange, children, style, className = '', disabled, ...rest }) {
  const opts = optionsOf(children);
  const v = value == null ? '' : String(value);
  const cur = opts.find((o) => o.value === v) || opts[0];
  const [open, setOpen] = useState(false);
  const [hi, setHi] = useState(0);
  const [pos, setPos] = useState(null);
  const btn = useRef(null), list = useRef(null);
  const place = () => {
    const r = btn.current.getBoundingClientRect();
    const below = window.innerHeight - r.bottom, h = Math.min(300, opts.length * 38 + 12);
    setPos({ left: r.left, width: Math.max(r.width, 190), top: below > h + 8 || below > r.top ? r.bottom + 6 : r.top - h - 6 });
  };
  useLayoutEffect(() => { if (open) { place(); setHi(Math.max(0, opts.findIndex((o) => o.value === v))); } }, [open]); // eslint-disable-line
  useEffect(() => {
    if (!open) return;
    const off = (e) => { if (!list.current?.contains(e.target) && !btn.current?.contains(e.target)) setOpen(false); };
    const scr = (e) => { if (!list.current?.contains(e.target)) setOpen(false); };
    document.addEventListener('mousedown', off); window.addEventListener('scroll', scr, true); window.addEventListener('resize', scr);
    return () => { document.removeEventListener('mousedown', off); window.removeEventListener('scroll', scr, true); window.removeEventListener('resize', scr); };
  }, [open]);
  useEffect(() => { if (open) list.current?.querySelector('[data-hi="1"]')?.scrollIntoView({ block: 'nearest' }); }, [hi, open]);
  const pick = (o) => { if (o.disabled) return; setOpen(false); btn.current?.focus(); if (o.value !== v) onChange?.({ target: { value: o.value } }); };
  const key = (e) => {
    if (['ArrowDown', 'ArrowUp'].includes(e.key)) { e.preventDefault(); if (!open) return setOpen(true); setHi((h) => (h + (e.key === 'ArrowDown' ? 1 : -1) + opts.length) % opts.length); }
    else if (e.key === 'Enter' || e.key === ' ') { e.preventDefault(); open ? pick(opts[hi]) : setOpen(true); }
    else if (e.key === 'Escape' && open) { e.stopPropagation(); setOpen(false); }
    else if (e.key.length === 1) { const i = opts.findIndex((o) => o.label.toLowerCase().startsWith(e.key.toLowerCase())); if (i >= 0) { setHi(i); if (!open) pick(opts[i]); } }
  };
  return (
    <>
      <button type="button" ref={btn} className={`input select ${open ? 'open' : ''} ${className}`} style={style} disabled={disabled}
        aria-haspopup="listbox" aria-expanded={open} aria-label={rest['aria-label']} onClick={() => setOpen(!open)} onKeyDown={key}>
        <span className={`grow ${!cur || cur.value === '' ? 'ph' : ''}`}>{cur?.label || ''}</span><Icon name="chev" />
      </button>
      {open && pos && createPortal(
        <div ref={list} className="select-list" role="listbox" style={{ left: pos.left, top: pos.top, width: pos.width }}>
          {opts.map((o, i) => (
            <div key={o.value + i} role="option" aria-selected={o.value === v} data-hi={i === hi ? '1' : '0'}
              className={`${o.value === v ? 'on' : ''} ${i === hi ? 'hi' : ''} ${o.disabled ? 'dis' : ''}`}
              onMouseEnter={() => setHi(i)} onMouseDown={(e) => e.preventDefault()} onClick={() => pick(o)}>
              <span className="grow">{o.label}</span>{o.value === v && <Icon name="check" />}
            </div>))}
        </div>, document.body)}
    </>
  );
}

// ---------- Choice: pill buttons for short lists (gender, language, blood group…) ----------
export function Choice({ value, onChange, options, cls = '' }) {
  return <div className={`choice ${cls}`} role="radiogroup">{options.map(([v, l, extra]) =>
    <button key={v} type="button" role="radio" aria-checked={String(value) === String(v)} className={`${String(value) === String(v) ? 'on' : ''} ${extra || ''}`}
      onClick={() => onChange(v)}>{l}</button>)}</div>;
}

// ---------- Tabs with counts (data views) ----------
export function Tabs({ value, onChange, options }) {
  return <div className="tabs" role="tablist">{options.map(([v, l, n, dept]) =>
    <button key={v} type="button" role="tab" aria-selected={value === v} className={`${value === v ? 'on' : ''} ${dept ? deptCls(dept) : ''}`} onClick={() => onChange(v)}>
      {dept && <i className="tab-dot" />}{l}{n != null && <span className="tab-n">{n}</span>}</button>)}</div>;
}
/** Department tabs: All · Ortho · IVF · Paediatrics (with counts if given) */
export function DeptTabs({ depts, value, onChange, counts }) {
  const opts = [['', 'All departments', counts ? Object.values(counts).reduce((a, b) => a + b, 0) : undefined],
    ...(depts || []).filter((d) => d.is_active !== false).map((d) => [String(d.id), d.name, counts ? counts[d.id] || 0 : undefined, d.code])];
  return <Tabs value={String(value || '')} onChange={onChange} options={opts} />;
}

// ---------- In-app confirmation (replaces the browser's confirm / alert boxes) ----------
const ConfirmCtx = createContext(async () => false);
export function ConfirmProvider({ children }) {
  const [ask, setAsk] = useState(null);
  const confirm = useCallback((o) => new Promise((resolve) => setAsk({ ...(typeof o === 'string' ? { title: o } : o), resolve })), []);
  const done = (ok) => { ask?.resolve(ok); setAsk(null); };
  useEffect(() => {
    const n = (e) => confirm({ ...e.detail, notice: true });
    window.addEventListener('hms:notice', n); return () => window.removeEventListener('hms:notice', n);
  }, [confirm]);
  useEffect(() => {
    if (!ask) return;
    const k = (e) => { if (e.key === 'Escape') done(false); if (e.key === 'Enter') done(true); };
    window.addEventListener('keydown', k); return () => window.removeEventListener('keydown', k);
  }); // eslint-disable-line
  return (
    <ConfirmCtx.Provider value={confirm}>
      {children}
      {ask && (
        <div className="overlay" onMouseDown={(e) => e.target === e.currentTarget && done(false)}>
          <div className={`confirm ${ask.danger ? 'is-danger' : ''}`} role="alertdialog" aria-modal="true" aria-label={ask.title}>
            <div className="confirm-icon"><Icon name={ask.danger ? 'alert' : ask.icon || 'check'} /></div>
            <h2>{ask.title}</h2>
            {ask.body && <p>{ask.body}</p>}
            <div className="confirm-f">
              {!ask.notice && <button className="btn" onClick={() => done(false)}>{ask.cancelText || 'Go back'}</button>}
              <button className={`btn ${ask.danger ? 'btn-danger' : 'primary'}`} autoFocus onClick={() => done(true)}>{ask.confirmText || (ask.notice ? 'OK' : 'Confirm')}</button>
            </div>
          </div>
        </div>)}
    </ConfirmCtx.Provider>
  );
}
export const useConfirm = () => useContext(ConfirmCtx);

// ---------- Table filters ----------
/** true when any value in the row (nested too) contains every word typed */
export function rowMatches(row, q) {
  if (!q) return true;
  const hay = JSON.stringify(row).toLowerCase();
  return q.toLowerCase().split(/\s+/).filter(Boolean).every((w) => hay.includes(w));
}
/** Search box + optional filter controls + "showing N of M" for any list or table */
export function FilterBar({ q, onQ, placeholder = 'Filter: name, ID, mobile, doctor…', shown, total, children }) {
  return (
    <div className="filter-bar">
      <div className="filter-search"><Icon name="search" /><input className="input" value={q} onChange={(e) => onQ(e.target.value)} placeholder={placeholder} aria-label="Filter this list" />
        {q && <button type="button" className="btn ghost sm" onClick={() => onQ('')} aria-label="Clear filter"><Icon name="x" /></button>}</div>
      {children}
      {total != null && <span className="small muted filter-count">{shown === total ? `${total} shown` : `${shown} of ${total} shown`}</span>}
    </div>
  );
}

// ---------- Arrivals: rows that just reached this screen are highlighted for 90 s ----------
export function useArrivals(list, keyOf) {
  const seen = useRef(null);
  const [fresh, setFresh] = useState({});
  useEffect(() => {
    if (!list) return;
    const keys = list.map(keyOf);
    if (seen.current === null) { seen.current = new Set(keys); return; }
    const added = keys.filter((k) => !seen.current.has(k));
    keys.forEach((k) => seen.current.add(k));
    if (added.length) { const until = Date.now() + 90000; setFresh((f) => ({ ...f, ...Object.fromEntries(added.map((k) => [k, until])) })); }
  }, [list]); // eslint-disable-line
  useEffect(() => {
    const t = setInterval(() => setFresh((f) => {
      const now = Date.now(), keep = Object.entries(f).filter(([, u]) => u > now);
      return keep.length === Object.keys(f).length ? f : Object.fromEntries(keep);
    }), 5000);
    return () => clearInterval(t);
  }, []);
  return (row) => !!fresh[keyOf(row)];
}
export const NewTag = () => <span className="tag new-tag">New</span>;
