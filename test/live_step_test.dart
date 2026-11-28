import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/live_step.dart';

/// A bright "page" (rectangle) on a dark table, shifted by [dx] pixels.
Uint8List _scene(int w, int h, {int dx = 0}) {
  final p = Uint8List(w * h);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final inside = x >= 60 + dx && x < 260 + dx && y >= 40 && y < 200;
      p[y * w + x] = inside ? 205 : 45 + (x * 7 + y * 3) % 5;
    }
  }
  return p;
}

void main() {
  const w = 320, h = 240;
  group('LiveStep', () {
    test('detects the page from scratch', () {
      final r = LiveStep.run(_scene(w, h), w, h);
      expect(r.flat != null && r.flat!.length == 8, isTrue);
      expect(r.verified, isFalse);
      expect(
        r.confidence != null && r.confidence! >= LiveStep.verifyMin,
        isTrue,
      );
    });

    test('verifies the previous outline on an unchanged frame', () {
      final first = LiveStep.run(_scene(w, h), w, h);
      final second = LiveStep.run(_scene(w, h), w, h, previous: first.flat);
      expect(second.verified, isTrue);
      expect(second.flat, first.flat); // returned as it is, no re-detection
    });

    test('does not verify when the page moved: detects again', () {
      final first = LiveStep.run(_scene(w, h), w, h);
      final moved = LiveStep.run(
        _scene(w, h, dx: 24),
        w,
        h,
        previous: first.flat,
      );
      expect(moved.verified, isFalse);
      expect(moved.flat != null, isTrue);
      expect(
        (moved.flat![0] - first.flat![0]).abs() > 0.03,
        isTrue,
      ); // follows the page
    });

    test('ignores a malformed previous outline', () {
      final r = LiveStep.run(_scene(w, h), w, h, previous: const [0.1, 0.2]);
      expect(r.verified, isFalse);
      expect(r.flat != null, isTrue);
    });

    test('an empty scene gives nothing and verifies nothing', () {
      final flat = Uint8List(w * h)..fillRange(0, w * h, 120);
      final r = LiveStep.run(flat, w, h);
      expect(r.flat, isNull);
    });
  });
}
