// The photo-to-SVG tool. Mounted on every page that has <div id="ct-tool">.
import { account } from './account';
import { config } from './config';
import { EngineClient } from './engine';
import { buildSvg } from './svg';

const MAX_SIDE = 1600;
type Machine = 0 | 1; // 0 = Cricut, 1 = laser

export function mountTool(root: HTMLElement) {
  root.innerHTML = TEMPLATE;
  const $ = <T extends HTMLElement>(id: string) => root.querySelector<T>('#' + id)!;
  const pick = $('ct-pick'), editor = $('ct-editor'), file = $<HTMLInputElement>('ct-file');
  const canvas = $<HTMLCanvasElement>('ct-canvas'), overlay = $<HTMLCanvasElement>('ct-overlay');
  const detail = $<HTMLInputElement>('ct-detail'), thick = $<HTMLInputElement>('ct-thicken');
  const brush = $<HTMLInputElement>('ct-brush'), eraserBtn = $<HTMLButtonElement>('ct-eraser');
  const undoBtn = $<HTMLButtonElement>('ct-undo'), invert = $<HTMLInputElement>('ct-invert');
  const width = $<HTMLInputElement>('ct-width'), unit = $('ct-unit'), heightTxt = $('ct-height');
  const save = $<HTMLButtonElement>('ct-save'), status = $('ct-status'), left = $('ct-left');
  const pickStatus = $('ct-status-pick'), busy = $('ct-busy'), paywall = $<HTMLDialogElement>('ct-paywall');

  const engine = new EngineClient();
  let machine: Machine = 0;
  let photo: ImageData | null = null; // for the "Photo" view
  let result: ImageData | null = null;
  let showPhoto = false, erasing = false, counted = false;
  let strokes: number[][] = []; // each: [radius, n, x1, y1, ...]
  let live: [number, number][] = [];
  let run = 0, timer = 0;

  const refreshLeft = () => {
    left.textContent = account.isPro()
      ? 'Pro: unlimited saves.'
      : `${account.remaining()} of ${config.freeSaves} free saves left. No sign-up needed.`;
  };
  refreshLeft();
  account.recheck().then(refreshLeft);

  // ---- loading a photo ----
  const loadFile = async (f: File) => {
    pickStatus.textContent = 'Opening…';
    try {
      const bmp = await createImageBitmap(f, { imageOrientation: 'from-image' });
      const s = Math.min(1, MAX_SIDE / Math.max(bmp.width, bmp.height));
      const w = Math.round(bmp.width * s), h = Math.round(bmp.height * s);
      const c = document.createElement('canvas');
      c.width = w; c.height = h;
      const ctx = c.getContext('2d', { willReadFrequently: true })!;
      ctx.fillStyle = '#fff';
      ctx.fillRect(0, 0, w, h);
      ctx.drawImage(bmp, 0, 0, w, h);
      photo = ctx.getImageData(0, 0, w, h);
      canvas.width = overlay.width = w;
      canvas.height = overlay.height = h;
      strokes = []; counted = false;
      await engine.load(ctx.getImageData(0, 0, w, h));
      pickStatus.textContent = '';
      pick.hidden = true;
      editor.hidden = false;
      updateHeight();
      await rerun();
      editor.scrollIntoView({ behavior: 'smooth', block: 'start' });
    } catch (e) {
      pickStatus.textContent = 'Sorry, this photo could not be opened. Try a JPG or PNG.';
      console.error(e);
    }
  };
  file.onchange = () => file.files?.[0] && loadFile(file.files[0]);
  pick.ondragover = (e) => { e.preventDefault(); pick.classList.add('over'); };
  pick.ondragleave = () => pick.classList.remove('over');
  pick.ondrop = (e) => {
    e.preventDefault();
    pick.classList.remove('over');
    const f = e.dataTransfer?.files?.[0];
    if (f) loadFile(f);
  };

  // ---- clean-up ----
  const rerun = async () => {
    const id = ++run;
    busy.hidden = false;
    try {
      const px = await engine.cleanup({
        machine, detail: Number(detail.value) / 100, thicken: Number(thick.value),
        invert: invert.checked, strokes: strokes.flat(),
      });
      if (id !== run) return;
      result = new ImageData(new Uint8ClampedArray(px.buffer as ArrayBuffer, px.byteOffset, px.length), canvas.width, canvas.height);
      draw();
    } finally {
      if (id === run) busy.hidden = true;
    }
  };
  const later = () => { clearTimeout(timer); timer = window.setTimeout(rerun, 120); };
  const draw = () => {
    const img = showPhoto ? photo : result;
    if (img) canvas.getContext('2d')!.putImageData(img, 0, 0);
  };

  root.querySelectorAll<HTMLButtonElement>('[data-machine]').forEach((b) => {
    b.onclick = () => {
      machine = Number(b.dataset.machine) as Machine;
      root.querySelectorAll('[data-machine]').forEach((x) => x.classList.toggle('on', x === b));
      detail.value = machine === 0 ? '40' : '65';
      unit.textContent = machine === 0 ? 'in' : 'mm';
      width.value = machine === 0 ? '6' : '150';
      updateHeight();
      rerun();
    };
  });
  root.querySelectorAll<HTMLButtonElement>('[data-view]').forEach((b) => {
    b.onclick = () => {
      showPhoto = b.dataset.view === 'photo';
      root.querySelectorAll('[data-view]').forEach((x) => x.classList.toggle('on', x === b));
      draw();
    };
  });
  detail.oninput = later;
  thick.oninput = later;
  invert.onchange = rerun;
  $('ct-restart').onclick = () => { editor.hidden = true; pick.hidden = false; file.value = ''; };

  // ---- eraser ----
  eraserBtn.onclick = () => {
    erasing = !erasing;
    eraserBtn.classList.toggle('on', erasing);
    $('ct-brush-row').hidden = !erasing;
    canvas.parentElement!.classList.toggle('erasing', erasing);
  };
  undoBtn.onclick = () => { strokes.pop(); undoBtn.disabled = strokes.length === 0; rerun(); };
  const toNorm = (e: PointerEvent): [number, number] => {
    const r = overlay.getBoundingClientRect();
    return [(e.clientX - r.left) / r.width, (e.clientY - r.top) / r.width];
  };
  const radius = () => Number(brush.value) / 1000;
  const drawLive = () => {
    const ctx = overlay.getContext('2d')!;
    ctx.clearRect(0, 0, overlay.width, overlay.height);
    if (!live.length) return;
    ctx.strokeStyle = 'rgba(255,82,82,.75)';
    ctx.lineWidth = radius() * 2 * overlay.width;
    ctx.lineCap = ctx.lineJoin = 'round';
    ctx.beginPath();
    live.forEach(([x, y], i) => (i ? ctx.lineTo(x * overlay.width, y * overlay.width) : ctx.moveTo(x * overlay.width, y * overlay.width)));
    if (live.length === 1) ctx.lineTo(live[0][0] * overlay.width + 0.1, live[0][1] * overlay.width);
    ctx.stroke();
  };
  overlay.onpointerdown = (e) => {
    if (!erasing) return;
    overlay.setPointerCapture(e.pointerId);
    live = [toNorm(e)];
    drawLive();
  };
  overlay.onpointermove = (e) => { if (erasing && live.length) { live.push(toNorm(e)); drawLive(); } };
  overlay.onpointerup = () => {
    if (!live.length) return;
    strokes.push([radius(), live.length, ...live.flat()]);
    live = [];
    drawLive();
    undoBtn.disabled = false;
    rerun();
  };

  // ---- saving ----
  const updateHeight = () => {
    const w = Number(width.value);
    heightTxt.textContent = w > 0 ? `Height: ${((w * canvas.height) / canvas.width).toFixed(machine === 0 ? 2 : 0)} ${unit.textContent}` : '';
  };
  width.oninput = updateHeight;

  save.onclick = async () => {
    const w = Number(width.value);
    if (!(w > 0 && w <= 2000)) { status.textContent = 'Enter a width greater than 0.'; return; }
    if (!counted && !account.canSave()) { openPaywall(); return; }
    save.disabled = true;
    status.textContent = 'Tracing…';
    try {
      const paths = await engine.trace(machine);
      if (!paths.length) {
        status.textContent = 'Nothing to cut yet. Try moving Detail toward Fine, or tick Invert.';
        return;
      }
      const svg = buildSvg(paths, canvas.width, canvas.height, w, machine === 0 ? 'in' : 'mm');
      const a = document.createElement('a');
      a.href = URL.createObjectURL(new Blob([svg], { type: 'image/svg+xml' }));
      a.download = `cuttrace-${machine === 0 ? 'cricut' : 'laser'}-${Date.now()}.svg`;
      document.body.appendChild(a);
      a.click();
      a.remove();
      setTimeout(() => URL.revokeObjectURL(a.href), 10_000);
      if (!counted) { account.recordSave(); counted = true; }
      status.textContent = 'Saved! Check your Downloads folder.';
      refreshLeft();
    } catch (e) {
      status.textContent = 'Saving failed. Please try again.';
      console.error(e);
    } finally {
      save.disabled = false;
    }
  };

  // ---- paywall ----
  const openPaywall = () => {
    const buy = config.checkoutMonthly && config.checkoutYearly;
    $('ct-plans').hidden = !buy;
    $('ct-soon').hidden = !!buy;
    paywall.showModal();
  };
  $<HTMLAnchorElement>('ct-buy-year').href = config.checkoutYearly || '#';
  $<HTMLAnchorElement>('ct-buy-month').href = config.checkoutMonthly || '#';
  $('ct-close').onclick = () => paywall.close();
  $('ct-key-form').onsubmit = async (e) => {
    e.preventDefault();
    const msg = $('ct-key-msg');
    msg.textContent = 'Checking…';
    const r = await account.activate($<HTMLInputElement>('ct-key').value);
    msg.textContent = r.message;
    if (r.ok) { refreshLeft(); setTimeout(() => paywall.close(), 900); }
  };
  root.querySelectorAll<HTMLElement>('[data-open-paywall]').forEach((b) => (b.onclick = openPaywall));
}

const TEMPLATE = /* html */ `
<div class="tool">
  <label id="ct-pick" class="pick">
    <input id="ct-file" type="file" accept="image/*" hidden>
    <span class="pick-icon" aria-hidden="true">⬆</span>
    <strong>Choose a photo</strong>
    <span>or drop it here. JPG, PNG or HEIC. It stays on your device.</span>
    <span id="ct-status-pick" class="status" role="status"></span>
  </label>

  <div id="ct-editor" hidden>
    <div class="row between">
      <div class="seg" role="group" aria-label="Machine">
        <button data-machine="0" class="on">Cricut</button><button data-machine="1">Laser</button>
      </div>
      <div class="seg" role="group" aria-label="View">
        <button data-view="result" class="on">Result</button><button data-view="photo">Photo</button>
      </div>
    </div>
    <div class="stage">
      <canvas id="ct-canvas"></canvas><canvas id="ct-overlay"></canvas>
      <div id="ct-busy" class="busy" hidden>Working…</div>
    </div>
    <div class="controls">
      <label class="slider"><span>Detail</span><small>Bold</small><input id="ct-detail" type="range" min="0" max="100" value="40"><small>Fine</small></label>
      <label class="slider"><span>Thicken</span><input id="ct-thicken" type="range" min="0" max="8" value="0"></label>
      <div class="row wrap">
        <button id="ct-eraser" class="chip">Eraser</button>
        <button id="ct-undo" class="chip" disabled>Undo erase</button>
        <label class="chip"><input id="ct-invert" type="checkbox"> Invert</label>
        <button id="ct-restart" class="chip">New photo</button>
      </div>
      <label id="ct-brush-row" class="slider" hidden><span>Brush</span><input id="ct-brush" type="range" min="5" max="80" value="25"></label>
    </div>
    <div class="savebox">
      <label class="width">Width <input id="ct-width" type="number" inputmode="decimal" min="0.1" step="0.1" value="6"> <span id="ct-unit">in</span></label>
      <span id="ct-height" class="muted"></span>
      <button id="ct-save" class="primary">Download SVG</button>
      <p id="ct-status" class="status" role="status"></p>
      <p class="muted small"><span id="ct-left"></span> <a href="#" data-open-paywall>Go unlimited</a></p>
    </div>
  </div>

  <dialog id="ct-paywall">
    <button id="ct-close" class="x" aria-label="Close">×</button>
    <h2>Unlimited cut files</h2>
    <ul class="ticks">
      <li>Save as many SVGs as you like</li>
      <li>Cricut and laser settings</li>
      <li>Photos never leave your device</li>
    </ul>
    <div id="ct-plans">
      <a id="ct-buy-year" class="plan best" target="_blank" rel="noopener"><b>Yearly</b><span>${config.priceYearly} / year</span><em>Best value</em></a>
      <a id="ct-buy-month" class="plan" target="_blank" rel="noopener"><b>Monthly</b><span>${config.priceMonthly} / month</span></a>
      <p class="muted small">Cancel any time. After paying, your license key arrives by email: paste it below.</p>
    </div>
    <p id="ct-soon" hidden>Paid plans open very soon. Already have a key? Enter it below.</p>
    <form id="ct-key-form" class="row">
      <input id="ct-key" placeholder="License key" autocomplete="off" required>
      <button class="primary">Unlock</button>
    </form>
    <p id="ct-key-msg" class="small" role="status"></p>
  </dialog>
</div>`;
