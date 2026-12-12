import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../models/design.dart';
import '../models/machine.dart';

/// Saved designs, kept in the app's Documents folder (also visible in the
/// Files app under "On My iPhone > CutTrace").
class DesignLibrary extends ChangeNotifier {
  final Future<Directory> Function() _dir;
  List<Design> _designs = [];

  DesignLibrary({Future<Directory> Function()? dir})
    : _dir = dir ?? getApplicationDocumentsDirectory;

  List<Design> get designs => List.unmodifiable(_designs);
  Directory? _root;

  /// Call after [load].
  File svgFile(Design d) => File('${_root!.path}/${d.svgName}');
  File thumbFile(Design d) => File('${_root!.path}/${d.thumbName}');

  Future<File> _index() async => File('${(await _dir()).path}/.designs.json');

  Future<void> load() async {
    _root = await _dir();
    final f = await _index();
    if (await f.exists()) {
      try {
        _designs = Design.listFromJson(await f.readAsString());
      } catch (_) {
        _designs = [];
      }
    }
    notifyListeners();
  }

  Design? byId(String id) {
    for (final d in _designs) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Writes the SVG and thumbnail. Re-saving the same [id] replaces the
  /// files and keeps the design's "counted" flag.
  Future<Design> save({
    required String id,
    required MachineType machine,
    required String svg,
    required Uint8List thumbPng,
    required bool counted,
  }) async {
    final dir = await _dir();
    final stamp = DateTime.now();
    final name = 'CutTrace-${machine.name}-$id';
    _root = dir;
    final svgName = '$name.svg', thumbName = '.thumbs/$id.png';
    final svgFile = File('${dir.path}/$svgName');
    final thumbFile = File('${dir.path}/$thumbName');
    await thumbFile.parent.create(recursive: true);
    await svgFile.writeAsString(svg);
    await thumbFile.writeAsBytes(thumbPng);
    final existing = byId(id);
    final design = Design(
      id: id,
      createdAt: existing?.createdAt ?? stamp,
      machine: machine,
      svgName: svgName,
      thumbName: thumbName,
      counted: counted || (existing?.counted ?? false),
    );
    _designs = [design, ..._designs.where((d) => d.id != id)];
    await (await _index()).writeAsString(Design.listToJson(_designs));
    notifyListeners();
    return design;
  }

  Future<void> delete(String id) async {
    final d = byId(id);
    if (d == null) return;
    for (final f in [svgFile(d), thumbFile(d)]) {
      if (await f.exists()) await f.delete();
    }
    _designs = _designs.where((x) => x.id != id).toList();
    await (await _index()).writeAsString(Design.listToJson(_designs));
    notifyListeners();
  }
}
