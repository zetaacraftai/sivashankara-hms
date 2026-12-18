// After the single-file build: PGlite's own (unused) asset URLs get inlined by Vite as extra copies of the
// engine. We pass the engine in ourselves, so those copies are emptied to keep the file ~25 MB instead of ~70 MB.
import fs from 'node:fs';
const f = new URL('../dist-demo-single/demo.html', import.meta.url);
const s = fs.readFileSync(f, 'utf8');
const B64 = /[A-Za-z0-9+/=]/;
let out = '', i = 0, removed = 0;
for (;;) {
  const m = s.slice(i).search(/data:application\/(wasm|octet-stream);base64,/);
  if (m < 0) { out += s.slice(i); break; }
  const start = i + m, body = s.indexOf(',', start) + 1;
  let j = body;
  while (j < s.length && B64.test(s[j])) j++;
  out += s.slice(i, body);
  if (j - body < 100000) out += s.slice(body, j); else removed++;
  i = j;
}
fs.writeFileSync(f, out);
console.log(`demo.html: ${(s.length / 1e6).toFixed(1)} MB → ${(out.length / 1e6).toFixed(1)} MB (${removed} unused copies removed)`);
