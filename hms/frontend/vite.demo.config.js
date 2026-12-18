// Builds the self-contained demo: the real HMS app + the real backend routes + PGlite, no server needed.
//   npx vite build -c vite.demo.config.js                 → dist-demo/ (multi-file)
//   SINGLE=1 npx vite build -c vite.demo.config.js        → dist-demo-single/demo.html (one file)
import { defineConfig } from 'vite';
import react from '@vitejs/plugin-react';
import { fileURLToPath } from 'node:url';
import fs from 'node:fs';
import path from 'node:path';

const here = (p) => fileURLToPath(new URL(p, import.meta.url));
const SINGLE = !!process.env.SINGLE;
const pgDist = here('./node_modules/@electric-sql/pglite/dist/');

const inlinePglite = {
  name: 'pglite-inline',
  resolveId: (id) => (id === 'virtual:pglite-inline' ? '\0pglite-inline' : null),
  load(id) {
    if (id !== '\0pglite-inline') return null;
    const b = (f) => fs.readFileSync(path.join(pgDist, f)).toString('base64');
    return `export const wasm=${JSON.stringify(b('pglite.wasm'))};export const initdb=${JSON.stringify(b('initdb.wasm'))};export const data=${JSON.stringify(b('pglite.data'))};`;
  },
};

export default defineConfig(async () => {
  const plugins = [react(), inlinePglite];
  if (SINGLE) plugins.push((await import('vite-plugin-singlefile')).viteSingleFile());
  return {
    base: './',
    plugins,
    define: { 'import.meta.env.VITE_DEMO': JSON.stringify('1'), 'process.env': '{}' },
    resolve: {
      alias: [
        { find: /^\.{1,2}\/core\.js$/, replacement: here('./demo/core-shim.js') },
        { find: /^express$/, replacement: here('./demo/express-shim.js') },
        { find: /^socket\.io(-client)?$/, replacement: here('./demo/socket-bus.js') },
        { find: /^node:(fs\/promises|path)$/, replacement: here('./demo/node-stubs.js') },
        { find: /^bcryptjs$/, replacement: here('./node_modules/bcryptjs/index.js') },
        { find: 'demo-assets', replacement: here(SINGLE ? './demo/assets-inline.js' : './demo/assets-url.js') },
      ],
    },
    optimizeDeps: { exclude: ['@electric-sql/pglite'] },
    build: {
      outDir: SINGLE ? 'dist-demo-single' : 'dist-demo',
      emptyOutDir: true,
      target: 'es2022',
      chunkSizeWarningLimit: 40000,
      assetsInlineLimit: SINGLE ? (file) => !/\.(wasm|data)$/.test(file) : 0,
      rollupOptions: { input: here('./demo.html') },
    },
  };
});
