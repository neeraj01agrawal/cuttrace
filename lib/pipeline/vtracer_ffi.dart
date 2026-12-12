// ignore_for_file: non_constant_identifier_names
// Bindings to native/src/lib.rs, built into the app by hook/build.dart.
@DefaultAsset('package:cuttrace/pipeline/vtracer_ffi.dart')
library;

import 'dart:ffi';

@Native<
  Pointer<Char> Function(
    Pointer<Uint8>,
    Uint32,
    Uint32,
    Double,
    Int32,
    Double,
    Int32,
    Uint32,
    Uint32,
  )
>(isLeaf: false)
external Pointer<Char> ct_trace(
  Pointer<Uint8> ink,
  int width,
  int height,
  double simplify,
  int cornerThreshold,
  double lengthThreshold,
  int spliceThreshold,
  int filterSpeckle,
  int pathPrecision,
);

@Native<Void Function(Pointer<Char>)>()
external void ct_free_string(Pointer<Char> s);
