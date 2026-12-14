// Promise-based wrapper around the engine worker.
type Pending = { resolve: (v: any) => void; reject: (e: Error) => void };

export class EngineClient {
  private worker = new Worker(new URL('./worker.ts', import.meta.url), { type: 'module' });
  private next = 1;
  private pending = new Map<number, Pending>();

  constructor() {
    this.worker.onmessage = (e) => {
      const p = this.pending.get(e.data.id);
      if (!p) return;
      this.pending.delete(e.data.id);
      e.data.ok ? p.resolve(e.data) : p.reject(new Error(e.data.error));
    };
  }

  private call(msg: object, transfer: Transferable[] = []): Promise<any> {
    const id = this.next++;
    return new Promise((resolve, reject) => {
      this.pending.set(id, { resolve, reject });
      this.worker.postMessage({ ...msg, id }, transfer);
    });
  }

  load(img: ImageData) {
    return this.call({ kind: 'load', rgba: img.data, width: img.width, height: img.height }, [img.data.buffer]);
  }

  async cleanup(o: { machine: number; detail: number; thicken: number; invert: boolean; strokes: number[] }): Promise<Uint8Array> {
    return (await this.call({ kind: 'cleanup', ...o })).rgba;
  }

  async trace(machine: number): Promise<string[]> {
    const text: string = (await this.call({ kind: 'trace', machine })).paths;
    return text ? text.split('\n') : [];
  }
}
