// API + realtime client. VITE_API_URL lets the app talk to an API on another host.
import { io } from 'socket.io-client';

/** Demo build runs from a file or an artifact page: hash routes, and the TV opens in the same tab */
export const DEMO = !!import.meta.env.VITE_DEMO;
export const tvLinkProps = DEMO ? {} : { target: '_blank', rel: 'noreferrer' };

export const API_BASE = (import.meta.env.VITE_API_URL || '').replace(/\/$/, '');
const KEY = 'ssh_session';

// Session lives in memory and, where the browser allows it, in localStorage (sandboxed pages may block storage)
let memSession;
export const session = {
  get: () => { if (memSession !== undefined) return memSession; try { return (memSession = JSON.parse(localStorage.getItem(KEY)) || null); } catch { return (memSession = null); } },
  set: (s) => { memSession = s; try { localStorage.setItem(KEY, JSON.stringify(s)); } catch {} },
  clear: () => { memSession = null; try { localStorage.removeItem(KEY); } catch {} },
};

export async function api(path, { method = 'GET', body, token } = {}) {
  const t = token ?? session.get()?.token;
  const res = await fetch(`${API_BASE}/api${path}`, {
    method,
    headers: { 'Content-Type': 'application/json', ...(t ? { Authorization: `Bearer ${t}` } : {}) },
    body: body !== undefined ? JSON.stringify(body) : undefined,
  });
  const data = await res.json().catch(() => ({}));
  if (res.status === 401 && t) { session.clear(); window.dispatchEvent(new Event('ssh:logout')); }
  if (!res.ok) throw new Error(data.error || `Request failed (${res.status})`);
  return data;
}
api.get = (p) => api(p);
api.post = (p, body) => api(p, { method: 'POST', body: body ?? {} });
api.patch = (p, body) => api(p, { method: 'PATCH', body });
api.del = (p) => api(p, { method: 'DELETE' });

let socket = null;
export function getSocket(opts) {
  if (socket) return socket;
  socket = io(API_BASE || undefined, { auth: opts || { token: session.get()?.token }, transports: ['websocket', 'polling'] });
  return socket;
}
export function closeSocket() { socket?.disconnect(); socket = null; }

// ---------- formatting ----------
export const inr = (n) => '₹' + Number(n || 0).toLocaleString('en-IN', { maximumFractionDigits: 2 });
export const ageOf = (dob) => (dob ? Math.floor((Date.now() - new Date(dob)) / 31557600000) : null);
export const fmtTime = (d) => (d ? new Date(d).toLocaleTimeString('en-IN', { hour: '2-digit', minute: '2-digit' }) : '');
export const fmtDate = (d) => (d ? new Date(d).toLocaleDateString('en-IN', { day: 'numeric', month: 'short', year: 'numeric' }) : '');
export const fmtDT = (d) => (d ? `${fmtDate(d)}, ${fmtTime(d)}` : '');
export const today = () => new Intl.DateTimeFormat('en-CA', { timeZone: 'Asia/Kolkata' }).format(new Date());

export const DEPT = {
  ORTHO: { cls: 'd-ortho', short: 'Ortho' },
  IVF: { cls: 'd-ivf', short: 'IVF' },
  PAED: { cls: 'd-paed', short: 'Paeds' },
};
export const deptCls = (code) => DEPT[code]?.cls || (code ? `d-x-${String(code).toLowerCase()}` : 'd-gen');

/** Departments added by the admin get their colour from the database (built-in three keep their tokens) */
let deptColorsLoaded = false;
export function loadDeptColors(force = false) {
  if (deptColorsLoaded && !force) return; deptColorsLoaded = true;
  api('/public/departments', { token: '' }).then((list) => {
    const css = (list || []).filter((d) => !DEPT[d.code] && /^#[0-9a-f]{6}$/i.test(d.theme_color || '')).map((d) => {
      const c = d.theme_color, k = `d-x-${d.code.toLowerCase()}`;
      DEPT[d.code] = { cls: k, short: d.name.split(/[ &]/)[0] };
      return `.${k}{--d:${c};--d-tint:color-mix(in srgb,${c} 13%,#fff);--d-deep:color-mix(in srgb,${c} 72%,#000)}`;
    }).join('');
    let el = document.getElementById('dept-colors');
    if (!el) { el = document.createElement('style'); el.id = 'dept-colors'; document.head.appendChild(el); }
    el.textContent = css;
  }).catch(() => { deptColorsLoaded = false; });
}

export const STAGE_LABEL = {
  registered: 'Fee pending', waiting: 'Waiting', in_consult: 'With doctor', investigations: 'At tests',
  revisit_waiting: 'Revisit – waiting', in_revisit: 'Revisit – with doctor', pharmacy: 'Pharmacy',
  admitted: 'Admitted', procedure_planned: 'Procedure planned', pre_op: 'Pre-op', in_procedure: 'In theatre',
  post_op: 'Post-op', discharge_initiated: 'Discharging', closed: 'Done', discharged: 'Discharged', referred: 'Referred', cancelled: 'Cancelled',
};
export const ROLE_LABEL = {
  admin: 'Administrator', doctor: 'Doctor', receptionist: 'Reception', nurse: 'Nursing', lab_tech: 'Laboratory',
  radiology_tech: 'Radiology', pharmacist: 'Pharmacy', billing: 'Billing',
};

/** Open an uploaded report (needs the auth header, so fetch → blob → new tab) */
export async function openFile(key) {
  const res = await fetch(`${API_BASE}/api/files/${key}`, { headers: { Authorization: `Bearer ${session.get()?.token}` } });
  if (!res.ok) return window.dispatchEvent(new CustomEvent('hms:notice', { detail: { title: 'Report file not found', body: 'The file may not have been uploaded yet. Ask the lab to attach it again.' } }));
  window.open(URL.createObjectURL(await res.blob()), '_blank');
}

/** Where a number on the top bar or the Overview leads, for this person's role (null = no screen for it) */
export function figureLink(kind, role) {
  const opd = ['receptionist', 'doctor', 'nurse', 'admin'].includes(role);
  const ip = ['receptionist', 'doctor', 'nurse', 'admin'].includes(role);
  const map = {
    opd: opd && '/opd',
    waiting: role === 'doctor' ? '/queue' : opd && '/opd?status=waiting',
    revisit: role === 'doctor' ? '/queue' : opd && '/opd?status=waiting',
    doctor: opd && '/opd?status=doctor',
    tests: ['lab_tech', 'radiology_tech'].includes(role) ? '/worklist' : opd && '/opd?status=tests',
    pharmacy: role === 'pharmacist' ? '/pharmacy' : opd && '/opd?status=pharmacy',
    admitted: ip && '/ip',
    beds: ['receptionist', 'nurse', 'doctor', 'admin'].includes(role) && '/beds?status=free',
    emergency: ip && '/ip?filter=emergency',
  };
  return map[kind] || null;
}
