/// The two machine types the app targets, with clean-up defaults for each.
enum MachineType { cricut, laser }

class MachineProfile {
  final MachineType type;
  final String label;
  final String blurb;

  /// Islands of black smaller than this many pixels (at working size) are
  /// removed. Cricut blades can't cut tiny pieces, so its value is larger.
  final int minSpeckArea;

  /// Holes of white smaller than this are filled in.
  final int minHoleArea;

  /// Radius of the smoothing pass, in pixels.
  final int smoothRadius;

  /// Default detail slider position, 0 (bold) .. 1 (fine).
  final double defaultDetail;

  /// Units written into the SVG.
  final SvgUnits units;

  const MachineProfile({
    required this.type,
    required this.label,
    required this.blurb,
    required this.minSpeckArea,
    required this.minHoleArea,
    required this.smoothRadius,
    required this.defaultDetail,
    required this.units,
  });

  static const cricut = MachineProfile(
    type: MachineType.cricut,
    label: 'Cricut',
    blurb: 'Bold shapes with no tiny pieces, ready for vinyl and iron-on.',
    minSpeckArea: 120,
    minHoleArea: 60,
    smoothRadius: 2,
    defaultDetail: 0.4,
    units: SvgUnits.inches,
  );

  static const laser = MachineProfile(
    type: MachineType.laser,
    label: 'Laser engraver',
    blurb: 'Keeps finer detail for engraving wood, leather and acrylic.',
    minSpeckArea: 25,
    minHoleArea: 15,
    smoothRadius: 1,
    defaultDetail: 0.65,
    units: SvgUnits.millimeters,
  );

  static MachineProfile of(MachineType t) =>
      t == MachineType.cricut ? cricut : laser;
}

enum SvgUnits { inches, millimeters }
