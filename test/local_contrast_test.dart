import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/local_contrast.dart';

void main() {
  group('LocalContrast.clahe', () {
    test('widens a low-contrast ramp without tile seams', () {
      const w = 160, h = 120;
      final src = Uint8List(w * h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          src[y * w + x] = 100 + (x * 10) ~/ w; // 100..109: a faint step
        }
      }
      final out = LocalContrast.clahe(src, w, h);
      expect(out.length, src.length);
      final row = h ~/ 2 * w;
      // Amplification is limited by the clip limit (that is the point of CLAHE:
      // noise is not blown up), so at the default the 9-level step grows a little...
      expect(out[row + w - 1] - out[row], greaterThan(10));
      // ...and a high limit lets it grow a lot.
      final strong = LocalContrast.clahe(src, w, h, clipLimit: 40);
      expect(strong[row + w - 1] - strong[row], greaterThan(35));
      // Bilinear blending of neighbouring tile tables: no visible seams.
      for (var x = 1; x < w; x++) {
        expect((out[row + x] - out[row + x - 1]).abs(), lessThanOrEqualTo(6));
      }
    });

    test('a flat plane stays flat', () {
      final src = Uint8List(64 * 48)..fillRange(0, 64 * 48, 200);
      final out = LocalContrast.clahe(src, 64, 48);
      final first = out[0];
      expect(out.every((v) => (v - first).abs() <= 1), isTrue);
    });

    test('tiny planes and extreme tile counts do not throw', () {
      final src = Uint8List.fromList(List<int>.generate(5 * 3, (i) => i * 16));
      expect(LocalContrast.clahe(src, 5, 3).length, 15);
      expect(LocalContrast.clahe(src, 5, 3, tiles: 1).length, 15);
      expect(LocalContrast.clahe(src, 5, 3, tiles: 64).length, 15);
    });

    test('stays within 0..255 and is deterministic', () {
      const w = 97, h = 71; // not a multiple of the tile grid
      final src = Uint8List(w * h);
      for (var i = 0; i < src.length; i++) {
        src[i] = (i * 37) % 256;
      }
      final a = LocalContrast.clahe(src, w, h);
      final b = LocalContrast.clahe(src, w, h);
      expect(a, b);
    });
  });
}
