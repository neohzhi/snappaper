import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/quad_evidence.dart';

const int W = 600, H = 800;

/// Dark desk (60) with a bright page (210) at x 80..520, y 60..740, lightly
/// blurred edges. [banner] paints a dark printed band across the page.
Uint8List scene({bool banner = false}) {
  final l = Uint8List(W * H);
  for (var y = 0; y < H; y++) {
    for (var x = 0; x < W; x++) {
      final onPage = x >= 80 && x < 520 && y >= 60 && y < 740;
      var v = onPage ? 210 : 60;
      if (banner && onPage && y >= 560 && y < 620) v = 90;
      l[y * W + x] = v;
    }
  }
  return l;
}

List<double> quad(double x0, double y0, double x1, double y1) => [
  x0 / W,
  y0 / H,
  x1 / W,
  y0 / H,
  x1 / W,
  y1 / H,
  x0 / W,
  y1 / H,
];

/// Page (210) at x 80..520 inside a dark frame band (90) at x 520..568, with a
/// bright object (205) beyond x 568 and a dark desk (60) elsewhere.
Uint8List framed() {
  final l = Uint8List(W * H);
  for (var y = 0; y < H; y++) {
    for (var x = 0; x < W; x++) {
      final inY = y >= 60 && y < 740;
      var v = 60;
      if (inY && x >= 80 && x < 520) v = 210;
      if (inY && x >= 520 && x < 568) v = 90;
      if (x >= 568) v = 205;
      l[y * W + x] = v;
    }
  }
  return l;
}

void main() {
  group('QuadEvidence', () {
    test('a clean page outline is high confidence and nothing continues', () {
      final e = QuadEvidence.measure(scene(), W, H, quad(80, 60, 520, 740))!;
      expect(e.tier, ConfidenceTier.high);
      expect(e.pageContinuesSides, isEmpty);
      expect(e.confidence, greaterThan(0.9));
    });

    test('a featureless scene is low confidence', () {
      final flat = Uint8List(W * H)..fillRange(0, W * H, 128);
      final e = QuadEvidence.measure(flat, W, H, quad(80, 60, 520, 740))!;
      expect(e.tier, ConfidenceTier.low);
    });

    test('malformed input is rejected', () {
      expect(QuadEvidence.measure(scene(), W, H, [0, 0, 1, 1]), isNull);
      expect(
        QuadEvidence.measure(Uint8List(10), W, H, quad(80, 60, 520, 740)),
        isNull,
      );
    });

    test(
      'a side cut through the page is flagged and moved out to the real edge',
      () {
        final lum = scene(banner: true);
        // The detector picked the bottom of the printed banner (y = 620).
        final wrong = quad(80, 60, 520, 620);
        final e = QuadEvidence.measure(lum, W, H, wrong)!;
        expect(e.pageContinuesSides, [2]);
        // Never high tier: auto-capture must not trust an outline that cuts the page.
        expect(e.confidence, lessThan(QuadEvidence.highThreshold));
        expect(e.tier, isNot(ConfidenceTier.high));

        final fixed = QuadEvidence.expandFlagged(lum, W, H, wrong)!;
        // Bottom corners now at the real page edge (y ~ 740), others unchanged.
        expect(fixed[5] * H, closeTo(740, 4));
        expect(fixed[7] * H, closeTo(740, 4));
        expect(fixed[1] * H, closeTo(60, 1));
        expect(fixed[0] * W, closeTo(80, 1));
      },
    );

    test(
      'a side resting on a frame around the page is moved in to the page edge',
      () {
        final lum = framed();
        final wrong = quad(
          80,
          60,
          568,
          740,
        ); // right side on the frame's outer edge
        final e = QuadEvidence.measure(lum, W, H, wrong)!;
        expect(e.pageContinuesSides, [1]);
        final fixed = QuadEvidence.expandFlagged(lum, W, H, wrong)!;
        expect(fixed[2] * W, closeTo(520, 4));
        expect(fixed[4] * W, closeTo(520, 4));
        expect(fixed[0] * W, closeTo(80, 1));
      },
    );

    test('nothing is expanded when no side is flagged', () {
      expect(
        QuadEvidence.expandFlagged(scene(), W, H, quad(80, 60, 520, 740)),
        isNull,
      );
    });
  });
}
