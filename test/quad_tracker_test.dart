import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/quad_tracker.dart';

Quad box(double l, double t, double r, double b) => [
  (x: l, y: t),
  (x: r, y: t),
  (x: r, y: b),
  (x: l, y: b),
];

void main() {
  final t0 = DateTime(2026, 1, 1);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  test('a single false positive never appears', () {
    final tr = QuadTracker();
    tr.update(box(.2, .2, .8, .8), at(0));
    expect(tr.quad, isNull);
    tr.update(null, at(60));
    tr.update(box(.1, .1, .9, .9), at(120));
    expect(tr.quad, isNull);
  });

  test('locks after agreeing frames', () {
    final tr = QuadTracker();
    tr.update(box(.2, .2, .8, .8), at(0));
    tr.update(box(.2, .2, .8, .8), at(60));
    expect(tr.quad, isNotNull);
  });

  test('one outlier frame is ignored', () {
    final tr = QuadTracker();
    for (var i = 0; i < 3; i++) {
      tr.update(box(.2, .2, .8, .8), at(i * 60));
    }
    final before = tr.quad!;
    tr.update(box(.5, .5, .95, .95), at(200)); // jumps far
    tr.update(box(.2, .2, .8, .8), at(260));
    expect((tr.quad![0].x - before[0].x).abs(), lessThan(0.02));
  });

  test('a real re-aim is adopted after consecutive agreeing frames', () {
    final tr = QuadTracker();
    for (var i = 0; i < 3; i++) {
      tr.update(box(.2, .2, .8, .8), at(i * 60));
    }
    for (var i = 0; i < 3; i++) {
      tr.update(box(.4, .4, .95, .95), at(200 + i * 60));
    }
    expect(tr.quad![0].x, closeTo(.4, 0.02));
    expect(tr.stable, 0);
  });

  test('outline is held ~600 ms through misses, then dropped', () {
    final tr = QuadTracker();
    for (var i = 0; i < 6; i++) {
      tr.update(box(.2, .2, .8, .8), at(i * 60));
    }
    expect(tr.stable, greaterThan(0));
    tr.update(null, at(400));
    expect(tr.quad, isNotNull);
    expect(tr.holding, isTrue);
    tr.update(null, at(900));
    expect(tr.quad, isNotNull);
    tr.update(null, at(1100));
    expect(tr.quad, isNull);
  });

  test('stability decays while only held', () {
    final tr = QuadTracker();
    for (var i = 0; i < 8; i++) {
      tr.update(box(.2, .2, .8, .8), at(i * 60));
    }
    final s = tr.stable;
    tr.update(null, at(520));
    expect(tr.stable, lessThan(s));
  });

  test('tremor below the dead-band does not move the outline', () {
    final tr = QuadTracker();
    for (var i = 0; i < 3; i++) {
      tr.update(box(.2, .2, .8, .8), at(i * 60));
    }
    final before = tr.quad![0];
    tr.update(box(.2008, .2008, .8, .8), at(200));
    expect(tr.quad![0].x, before.x);
  });

  group('QuadTracker confidence', () {
    QuadTracker locked(double conf) {
      final tr = QuadTracker();
      for (var i = 0; i < 4; i++) {
        tr.update(box(0.1, 0.1, 0.9, 0.9), at(i * 60), confidence: conf);
      }
      expect(tr.quad, isNotNull);
      return tr;
    }

    test(
      'without a confidence nothing changes: never unsure, confidence 1',
      () {
        final tr = QuadTracker();
        for (var i = 0; i < 6; i++) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(i * 60));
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
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(60 * i++), confidence: 0.1);
        }
        expect(tr.unsure, isTrue);
        // A few mediocre frames (0.5) pull the average above 0.45 but not 0.55.
        for (var k = 0; k < 3; k++) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(60 * i++), confidence: 0.5);
        }
        expect(tr.unsure, isTrue);
        for (var k = 0; k < 12; k++) {
          tr.update(box(0.1, 0.1, 0.9, 0.9), at(60 * i++), confidence: 0.95);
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
          sure.update(far(), at(60 * (4 + i)), confidence: 0.9);
        }
        expect(sure.quad![0].x, closeTo(0.35, 0.02));

        final doubtful = locked(0.9);
        for (var i = 0; i < 3; i++) {
          doubtful.update(far(), at(60 * (4 + i)), confidence: 0.2);
        }
        expect(doubtful.quad![0].x, closeTo(0.1, 0.02));
        for (var i = 3; i < 5; i++) {
          doubtful.update(far(), at(60 * (4 + i)), confidence: 0.2);
        }
        expect(doubtful.quad![0].x, closeTo(0.35, 0.02));
      },
    );

    test('reset clears the doubt', () {
      final tr = locked(0.2)..reset();
      expect(tr.unsure, isFalse);
      expect(tr.confidence, closeTo(1.0, 1e-9));
    });
  });
}
