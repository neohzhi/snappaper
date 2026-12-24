import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/quad_fusion.dart';

List<double> box(double x0, double y0, double x1, double y1) => [
  x0,
  y0,
  x1,
  y0,
  x1,
  y1,
  x0,
  y1,
];

void main() {
  const w = 1000, h = 1000;
  final page = box(0.1, 0.1, 0.9, 0.9);
  final nearPage = box(0.101, 0.1, 0.9, 0.902); // agrees with [page]
  final stack = box(0.05, 0.05, 0.95, 0.97); // a different outline

  group('QuadFusion.earlyChoice', () {
    test('stops when both agree and the best is trusted', () {
      expect(QuadFusion.earlyChoice([page, nearPage], [0.7, 0.9], w, h), 1);
      expect(QuadFusion.earlyChoice([page, nearPage], [0.8, 0.8], w, h), 0);
    });
    test('does not stop when they disagree', () {
      expect(QuadFusion.earlyChoice([page, stack], [0.9, 0.9], w, h), isNull);
    });
    test('does not stop when the outline is not trusted enough', () {
      expect(
        QuadFusion.earlyChoice([page, nearPage], [0.4, 0.5], w, h),
        isNull,
      );
    });
    test(
      'does not stop when one setting found nothing or could not be measured',
      () {
        expect(QuadFusion.earlyChoice([page, null], [0.9, null], w, h), isNull);
        expect(
          QuadFusion.earlyChoice([page, nearPage], [0.9, null], w, h),
          isNull,
        );
      },
    );
  });

  group('QuadFusion.rescueFromPool', () {
    test(
      'a doubtful winner is replaced by a clearly more trusted candidate',
      () {
        expect(QuadFusion.rescueFromPool([0.17, 0.3, 0.77, 0.5], 0.17), 2);
      },
    );
    test('a near-tie never replaces the winner', () {
      expect(QuadFusion.rescueFromPool([0.35, 0.39], 0.35), isNull);
    });
    test('a trusted winner is left alone, however good the pool', () {
      expect(QuadFusion.rescueFromPool([0.45, 1.0], 0.45), isNull);
    });
    test('unmeasurable or empty pools do nothing', () {
      expect(QuadFusion.rescueFromPool([null, null], 0.1), isNull);
      expect(QuadFusion.rescueFromPool([], 0.1), isNull);
    });
  });

  group('QuadFusion.preferLargerCard', () {
    // 1000x1000 image: a card-shaped outline and a smaller piece of it.
    final card = box(0.2, 0.3, 0.8, 0.3 + 0.6 / 1.586); // aspect 1.586
    final half = box(
      0.2,
      0.3,
      0.2 + 0.6 * 0.75,
      0.3 + 0.6 / 1.586,
    ); // aspect ~1.19
    final smallCard = box(
      0.2,
      0.3,
      0.7,
      0.3 + 0.5 / 1.586,
    ); // card-shaped, smaller

    test(
      'accepts a candidate 2.4 times the area (a card outlined only half-way)',
      () {
        final partial = box(
          0.2,
          0.3,
          0.5,
          0.3 + 0.3 / 1.586,
        ); // 300 px wide, aspect 1.586
        final full = box(
          0.2,
          0.3,
          0.2 + 0.3 * 1.549,
          0.3 + 0.3 * 1.549 / 1.586,
        ); // 1.549^2 = 2.4 times the area
        expect(
          QuadFusion.preferLargerCard([partial, full], [0.7, 0.45], w, h, 0),
          1,
        );
      },
    );
    test('prefers the larger candidate that looks like a card', () {
      // best (by confidence) is the half-card (index 0); the full card is less trusted.
      final i = QuadFusion.preferLargerCard([half, card], [0.7, 0.35], w, h, 0);
      expect(i, 1);
    });
    test('a candidate with the wrong aspect never wins on size alone', () {
      final wide = box(0.05, 0.3, 0.95, 0.5); // aspect 4.5, huge
      expect(QuadFusion.preferLargerCard([card, wide], [0.8, 0.8], w, h, 0), 0);
    });
    test('a barely supported candidate is ignored', () {
      expect(
        QuadFusion.preferLargerCard([smallCard, card], [0.9, 0.2], w, h, 0),
        0,
      );
      // 0.3 is under 0.4 x 0.9 = 0.36 of the best, 0.4 is not.
      expect(
        QuadFusion.preferLargerCard([smallCard, card], [0.9, 0.3], w, h, 0),
        0,
      );
      expect(
        QuadFusion.preferLargerCard([smallCard, card], [0.9, 0.4], w, h, 0),
        1,
      );
    });
    test('falls back to the best when nothing qualifies', () {
      expect(QuadFusion.preferLargerCard([half, half], [0.7, 0.6], w, h, 1), 1);
    });
    test('a bigger card-shaped sheet around the card is never the card', () {
      // A card (500 x 315 px) on a 4x6-style sheet (aspect 1.59, within the card
      // tolerance) 3.7 times its area.
      final sheet = box(0.02, 0.1, 0.98, 0.1 + 0.96 / 1.586);
      expect(
        QuadFusion.preferLargerCard([smallCard, sheet], [0.8, 0.9], w, h, 0),
        0,
      );
    });
    test('a card-shaped candidate elsewhere in the picture does not count', () {
      final elsewhere = box(
        0.62,
        0.62,
        0.98,
        0.62 + 0.36 / 1.586 * 1.0,
      ); // aspect 1.586, does not contain the card
      expect(
        QuadFusion.preferLargerCard(
          [smallCard, elsewhere],
          [0.9, 0.8],
          w,
          h,
          0,
        ),
        0,
      );
    });
    test('contains() allows a small overhang and either corner order', () {
      final outer = box(0.1, 0.1, 0.9, 0.9);
      final reversed = [0.1, 0.1, 0.1, 0.9, 0.9, 0.9, 0.9, 0.1];
      expect(QuadFusion.contains(outer, box(0.2, 0.2, 0.8, 0.8), w, h), isTrue);
      expect(
        QuadFusion.contains(reversed, box(0.2, 0.2, 0.8, 0.8), w, h),
        isTrue,
      );
      expect(
        QuadFusion.contains(outer, box(0.09, 0.2, 0.8, 0.8), w, h),
        isTrue,
      ); // 10 px out, tolerance 42 px
      expect(
        QuadFusion.contains(outer, box(0.0, 0.2, 0.8, 0.8), w, h),
        isFalse,
      );
    });
    test('pixel aspect and area use pixels, not normalised units', () {
      // Square in normalised units on a 2000x1000 image is 2:1 in pixels.
      final sq = box(0.1, 0.1, 0.4, 0.4);
      expect(QuadFusion.pixelAspect(sq, 2000, 1000)!, closeTo(2.0, 1e-9));
      expect(QuadFusion.pixelArea(sq, 2000, 1000), closeTo(600 * 300, 1e-6));
    });
  });

  group('QuadFusion.choose', () {
    test('nothing found gives null', () {
      expect(QuadFusion.choose([null, null], [null, null], w, h), isNull);
      expect(QuadFusion.choose([], [], w, h), isNull);
    });

    test('a single candidate is chosen', () {
      expect(QuadFusion.choose([null, page], [null, 0.2], w, h), 1);
    });

    test('the more trusted of two disagreeing candidates wins', () {
      expect(QuadFusion.choose([stack, page], [0.5, 0.9], w, h), 1);
    });

    test('agreement beats a lone, slightly more confident outlier', () {
      // Three settings agree on the page at 0.8; one outlier says 0.9.
      final q = [page, nearPage, page, stack];
      final c = [0.8, 0.8, 0.8, 0.9];
      final i = QuadFusion.choose(q, c, w, h)!;
      expect(i, isNot(3));
    });

    test('ties go to the earlier candidate (the old single pass)', () {
      expect(QuadFusion.choose([page, nearPage], [0.7, 0.7], w, h), 0);
    });

    test('candidates that could not be measured are a last resort', () {
      expect(QuadFusion.choose([page, stack], [null, null], w, h), 0);
      expect(QuadFusion.choose([page, stack], [null, 0.3], w, h), 1);
    });

    test(
      'distance is symmetric, scale-free and ignores corner order shifts',
      () {
        expect(QuadFusion.distance(page, page, w, h), closeTo(0, 1e-12));
        final shifted = [...page.sublist(2), ...page.sublist(0, 2)];
        expect(QuadFusion.distance(page, shifted, w, h), closeTo(0, 1e-12));
        expect(
          QuadFusion.distance(page, stack, w, h),
          closeTo(QuadFusion.distance(stack, page, w, h), 1e-12),
        );
      },
    );
  });
}
