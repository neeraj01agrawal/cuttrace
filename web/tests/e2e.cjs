// End-to-end check in a real browser (Chromium).
// Usage: node tests/e2e.cjs <site-url> <photo> <screenshot-dir>
const { chromium, devices } = require('playwright');
const fs = require('fs');

(async () => {
  const [url, photo, shots] = process.argv.slice(2);
  const browser = await chromium.launch();
  const ctx = await browser.newContext({ ...devices['iPhone 13'], acceptDownloads: true });
  const page = await ctx.newPage();
  const errors = [];
  page.on('pageerror', (e) => errors.push(String(e)));
  page.on('console', (m) => m.type() === 'error' && errors.push(m.text()));
  const check = (ok, what) => { if (!ok) { console.log('FAIL:', what); process.exitCode = 1; } else console.log('ok:', what); };

  await page.goto(url);
  await page.screenshot({ path: `${shots}/1-landing.png` });
  check(await page.locator('#ct-pick').isVisible(), 'photo picker shows');
  check((await page.locator('#ct-left').textContent()).includes('3 of 3'), '3 free saves shown');

  await page.setInputFiles('#ct-file', photo);
  await page.waitForSelector('#ct-editor:not([hidden])');
  await page.waitForSelector('#ct-busy[hidden]', { state: 'attached', timeout: 20000 });
  await page.waitForTimeout(300);
  await page.locator('.stage').scrollIntoViewIfNeeded();
  await page.screenshot({ path: `${shots}/2-editor.png` });

  // Result canvas should have both ink and empty pixels.
  const ink = await page.evaluate(() => {
    const c = document.querySelector('#ct-canvas');
    const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data;
    let dark = 0; for (let i = 0; i < d.length; i += 4) if (d[i] < 128) dark++;
    return dark / (d.length / 4);
  });
  check(ink > 0.02 && ink < 0.9, `clean-up result has shapes (${(ink * 100).toFixed(1)}% ink)`);

  // Eraser stroke reduces ink.
  await page.click('#ct-eraser');
  const box = await page.locator('#ct-overlay').boundingBox();
  await page.mouse.move(box.x + box.width * 0.2, box.y + box.height * 0.5);
  await page.mouse.down();
  await page.mouse.move(box.x + box.width * 0.8, box.y + box.height * 0.5, { steps: 10 });
  await page.mouse.up();
  await page.waitForTimeout(150);
  await page.waitForSelector('#ct-busy[hidden]', { state: 'attached' });
  const ink2 = await page.evaluate(() => {
    const c = document.querySelector('#ct-canvas');
    const d = c.getContext('2d').getImageData(0, 0, c.width, c.height).data;
    let dark = 0; for (let i = 0; i < d.length; i += 4) if (d[i] < 128) dark++;
    return dark / (d.length / 4);
  });
  check(ink2 < ink, 'eraser removes ink');
  await page.click('#ct-eraser');
  check(!(await page.locator('#ct-brush-row').isVisible()), 'brush slider hides with the eraser off');

  // Download 1: real SVG with size.
  const [dl] = await Promise.all([page.waitForEvent('download'), page.click('#ct-save')]);
  const file = await dl.path();
  const svg = fs.readFileSync(file, 'utf8');
  fs.copyFileSync(file, `${shots}/download.svg`);
  check(svg.includes('width="6in"') && svg.includes('<path') && /d="M[^"]*c/.test(svg), 'SVG downloaded with size and curves');
  check((await page.locator('#ct-left').textContent()).includes('2 of 3'), 'one free save used');

  // Saving the same design again is free.
  await Promise.all([page.waitForEvent('download'), page.click('#ct-save')]);
  check((await page.locator('#ct-left').textContent()).includes('2 of 3'), 'same design again is free');

  // Use up the rest with new photos, then the paywall must appear.
  for (let i = 0; i < 2; i++) {
    await page.click('#ct-restart');
    await page.setInputFiles('#ct-file', photo);
    await page.waitForSelector('#ct-editor:not([hidden])');
    await page.waitForSelector('#ct-busy[hidden]', { state: 'attached' });
    await Promise.all([page.waitForEvent('download'), page.click('#ct-save')]);
  }
  check((await page.locator('#ct-left').textContent()).includes('0 of 3'), 'free saves used up');
  await page.click('#ct-restart');
  await page.setInputFiles('#ct-file', photo);
  await page.waitForSelector('#ct-busy[hidden]', { state: 'attached' });
  await page.click('#ct-save');
  check(await page.locator('#ct-paywall').isVisible(), 'paywall opens after 3 saves');
  await page.screenshot({ path: `${shots}/3-paywall.png` });
  const btn = await page.locator('#ct-key-form button').boundingBox();
  const vw = page.viewportSize().width;
  check(btn && btn.x + btn.width <= vw, 'Unlock button fits on screen');

  check(errors.length === 0, 'no page errors' + (errors.length ? ': ' + errors.join(' | ') : ''));
  await browser.close();
})();
