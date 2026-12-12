import 'dart:typed_data';

import 'package:image/image.dart' as img;

import 'mask.dart';
import 'pipeline.dart';

// Top-level entry points for compute(), so heavy work runs off the main
// thread and the editor stays smooth.

PreparedImage prepareJob((Uint8List, int) a) =>
    prepareImage(a.$1, maxSide: a.$2);

/// Returns the clean mask plus RGBA pixels to show it on screen.
(Mask, Uint8List) cleanupJob((PreparedImage, CleanupParams) a) {
  final mask = runCleanup(a.$1, a.$2);
  return (mask, maskToRgba(mask));
}

/// Ink in near-black, empty space in white.
Uint8List maskToRgba(Mask m) {
  final out = Uint8List(m.width * m.height * 4);
  for (var i = 0, j = 0; i < m.data.length; i++, j += 4) {
    final v = m.data[i] == 1 ? 24 : 255;
    out[j] = v;
    out[j + 1] = v;
    out[j + 2] = v;
    out[j + 3] = 255;
  }
  return out;
}

/// Small PNG preview for the design library.
Uint8List thumbnailJob(Mask m) {
  final image = img.Image.fromBytes(
    width: m.width,
    height: m.height,
    bytes: maskToRgba(m).buffer,
    numChannels: 4,
  );
  final small = m.width >= m.height
      ? img.copyResize(image, width: 400)
      : img.copyResize(image, height: 400);
  return img.encodePng(small);
}
