import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/scan/data/camera_speed_guard.dart';

void main() {
  final t0 = DateTime(2026, 12, 1, 12);
  DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

  /// Feeds one frame every [stepMs] from [fromMs] to [toMs]; returns the time
  /// of the frame that tripped the guard, or null.
  int? feed(CameraSpeedGuard g, int stepMs, int toMs, {int fromMs = 0}) {
    for (var t = fromMs; t <= toMs; t += stepMs) {
      g.frame(at(t));
      if (g.tripped) return t;
    }
    return null;
  }

  group('frame arrival', () {
    test('a camera delivering 30 fps never trips', () {
      expect(feed(CameraSpeedGuard(), 33, 20000), isNull);
    });

    test('5 fps trips after the warm-up and two slow windows', () {
      final g = CameraSpeedGuard();
      expect(feed(g, 200, 12000), 5600);
      expect(g.tripped, isTrue);
    });

    test('a slow start inside the warm-up is ignored', () {
      final g = CameraSpeedGuard();
      expect(feed(g, 400, 1400), isNull);
      expect(g.tripped, isFalse);
    });

    test('one slow window followed by a fast one does not trip', () {
      final g = CameraSpeedGuard();
      expect(feed(g, 200, 3600), isNull); // one slow window (5 fps)
      expect(feed(g, 33, 12000, fromMs: 3633), isNull); // then recovered
      expect(g.tripped, isFalse);
    });

    test('stays tripped until reset, then starts fresh', () {
      final g = CameraSpeedGuard();
      feed(g, 200, 12000);
      expect(g.tripped, isTrue);
      g.reset();
      expect(g.tripped, isFalse);
      expect(feed(g, 33, 20000), isNull);
    });
  });

  group('detection time', () {
    test('slow full detections trip after the first four are skipped', () {
      final g = CameraSpeedGuard()..frame(at(0));
      for (var i = 1; i <= 11; i++) {
        g.detection(400, verified: false);
        expect(g.tripped, isFalse, reason: 'call $i');
      }
      g.detection(400, verified: false); // the 8th one that counts
      expect(g.tripped, isTrue);
    });

    test('fast detections never trip', () {
      final g = CameraSpeedGuard()..frame(at(0));
      for (var i = 0; i < 100; i++) {
        g.detection(80, verified: false);
      }
      expect(g.tripped, isFalse);
    });

    test('verified (cheap) detections say nothing about the phone', () {
      final g = CameraSpeedGuard()..frame(at(0));
      for (var i = 0; i < 100; i++) {
        g.detection(2000, verified: true);
      }
      expect(g.tripped, isFalse);
    });

    test('detections before the camera has started are ignored', () {
      final g = CameraSpeedGuard();
      for (var i = 0; i < 100; i++) {
        g.detection(2000, verified: false);
      }
      expect(g.tripped, isFalse);
    });
  });
}
