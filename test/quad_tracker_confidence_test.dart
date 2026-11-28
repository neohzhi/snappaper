import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/quad_tracker.dart';

Quad box(double x0, double y0, double x1, double y1) => [
  (x: x0, y: y0),
  (x: x1, y: y0),
  (x: x1, y: y1),
  (x: x0, y: y1),
];

void main() {
  final t0 = DateTime(2026, 10, 31, 12);
  DateTime at(int i) => t0.add(Duration(milliseconds: 60 * i));

  QuadTracker locked(double conf) {
    final tr = QuadTracker();
    for (var i = 0; i < 4; i++) {
      tr.update(box(0.1, 0.1, 0.9, 0.9), at(i), confidence: conf);
    }
    expect(tr.quad, isNotNull);
    return tr;
  }

  group('QuadTracker confidence', () {
    test(
      'without a confidence nothing changes: never unsure, confidence 1',
      () {
        final tr = QuadTracker();
        for (var i = 0; i < 6; i++) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(i));
        }
        expect(tr.unsure, isFalse);
        expect(tr.confidence, closeTo(1.0, 1e-9));
      },
    );

    test('a confident lock is not unsure; a doubtful one is', () {
      expect(locked(0.9).unsure, isFalse);
      expect(locked(0.2).unsure, isTrue);
    });

    test(
      'unsure has hysteresis: dips need to recover to 0.55, not just 0.45',
      () {
        final tr = locked(0.9);
        var i = 10;
        while (!tr.unsure && i < 60) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(i++), confidence: 0.1);
        }
        expect(tr.unsure, isTrue);
        // A few mediocre frames (0.5) pull the average above 0.45 but not 0.55.
        for (var k = 0; k < 3; k++) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(i++), confidence: 0.5);
        }
        expect(tr.unsure, isTrue);
        for (var k = 0; k < 12; k++) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(i++), confidence: 0.95);
        }
        expect(tr.unsure, isFalse);
      },
    );

    test(
      'a far jump needs 2 more agreeing frames when the frame is doubtful',
      () {
        Quad far() => box(0.35, 0.3, 0.97, 0.95);
        final sure = locked(0.9);
        for (var i = 0; i < 3; i++) {
          sure.update(far(), at(4 + i), confidence: 0.9);
        }
        expect(sure.quad![0].x, closeTo(0.35, 0.02)); // adopted after 3

        final doubtful = locked(0.9);
        for (var i = 0; i < 3; i++) {
          doubtful.update(far(), at(4 + i), confidence: 0.2);
        }
        expect(
          doubtful.quad![0].x,
          closeTo(0.1, 0.02),
        ); // still the old outline
        for (var i = 3; i < 5; i++) {
          doubtful.update(far(), at(4 + i), confidence: 0.2);
        }
        expect(doubtful.quad![0].x, closeTo(0.35, 0.02)); // adopted after 5
      },
    );

    test('reset clears the doubt', () {
      final tr = locked(0.2)..reset();
      expect(tr.unsure, isFalse);
      expect(tr.confidence, closeTo(1.0, 1e-9));
    });
  });
}
