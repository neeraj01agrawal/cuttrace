// render <svg> <out.png> <w> <h>: draws an SVG as black on white.
fn main() {
    let a: Vec<String> = std::env::args().collect();
    let (w, h): (u32, u32) = (a[3].parse().unwrap(), a[4].parse().unwrap());
    let svg = std::fs::read_to_string(&a[1]).unwrap();
    let tree = resvg::usvg::Tree::from_str(&svg, &resvg::usvg::Options::default(), &resvg::usvg::Resolvers::default()).unwrap();
    let s = tree.size();
    let mut pm = resvg::tiny_skia::Pixmap::new(w, h).unwrap();
    pm.fill(resvg::tiny_skia::Color::WHITE);
    resvg::render(&tree, resvg::tiny_skia::Transform::from_scale(w as f32 / s.width(), h as f32 / s.height()), &mut pm.as_mut());
    pm.save_png(&a[2]).unwrap();
}
