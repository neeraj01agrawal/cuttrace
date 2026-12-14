# Handover: where CutTrace stands

Read this first if you are picking up the work in a new session (on a laptop or in the cloud).

## What is built
- **Website** (`web/`): photo → clean SVG cut file in the browser, for Cricut and laser.
  Tracing runs on the visitor's device (Rust engine compiled to WebAssembly).
  3 free saves, then a paywall. 9 search pages, plus privacy and terms pages.
  Deployed by GitHub Actions to https://neeraj01agrawal.github.io/cuttrace/
- **iPhone app** (Flutter, repo root): done and tested, but not published.
  It is on hold until revenue covers Apple's $99/year fee.
- **Tracing quality test** (`tool/quality/RESULTS.md`): the result was go with vtracer.

## How to run
- Website: `cd web && npm ci && npm run engine && npm run dev`.
  The engine step needs Rust, the wasm32 target and wasm-bindgen-cli 0.2.106.
- Website end-to-end test: `node web/tests/e2e.cjs` (needs Playwright).
- App: `flutter test`. See README.md for the RevenueCat and App Store setup.

## Waiting on the owner
1. **Domain.** Recommended: phototocut.com. Don't put "Cricut" in the name.
   Once it's bought, set `SITE_URL` and `BASE_PATH` in `web/scripts/gen-pages.mjs`, add a CNAME, and set the DNS records.
2. **Lemon Squeezy store.** Create a product "Unlimited" at $7.99/month and $39.99/year, with license keys turned on.
   Put the two checkout links in `web/src/config.ts` (`checkoutMonthly`, `checkoutYearly`). Until then the paywall says "Paid plans open very soon".
3. Later: Google Search Console, a Pinterest business account, and joining Facebook groups.

## Next work queue
- Compare results against the free tools (Adobe Express, Design Bundles) on the same photos, and fix anything where we lose.
- Add real before-and-after examples to each page.
- Add memorial photo and family/wedding photo pages.
- Marketing kit: 10 Pinterest pins, 3 community posts, and a 20-second demo video.
- Later: test a one-time pack price, add analytics, add background removal on the web, then the iPhone app.
