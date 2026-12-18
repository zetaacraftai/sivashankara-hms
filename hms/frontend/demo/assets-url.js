// Multi-file build: PGlite engine files sit next to the page
import wasmUrl from '../node_modules/@electric-sql/pglite/dist/pglite.wasm?url';
import initdbUrl from '../node_modules/@electric-sql/pglite/dist/initdb.wasm?url';
import dataUrl from '../node_modules/@electric-sql/pglite/dist/pglite.data?url';
// (a host that cannot serve .data files gets the bundle as base64 text: pglite-data.txt)
const bytes = async (u) => {
  const r = await fetch(u);
  if (!u.endsWith('.txt')) return r.arrayBuffer();
  const s = atob((await r.text()).trim()); const b = new Uint8Array(s.length);
  for (let i = 0; i < s.length; i++) b[i] = s.charCodeAt(i);
  return b.buffer;
};
export async function loadEngine() {
  const [w, i, d] = await Promise.all([bytes(wasmUrl), bytes(initdbUrl), bytes(dataUrl)]);
  return { pgliteWasmModule: await WebAssembly.compile(w), initdbWasmModule: await WebAssembly.compile(i), fsBundle: new Blob([d]) };
}
