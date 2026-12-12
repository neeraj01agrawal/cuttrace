import 'dart:typed_data';

import 'package:cuttrace/pipeline/cleanup.dart';
import 'package:cuttrace/pipeline/mask.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Otsu splits dark ink from white paper', () {
    final gray = Uint8List.fromList([
      ...List.filled(50, 20),
      ...List.filled(50, 230),
    ]);
    final t = otsuThreshold(gray);
    expect(t, inInclusiveRange(20, 229));
    final m = threshold(gray, 10, 10, t);
    expect(m.inkCount, 50);
  });

  test('background pixels never become ink', () {
    final gray = Uint8List(4); // all black
    final fg = Uint8List.fromList([255, 255, 0, 0]);
    expect(threshold(gray, 2, 2, 128, foreground: fg).data, [1, 1, 0, 0]);
  });

  test('specks below the size limit are removed, big shapes stay', () {
    final m = Mask.fromRows([
      '#.........',
      '..........',
      '....####..',
      '....####..',
      '....####..',
      '..........',
      '........#.',
    ]);
    removeSmall(m, 4);
    expect(m.inkCount, 12);
    expect(m.get(0, 0), 0);
    expect(m.get(8, 6), 0);
  });

  test('small holes are filled, but not gaps at the picture edge', () {
    final m = Mask.fromRows(['.#####', '######', '##.###', '######']);
    removeSmall(m, 3, value: 0);
    expect(m.get(2, 2), 1, reason: 'inside pin-hole filled');
    expect(m.get(0, 0), 0, reason: 'edge gap left alone');
  });

  test('smoothing removes a one-pixel bump', () {
    final m = Mask.fromRows([
      '........',
      '...#....',
      '.######.',
      '.######.',
      '.######.',
      '........',
    ]);
    smooth(m, 1);
    expect(m.get(3, 1), 0);
    expect(m.get(3, 3), 1);
  });

  test('thicken grows a line on both sides', () {
    final m = Mask.fromRows([
      '.......',
      '.......',
      '.#####.',
      '.......',
      '.......',
    ]);
    thicken(m, 1);
    expect(m.get(3, 1), 1);
    expect(m.get(3, 3), 1);
    expect(m.get(3, 0), 0);
  });

  test('eraser clears a round area along the stroke', () {
    final m = Mask(100, 100)..data.fillRange(0, 10000, 1);
    erase(m, [
      const EraseStroke([(0.1, 0.5), (0.9, 0.5)], 0.05),
    ]);
    expect(m.get(50, 50), 0);
    expect(m.get(50, 40), 1); // 10px away, radius 5px
    expect(m.get(50, 10), 1);
  });
}
