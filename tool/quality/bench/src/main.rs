// Tracing quality test, step 2: trace each clean-up result with vtracer
// (several settings) and with the app's stand-in tracer, render every SVG
// back to pixels, and score it against the clean-up result.
use std::time::Instant;
use vtracer::{ColorImage, Config, FitMode, Preset};

struct Mask { w: usize, h: usize, ink: Vec<u8> }

fn load_mask(path: &str) -> Mask {
    let im = image::open(path).unwrap().to_luma8();
    let (w, h) = (im.width() as usize, im.height() as usize);
    Mask { w, h, ink: im.pixels().map(|p| (p.0[0] < 128) as u8).collect() }
}

fn render(svg: &str, w: usize, h: usize) -> Vec<u8> {
    let tree = resvg::usvg::Tree::from_str(svg, &resvg::usvg::Options::default(), &resvg::usvg::Resolvers::default()).unwrap();
    let size = tree.size();
    let mut pm = resvg::tiny_skia::Pixmap::new(w as u32, h as u32).unwrap();
    let t = resvg::tiny_skia::Transform::from_scale(
        w as f32 / size.width(), h as f32 / size.height());
    resvg::render(&tree, t, &mut pm.as_mut());
    pm.data().chunks(4).map(|p| (p[3] > 127) as u8).collect()
}

fn perimeter(m: &Mask) -> usize {
    let mut n = 0;
    for y in 0..m.h { for x in 0..m.w {
        let i = y * m.w + x;
        if m.ink[i] == 0 { continue; }
        if x == 0 || m.ink[i - 1] == 0 { n += 1 }
        if x + 1 == m.w || m.ink[i + 1] == 0 { n += 1 }
        if y == 0 || m.ink[i - m.w] == 0 { n += 1 }
        if y + 1 == m.h || m.ink[i + m.w] == 0 { n += 1 }
    }}
    n
}

/// Number of separate ink pieces smaller than `limit` pixels.
fn small_pieces(ink: &[u8], w: usize, h: usize, limit: usize) -> usize {
    let mut seen = vec![false; ink.len()];
    let mut count = 0;
    let mut stack = Vec::new();
    for s in 0..ink.len() {
        if ink[s] == 0 || seen[s] { continue; }
        seen[s] = true; stack.push(s); let mut n = 0;
        while let Some(p) = stack.pop() {
            n += 1; let (x, y) = (p % w, p / w);
            let mut push = |q: usize| if ink[q] == 1 && !seen[q] { seen[q] = true; stack.push(q) };
            if x > 0 { push(p - 1) } if x + 1 < w { push(p + 1) }
            if y > 0 { push(p - w) } if y + 1 < h { push(p + w) }
        }
        if n < limit { count += 1 }
    }
    count
}

fn points(svg: &str) -> usize {
    // Count numbers in path data; two numbers = one point.
    let mut n = 0; let mut inside = false;
    for c in svg.chars() {
        let num = c.is_ascii_digit() || c == '.' || c == '-';
        if num && !inside { n += 1 }
        inside = num;
    }
    n / 2
}

fn configs() -> Vec<(&'static str, Config)> {
    let bw = || Config::from_preset(Preset::Bw);
    vec![
        ("vt_default", bw()),
        ("vt_simplify1", Config { simplify: Some(1.0), ..bw() }),
        ("vt_simplify2", Config { simplify: Some(2.0), ..bw() }),
        ("vt_smooth_c90", Config { simplify: Some(1.5), corner_threshold: 90, length_threshold: 6.0, ..bw() }),
        ("vt_detail", Config { filter_speckle: 2, corner_threshold: 45, length_threshold: 3.0, ..bw() }),
        ("vt_s1_fs1", Config { simplify: Some(1.0), filter_speckle: 1, ..bw() }),
        ("vt_s07_fs1", Config { simplify: Some(0.7), filter_speckle: 1, ..bw() }),
        ("vt_polygon", Config { mode: FitMode::Polygon, ..bw() }),
    ]
}

fn main() {
    let dir = std::env::args().nth(1).expect("masks dir");
    let mut files: Vec<_> = std::fs::read_dir(&dir).unwrap()
        .map(|e| e.unwrap().path().to_string_lossy().to_string())
        .filter(|p| p.ends_with(".png")).collect();
    files.sort();
    println!("image,machine,tracer,ms,kb,points,iou,avg_dev_px,small_pieces,mask_small_pieces");
    for f in files {
        let stem = f.rsplit('/').next().unwrap().trim_end_matches(".png").to_string();
        let (name, machine) = stem.rsplit_once('_').unwrap();
        let m = load_mask(&f);
        let per = perimeter(&m).max(1);
        let limit = 50;
        let mask_small = small_pieces(&m.ink, m.w, m.h, limit);
        let mut rgba = Vec::with_capacity(m.w * m.h * 4);
        for &v in &m.ink { let c = if v == 1 { 0 } else { 255 }; rgba.extend_from_slice(&[c, c, c, 255]); }
        let img = ColorImage { pixels: rgba, width: m.w, height: m.h };
        let mut runs: Vec<(String, f64, String)> = Vec::new();
        for (label, cfg) in configs() {
            let t = Instant::now();
            let svg = cfg.build().unwrap().to_svg(&img).unwrap();
            runs.push((label.to_string(), t.elapsed().as_secs_f64() * 1000.0, svg));
        }
        let basic = std::fs::read_to_string(format!("{dir}/{stem}_basic.svg")).unwrap();
        runs.push(("basic".into(), f64::NAN, basic));
        for (label, ms, svg) in runs {
            std::fs::write(format!("{dir}/../svgs/{stem}_{label}.svg"), &svg).unwrap();
            let r = render(&svg, m.w, m.h);
            let (mut inter, mut uni, mut xor) = (0usize, 0usize, 0usize);
            for i in 0..r.len() {
                let (a, b) = (m.ink[i], r[i]);
                inter += (a & b) as usize; uni += (a | b) as usize; xor += (a ^ b) as usize;
            }
            println!("{name},{machine},{label},{ms:.0},{:.0},{},{:.4},{:.2},{},{}",
                svg.len() as f64 / 1024.0, points(&svg),
                inter as f64 / uni.max(1) as f64, xor as f64 / per as f64,
                small_pieces(&r, m.w, m.h, limit), mask_small);
        }
    }
}
