import 'dart:convert';

import 'machine.dart';

/// A design saved in the app's library.
class Design {
  final String id;
  final DateTime createdAt;
  final MachineType machine;

  /// File names relative to the app's Documents folder (iOS moves that
  /// folder on updates, so full paths must not be stored).
  final String svgName;
  final String thumbName;

  /// Whether this design has already used up one of the free saves.
  /// Saving the same design again never counts twice.
  final bool counted;

  const Design({
    required this.id,
    required this.createdAt,
    required this.machine,
    required this.svgName,
    required this.thumbName,
    this.counted = false,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'createdAt': createdAt.toIso8601String(),
    'machine': machine.name,
    'svgName': svgName,
    'thumbName': thumbName,
    'counted': counted,
  };

  factory Design.fromJson(Map<String, dynamic> j) => Design(
    id: j['id'] as String,
    createdAt: DateTime.parse(j['createdAt'] as String),
    machine: MachineType.values.byName(j['machine'] as String),
    svgName: j['svgName'] as String,
    thumbName: j['thumbName'] as String,
    counted: j['counted'] as bool? ?? false,
  );

  static List<Design> listFromJson(String s) => (jsonDecode(s) as List)
      .map((e) => Design.fromJson(e as Map<String, dynamic>))
      .toList();

  static String listToJson(List<Design> l) =>
      jsonEncode(l.map((d) => d.toJson()).toList());
}
