// Single-file build: PGlite engine embedded as base64 so the HTML works offline by double-click
import { wasm, initdb, data } from 'virtual:pglite-inline';
const dec = (b) => { const s = atob(b); const u = new Uint8Array(s.length); for (let i = 0; i < s.length; i++) u[i] = s.charCodeAt(i); return u; };
export async function loadEngine() {
  return { pgliteWasmModule: await WebAssembly.compile(dec(wasm)), initdbWasmModule: await WebAssembly.compile(dec(initdb)), fsBundle: new Blob([dec(data)]) };
}
