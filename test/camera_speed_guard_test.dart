import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/scan/data/camera_speed_guard.dart';

final _t0 = DateTime(2026, 12, 1, 12);
DateTime _at(int ms) => _t0.add(Duration(milliseconds: ms));

/// Feeds frames every [gapMs] from [from] to [to] (ms).
void _frames(CameraSpeedGuard g, int from, int to, int gapMs) {
  for (var t = from; t <= to; t += gapMs) {
    g.frame(_at(t));
  }
}

void main() {
  group('CameraSpeedGuard frames', () {
    test('a smooth 30 fps camera never trips', () {
      final g = CameraSpeedGuard();
      _frames(g, 0, 20000, 33);
      expect(g.tripped, isFalse);
    });

    test('a camera stuck at about 5 fps trips after two slow windows', () {
      final g = CameraSpeedGuard();
      _frames(g, 0, 3400, 200); // warm-up (1.5 s) + first window: not yet
      expect(g.tripped, isFalse);
      _frames(g, 3600, 8000, 200);
      expect(g.tripped, isTrue);
    });

    test('one slow window followed by a fast one does not trip', () {
      final g = CameraSpeedGuard();
      _frames(g, 0, 3600, 200); // slow through the first window
      _frames(g, 3800, 20000, 33); // then fine
      expect(g.tripped, isFalse);
    });

    test('nothing counts during warm-up', () {
      final g = CameraSpeedGuard();
      _frames(g, 0, 1400, 700);
      expect(g.tripped, isFalse);
    });

    test('reset clears a trip and starts the warm-up again', () {
      final g = CameraSpeedGuard();
      _frames(g, 0, 9000, 200);
      expect(g.tripped, isTrue);
      g.reset();
      expect(g.tripped, isFalse);
      _frames(g, 20000, 21000, 700); // new warm-up: slow frames ignored
      expect(g.tripped, isFalse);
    });
  });

  group('CameraSpeedGuard detections', () {
    CameraSpeedGuard started() => CameraSpeedGuard()..frame(_at(0));

    test('slow full detections trip after enough samples', () {
      final g = started();
      for (var i = 0; i < 11; i++) {
        g.detection(450, verified: false);
      }
      expect(g.tripped, isFalse);
      g.detection(450, verified: false);
      expect(g.tripped, isTrue);
    });

    test('fast full detections never trip', () {
      final g = started();
      for (var i = 0; i < 100; i++) {
        g.detection(90, verified: false);
      }
      expect(g.tripped, isFalse);
    });

    test('verified frames say nothing about the phone', () {
      final g = started();
      for (var i = 0; i < 100; i++) {
        g.detection(900, verified: true);
      }
      expect(g.tripped, isFalse);
    });

    test('the worker start-up spike is ignored', () {
      final g = started();
      for (var i = 0; i < 4; i++) {
        g.detection(1200, verified: false);
      }
      for (var i = 0; i < 40; i++) {
        g.detection(90, verified: false);
      }
      expect(g.tripped, isFalse);
    });
  });
}
