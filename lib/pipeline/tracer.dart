import 'package:flutter/foundation.dart';

import 'mask.dart';

/// Settings passed to the tracer. Names follow vtracer's options.
///
/// PENDING: these defaults are vtracer's own. Replace them with the best
/// settings from the tracing quality test before release.
class TraceSettings {
  final int filterSpeckle; // drop patches smaller than this (pixels)
  final int cornerThreshold; // degrees; smaller = more corners kept
  final double lengthThreshold; // min segment length (pixels)
  final double spliceThreshold; // degrees; spline splitting
  final int maxIterations;
  final int pathPrecision; // decimal places in the SVG
  final TraceMode mode;

  const TraceSettings({
    this.filterSpeckle = 4,
    this.cornerThreshold = 60,
    this.lengthThreshold = 4.0,
    this.spliceThreshold = 45,
    this.maxIterations = 10,
    this.pathPrecision = 2,
    this.mode = TraceMode.spline,
  });

  // PENDING: per-machine settings from the quality test.
  static const cricut = TraceSettings();
  static const laser = TraceSettings();
}

enum TraceMode { spline, polygon }

/// Turns a black-and-white mask into SVG path data ("d" strings), in pixel
/// coordinates of the mask. Implementations do the heavy work off the main
/// thread.
abstract class Tracer {
  String get name;
  Future<List<String>> trace(Mask mask, TraceSettings settings);
}

/// Stand-in tracer written in Dart: exact pixel outlines, lightly
/// straightened. It keeps the app usable end to end until vtracer is wired
/// in (or acts as the fallback if the quality test says no-go).
///
/// PENDING: swap in VtracerTracer (on-device, via FFI) after the go/no-go.
class BasicTracer implements Tracer {
  const BasicTracer();

  @override
  String get name => 'basic';

  @override
  Future<List<String>> trace(Mask mask, TraceSettings settings) =>
      compute(_basicTrace, (mask, settings.pathPrecision));
}

List<String> _basicTrace((Mask, int) a) =>
    traceOutlines(a.$1, tolerance: 0.8, precision: a.$2);

/// Follows the border between ink and empty pixels and returns one closed
/// path per outline. Outer edges run clockwise and holes run the other way,
/// so the default "nonzero" fill rule cuts holes correctly.
List<String> traceOutlines(
  Mask m, {
  double tolerance = 0.8,
  int precision = 2,
}) {
  final w = m.width, h = m.height, vw = w + 1;
  int ink(int x, int y) =>
      (x < 0 || y < 0 || x >= w || y >= h) ? 0 : m.data[y * w + x];

  // Directed edges along pixel sides, ink on the right-hand side.
  final from = <int>[], to = <int>[];
  final out1 = Int32List(vw * (h + 1))..fillRange(0, vw * (h + 1), -1);
  final out2 = Int32List(vw * (h + 1))..fillRange(0, vw * (h + 1), -1);
  void add(int a, int b) {
    final e = from.length;
    from.add(a);
    to.add(b);
    if (out1[a] == -1) {
      out1[a] = e;
    } else {
      out2[a] = e;
    }
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      if (m.data[y * w + x] == 0) continue;
      final tl = y * vw + x, tr = tl + 1, bl = tl + vw, br = bl + 1;
      if (ink(x, y - 1) == 0) add(tl, tr);
      if (ink(x + 1, y) == 0) add(tr, br);
      if (ink(x, y + 1) == 0) add(br, bl);
      if (ink(x - 1, y) == 0) add(bl, tl);
    }
  }

  final used = Uint8List(from.length);
  final paths = <String>[];
  for (var start = 0; start < from.length; start++) {
    if (used[start] == 1) continue;
    final loop = <int>[];
    var e = start;
    while (used[e] == 0) {
      used[e] = 1;
      loop.add(from[e]);
      final v = to[e];
      final a = out1[v], b = out2[v];
      e = (a != -1 && used[a] == 0) ? a : (b != -1 ? b : a);
      if (e == -1) break;
    }
    final pts = [
      for (final v in loop) ((v % vw).toDouble(), (v ~/ vw).toDouble()),
    ];
    final simple = _simplifyClosed(pts, tolerance);
    if (simple.length < 3) continue;
    final b = StringBuffer();
    String f(double n) {
      final s = n.toStringAsFixed(precision);
      return s.contains('.') ? s.replaceFirst(RegExp(r'\.?0+$'), '') : s;
    }

    b.write('M${f(simple[0].$1)} ${f(simple[0].$2)}');
    for (var i = 1; i < simple.length; i++) {
      b.write('L${f(simple[i].$1)} ${f(simple[i].$2)}');
    }
    b.write('Z');
    paths.add(b.toString());
  }
  return paths;
}

List<(double, double)> _simplifyClosed(List<(double, double)> pts, double tol) {
  if (pts.length < 4) return pts;
  // Split the loop at the point farthest from the first one.
  var far = 0;
  var best = -1.0;
  for (var i = 1; i < pts.length; i++) {
    final dx = pts[i].$1 - pts[0].$1, dy = pts[i].$2 - pts[0].$2;
    final d = dx * dx + dy * dy;
    if (d > best) {
      best = d;
      far = i;
    }
  }
  final a = _dp(pts.sublist(0, far + 1), tol);
  final b = _dp([...pts.sublist(far), pts[0]], tol);
  return [...a.sublist(0, a.length - 1), ...b.sublist(0, b.length - 1)];
}

List<(double, double)> _dp(List<(double, double)> pts, double tol) {
  if (pts.length < 3) return pts;
  final (ax, ay) = pts.first;
  final (bx, by) = pts.last;
  final dx = bx - ax, dy = by - ay;
  final len2 = dx * dx + dy * dy;
  var idx = -1;
  var maxD = 0.0;
  for (var i = 1; i < pts.length - 1; i++) {
    final (px, py) = pts[i];
    double d;
    if (len2 == 0) {
      d = (px - ax) * (px - ax) + (py - ay) * (py - ay);
    } else {
      final cross = (px - ax) * dy - (py - ay) * dx;
      d = cross * cross / len2;
    }
    if (d > maxD) {
      maxD = d;
      idx = i;
    }
  }
  if (maxD <= tol * tol) return [pts.first, pts.last];
  final left = _dp(pts.sublist(0, idx + 1), tol);
  final right = _dp(pts.sublist(idx), tol);
  return [...left.sublist(0, left.length - 1), ...right];
}
