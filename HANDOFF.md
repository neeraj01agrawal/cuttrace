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

## Decisions made so far, and why
- **Owner mode.** Claude runs the business end to end: decides, builds, and drives sales and monthly revenue.
  Ask the owner only when truly needed: payments, passwords, identity checks, bank details.
- **Website first, not the App Store.** The owner has no iPhone, and Apple's $99/year fee is too high for now.
  Publish the iPhone app once revenue covers that fee.
- **Prices:** 3 free saves, then $7.99/month or $39.99/year.
  Lemon Squeezy takes about 5% + $0.50 per sale. If it doesn't support the owner's country, use Paddle or Gumroad.
- **Name and domain:** PhotoToCut (phototocut.com) is preferred; backups are cuttrace.app and getcuttrace.com.
  Buy from Cloudflare Registrar or Porkbun. Never use "Cricut" in the name or domain (trademark).
  The github.io address works for now, but a real domain is better for search and for trust.
- **Why people would pay when free tools exist** (Adobe Express, Creative Fabrica, Design Bundles):
  our files come out ready to cut, with specks removed, holes kept and lines smoothed, and set up for Cricut or laser.
  Free tools give generic traces that need fixing by hand.
  The best payers are small Etsy sellers who make many designs a week.
  Before marketing, prove this with a side-by-side comparison.

## Marketing plan
1. **Search pages** for specific searches, e.g. "pet photo to svg", "handwriting to svg", "photo to laser engraving file".
   More are planned: memorial photos, family and wedding photos.
2. **Pinterest:** before-and-after pins that link to the matching page. This is the main free traffic source for crafters.
3. **Facebook groups and Reddit** (Cricut, laser and Etsy-seller groups): helpful posts with real examples.
   The owner publishes them from their own account; Claude writes them.
4. **Short demo videos** (about 20 seconds) for Pinterest, TikTok and YouTube Shorts.
5. **Paid ads** only after free channels convert, and only with the owner's approval of the budget.
6. Also: collect emails, offer a referral reward, and test a one-time pack price.

Targets: the first 10 paying customers in month 1, and 75–100 subscribers by month 3.
