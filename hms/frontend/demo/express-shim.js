// Minimal Express-compatible router so the REAL backend route files run inside the browser demo.
function compile(path) {
  const keys = [];
  const src = path.replace(/\/\*(\w+)/g, (_, k) => { keys.push(k); return '/(.*)'; })
    .replace(/:(\w+)/g, (_, k) => { keys.push(k); return '([^/]+)'; });
  return { re: new RegExp(`^${src === '/' ? '/?' : src}/?$`), keys };
}
function prefixMatch(prefix, path) {
  if (!prefix || prefix === '/') return path;
  if (path === prefix) return '/';
  if (path.startsWith(prefix + '/')) return path.slice(prefix.length);
  return null;
}
async function runChain(handlers, req, res) {
  for (const h of handlers) {
    if (h && typeof h.handle === 'function') { if (await h.handle(req, res)) return true; continue; }
    let called = false, err;
    await h(req, res, (e) => { called = true; err = e; });
    if (err) throw err;
    if (res.finished) return true;
    if (!called) return true;
  }
  return false;
}
export function Router() {
  const stack = [];
  const router = {};
  router.use = (...args) => { const path = typeof args[0] === 'string' ? args.shift() : null; stack.push({ path, handlers: args }); return router; };
  for (const m of ['get', 'post', 'patch', 'put', 'delete'])
    router[m] = (path, ...handlers) => { stack.push({ method: m.toUpperCase(), route: compile(path), handlers }); return router; };
  router.handle = async (req, res) => {
    for (const layer of stack) {
      if (!layer.method) {
        const rest = prefixMatch(layer.path, req.path);
        if (rest === null) continue;
        const saved = req.path; req.path = rest;
        try { if (await runChain(layer.handlers, req, res)) return true; } finally { req.path = saved; }
        continue;
      }
      if (layer.method !== req.method) continue;
      const m = layer.route.re.exec(req.path);
      if (!m) continue;
      req.params = {};
      layer.route.keys.forEach((k, i) => { const v = decodeURIComponent(m[i + 1] || ''); req.params[k] = k === 'key' ? v.split('/') : v; });
      if (await runChain(layer.handlers, req, res)) return true;
    }
    return false;
  };
  return router;
}
const express = () => Router();
express.Router = Router;
express.raw = () => (_req, _res, next) => next();
express.json = () => (_req, _res, next) => next();
express.static = () => (_req, _res, next) => next();
export default express;

export function makeRes() {
  return {
    statusCode: 200, body: undefined, finished: false,
    status(n) { this.statusCode = n; return this; },
    json(b) { this.body = b; this.finished = true; return this; },
    send(b) { this.body = b; this.finished = true; return this; },
    sendFile() { this.statusCode = 404; this.body = { error: 'Report files are not stored in the demo' }; this.finished = true; },
  };
}
