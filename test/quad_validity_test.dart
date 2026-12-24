import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/quad_validity.dart';

List<double> flat(List<List<double>> p) => [for (final c in p) ...c];

void main() {
  group('QuadValidity.isPlausibleShape', () {
    test('accepts an upright A4-like page', () {
      final q = flat([
        [0.1, 0.1],
        [0.9, 0.1],
        [0.9, 0.9],
        [0.1, 0.9],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 768, 1024), isTrue);
    });

    test('accepts a page with moderate perspective', () {
      final q = flat([
        [0.15, 0.1],
        [0.85, 0.12],
        [0.95, 0.9],
        [0.05, 0.88],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 768, 1024), isTrue);
    });

    test('accepts a card in landscape', () {
      final q = flat([
        [0.2, 0.3],
        [0.8, 0.3],
        [0.8, 0.66],
        [0.2, 0.66],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 1024, 768), isTrue);
    });

    test('rejects a thin skewed triangle-like outline', () {
      final q = flat([
        [0.0, 0.42],
        [0.41, 0.0],
        [0.40, 0.6],
        [0.0, 0.56],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 768, 1024), isFalse);
    });

    test('rejects very unequal opposite sides', () {
      final q = flat([
        [0.1, 0.1],
        [0.9, 0.1],
        [0.9, 0.9],
        [0.7, 0.9],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 768, 1024), isFalse);
    });

    test('rejects wrong list length and bad image size', () {
      expect(QuadValidity.isPlausibleShape([0, 0, 1, 1], 100, 100), isFalse);
      final q = flat([
        [0.1, 0.1],
        [0.9, 0.1],
        [0.9, 0.9],
        [0.1, 0.9],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 0, 100), isFalse);
    });

    test('works in pixel space, not normalised space', () {
      // Square in pixels on a 1:2 image: in normalised space it would be 1:2.
      final q = flat([
        [0.1, 0.05],
        [0.5, 0.05],
        [0.5, 0.25],
        [0.1, 0.25],
      ]);
      expect(QuadValidity.isPlausibleShape(q, 1000, 2000), isTrue);
    });
  });
}
