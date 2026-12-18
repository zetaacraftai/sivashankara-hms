// In-page replacement for Socket.io: server side (used by backend realtime.js) and client side (used by the app).
const clients = new Set();
let onConnect = null;

export class Server {
  constructor() {}
  on(ev, fn) { if (ev === 'connection') { onConnect = fn; clients.forEach((c) => c._connect()); } }
  to(room) { return { emit: (event, data) => deliver(room, event, data) }; }
}
function deliver(room, event, data) {
  const copy = JSON.parse(JSON.stringify(data ?? null));
  setTimeout(() => clients.forEach((c) => c.rooms.has(room) && c._fire(event, copy)), 0);
}

export function io(_url, opts = {}) {
  const handlers = {};
  const c = {
    rooms: new Set(), connected: false,
    handshake: { auth: opts.auth || {} },
    join(r) { [].concat(r).forEach((x) => c.rooms.add(x)); },
    disconnect() { clients.delete(c); c.connected = false; },
    on(ev, fn) { (handlers[ev] ||= new Set()).add(fn); return c; },
    off(ev, fn) { if (fn) handlers[ev]?.delete(fn); else delete handlers[ev]; return c; },
    emit() {},
    _fire(ev, d) { handlers[ev]?.forEach((fn) => fn(d)); },
    _connect() { if (!c.connected && onConnect) { c.connected = true; onConnect(c); } },
  };
  clients.add(c);
  c._connect();
  return c;
}
export default io;
