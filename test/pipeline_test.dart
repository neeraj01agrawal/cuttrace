import 'dart:math' as math;
import 'dart:typed_data';

import 'package:cuttrace/models/machine.dart';
import 'package:cuttrace/pipeline/pipeline.dart';
import 'package:cuttrace/pipeline/tracer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

/// A "photo": off-white paper, a dark disc, and some dust specks.
Uint8List fakePhoto() {
  final im = img.Image(width: 800, height: 600);
  img.fill(im, color: img.ColorRgb8(235, 230, 220));
  img.fillCircle(
    im,
    x: 400,
    y: 300,
    radius: 150,
    color: img.ColorRgb8(30, 30, 35),
  );
  final rnd = math.Random(1);
  for (var i = 0; i < 40; i++) {
    final x = rnd.nextInt(800), y = rnd.nextInt(600);
    if ((x - 400) * (x - 400) + (y - 300) * (y - 300) < 170 * 170) continue;
    img.fillCircle(im, x: x, y: y, radius: 1, color: img.ColorRgb8(40, 40, 40));
  }
  return img.encodeJpg(im, quality: 90);
}

void main() {
  final prepared = prepareImage(fakePhoto());

  for (final machine in MachineType.values) {
    test('${machine.name}: dust removed, disc kept, traces cleanly', () {
      final mask = runCleanup(
        prepared,
        CleanupParams(
          machine: machine,
          detail: MachineProfile.of(machine).defaultDetail,
        ),
      );
      final discArea = math.pi * 150 * 150;
      expect(mask.inkCount, closeTo(discArea, discArea * 0.03));
      expect(traceOutlines(mask).length, 1, reason: 'one shape, no specks');
    });
  }

  test('thicken adds ink', () {
    const base = CleanupParams(machine: MachineType.laser, detail: 0.6);
    final a = runCleanup(prepared, base).inkCount;
    final b = runCleanup(prepared, base.copyWith(thicken: 3)).inkCount;
    expect(b, greaterThan(a));
  });

  test('basic tracer runs off the main thread', () async {
    final mask = runCleanup(
      prepared,
      const CleanupParams(machine: MachineType.cricut, detail: 0.4),
    );
    final paths = await const BasicTracer().trace(mask, TraceSettings.cricut);
    expect(paths, isNotEmpty);
  });
}
