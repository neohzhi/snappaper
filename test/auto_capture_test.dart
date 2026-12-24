import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/auto_capture.dart';

Quad _page([double dx = 0, double dy = 0]) => [
  (x: 0.15 + dx, y: 0.10 + dy),
  (x: 0.85 + dx, y: 0.10 + dy),
  (x: 0.85 + dx, y: 0.85 + dy),
  (x: 0.15 + dx, y: 0.85 + dy),
];

final _t0 = DateTime(2026, 1, 1, 12);
DateTime _at(int ms) => _t0.add(Duration(milliseconds: ms));

/// Feeds a steady page every [step] ms from [from] to [to]; returns the first
/// time it fired (or null).
int? _hold(
  AutoCapture a,
  int from,
  int to, {
  Quad? quad,
  bool holding = false,
  int stable = 6,
  int step = 66,
}) {
  for (var ms = from; ms <= to; ms += step) {
    if (a.update(
      quad: quad ?? _page(),
      holding: holding,
      stable: stable,
      now: _at(ms),
    )) {
      return ms;
    }
  }
  return null;
}

void main() {
  group('AutoCapture', () {
    test('fires once after the page has been steady for the hold time', () {
      final a = AutoCapture();
      final fired = _hold(a, 0, 3000);
      expect(fired, isNotNull);
      expect(fired!, greaterThanOrEqualTo(900));
      expect(fired, lessThan(1100));
    });

    test('progress rises while holding and drops back to 0 after firing', () {
      final a = AutoCapture();
      _hold(a, 0, 500);
      expect(a.progress, greaterThan(0.3));
      expect(a.progress, lessThan(1.0));
      _hold(a, 566, 3000);
      expect(a.progress, 0);
    });

    test('fires once only: holding the same page does not repeat', () {
      final a = AutoCapture();
      var count = 0;
      for (var ms = 0; ms <= 20000; ms += 66) {
        if (a.update(quad: _page(), holding: false, stable: 8, now: _at(ms))) {
          count++;
        }
      }
      expect(count, 1);
    });

    test('moving the page restarts the countdown', () {
      final a = AutoCapture();
      expect(_hold(a, 0, 600), isNull);
      // Jump by more than the drift allowance, then hold again.
      final fired = _hold(a, 666, 3000, quad: _page(0.05, 0.0));
      expect(fired, isNotNull);
      expect(fired!, greaterThanOrEqualTo(666 + 900));
    });

    test('slow drift, never a big jump between frames, still restarts', () {
      final a = AutoCapture();
      var fired = false;
      // 0.0005 per frame: tiny each time, 0.03 after 60 frames.
      for (var i = 0; i < 40; i++) {
        final q = _page(0.0015 * i, 0);
        if (a.update(quad: q, holding: false, stable: 8, now: _at(i * 66))) {
          fired = true;
        }
      }
      expect(fired, isFalse);
    });

    test('does not fire for a small, held, or unstable outline', () {
      final small = <(double, double)>[
        (0.4, 0.4),
        (0.6, 0.4),
        (0.6, 0.6),
        (0.4, 0.6),
      ];
      final q = [for (final p in small) (x: p.$1, y: p.$2)];
      expect(
        _hold(AutoCapture(), 0, 4000, quad: q),
        isNull,
      ); // 4 % of the frame
      expect(_hold(AutoCapture(), 0, 4000, holding: true), isNull);
      expect(_hold(AutoCapture(), 0, 4000, stable: 1), isNull);
      final a = AutoCapture();
      var fired = false;
      for (var ms = 0; ms < 4000; ms += 66) {
        if (a.update(quad: null, holding: false, stable: 0, now: _at(ms))) {
          fired = true;
        }
      }
      expect(fired, isFalse);
    });

    test('forgives one bad frame but not a long gap', () {
      final a = AutoCapture();
      _hold(a, 0, 500);
      // One missing frame (66 ms) keeps the countdown.
      a.update(quad: null, holding: false, stable: 0, now: _at(532));
      final fired = _hold(a, 598, 3000);
      expect(fired, isNotNull);
      expect(fired!, lessThan(1200));

      final b = AutoCapture();
      _hold(b, 0, 500);
      // 800 ms with nothing: countdown restarts.
      for (var ms = 532; ms < 1400; ms += 66) {
        b.update(quad: null, holding: false, stable: 0, now: _at(ms));
      }
      final again = _hold(b, 1400, 4000);
      expect(again, isNotNull);
      expect(again!, greaterThanOrEqualTo(1400 + 900));
    });

    test('a manual capture disarms; the same page does not fire again', () {
      final a = AutoCapture();
      a.captured(_at(0), quad: _page());
      expect(_hold(a, 100, 15000), isNull);
      expect(a.waitingForNextPage, isTrue);
    });

    test('re-arms when the page leaves, then fires for the next page', () {
      final a = AutoCapture();
      a.captured(_at(0), quad: _page());
      // Page out of view for 1.5 s.
      for (var ms = 100; ms <= 1700; ms += 66) {
        a.update(quad: null, holding: false, stable: 0, now: _at(ms));
      }
      expect(a.waitingForNextPage, isFalse);
      final fired = _hold(a, 1766, 6000);
      expect(fired, isNotNull);
    });

    test('re-arms when a clearly different page is put in view', () {
      final a = AutoCapture();
      a.captured(_at(0), quad: _page());
      final fired = _hold(a, 2000, 8000, quad: _page(0.12, 0.0));
      expect(fired, isNotNull);
    });

    test(
      'a brief re-detection gap after a capture does not count as leaving',
      () {
        final a = AutoCapture();
        a.captured(_at(0), quad: _page());
        // Stream restarts: ~0.5 s without an outline, then the same page again.
        for (var ms = 100; ms <= 600; ms += 66) {
          a.update(quad: null, holding: false, stable: 0, now: _at(ms));
        }
        expect(_hold(a, 666, 10000), isNull);
      },
    );

    test('nothing fires inside the cooldown', () {
      final a = AutoCapture(cooldown: const Duration(seconds: 3));
      a.captured(_at(0), quad: null); // no outline at capture: any page is new
      final fired = _hold(a, 100, 6000);
      expect(fired, isNotNull);
      expect(fired!, greaterThanOrEqualTo(3000));
    });

    test('reset arms again and clears progress', () {
      final a = AutoCapture();
      a.captured(_at(0), quad: _page());
      a.reset();
      expect(a.waitingForNextPage, isFalse);
      expect(a.progress, 0);
      expect(_hold(a, 2000, 6000), isNotNull);
    });
  });

  group('AutoCapture confidence gate', () {
    bool fires(double confidence) {
      final auto = AutoCapture();
      for (var i = 0; i <= 60; i++) {
        final fired = auto.update(
          quad: _page(),
          holding: false,
          stable: 6,
          now: _at(50 * i),
          confidence: confidence,
        );
        if (fired) return true;
      }
      return false;
    }

    test(
      'fires for a confident, steady page',
      () => expect(fires(0.9), isTrue),
    );

    test(
      'does not fire while the outline is unclear',
      () => expect(fires(0.2), isFalse),
    );

    test('omitting confidence keeps the old behaviour', () {
      final auto = AutoCapture();
      var fired = false;
      for (var i = 0; i <= 60 && !fired; i++) {
        fired = auto.update(
          quad: _page(),
          holding: false,
          stable: 6,
          now: _at(50 * i),
        );
      }
      expect(fired, isTrue);
    });
  });

  group('AutoCapture adaptive grace', () {
    int? run(AutoCapture auto, int gapMs, {int totalMs = 8000}) {
      for (var t = 0; t <= totalMs; t += gapMs) {
        final fired = auto.update(
          quad: _page(),
          holding: false,
          stable: 5,
          now: _at(t),
          confidence: 0.9,
        );
        if (fired) return t;
      }
      return null;
    }

    test('fires on a slow detector (330 ms between frames)', () {
      final shot = run(AutoCapture(), 330);
      expect(shot, isNotNull);
      expect(shot, lessThan(3500));
    });

    test('fires on a fast detector as before', () {
      final shot = run(AutoCapture(), 66);
      expect(shot, isNotNull);
      expect(shot, lessThan(1500));
    });

    test('the grace window follows the frame spacing, within limits', () {
      final auto = AutoCapture();
      expect(auto.effectiveGrace, const Duration(milliseconds: 300));
      run(auto, 330, totalMs: 1500);
      expect(auto.effectiveGrace.inMilliseconds, inInclusiveRange(701, 1000));

      final fast = AutoCapture();
      run(fast, 50, totalMs: 600);
      expect(fast.effectiveGrace, const Duration(milliseconds: 300));
    });

    test('a real gap still restarts the hold', () {
      final auto = AutoCapture();
      for (var t = 0; t <= 600; t += 66) {
        auto.update(
          quad: _page(),
          holding: false,
          stable: 5,
          now: _at(t),
          confidence: 0.9,
        );
      }
      expect(auto.progress, greaterThan(0));
      // 1.5 s of nothing, then a frame: the hold starts again from zero.
      auto.update(
        quad: _page(),
        holding: false,
        stable: 5,
        now: _at(2200),
        confidence: 0.9,
      );
      expect(auto.progress, 0.0);
    });
  });
}
