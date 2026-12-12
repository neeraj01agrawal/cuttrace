import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../models/machine.dart';
import 'cleanup.dart';
import 'mask.dart';

/// The photo after the slow, one-time steps: decoded, shrunk to working
/// size and turned grey. Slider changes start from here.
class PreparedImage {
  final int width;
  final int height;
  final Uint8List gray;

  /// Colour pixels (RGBA) at working size, for background removal and the
  /// "show original" view.
  final Uint8List rgba;

  /// 0..255 per pixel, 255 = subject. Null until background removal ran
  /// (or if it found no subject).
  Uint8List? foreground;

  PreparedImage(
    this.width,
    this.height,
    this.gray,
    this.rgba, {
    this.foreground,
  });
}

/// Decodes and shrinks a photo. Runs off the main thread (see Isolate.run).
PreparedImage prepareImage(Uint8List fileBytes, {int maxSide = 1600}) {
  var image = img.decodeImage(fileBytes);
  if (image == null) {
    throw const FormatException('This photo format is not supported.');
  }
  image = img.bakeOrientation(image);
  final longest = math.max(image.width, image.height);
  if (longest > maxSide) {
    image = image.width >= image.height
        ? img.copyResize(
            image,
            width: maxSide,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            image,
            height: maxSide,
            interpolation: img.Interpolation.average,
          );
  }
  image = image.convert(numChannels: 4, format: img.Format.uint8);
  final rgba = image.getBytes(order: img.ChannelOrder.rgba);
  final gray = Uint8List(image.width * image.height);
  for (var i = 0, j = 0; i < gray.length; i++, j += 4) {
    // Transparent pixels count as white paper.
    final a = rgba[j + 3] / 255.0;
    final lum = 0.299 * rgba[j] + 0.587 * rgba[j + 1] + 0.114 * rgba[j + 2];
    gray[i] = (lum * a + 255 * (1 - a)).round().clamp(0, 255);
  }
  return PreparedImage(image.width, image.height, gray, rgba);
}

/// What the person controls in the editor.
class CleanupParams {
  final MachineType machine;

  /// 0 = bold and simple, 1 = keep fine detail.
  final double detail;

  /// Extra line thickness in pixels at working size (0 = off).
  final int thicken;

  /// Ignore the background-removal result.
  final bool keepBackground;

  /// Swap ink and empty (for light drawings on dark backgrounds).
  final bool invert;

  final List<EraseStroke> erasures;

  const CleanupParams({
    required this.machine,
    required this.detail,
    this.thicken = 0,
    this.keepBackground = false,
    this.invert = false,
    this.erasures = const [],
  });

  CleanupParams copyWith({
    double? detail,
    int? thicken,
    bool? keepBackground,
    bool? invert,
    List<EraseStroke>? erasures,
  }) => CleanupParams(
    machine: machine,
    detail: detail ?? this.detail,
    thicken: thicken ?? this.thicken,
    keepBackground: keepBackground ?? this.keepBackground,
    invert: invert ?? this.invert,
    erasures: erasures ?? this.erasures,
  );
}

/// Turns the prepared photo into clean black-and-white shapes.
/// Order: threshold, drop background, remove specks, fill pin-holes, smooth,
/// thicken, then erase last so what the person erases stays erased.
Mask runCleanup(PreparedImage p, CleanupParams params) {
  final profile = MachineProfile.of(params.machine);
  final fg = params.keepBackground ? null : p.foreground;

  // Scale area-based limits with image size (profiles are tuned for 1600px).
  final sizeScale =
      (math.max(p.width, p.height) / 1600) *
      (math.max(p.width, p.height) / 1600);
  final detailFactor = math.pow(4, 1 - 2 * params.detail.clamp(0.0, 1.0));
  final speck = (profile.minSpeckArea * detailFactor * sizeScale).round();
  final hole = (profile.minHoleArea * detailFactor * sizeScale).round();
  final smoothR = params.detail < 0.33
      ? profile.smoothRadius + 1
      : params.detail > 0.8
      ? math.max(0, profile.smoothRadius - 1)
      : profile.smoothRadius;

  var level = otsuThreshold(p.gray, onlyWhere: _binary(fg));
  final mask = threshold(p.gray, p.width, p.height, level, foreground: fg);
  if (params.invert) {
    for (var i = 0; i < mask.data.length; i++) {
      final inSubject = fg == null || fg[i] >= 128;
      mask.data[i] = inSubject ? 1 - mask.data[i] : 0;
    }
  }
  removeSmall(mask, speck, value: 1);
  removeSmall(mask, hole, value: 0);
  smooth(mask, smoothR);
  if (params.thicken > 0) thicken(mask, params.thicken);
  if (params.erasures.isNotEmpty) {
    erase(mask, params.erasures);
    removeSmall(mask, math.max(2, speck ~/ 4), value: 1); // erase crumbs
  }
  return mask;
}

Uint8List? _binary(Uint8List? fg) {
  if (fg == null) return null;
  final out = Uint8List(fg.length);
  for (var i = 0; i < fg.length; i++) {
    out[i] = fg[i] >= 128 ? 1 : 0;
  }
  return out;
}
