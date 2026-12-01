import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';

void main() {
  group('CameraQuality.initial', () {
    test('a new install gets HD (4K)', () {
      expect(CameraQuality.initial(), CameraQuality.hd);
    });

    test('the old switch carries over: on was the maximum, off was 1080p', () {
      expect(CameraQuality.initial(legacyHd: true), CameraQuality.max);
      expect(CameraQuality.initial(legacyHd: false), CameraQuality.standard);
    });

    test('the new setting wins over the old switch', () {
      expect(
        CameraQuality.initial(stored: 'standard', legacyHd: true),
        CameraQuality.standard,
      );
    });

    test('an unknown stored name falls back like no value', () {
      expect(CameraQuality.initial(stored: 'ultra'), CameraQuality.hd);
      expect(
        CameraQuality.initial(stored: 'ultra', legacyHd: true),
        CameraQuality.max,
      );
    });
  });

  group('steps', () {
    test('slower goes max -> hd -> standard -> nothing', () {
      expect(CameraQuality.max.slower, CameraQuality.hd);
      expect(CameraQuality.hd.slower, CameraQuality.standard);
      expect(CameraQuality.standard.slower, isNull);
    });

    test('slowerOf never goes above the choice', () {
      expect(CameraQuality.slowerOf(CameraQuality.max, null), CameraQuality.max);
      expect(
        CameraQuality.slowerOf(CameraQuality.max, CameraQuality.hd),
        CameraQuality.hd,
      );
      expect(
        CameraQuality.slowerOf(CameraQuality.standard, CameraQuality.hd),
        CameraQuality.standard,
      );
    });
  });
}
