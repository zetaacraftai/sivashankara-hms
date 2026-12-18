// Demo tokens: signed only in the sense that they live in this browser. Never used outside the demo.
const enc = (o) => btoa(unescape(encodeURIComponent(JSON.stringify(o))));
const dec = (s) => JSON.parse(decodeURIComponent(escape(atob(s))));
export default {
  sign(payload, _secret, opts = {}) {
    const h = parseInt(String(opts.expiresIn || '12h'), 10) || 12;
    return 'demo.' + enc({ ...payload, exp: Date.now() + h * 3600000 });
  },
  verify(token) {
    if (!token || !token.startsWith('demo.')) throw new Error('bad token');
    const p = dec(token.slice(5));
    if (p.exp < Date.now()) throw new Error('expired');
    return p;
  },
};
