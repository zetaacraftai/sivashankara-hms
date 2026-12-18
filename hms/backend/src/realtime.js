// Real-time layer (Socket.io). Rooms:
//   staff:<id>  doctor:<id>  dept:<id>  role:<role>  hospital (all staff)
//   patient:<id> (portal)    display (TV screens, no login, names masked)
import { Server } from 'socket.io';
import { config, db, verify } from './core.js';

let io = null;

export function initRealtime(httpServer) {
  io = new Server(httpServer, { cors: { origin: config.corsOrigins.includes('*') ? true : config.corsOrigins } });
  io.on('connection', (socket) => {
    const { token, display } = socket.handshake.auth || {};
    if (display) { socket.join('display'); return; }
    let u;
    try { u = verify(token); } catch { socket.disconnect(true); return; }
    if (u.kind === 'staff') {
      socket.join(['hospital', `staff:${u.sub}`, `role:${u.role}`]);
      if (u.dept) socket.join(`dept:${u.dept}`);
      if (u.role === 'doctor') socket.join(`doctor:${u.sub}`);
    } else if (u.kind === 'patient') {
      for (const pid of u.pids || []) socket.join(`patient:${pid}`);
    }
  });
  return io;
}

export const emitTo = (room, event, data) => io?.to(room).emit(event, data);

const mask = (name) => name.split(' ').map(w => w[0] + '*'.repeat(Math.max(1, w.length - 1))).join(' ');

/** Queue snapshot for one doctor — ordered: in-room first, then emergencies, then by queued_at. */
export async function queueFor(doctorId) {
  return db.many(`SELECT * FROM v_live_queue WHERE doctor_id=$1
    ORDER BY (stage IN ('in_consult','in_revisit')) DESC, is_emergency DESC, queued_at`, [doctorId]);
}

/** Push fresh queue to everyone who cares: doctor, dept, reception, TV, and each waiting patient. */
export async function broadcastQueue(doctorId) {
  if (!io || !doctorId) return;
  const rows = await queueFor(doctorId);
  emitTo(`doctor:${doctorId}`, 'queue:update', { doctorId, rows });
  emitTo('hospital', 'queue:changed', { doctorId });
  emitTo('display', 'display:update', { doctorId, rows: rows.map(r => ({ token: r.token_no, name: mask(r.full_name), stage: r.stage })) });
  let ahead = 0;
  for (const r of rows) {
    emitTo(`patient:${r.patient_id}`, 'portal:queue', { encounterId: r.encounter_id, token: r.token_no, stage: r.stage, ahead });
    if (!['in_consult', 'in_revisit'].includes(r.stage)) ahead++;
  }
  broadcastCounts();
}

let countsTimer = null;
/** Live hospital counts — debounced so a burst of actions sends one update. */
export function broadcastCounts() {
  clearTimeout(countsTimer);
  countsTimer = setTimeout(() => {
    liveCounts().then(c => emitTo('hospital', 'counts:update', c)).catch(e => console.error('counts', e.message));
  }, 300);
}

export async function liveCounts() {
  const today = await db.one(`
    SELECT
      count(*) FILTER (WHERE kind='OP')                                              AS op_today,
      count(*) FILTER (WHERE kind='OP' AND stage IN ('registered','waiting'))        AS waiting,
      count(*) FILTER (WHERE stage IN ('in_consult','in_revisit'))                   AS in_consult,
      count(*) FILTER (WHERE stage='investigations')                                 AS investigations,
      count(*) FILTER (WHERE stage='revisit_waiting')                                AS revisit,
      count(*) FILTER (WHERE stage='pharmacy')                                       AS pharmacy,
      count(*) FILTER (WHERE kind='OP' AND stage='closed')                           AS op_done,
      count(*) FILTER (WHERE is_emergency)                                           AS emergency_today
    FROM encounters WHERE visit_date = (now() AT TIME ZONE 'Asia/Kolkata')::date`);
  const ip = await db.one(`
    SELECT count(*) FILTER (WHERE e.closed_at IS NULL)                                AS ip_current,
           count(*) FILTER (WHERE a.admitted_at::date = current_date)                 AS admitted_today,
           count(*) FILTER (WHERE a.discharged_at::date = current_date)               AS discharged_today
    FROM admissions a JOIN encounters e ON e.id=a.encounter_id
    WHERE e.closed_at IS NULL OR a.discharged_at::date = current_date OR a.admitted_at::date = current_date`);
  const beds = await db.one(`SELECT count(*) AS total, count(*) FILTER (WHERE status='free') AS free,
      count(*) FILTER (WHERE status='occupied') AS occupied FROM beds`);
  const byDept = await db.many(`
    SELECT d.id, d.code, d.name, d.theme_color,
      count(e.*) FILTER (WHERE e.kind='OP' AND e.visit_date=(now() AT TIME ZONE 'Asia/Kolkata')::date) AS op_today,
      count(e.*) FILTER (WHERE e.stage IN ('waiting','revisit_waiting') AND e.visit_date=(now() AT TIME ZONE 'Asia/Kolkata')::date) AS waiting,
      count(e.*) FILTER (WHERE e.kind='IP' AND e.closed_at IS NULL) AS ip_current
    FROM departments d LEFT JOIN encounters e ON e.dept_id=d.id
      AND (e.visit_date=(now() AT TIME ZONE 'Asia/Kolkata')::date OR e.closed_at IS NULL)
    WHERE d.is_active GROUP BY d.id ORDER BY d.id`);
  const pendingLab = await db.one(`SELECT count(*) AS n FROM investigation_orders WHERE status IN ('billed','sample_collected','in_progress')`);
  const pendingRx  = await db.one(`SELECT count(*) AS n FROM prescriptions rx JOIN encounters e ON e.id=rx.encounter_id
    WHERE NOT rx.dispensed AND (e.stage='pharmacy' OR (e.kind='IP' AND e.closed_at IS NULL))`);
  return { ...today, ...ip, beds, byDept, pending_investigations: pendingLab.n, pending_prescriptions: pendingRx.n, at: new Date().toISOString() };
}
