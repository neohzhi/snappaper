import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/quad_iou.dart';
import 'package:snappaper/core/imaging/detection/quad_tracker.dart';

typedef Q = List<({double x, double y})>;
Q rect(double x0, double y0, double x1, double y1) => [
  (x: x0, y: y0),
  (x: x1, y: y0),
  (x: x1, y: y1),
  (x: x0, y: y1),
];

void main() {
  test(
    'iou: identical 1, disjoint 0, half overlap 1/3, orientation independent',
    () {
      final a = rect(0.1, 0.1, 0.5, 0.5);
      expect(QuadIou.iou(a, a), closeTo(1.0, 1e-9));
      expect(QuadIou.iou(a, rect(0.6, 0.6, 0.9, 0.9)), 0.0);
      expect(QuadIou.iou(a, rect(0.3, 0.1, 0.7, 0.5)), closeTo(1 / 3, 1e-9));
      expect(QuadIou.iou(a, a.reversed.toList()), closeTo(1.0, 1e-9));
    },
  );

  test('a small card that jumps within jumpGate is not ordinary motion', () {
    final t = QuadTracker(acquireFrames: 1);
    final card = rect(0.30, 0.40, 0.60, 0.60);
    final t0 = DateTime(2026, 1, 1);
    t.update(card, t0);
    // 0.09 right: inside jumpGate 0.10, but IoU of this small card is only ~0.54.
    final moved = rect(0.39, 0.40, 0.69, 0.60);
    expect(QuadIou.iou(card, moved), lessThan(0.6));
    t.update(moved, t0.add(const Duration(milliseconds: 100)));
    expect(t.quad![0].x, closeTo(0.30, 1e-9)); // outline did not follow
  });

  test('a page with small hand motion still follows', () {
    final t = QuadTracker(acquireFrames: 1);
    final t0 = DateTime(2026, 1, 1);
    t.update(rect(0.1, 0.1, 0.9, 0.9), t0);
    t.update(
      rect(0.12, 0.11, 0.91, 0.9),
      t0.add(const Duration(milliseconds: 100)),
    );
    expect(t.quad![0].x, greaterThan(0.1));
  });
}
