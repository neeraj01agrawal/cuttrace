//! Clean-up steps: the same algorithm as the app (lib/pipeline/cleanup.dart).
//! Mask values: 1 = ink (gets cut), 0 = empty.

pub fn otsu(gray: &[u8]) -> u8 {
    let mut hist = [0u64; 256];
    for &g in gray { hist[g as usize] += 1; }
    let total = gray.len() as f64;
    if total == 0.0 { return 128; }
    let sum_all: f64 = (0..256).map(|i| i as f64 * hist[i] as f64).sum();
    let (mut sum_b, mut w_b, mut best, mut t_best) = (0.0, 0.0, 0.0, 128u8);
    for t in 0..256 {
        w_b += hist[t] as f64;
        if w_b == 0.0 { continue; }
        let w_f = total - w_b;
        if w_f == 0.0 { break; }
        sum_b += t as f64 * hist[t] as f64;
        let (m_b, m_f) = (sum_b / w_b, (sum_all - sum_b) / w_f);
        let between = w_b * w_f * (m_b - m_f) * (m_b - m_f);
        if between > best { best = between; t_best = t as u8; }
    }
    t_best
}

/// Removes groups of `value` pixels smaller than `min_area`. With value 0 it
/// fills small holes, leaving gaps that touch the picture edge alone.
pub fn remove_small(m: &mut [u8], w: usize, h: usize, min_area: usize, value: u8) {
    if min_area <= 1 { return; }
    let mut seen = vec![false; m.len()];
    let mut stack: Vec<usize> = Vec::new();
    let mut group: Vec<usize> = Vec::new();
    for start in 0..m.len() {
        if m[start] != value || seen[start] { continue; }
        stack.clear(); group.clear();
        let mut edge = false;
        stack.push(start); seen[start] = true;
        while let Some(p) = stack.pop() {
            group.push(p);
            let (x, y) = (p % w, p / w);
            if x == 0 || y == 0 || x == w - 1 || y == h - 1 { edge = true; }
            let mut visit = |q: usize| if !seen[q] && m[q] == value { seen[q] = true; stack.push(q); };
            if x > 0 { visit(p - 1); }
            if x + 1 < w { visit(p + 1); }
            if y > 0 { visit(p - w); }
            if y + 1 < h { visit(p + w); }
        }
        if group.len() < min_area && !(value == 0 && edge) {
            for &p in &group { m[p] = 1 - value; }
        }
    }
}

fn window_counts(m: &[u8], w: usize, h: usize, r: usize) -> Vec<u32> {
    let mut sat = vec![0u32; (w + 1) * (h + 1)];
    for y in 0..h {
        let mut row = 0u32;
        for x in 0..w {
            row += m[y * w + x] as u32;
            sat[(y + 1) * (w + 1) + x + 1] = sat[y * (w + 1) + x + 1] + row;
        }
    }
    let mut out = vec![0u32; w * h];
    for y in 0..h {
        let (y0, y1) = (y.saturating_sub(r), (y + r + 1).min(h));
        for x in 0..w {
            let (x0, x1) = (x.saturating_sub(r), (x + r + 1).min(w));
            out[y * w + x] = sat[y1 * (w + 1) + x1] + sat[y0 * (w + 1) + x0]
                - sat[y0 * (w + 1) + x1] - sat[y1 * (w + 1) + x0];
        }
    }
    out
}

/// Majority filter: rounds off jagged edges.
pub fn smooth(m: &mut [u8], w: usize, h: usize, r: usize) {
    if r == 0 { return; }
    let c = window_counts(m, w, h, r);
    for y in 0..h {
        let rows = (y + r + 1).min(h) - y.saturating_sub(r);
        for x in 0..w {
            let cols = (x + r + 1).min(w) - x.saturating_sub(r);
            m[y * w + x] = (c[y * w + x] * 2 > (rows * cols) as u32) as u8;
        }
    }
}

/// Grows lines outward by `px` pixels with a rounded (octagon) brush.
pub fn thicken(m: &mut [u8], w: usize, h: usize, px: usize) {
    for step in 0..px {
        let src = m.to_vec();
        let diag = step % 2 == 1;
        for y in 0..h {
            for x in 0..w {
                let i = y * w + x;
                if src[i] == 1 { continue; }
                let mut hit = (x > 0 && src[i - 1] == 1) || (x + 1 < w && src[i + 1] == 1)
                    || (y > 0 && src[i - w] == 1) || (y + 1 < h && src[i + w] == 1);
                if !hit && diag {
                    hit = (x > 0 && y > 0 && src[i - w - 1] == 1)
                        || (x + 1 < w && y > 0 && src[i - w + 1] == 1)
                        || (x > 0 && y + 1 < h && src[i + w - 1] == 1)
                        || (x + 1 < w && y + 1 < h && src[i + w + 1] == 1);
                }
                if hit { m[i] = 1; }
            }
        }
    }
}

/// Eraser strokes. Points and radius are fractions of the image width.
pub struct Stroke { pub radius: f64, pub points: Vec<(f64, f64)> }

pub fn erase(m: &mut [u8], w: usize, h: usize, strokes: &[Stroke]) {
    for s in strokes {
        let r = (s.radius * w as f64).max(1.0);
        let mut dab = |cx: f64, cy: f64| {
            let x0 = (cx - r).floor().max(0.0) as usize;
            let y0 = (cy - r).floor().max(0.0) as usize;
            let x1 = ((cx + r).ceil() as isize).min(w as isize - 1);
            let y1 = ((cy + r).ceil() as isize).min(h as isize - 1);
            if x1 < 0 || y1 < 0 { return; }
            for y in y0..=y1 as usize {
                for x in x0..=x1 as usize {
                    let (dx, dy) = (x as f64 + 0.5 - cx, y as f64 + 0.5 - cy);
                    if dx * dx + dy * dy <= r * r { m[y * w + x] = 0; }
                }
            }
        };
        let pts: Vec<(f64, f64)> = s.points.iter().map(|&(x, y)| (x * w as f64, y * w as f64)).collect();
        if pts.is_empty() { continue; }
        dab(pts[0].0, pts[0].1);
        for k in 1..pts.len() {
            let ((ax, ay), (bx, by)) = (pts[k - 1], pts[k]);
            let dist = ((bx - ax).powi(2) + (by - ay).powi(2)).sqrt();
            let steps = ((dist / (r * 0.5)).ceil() as usize).max(1);
            for j in 1..=steps {
                let t = j as f64 / steps as f64;
                dab(ax + (bx - ax) * t, ay + (by - ay) * t);
            }
        }
    }
}

#[derive(Clone, Copy, PartialEq, Eq)]
pub enum Machine { Cricut, Laser }

pub struct Profile { pub min_speck: f64, pub min_hole: f64, pub smooth: usize }

pub fn profile(m: Machine) -> Profile {
    match m {
        Machine::Cricut => Profile { min_speck: 120.0, min_hole: 60.0, smooth: 2 },
        Machine::Laser => Profile { min_speck: 25.0, min_hole: 15.0, smooth: 1 },
    }
}

pub struct Params { pub machine: Machine, pub detail: f64, pub thicken: usize, pub invert: bool, pub erasures: Vec<Stroke> }

/// Threshold, remove specks, fill pin-holes, smooth, thicken, then erase last.
pub fn run(gray: &[u8], w: usize, h: usize, p: &Params) -> Vec<u8> {
    let prof = profile(p.machine);
    let side = w.max(h) as f64 / 1600.0;
    let scale = side * side;
    let detail = p.detail.clamp(0.0, 1.0);
    let factor = 4f64.powf(1.0 - 2.0 * detail);
    let speck = (prof.min_speck * factor * scale).round() as usize;
    let hole = (prof.min_hole * factor * scale).round() as usize;
    let smooth_r = if detail < 0.33 { prof.smooth + 1 } else if detail > 0.8 { prof.smooth.saturating_sub(1) } else { prof.smooth };
    let level = otsu(gray);
    let mut m: Vec<u8> = gray.iter().map(|&g| (g <= level) as u8).collect();
    if p.invert { for v in m.iter_mut() { *v = 1 - *v; } }
    remove_small(&mut m, w, h, speck, 1);
    remove_small(&mut m, w, h, hole, 0);
    smooth(&mut m, w, h, smooth_r);
    if p.thicken > 0 { thicken(&mut m, w, h, p.thicken); }
    if !p.erasures.is_empty() {
        erase(&mut m, w, h, &p.erasures);
        remove_small(&mut m, w, h, (speck / 4).max(2), 1);
    }
    m
}

#[cfg(test)]
mod tests {
    use super::*;
    fn rows(r: &[&str]) -> (Vec<u8>, usize, usize) {
        let w = r[0].len();
        (r.iter().flat_map(|s| s.bytes().map(|b| (b == b'#') as u8)).collect(), w, r.len())
    }

    #[test]
    fn specks_removed_shapes_kept() {
        let (mut m, w, h) = rows(&["#.........", "..........", "....####..", "....####..", "....####..", "..........", "........#."]);
        remove_small(&mut m, w, h, 4, 1);
        assert_eq!(m.iter().map(|&v| v as usize).sum::<usize>(), 12);
    }

    #[test]
    fn inner_holes_filled_edge_gaps_kept() {
        let (mut m, w, h) = rows(&[".#####", "######", "##.###", "######"]);
        remove_small(&mut m, w, h, 3, 0);
        assert_eq!(m[2 * w + 2], 1);
        assert_eq!(m[0], 0);
    }

    #[test]
    fn smooth_removes_bump() {
        let (mut m, w, h) = rows(&["........", "...#....", ".######.", ".######.", ".######.", "........"]);
        smooth(&mut m, w, h, 1);
        assert_eq!(m[w + 3], 0);
        assert_eq!(m[3 * w + 3], 1);
    }

    #[test]
    fn thicken_grows_both_sides() {
        let (mut m, w, h) = rows(&[".......", ".......", ".#####.", ".......", "......."]);
        thicken(&mut m, w, h, 1);
        assert_eq!((m[w + 3], m[3 * w + 3], m[3]), (1, 1, 0));
    }

    #[test]
    fn eraser_clears_round_area() {
        let (w, h) = (100, 100);
        let mut m = vec![1u8; w * h];
        erase(&mut m, w, h, &[Stroke { radius: 0.05, points: vec![(0.1, 0.5), (0.9, 0.5)] }]);
        assert_eq!((m[50 * w + 50], m[40 * w + 50]), (0, 1));
    }

    #[test]
    fn otsu_splits() {
        let g: Vec<u8> = (0..100).map(|i| if i < 50 { 20 } else { 230 }).collect();
        let t = otsu(&g);
        assert!((20..230).contains(&t));
    }
}
