import 'package:cuttrace/models/machine.dart';
import 'package:cuttrace/pipeline/mask.dart';
import 'package:cuttrace/pipeline/svg_writer.dart';
import 'package:cuttrace/pipeline/tracer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('a filled square becomes one 4-corner path', () {
    final m = Mask.fromRows(['....', '.##.', '.##.', '....']);
    expect(traceOutlines(m), ['M1 1L3 1L3 3L1 3Z']);
  });

  test('a ring gives an outer outline and a hole', () {
    final m = Mask.fromRows(['#####', '#...#', '#...#', '#...#', '#####']);
    expect(traceOutlines(m).length, 2);
  });

  test('empty mask traces to nothing', () {
    expect(traceOutlines(Mask(5, 5)), isEmpty);
  });

  test('SVG carries real-world size and keeps the pixel viewBox', () {
    final svg = buildSvg(
      paths: ['M0 0L10 0L10 5Z'],
      pixelWidth: 400,
      pixelHeight: 200,
      outputWidth: 6,
      units: SvgUnits.inches,
    );
    expect(svg, contains('width="6in"'));
    expect(svg, contains('height="3in"'));
    expect(svg, contains('viewBox="0 0 400 200"'));
    final mm = buildSvg(
      paths: ['M0 0Z'],
      pixelWidth: 300,
      pixelHeight: 100,
      outputWidth: 150,
      units: SvgUnits.millimeters,
    );
    expect(mm, contains('width="150mm" height="50mm"'));
  });
}
