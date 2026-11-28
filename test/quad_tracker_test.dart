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
}
