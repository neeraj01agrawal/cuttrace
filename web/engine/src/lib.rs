//! CutTrace web engine: clean-up + vtracer in the browser (WebAssembly).
//! Photos never leave the device.
pub mod cleanup;

use cleanup::{Machine, Params, Stroke};
use vtracer::{ColorImage, Config, FitMode, Preset};
use wasm_bindgen::prelude::*;

/// Holds one photo (already shrunk to working size by the page) and the
/// latest clean-up result.
#[wasm_bindgen]
pub struct Engine {
    w: usize,
    h: usize,
    gray: Vec<u8>,
    mask: Vec<u8>,
}

#[wasm_bindgen]
impl Engine {
    /// `rgba`: canvas pixels, width*height*4. Transparent counts as white paper.
    #[wasm_bindgen(constructor)]
    pub fn new(rgba: &[u8], width: usize, height: usize) -> Engine {
        let gray = rgba.chunks_exact(4).map(|p| {
            let a = p[3] as f64 / 255.0;
            let lum = 0.299 * p[0] as f64 + 0.587 * p[1] as f64 + 0.114 * p[2] as f64;
            (lum * a + 255.0 * (1.0 - a)).round().clamp(0.0, 255.0) as u8
        }).collect();
        Engine { w: width, h: height, gray, mask: Vec::new() }
    }

    pub fn width(&self) -> usize { self.w }
    pub fn height(&self) -> usize { self.h }

    /// Runs the clean-up. `machine`: 0 = Cricut, 1 = laser. `strokes` is a
    /// flat list: [radius, pointCount, x1, y1, x2, y2, ..., radius, ...].
    /// Returns RGBA pixels to show (ink dark, empty white).
    pub fn cleanup(&mut self, machine: u8, detail: f64, thicken: u32, invert: bool, strokes: &[f64]) -> Vec<u8> {
        let p = Params {
            machine: if machine == 0 { Machine::Cricut } else { Machine::Laser },
            detail,
            thicken: thicken as usize,
            invert,
            erasures: parse_strokes(strokes),
        };
        self.mask = cleanup::run(&self.gray, self.w, self.h, &p);
        let mut out = Vec::with_capacity(self.mask.len() * 4);
        for &v in &self.mask {
            let c = if v == 1 { 24 } else { 255 };
            out.extend_from_slice(&[c, c, c, 255]);
        }
        out
    }

    /// Traces the latest clean-up result. Returns path data, one per line.
    pub fn trace(&self, machine: u8) -> Result<String, JsError> {
        trace_mask(&self.mask, self.w, self.h, if machine == 0 { 1.0 } else { 0.7 })
            .map(|p| p.join("\n"))
            .map_err(|e| JsError::new(&e))
    }
}

fn parse_strokes(f: &[f64]) -> Vec<Stroke> {
    let mut out = Vec::new();
    let mut i = 0;
    while i + 1 < f.len() {
        let (radius, n) = (f[i], f[i + 1] as usize);
        i += 2;
        let mut points = Vec::with_capacity(n);
        for _ in 0..n {
            if i + 1 >= f.len() { break; }
            points.push((f[i], f[i + 1]));
            i += 2;
        }
        out.push(Stroke { radius, points });
    }
    out
}

/// Settings from the tracing quality test (tool/quality/RESULTS.md).
pub fn trace_mask(mask: &[u8], w: usize, h: usize, simplify: f64) -> Result<Vec<String>, String> {
    let mut pixels = Vec::with_capacity(w * h * 4);
    for &v in mask {
        let c = if v != 0 { 0 } else { 255 };
        pixels.extend_from_slice(&[c, c, c, 255]);
    }
    let cfg = Config {
        mode: FitMode::Spline,
        simplify: Some(simplify),
        filter_speckle: 1,
        path_precision: Some(2),
        ..Config::from_preset(Preset::Bw)
    };
    let svg = cfg.build().map_err(|e| e.to_string())?
        .to_svg(&ColorImage { pixels, width: w, height: h }).map_err(|e| e.to_string())?;
    let mut out = Vec::new();
    let mut rest = svg.as_str();
    while let Some(i) = rest.find(" d=\"") {
        rest = &rest[i + 4..];
        let Some(j) = rest.find('"') else { break };
        out.push(rest[..j].to_string());
        rest = &rest[j..];
    }
    Ok(out)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn photo_of_disc_traces_to_one_curved_path() {
        let (w, h) = (300, 300);
        let mut rgba = Vec::new();
        for y in 0..h { for x in 0..w {
            let d = ((x as f64 - 150.0).powi(2) + (y as f64 - 150.0).powi(2)).sqrt();
            let c = if d < 90.0 { 20 } else { 240 };
            rgba.extend_from_slice(&[c, c, c, 255]);
        }}
        let mut e = Engine::new(&rgba, w, h);
        e.cleanup(0, 0.4, 0, false, &[]);
        let paths = trace_mask(&e.mask, w, h, 1.0).unwrap();
        assert_eq!(paths.len(), 1);
        assert!(paths[0].contains('c'));
    }

    #[test]
    fn strokes_parse() {
        let s = parse_strokes(&[0.02, 2.0, 0.1, 0.1, 0.2, 0.2, 0.05, 1.0, 0.5, 0.5]);
        assert_eq!(s.len(), 2);
        assert_eq!(s[0].points.len(), 2);
    }
}
