import 'dart:math' as math;
import 'dart:typed_data';

import 'mask.dart';

/// Picks the grey level that best splits dark from light (Otsu's method).
int otsuThreshold(Uint8List gray, {Uint8List? onlyWhere}) {
  final hist = List<int>.filled(256, 0);
  var total = 0;
  for (var i = 0; i < gray.length; i++) {
    if (onlyWhere != null && onlyWhere[i] == 0) continue;
    hist[gray[i]]++;
    total++;
  }
  if (total == 0) return 128;
  var sumAll = 0.0;
  for (var i = 0; i < 256; i++) {
    sumAll += i * hist[i];
  }
  var sumB = 0.0, wB = 0, best = 0.0, threshold = 128;
  for (var t = 0; t < 256; t++) {
    wB += hist[t];
    if (wB == 0) continue;
    final wF = total - wB;
    if (wF == 0) break;
    sumB += t * hist[t];
    final mB = sumB / wB, mF = (sumAll - sumB) / wF;
    final between = wB * wF * (mB - mF) * (mB - mF);
    if (between > best) {
      best = between;
      threshold = t;
    }
  }
  return threshold;
}

/// Dark pixels become ink. Pixels outside [foreground] (alpha < 128) are
/// always empty, which is how background removal takes effect.
Mask threshold(
  Uint8List gray,
  int width,
  int height,
  int level, {
  Uint8List? foreground,
}) {
  final m = Mask(width, height);
  for (var i = 0; i < gray.length; i++) {
    final keep = foreground == null || foreground[i] >= 128;
    m.data[i] = (keep && gray[i] <= level) ? 1 : 0;
  }
  return m;
}

/// Removes connected groups of [value] pixels smaller than [minArea].
/// With value 1 it deletes specks of ink; with value 0 it fills small holes
/// (holes touching the edge of the picture are left alone).
void removeSmall(Mask m, int minArea, {int value = 1}) {
  if (minArea <= 1) return;
  final w = m.width, h = m.height, d = m.data;
  final seen = Uint8List(w * h);
  final stack = Int32List(w * h);
  final group = Int32List(w * h);
  for (var start = 0; start < d.length; start++) {
    if (d[start] != value || seen[start] == 1) continue;
    var sp = 0, n = 0;
    var touchesEdge = false;
    stack[sp++] = start;
    seen[start] = 1;
    while (sp > 0) {
      final p = stack[--sp];
      group[n++] = p;
      final x = p % w, y = p ~/ w;
      if (x == 0 || y == 0 || x == w - 1 || y == h - 1) touchesEdge = true;
      if (x > 0 && seen[p - 1] == 0 && d[p - 1] == value) {
        seen[p - 1] = 1;
        stack[sp++] = p - 1;
      }
      if (x < w - 1 && seen[p + 1] == 0 && d[p + 1] == value) {
        seen[p + 1] = 1;
        stack[sp++] = p + 1;
      }
      if (y > 0 && seen[p - w] == 0 && d[p - w] == value) {
        seen[p - w] = 1;
        stack[sp++] = p - w;
      }
      if (y < h - 1 && seen[p + w] == 0 && d[p + w] == value) {
        seen[p + w] = 1;
        stack[sp++] = p + w;
      }
    }
    final isHoleOnEdge = value == 0 && touchesEdge;
    if (n < minArea && !isHoleOnEdge) {
      for (var i = 0; i < n; i++) {
        d[group[i]] = 1 - value;
      }
    }
  }
}

/// Counts ink in every (2r+1)x(2r+1) square using a summed-area table.
Int32List _windowCounts(Mask m, int r) {
  final w = m.width, h = m.height;
  final sat = Int32List((w + 1) * (h + 1));
  for (var y = 0; y < h; y++) {
    var row = 0;
    for (var x = 0; x < w; x++) {
      row += m.data[y * w + x];
      sat[(y + 1) * (w + 1) + x + 1] = sat[y * (w + 1) + x + 1] + row;
    }
  }
  final out = Int32List(w * h);
  for (var y = 0; y < h; y++) {
    final y0 = math.max(0, y - r), y1 = math.min(h, y + r + 1);
    for (var x = 0; x < w; x++) {
      final x0 = math.max(0, x - r), x1 = math.min(w, x + r + 1);
      out[y * w + x] =
          sat[y1 * (w + 1) + x1] -
          sat[y0 * (w + 1) + x1] -
          sat[y1 * (w + 1) + x0] +
          sat[y0 * (w + 1) + x0];
    }
  }
  return out;
}

/// Rounds off jagged edges: each pixel takes the majority of its square
/// neighbourhood.
void smooth(Mask m, int radius) {
  if (radius <= 0) return;
  final counts = _windowCounts(m, radius);
  final w = m.width, h = m.height;
  for (var y = 0; y < h; y++) {
    final rows = math.min(h, y + radius + 1) - math.max(0, y - radius);
    for (var x = 0; x < w; x++) {
      final cols = math.min(w, x + radius + 1) - math.max(0, x - radius);
      m.data[y * w + x] = counts[y * w + x] * 2 > rows * cols ? 1 : 0;
    }
  }
}

/// Grows every line outward by [pixels] (a rounded, octagon-shaped brush).
void thicken(Mask m, int pixels) {
  final w = m.width, h = m.height;
  for (var step = 0; step < pixels; step++) {
    final src = Uint8List.fromList(m.data);
    final diagonal = step.isOdd; // alternate + and square for a round shape
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (src[i] == 1) continue;
        var hit =
            (x > 0 && src[i - 1] == 1) ||
            (x < w - 1 && src[i + 1] == 1) ||
            (y > 0 && src[i - w] == 1) ||
            (y < h - 1 && src[i + w] == 1);
        if (!hit && diagonal) {
          hit =
              (x > 0 && y > 0 && src[i - w - 1] == 1) ||
              (x < w - 1 && y > 0 && src[i - w + 1] == 1) ||
              (x > 0 && y < h - 1 && src[i + w - 1] == 1) ||
              (x < w - 1 && y < h - 1 && src[i + w + 1] == 1);
        }
        if (hit) m.data[i] = 1;
      }
    }
  }
}

/// One eraser stroke. Points and radius are fractions of the image width,
/// so strokes stay correct at any image size.
class EraseStroke {
  final List<(double, double)> points;
  final double radius;
  const EraseStroke(this.points, this.radius);
}

void erase(Mask m, List<EraseStroke> strokes) {
  final w = m.width, h = m.height;
  for (final s in strokes) {
    final r = math.max(1.0, s.radius * w);
    void dab(double cx, double cy) {
      final x0 = math.max(0, (cx - r).floor()),
          x1 = math.min(w - 1, (cx + r).ceil());
      final y0 = math.max(0, (cy - r).floor()),
          y1 = math.min(h - 1, (cy + r).ceil());
      for (var y = y0; y <= y1; y++) {
        for (var x = x0; x <= x1; x++) {
          final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
          if (dx * dx + dy * dy <= r * r) m.data[y * w + x] = 0;
        }
      }
    }

    final pts = [for (final p in s.points) (p.$1 * w, p.$2 * w)];
    if (pts.isEmpty) continue;
    dab(pts.first.$1, pts.first.$2);
    for (var i = 1; i < pts.length; i++) {
      final (ax, ay) = pts[i - 1];
      final (bx, by) = pts[i];
      final dist = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
      final steps = math.max(1, (dist / (r * 0.5)).ceil());
      for (var k = 1; k <= steps; k++) {
        final t = k / steps;
        dab(ax + (bx - ax) * t, ay + (by - ay) * t);
      }
    }
  }
}
