import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/live_plan.dart';
import 'package:snappaper/core/imaging/processing/luma_resize.dart';

Uint8List _page(int w, int h, {int paper = 215, int bg = 60}) {
  final b = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final inside =
          x > w * 0.26 && x < w * 0.74 && y > h * 0.12 && y < h * 0.88;
      b[y * w + x] = inside ? paper : bg;
    }
  }
  return b;
}

void main() {
  test('luma resize keeps a flat plane flat and the aspect', () {
    final r = LumaResize.toWidth(
      Uint8List.fromList(List.filled(640 * 360, 90)),
      640,
      360,
      384,
    );
    expect(r.width, 384);
    expect(r.height, 216);
    expect(r.bytes.every((v) => v == 90), isTrue);
    expect(LumaResize.toWidth(Uint8List(100), 10, 10, 20).width, 10);
  });

  test('a clear page is found by recipe 0 and the plan stays on it', () {
    final plan = LivePlan();
    final r = plan.step(_page(640, 480), 640, 480);
    expect(r.flat, isNotNull);
    expect(r.confidence, greaterThanOrEqualTo(LivePlan.trusted));
    expect(plan.nextRecipe, 0);
  });

  test('an empty frame rotates through the recipes and finds nothing', () {
    final plan = LivePlan();
    final blank = Uint8List.fromList(List.filled(640 * 480, 100));
    final seen = <int>[];
    for (var i = 0; i < 4; i++) {
      expect(plan.step(blank, 640, 480).flat, isNull);
      seen.add(plan.nextRecipe);
    }
    expect(seen, [1, 2, 0, 1]);
  });

  test('previous outline is verified, not re-detected', () {
    final plan = LivePlan();
    final f = _page(640, 480);
    final first = plan.step(f, 640, 480);
    final again = plan.step(f, 640, 480, previous: first.flat);
    expect(again.verified, isTrue);
  });

  test('cards never rotate', () {
    final plan = LivePlan(isCard: true, expectedAspect: 1.586);
    plan.step(Uint8List.fromList(List.filled(640 * 480, 100)), 640, 480);
    expect(plan.nextRecipe, 0);
  });
}
