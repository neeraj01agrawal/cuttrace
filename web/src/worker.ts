// Runs the engine off the main thread so the page stays smooth.
import init, { Engine } from './engine-pkg/cuttrace_engine.js';

let engine: Engine | null = null;
const ready = init();

export type Req =
  | { id: number; kind: 'load'; rgba: Uint8ClampedArray; width: number; height: number }
  | { id: number; kind: 'cleanup'; machine: number; detail: number; thicken: number; invert: boolean; strokes: number[] }
  | { id: number; kind: 'trace'; machine: number };

self.onmessage = async (e: MessageEvent<Req>) => {
  const r = e.data;
  try {
    await ready;
    if (r.kind === 'load') {
      engine?.free();
      engine = new Engine(new Uint8Array(r.rgba.buffer), r.width, r.height);
      self.postMessage({ id: r.id, ok: true });
    } else if (r.kind === 'cleanup') {
      const px = engine!.cleanup(r.machine, r.detail, r.thicken, r.invert, new Float64Array(r.strokes));
      self.postMessage({ id: r.id, ok: true, rgba: px }, { transfer: [px.buffer] });
    } else {
      self.postMessage({ id: r.id, ok: true, paths: engine!.trace(r.machine) });
    }
  } catch (err) {
    self.postMessage({ id: r.id, ok: false, error: String(err) });
  }
};
