import 'dart:ffi';

import 'package:ffi/ffi.dart';
import 'package:flutter/foundation.dart';

import 'mask.dart';
import 'tracer.dart';
import 'vtracer_ffi.dart';

/// vtracer, running on the phone (Rust, called over FFI). Chosen by the
/// tracing quality test: smooth curves, about half the points of the
/// stand-in, edges within half a pixel. See tool/quality/RESULTS.md.
///
/// If the native code ever fails, it falls back to [BasicTracer] so saving
/// still works.
class VtracerTracer implements Tracer {
  final Tracer fallback;
  const VtracerTracer({this.fallback = const BasicTracer()});

  @override
  String get name => 'vtracer';

  @override
  Future<List<String>> trace(Mask mask, TraceSettings settings) async {
    try {
      return await compute(vtracerTrace, (mask, settings));
    } catch (e) {
      debugPrint('vtracer failed, using the basic tracer: $e');
      return fallback.trace(mask, settings);
    }
  }
}

/// Runs vtracer directly (call from a background isolate).
List<String> vtracerTrace((Mask, TraceSettings) a) {
  final (mask, s) = a;
  final n = mask.width * mask.height;
  final ink = malloc<Uint8>(n);
  try {
    ink.asTypedList(n).setAll(0, mask.data);
    final out = ct_trace(
      ink,
      mask.width,
      mask.height,
      s.simplify,
      s.cornerThreshold,
      s.lengthThreshold,
      s.spliceThreshold,
      s.filterSpeckle,
      s.pathPrecision,
    );
    if (out == nullptr) throw StateError('vtracer returned nothing');
    final text = out.cast<Utf8>().toDartString();
    ct_free_string(out);
    if (text.startsWith('ERR:')) throw StateError(text.substring(4));
    return text.isEmpty ? const [] : text.split('\n');
  } finally {
    malloc.free(ink);
  }
}
