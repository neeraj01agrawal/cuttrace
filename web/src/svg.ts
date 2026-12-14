// Same output as the app (lib/pipeline/svg_writer.dart): one compound black
// path with a real-world size, so Design Space and LightBurn import it at
// the intended size.
export function buildSvg(paths: string[], pw: number, ph: number, outW: number, unit: 'in' | 'mm'): string {
  const n = (v: number) => v.toFixed(3).replace(/\.?0+$/, '');
  const outH = (outW * ph) / pw;
  return (
    '<?xml version="1.0" encoding="UTF-8"?>\n' +
    `<svg xmlns="http://www.w3.org/2000/svg" version="1.1" width="${n(outW)}${unit}" height="${n(outH)}${unit}" viewBox="0 0 ${pw} ${ph}">\n` +
    `  <path fill="#000000" fill-rule="nonzero" stroke="none" d="${paths.join(' ')}"/>\n` +
    '</svg>\n'
  );
}
