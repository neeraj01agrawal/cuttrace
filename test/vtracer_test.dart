import 'dart:math' as math;

import 'package:cuttrace/models/machine.dart';
import 'package:cuttrace/pipeline/mask.dart';
import 'package:cuttrace/pipeline/pipeline.dart';
import 'package:cuttrace/pipeline/tracer.dart';
import 'package:cuttrace/pipeline/vtracer_tracer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  test('vtracer traces a disc into one smooth curved path', () {
    final im = img.Image(width: 400, height: 400);
    img.fill(im, color: img.ColorRgb8(250, 250, 250));
    img.fillCircle(
      im,
      x: 200,
      y: 200,
      radius: 120,
      color: img.ColorRgb8(10, 10, 10),
    );
    final p = prepareImage(img.encodePng(im));
    final mask = runCleanup(
      p,
      const CleanupParams(machine: MachineType.cricut, detail: 0.4),
    );
    final paths = vtracerTrace((mask, TraceSettings.cricut));
    expect(paths.length, 1);
    expect(paths.first, contains('c'), reason: 'curves, not straight lines');
    final points = RegExp(r'-?\d*\.?\d+').allMatches(paths.first).length / 2;
    final basicPoints =
        RegExp(r'-?\d*\.?\d+').allMatches(traceOutlines(mask).first).length / 2;
    expect(points, lessThan(basicPoints));
  });

  test('a ring keeps its hole', () {
    final m = Mask(200, 200);
    for (var y = 0; y < 200; y++) {
      for (var x = 0; x < 200; x++) {
        final d = math.sqrt((x - 100) * (x - 100) + (y - 100) * (y - 100));
        if (d < 80 && d > 40) m.set(x, y, 1);
      }
    }
    final d = vtracerTrace((m, TraceSettings.laser)).join(' ');
    expect(RegExp('[Mm]').allMatches(d).length, 2, reason: 'outline + hole');
  });

  test('empty mask gives no paths', () {
    expect(vtracerTrace((Mask(50, 50), TraceSettings.cricut)), isEmpty);
  });

  test('the app tracer uses vtracer off the main thread', () async {
    final m = Mask.fromRows(List.filled(30, '${'.' * 5}${'#' * 20}${'.' * 5}'));
    final paths = await const VtracerTracer().trace(m, TraceSettings.cricut);
    expect(paths, isNotEmpty);
  });
}
