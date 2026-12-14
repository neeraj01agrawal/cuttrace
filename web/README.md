# CutTrace website

Photo to SVG cut files in the browser. Clean-up and tracing run on the
visitor's device (Rust compiled to WebAssembly in `engine/`, same steps and
vtracer settings as the app). No server: hosted on GitHub Pages, payments by
Lemon Squeezy license keys.

- Page content: `scripts/pages.mjs` (one entry per page; pages are generated)
- Tool: `src/tool.ts`; payments and free saves: `src/account.ts`, `src/config.ts`
- Build: `npm run engine && npm run build` (needs Rust, the wasm32 target and
  wasm-bindgen-cli 0.2.106)
- Browser test: `npx vite preview` then `node tests/e2e.cjs http://localhost:4173/cuttrace/ photo.jpg shots/`

Publishing is automatic: `.github/workflows/website.yml` deploys on every
push to `main` that touches `web/`.
