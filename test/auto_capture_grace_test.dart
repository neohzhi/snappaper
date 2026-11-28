import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/auto_capture.dart';

Quad _page() => const [
  (x: 0.1, y: 0.1),
  (x: 0.9, y: 0.1),
  (x: 0.9, y: 0.9),
  (x: 0.1, y: 0.9),
];

/// Feeds a steady page at [gapMs] intervals; returns the time of the shot (ms) or null.
int? _run(AutoCapture auto, int gapMs, {int totalMs = 8000}) {
  final t0 = DateTime(2026, 1, 1);
  for (var t = 0; t <= totalMs; t += gapMs) {
    final fired = auto.update(
      quad: _page(),
      holding: false,
      stable: 5,
      now: t0.add(Duration(milliseconds: t)),
      confidence: 0.9,
    );
    if (fired) return t;
  }
  return null;
}

void main() {
  group('AutoCapture adaptive grace', () {
    test('fires on a slow detector (330 ms between frames)', () {
      // With a fixed 300 ms grace every gap was "stale" and the hold restarted
      // on every frame: it never fired.
      final shot = _run(AutoCapture(), 330);
      expect(shot != null, isTrue);
      expect(shot! < 3500, isTrue);
    });

    test('fires on a fast detector as before', () {
      final shot = _run(AutoCapture(), 66);
      expect(shot != null, isTrue);
      expect(shot! < 1500, isTrue);
    });

    test('the grace window follows the frame spacing, within limits', () {
      final auto = AutoCapture();
      expect(
        auto.effectiveGrace,
        const Duration(milliseconds: 300),
      ); // nothing seen yet
      _run(auto, 330, totalMs: 1500);
      final g = auto.effectiveGrace.inMilliseconds;
      expect(g > 700 && g <= 1000, isTrue);
      final fast = AutoCapture();
      _run(fast, 50, totalMs: 600);
      expect(
        fast.effectiveGrace,
        const Duration(milliseconds: 300),
      ); // never below the configured grace
    });

    test('a real gap still restarts the hold', () {
      final auto = AutoCapture();
      final t0 = DateTime(2026, 1, 1);
      for (var t = 0; t <= 600; t += 66) {
        auto.update(
          quad: _page(),
          holding: false,
          stable: 5,
          now: t0.add(Duration(milliseconds: t)),
          confidence: 0.9,
        );
      }
      expect(auto.progress > 0, isTrue);
      // 1.5 s of nothing, then a frame: the hold starts again from zero.
      auto.update(
        quad: _page(),
        holding: false,
        stable: 5,
        now: t0.add(const Duration(milliseconds: 2200)),
        confidence: 0.9,
      );
      expect(auto.progress, 0.0);
    });
  });
}
