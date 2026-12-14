// Builds every page's index.html, plus sitemap.xml and robots.txt.
import { mkdirSync, writeFileSync, rmSync, existsSync } from 'node:fs';
import { join, dirname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { pages, legal, site, howItWorks, commonFaq } from './pages.mjs';

const root = join(dirname(fileURLToPath(import.meta.url)), '..');
const SITE_URL = (process.env.SITE_URL || 'https://neeraj01agrawal.github.io/cuttrace').replace(/\/$/, '');
const BASE = process.env.BASE_PATH || '/cuttrace/';
const esc = (s) => s.replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/"/g, '&quot;');
const url = (slug) => `${SITE_URL}/${slug ? slug + '/' : ''}`;
const href = (slug) => `${BASE}${slug ? slug + '/' : ''}`;

const toolPages = pages.filter((p) => !p.guide && p.slug);
const guides = pages.filter((p) => p.guide);

function shell(p, body, jsonLd = []) {
  return `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>${esc(p.title)}</title>
<meta name="description" content="${esc(p.description || p.lead || '')}">
<link rel="canonical" href="${url(p.slug)}">
<meta property="og:title" content="${esc(p.title)}">
<meta property="og:description" content="${esc(p.description || '')}">
<meta property="og:type" content="website">
<meta property="og:url" content="${url(p.slug)}">
<meta name="theme-color" content="#0f766e">
<link rel="icon" href="${BASE}favicon.svg" type="image/svg+xml">
${jsonLd.map((j) => `<script type="application/ld+json">${JSON.stringify(j)}</script>`).join('\n')}
</head>
<body>
<div class="wrap-page">
<header class="site">
  <a class="logo" href="${href('')}">Cut<span>Trace</span></a>
  <nav class="site"><a href="${href('how-to-upload-svg-to-cricut-design-space')}">Cricut guide</a><a href="${href('how-to-import-svg-into-lightburn')}">Laser guide</a></nav>
</header>
${body}
<footer class="site">
  <p class="related">Make an SVG from: ${toolPages.map((t) => `<a href="${href(t.slug)}">${esc(t.h1.replace(/^(Turn|Convert) /, '').replace(/^an? /, ''))}</a>`).join(' ')}</p>
  <p><a href="${href('privacy')}">Privacy</a><a href="${href('terms')}">Terms</a> © ${new Date().getFullYear()} ${site.name}. Your photos never leave your device.</p>
</footer>
</div>
<script type="module" src="/src/main.ts"></script>
</body>
</html>
`;
}

function toolPage(p) {
  const faq = commonFaq;
  const body = `
<section class="hero">
  <h1>${esc(p.h1)}</h1>
  <p class="lead">${esc(p.lead)}</p>
  <div class="badges"><span>3 free downloads</span><span>No sign-up</span><span>Photos stay on your device</span><span>Cricut &amp; laser</span></div>
  <div id="ct-tool"></div>
</section>
<section class="content">
  <h2>How it works</h2>
  <ol class="steps">${howItWorks.map(([t, d]) => `<li><strong>${esc(t)}</strong><br>${esc(d)}</li>`).join('')}</ol>
  ${p.sections.map(([h, t]) => `<h2>${esc(h)}</h2><p>${esc(t)}</p>`).join('\n  ')}
  <h2>Questions</h2>
  ${faq.map(([q, a]) => `<details><summary>${esc(q)}</summary><p>${esc(a)}</p></details>`).join('\n  ')}
</section>`;
  const ld = [
    { '@context': 'https://schema.org', '@type': 'WebApplication', name: site.name, url: url(p.slug), applicationCategory: 'DesignApplication', operatingSystem: 'Any (web browser)', offers: { '@type': 'Offer', price: '0', priceCurrency: 'USD', description: '3 free downloads' } },
    { '@context': 'https://schema.org', '@type': 'FAQPage', mainEntity: faq.map(([q, a]) => ({ '@type': 'Question', name: q, acceptedAnswer: { '@type': 'Answer', text: a } })) },
  ];
  return shell(p, body, ld);
}

function guidePage(p) {
  const body = `
<section class="hero">
  <h1>${esc(p.h1)}</h1>
  <p class="lead">${esc(p.lead)}</p>
</section>
<section class="content">
  <h2>Steps</h2>
  <ol class="steps">${p.guide.map((s) => `<li>${esc(s)}</li>`).join('')}</ol>
  ${p.sections.map(([h, t]) => `<h2>${esc(h)}</h2><p>${esc(t)}</p>`).join('\n  ')}
  <h2>Need an SVG first?</h2>
  <p>Turn any photo into a clean cut file below. Your first 3 downloads are free.</p>
  <div id="ct-tool"></div>
</section>`;
  const ld = [{ '@context': 'https://schema.org', '@type': 'HowTo', name: p.h1, step: p.guide.map((s, i) => ({ '@type': 'HowToStep', position: i + 1, text: s })) }];
  return shell(p, body, ld);
}

function legalPage(p) {
  return shell({ ...p, description: p.h1 }, `<section class="content"><h1>${esc(p.h1)}</h1>${p.body.map((t) => `<p>${esc(t)}</p>`).join('')}</section>`);
}

const all = [...pages, ...legal];
for (const p of all) {
  if (!p.slug) continue;
  const dir = join(root, p.slug);
  if (existsSync(dir)) rmSync(dir, { recursive: true });
}
for (const p of all) {
  const html = p.body ? legalPage(p) : p.guide ? guidePage(p) : toolPage(p);
  const dir = p.slug ? join(root, p.slug) : root;
  mkdirSync(dir, { recursive: true });
  writeFileSync(join(dir, 'index.html'), html);
}
mkdirSync(join(root, 'public'), { recursive: true });
writeFileSync(join(root, 'public', 'sitemap.xml'),
  `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${all.map((p) => `  <url><loc>${url(p.slug)}</loc></url>`).join('\n')}\n</urlset>\n`);
writeFileSync(join(root, 'public', 'robots.txt'), `User-agent: *\nAllow: /\nSitemap: ${SITE_URL}/sitemap.xml\n`);
writeFileSync(join(root, 'pages.json'), JSON.stringify(all.map((p) => p.slug)));
console.log(`Built ${all.length} pages for ${SITE_URL}`);
