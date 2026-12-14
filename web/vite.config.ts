import { defineConfig } from 'vite';
import { readFileSync } from 'node:fs';
import { resolve } from 'node:path';

// Every generated page is a separate entry, so each has its own HTML for Google.
const slugs: string[] = JSON.parse(readFileSync(resolve(__dirname, 'pages.json'), 'utf8'));

export default defineConfig({
  base: process.env.BASE_PATH || '/cuttrace/',
  build: {
    target: 'es2022',
    rollupOptions: {
      input: Object.fromEntries(slugs.map((s) => [s || 'home', resolve(__dirname, s ? `${s}/index.html` : 'index.html')])),
    },
  },
  worker: { format: 'es' },
});
