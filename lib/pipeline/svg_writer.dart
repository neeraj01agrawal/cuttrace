import '../models/machine.dart';

/// Wraps traced paths into a complete SVG cut file with a real-world size,
/// so Cricut Design Space and LightBurn import it at the intended size.
String buildSvg({
  required List<String> paths,
  required int pixelWidth,
  required int pixelHeight,
  required double outputWidth,
  required SvgUnits units,
}) {
  final unit = units == SvgUnits.inches ? 'in' : 'mm';
  final outH = outputWidth * pixelHeight / pixelWidth;
  String n(double v) =>
      v.toStringAsFixed(3).replaceFirst(RegExp(r'\.?0+$'), '');
  final b = StringBuffer()
    ..writeln('<?xml version="1.0" encoding="UTF-8"?>')
    ..writeln(
      '<svg xmlns="http://www.w3.org/2000/svg" version="1.1" '
      'width="${n(outputWidth)}$unit" height="${n(outH)}$unit" '
      'viewBox="0 0 $pixelWidth $pixelHeight">',
    )
    // One compound path keeps holes attached to their shapes on import.
    ..writeln(
      '  <path fill="#000000" fill-rule="nonzero" stroke="none" d="'
      '${paths.join(' ')}"/>',
    )
    ..writeln('</svg>');
  return b.toString();
}
