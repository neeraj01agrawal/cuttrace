// Compiles native/ (vtracer) into the app for each target (iPhone, simulator,
// Android, and the computer running tests).
import 'package:hooks/hooks.dart';
import 'package:native_toolchain_rust/native_toolchain_rust.dart';

void main(List<String> args) async {
  await build(args, (input, output) async {
    await RustBuilder(assetName: 'pipeline/vtracer_ffi.dart')
        .run(input: input, output: output);
  });
}
