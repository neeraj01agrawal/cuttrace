// Tracing quality test, step 1: run the app's clean-up on test photos and
// write the black-and-white results, plus the stand-in tracer's SVG.
//
//   QT_IN=photos_dir QT_OUT=out_dir flutter test tool/quality/export_masks_test.dart
import 'dart:io';

import 'package:cuttrace/models/machine.dart';
import 'package:cuttrace/pipeline/jobs.dart';
import 'package:cuttrace/pipeline/pipeline.dart';
import 'package:cuttrace/pipeline/svg_writer.dart';
import 'package:cuttrace/pipeline/tracer.dart';
import 'package:cuttrace/pipeline/vtracer_tracer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  final inDir = Platform.environment['QT_IN'];
  final outDir = Platform.environment['QT_OUT'];
  test('export masks', () {
    if (inDir == null || outDir == null) {
      markTestSkipped('set QT_IN and QT_OUT');
      return;
    }
    final timings = StringBuffer('name,machine,width,height,basic_ms\n');
    final files = Directory(inDir).listSync().whereType<File>().toList()
      ..sort((a, b) => a.path.compareTo(b.path));
    for (final f in files) {
      final name = f.uri.pathSegments.last.split('.').first;
      final prepared = prepareImage(f.readAsBytesSync());
      for (final m in MachineType.values) {
        final mask = runCleanup(
          prepared,
          CleanupParams(machine: m, detail: MachineProfile.of(m).defaultDetail),
        );
        final png = img.encodePng(
          img.Image.fromBytes(
            width: mask.width,
            height: mask.height,
            bytes: maskToRgba(mask).buffer,
            numChannels: 4,
          ),
        );
        File('$outDir/${name}_${m.name}.png').writeAsBytesSync(png);
        final sw = Stopwatch()..start();
        final paths = traceOutlines(mask, tolerance: 0.8);
        sw.stop();
        File('$outDir/${name}_${m.name}_basic.svg').writeAsStringSync(
          buildSvg(
            paths: paths,
            pixelWidth: mask.width,
            pixelHeight: mask.height,
            outputWidth: mask.width.toDouble(),
            units: SvgUnits.inches,
          ),
        );
        // The file the app actually saves: vtracer paths in one compound path.
        final settings = m == MachineType.cricut
            ? TraceSettings.cricut
            : TraceSettings.laser;
        File('$outDir/${name}_${m.name}_app.svg').writeAsStringSync(
          buildSvg(
            paths: vtracerTrace((mask, settings)),
            pixelWidth: mask.width,
            pixelHeight: mask.height,
            outputWidth: 6,
            units: SvgUnits.inches,
          ),
        );
        timings.writeln(
          '$name,${m.name},${mask.width},${mask.height},${sw.elapsedMilliseconds}',
        );
      }
    }
    File('$outDir/basic_timings.csv').writeAsStringSync(timings.toString());
  }, timeout: const Timeout(Duration(minutes: 10)));
}
