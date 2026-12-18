import { createContext, useCallback, useContext, useEffect, useRef, useState } from 'react';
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
export const Field = ({ label, children, className = '' }) => <label className={`field ${className}`}><span>{label}</span>{children}</label>;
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

export function SearchBox({ value, onChange, placeholder, autoFocus }) {
  return (
    <div style={{ position: 'relative' }}>
      <Icon name="search" style={{ position: 'absolute', left: 12, top: 11, width: 18, color: 'var(--ink-3)' }} />
      <input className="input" style={{ paddingLeft: 38 }} value={value} autoFocus={autoFocus} placeholder={placeholder}
        onChange={(e) => onChange(e.target.value)} />
    </div>
  );
}
