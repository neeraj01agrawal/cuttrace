import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;

import 'pipeline.dart';

/// Finds the subject of the photo so the background can be dropped.
abstract class BackgroundRemover {
  /// Returns 0..255 per pixel at the prepared size, or null if no subject
  /// was found or the device can't do it.
  Future<Uint8List?> subjectMask(PreparedImage p);
}

/// Uses Apple's Vision "lift subject" model on the phone (iOS 17 and newer).
/// No upload, no server. See ios/Runner/SubjectMaskChannel.swift.
class VisionBackgroundRemover implements BackgroundRemover {
  static const _channel = MethodChannel('cuttrace/subject_mask');

  @override
  Future<Uint8List?> subjectMask(PreparedImage p) async {
    if (!Platform.isIOS) return null;
    try {
      final png = await compute(_encodePng, (p.width, p.height, p.rgba));
      final result = await _channel.invokeMethod<Uint8List>('subjectMask', {
        'png': png,
        'width': p.width,
        'height': p.height,
      });
      if (result == null || result.length != p.width * p.height) return null;
      return result;
    } on PlatformException catch (e) {
      debugPrint('Background removal unavailable: ${e.message}');
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

Uint8List _encodePng((int, int, Uint8List) a) {
  final image = img.Image.fromBytes(
    width: a.$1,
    height: a.$2,
    bytes: a.$3.buffer,
    numChannels: 4,
  );
  return img.encodePng(image, level: 1);
}

/// For tests and devices without support.
class NoBackgroundRemover implements BackgroundRemover {
  const NoBackgroundRemover();
  @override
  Future<Uint8List?> subjectMask(PreparedImage p) async => null;
}
