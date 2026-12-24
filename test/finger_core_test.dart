import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/finger_core.dart';

/// Ruled paper, optionally with a finger coming up from the bottom edge.
Uint8List page(int w, int h, {bool finger = false, bool orange = false}) {
  final rng = math.Random(7);
  final px = Uint8List(w * h * 3);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final line = y % 28 == 0 ? 30 : 0;
      final n = rng.nextInt(5) - 2;
      final o = (y * w + x) * 3;
      px[o] = 236 - line + n;
      px[o + 1] = 236 - line + n;
      px[o + 2] = 231 - line + n;
    }
  }
  if (finger) {
    // A capsule from the bottom edge, skin coloured and shaded across.
    const cx = 200.0, half = 34.0;
    for (var y = h - 190; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final dx = (x - cx).abs();
        final tip = y < h - 190 + half
            ? math.sqrt(
                math.max(0, half * half - math.pow(h - 190 + half - y, 2)),
              )
            : half;
        if (dx > tip) continue;
        final shade = 1 - 0.28 * (dx / half);
        final o = (y * w + x) * 3;
        px[o] = (222 * shade).round();
        px[o + 1] = (160 * shade).round();
        px[o + 2] = (132 * shade).round();
      }
    }
  }
  if (orange) {
    for (var y = h - 120; y < h; y++) {
      for (var x = w - 150; x < w; x++) {
        final o = (y * w + x) * 3;
        px[o] = 235;
        px[o + 1] = 110;
        px[o + 2] = 30;
      }
    }
  }
  return px;
}

void main() {
  const w = 400, h = 560;

  test('finds a finger coming in from the border and replaces it by paper', () {
    final px = page(w, h, finger: true);
    final det = FingerCore.detect(px, w, h);
    expect(det, isNotNull);
    expect(det!.count, 1);
    FingerCore.inpaint(px, w, h, det);
    // Inside where the finger was (between the ruled lines) it is paper again.
    for (final y in [h - 150, h - 100, h - 40]) {
      final yy = (y ~/ 28) * 28 + 14; // a row between two ruled lines
      for (final x in [190, 200, 210]) {
        final o = (yy * w + x) * 3;
        expect(px[o], greaterThan(215));
        expect(px[o + 1], greaterThan(215));
        expect(px[o + 2], greaterThan(210));
      }
    }
    // A ruled line carries on through the patch.
    final ly = ((h - 100) ~/ 28) * 28;
    final o = (ly * w + 200) * 3;
    expect(px[o], lessThan(225));
  });

  test('leaves plain ruled paper alone', () {
    expect(FingerCore.detect(page(w, h), w, h), isNull);
  });

  test('does not take a saturated orange block at the border for a finger', () {
    expect(FingerCore.detect(page(w, h, orange: true), w, h), isNull);
  });
}
