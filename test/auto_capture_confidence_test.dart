import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/auto_capture.dart';

void main() {
  final q = [
    (x: 0.10, y: 0.10),
    (x: 0.90, y: 0.10),
    (x: 0.90, y: 0.90),
    (x: 0.10, y: 0.90),
  ];

  bool fires(double confidence) {
    final auto = AutoCapture();
    final t0 = DateTime(2026, 10, 31, 12);
    for (var i = 0; i <= 60; i++) {
      final fired = auto.update(
        quad: q,
        holding: false,
        stable: 6,
        now: t0.add(Duration(milliseconds: 50 * i)),
        confidence: confidence,
      );
      if (fired) return true;
    }
    return false;
  }

  group('AutoCapture confidence gate', () {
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
      final t0 = DateTime(2026, 10, 31, 12);
      var fired = false;
      for (var i = 0; i <= 60 && !fired; i++) {
        fired = auto.update(
          quad: q,
          holding: false,
          stable: 6,
          now: t0.add(Duration(milliseconds: 50 * i)),
        );
      }
      expect(fired, isTrue);
    });
  });
}
