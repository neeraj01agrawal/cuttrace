//! On-device tracing for CutTrace: black-and-white mask in, SVG path data out.
//! Settings were chosen by the tracing quality test (tool/quality/RESULTS.md).
use std::ffi::{c_char, CString};
use std::panic::catch_unwind;

use vtracer::{ColorImage, Config, FitMode, Preset};

/// Traces `ink` (width*height bytes, 1 = ink) and returns the `d` strings of
/// the traced paths, one per line, in pixel coordinates. Errors come back as a
/// single line starting with "ERR:". Free the result with `ct_free_string`.
///
/// # Safety
/// `ink` must point to `width * height` readable bytes.
#[no_mangle]
pub unsafe extern "C" fn ct_trace(
    ink: *const u8,
    width: u32,
    height: u32,
    simplify: f64,
    corner_threshold: i32,
    length_threshold: f64,
    splice_threshold: i32,
    filter_speckle: u32,
    path_precision: u32,
) -> *mut c_char {
    let (w, h) = (width as usize, height as usize);
    let ink = std::slice::from_raw_parts(ink, w * h).to_vec();
    let result = catch_unwind(|| {
        trace(&ink, w, h, simplify, corner_threshold, length_threshold,
              splice_threshold, filter_speckle, path_precision)
    });
    let text = match result {
        Ok(Ok(paths)) => paths.join("\n"),
        Ok(Err(e)) => format!("ERR:{e}"),
        Err(_) => "ERR:tracer crashed".to_string(),
    };
    CString::new(text).unwrap_or_default().into_raw()
}

/// # Safety
/// `s` must come from `ct_trace` and be freed only once.
#[no_mangle]
pub unsafe extern "C" fn ct_free_string(s: *mut c_char) {
    if !s.is_null() {
        drop(CString::from_raw(s));
    }
}

#[allow(clippy::too_many_arguments)]
fn trace(ink: &[u8], w: usize, h: usize, simplify: f64, corner: i32, length: f64,
         splice: i32, speckle: u32, precision: u32) -> Result<Vec<String>, String> {
    let mut pixels = Vec::with_capacity(w * h * 4);
    for &v in ink {
        let c = if v != 0 { 0 } else { 255 };
        pixels.extend_from_slice(&[c, c, c, 255]);
    }
    let img = ColorImage { pixels, width: w, height: h };
    let cfg = Config {
        mode: FitMode::Spline,
        simplify: (simplify > 0.0).then_some(simplify),
        corner_threshold: corner,
        length_threshold: length,
        splice_threshold: splice,
        filter_speckle: speckle.max(1) as usize,
        path_precision: Some(precision),
        ..Config::from_preset(Preset::Bw)
    };
    let svg = cfg.build().map_err(|e| e.to_string())?.to_svg(&img).map_err(|e| e.to_string())?;
    Ok(path_data(&svg))
}

/// Pulls every `d="..."` out of vtracer's SVG.
fn path_data(svg: &str) -> Vec<String> {
    let mut out = Vec::new();
    let mut rest = svg;
    while let Some(i) = rest.find(" d=\"") {
        rest = &rest[i + 4..];
        match rest.find('"') {
            Some(j) => { out.push(rest[..j].to_string()); rest = &rest[j..]; }
            None => break,
        }
    }
    out
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn square_traces_to_one_path() {
        let (w, h) = (20, 20);
        let mut ink = vec![0u8; w * h];
        for y in 5..15 { for x in 5..15 { ink[y * w + x] = 1; } }
        let p = trace(&ink, w, h, 1.0, 60, 4.0, 45, 1, 2).unwrap();
        assert_eq!(p.len(), 1);
        assert!(p[0].starts_with('M'));
    }

    #[test]
    fn empty_mask_gives_no_paths() {
        assert!(trace(&vec![0u8; 100], 10, 10, 1.0, 60, 4.0, 45, 1, 2).unwrap().is_empty());
    }
}
