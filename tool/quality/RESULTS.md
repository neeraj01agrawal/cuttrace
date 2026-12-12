# Tracing quality test: result

**Decision: GO with vtracer** (run 2026-12-12).

## What was tested
- 11 sample photos (cat, person, coffee, astronaut, butterfly, fish, football
  player, horse silhouette, logo, text, shapes), scaled to 1600 px like a
  phone photo after the app shrinks it.
- Each run through the app's clean-up for Cricut and for laser (22 cases).
- Traced with the app's stand-in tracer and 8 vtracer setting combinations.
- Every SVG drawn back to pixels and compared with the clean-up result.

## Results (averages over the 22 cases; full table in results.csv)

| Tracer | Slowest (ms) | Size (KB) | Points | Avg edge shift (px) | Worst edge shift (px) |
| --- | --- | --- | --- | --- | --- |
| stand-in | <100 | 57 | 6884 | 0.09 | 0.10 |
| vtracer defaults | 170 | 90 | 6572 | 0.35 | 0.44 |
| **vtracer, simplify 1.0, speck 1** (Cricut) | 167 | 45 | 3231 | 0.41 | 0.51 |
| **vtracer, simplify 0.7, speck 1** (laser) | 168 | 52 | 3673 | 0.39 | 0.46 |

- The stand-in hugs the pixels, so its edges wobble (see
  stand_in_vs_vtracer.png). vtracer gives smooth curves with about half the
  points, which suits a blade or laser better.
- Worst edge shift 0.51 px = about 0.002 in on a 6 in design, far below blade
  precision (~0.01 in).
- The lower overlap score on text (about 91%) comes from thin strokes, where
  a half-pixel shift is a large share of the area. It is not lost letters.
- vtracer's own speck filter is turned off (speck 1) because the app's
  clean-up already removes specks with machine-specific limits.

## How to rerun
1. `QT_IN=photos QT_OUT=masks flutter test tool/quality/export_masks_test.dart`
2. `cd tool/quality/bench && cargo run --release -- ../masks > results.csv`
   (expects an `svgs/` folder next to `masks/`).
