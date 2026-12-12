import 'dart:typed_data';

/// A black-and-white image: 1 = ink (gets cut/engraved), 0 = empty.
class Mask {
  final int width;
  final int height;
  final Uint8List data;

  Mask(this.width, this.height, [Uint8List? data])
    : data = data ?? Uint8List(width * height) {
    assert(this.data.length == width * height);
  }

  int get(int x, int y) => data[y * width + x];
  void set(int x, int y, int v) => data[y * width + x] = v;

  Mask copy() => Mask(width, height, Uint8List.fromList(data));

  int get inkCount {
    var n = 0;
    for (final v in data) {
      n += v;
    }
    return n;
  }

  /// Builds a mask from rows of text, '#' = ink. Handy in tests.
  factory Mask.fromRows(List<String> rows) {
    final m = Mask(rows.first.length, rows.length);
    for (var y = 0; y < rows.length; y++) {
      for (var x = 0; x < rows[y].length; x++) {
        if (rows[y][x] == '#') m.set(x, y, 1);
      }
    }
    return m;
  }

  List<String> toRows() => [
    for (var y = 0; y < height; y++)
      String.fromCharCodes([
        for (var x = 0; x < width; x++) get(x, y) == 1 ? 35 : 46,
      ]),
  ];
}
