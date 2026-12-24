import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';

Future<(ProviderContainer, SharedPreferences)> start([
  Map<String, Object> stored = const {},
]) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return (c, prefs);
}

void main() {
  group('CameraQuality', () {
    test('slower steps 4K -> 1080p and stops at the bottom', () {
      expect(CameraQuality.max.slower, CameraQuality.hd);
      expect(CameraQuality.hd.slower, CameraQuality.standard);
      expect(CameraQuality.standard.slower, isNull);
    });

    test('slowerOf never goes faster than the choice', () {
      expect(
        CameraQuality.slowerOf(CameraQuality.max, null),
        CameraQuality.max,
      );
      expect(
        CameraQuality.slowerOf(CameraQuality.max, CameraQuality.hd),
        CameraQuality.hd,
      );
      expect(
        CameraQuality.slowerOf(CameraQuality.standard, CameraQuality.hd),
        CameraQuality.standard,
      );
    });

    test('parse reads names and rejects anything else', () {
      expect(CameraQuality.parse('hd'), CameraQuality.hd);
      expect(CameraQuality.parse('max'), CameraQuality.max);
      expect(CameraQuality.parse('4k'), isNull);
      expect(CameraQuality.parse(null), isNull);
    });

    test('initial: stored choice, then the old switch, then HD', () {
      expect(CameraQuality.initial(), CameraQuality.hd);
      expect(CameraQuality.initial(legacyHd: true), CameraQuality.max);
      expect(CameraQuality.initial(legacyHd: false), CameraQuality.standard);
      expect(
        CameraQuality.initial(stored: 'standard', legacyHd: true),
        CameraQuality.standard,
      );
      expect(
        CameraQuality.initial(stored: 'junk', legacyHd: true),
        CameraQuality.max,
      );
    });
  });

  group('CameraSettings.effectiveQuality', () {
    test('a cap holds the choice back only while auto-adjust is on', () {
      const capped = CameraSettings(
        quality: CameraQuality.max,
        speedCap: CameraQuality.hd,
      );
      expect(capped.effectiveQuality, CameraQuality.hd);
      expect(
        capped.copyWith(autoQuality: false).effectiveQuality,
        CameraQuality.max,
      );
    });

    test('a cap can never raise the quality above the choice', () {
      const s = CameraSettings(
        quality: CameraQuality.standard,
        speedCap: CameraQuality.hd,
      );
      expect(s.effectiveQuality, CameraQuality.standard);
    });

    test('defaults: HD, auto-adjust on, no cap', () {
      const s = CameraSettings();
      expect(s.quality, CameraQuality.hd);
      expect(s.autoQuality, isTrue);
      expect(s.speedCap, isNull);
      expect(s.effectiveQuality, CameraQuality.hd);
    });
  });

  group('CameraSettingsController', () {
    test('nothing stored: HD', () async {
      final (c, _) = await start();
      expect(c.read(cameraSettingsProvider).quality, CameraQuality.hd);
    });

    test('carries the old HD switch over', () async {
      final (on, _) = await start({'camera_hd_quality': true});
      expect(on.read(cameraSettingsProvider).quality, CameraQuality.max);
      final (off, _) = await start({'camera_hd_quality': false});
      expect(off.read(cameraSettingsProvider).quality, CameraQuality.standard);
    });

    test('a step down is remembered and survives a restart', () async {
      final (c, prefs) = await start();
      c
          .read(cameraSettingsProvider.notifier)
          .capQuality(CameraQuality.standard);
      expect(
        c.read(cameraSettingsProvider).effectiveQuality,
        CameraQuality.standard,
      );
      final again = ProviderContainer(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      );
      addTearDown(again.dispose);
      expect(
        again.read(cameraSettingsProvider).effectiveQuality,
        CameraQuality.standard,
      );
    });

    test(
      'choosing a level again forgets the cap and stores the choice',
      () async {
        final (c, prefs) = await start();
        final n = c.read(cameraSettingsProvider.notifier);
        n.capQuality(CameraQuality.standard);
        n.setQuality(CameraQuality.hd); // same level, but the cap must go
        final s = c.read(cameraSettingsProvider);
        expect(s.speedCap, isNull);
        expect(s.effectiveQuality, CameraQuality.hd);
        expect(prefs.getString('camera_quality'), 'hd');
        expect(prefs.containsKey('camera_quality_cap'), isFalse);
      },
    );

    test('toggling auto-adjust clears an old verdict either way', () async {
      final (c, prefs) = await start();
      final n = c.read(cameraSettingsProvider.notifier);
      n.capQuality(CameraQuality.standard);
      n.setAutoQuality(false);
      expect(c.read(cameraSettingsProvider).speedCap, isNull);
      expect(prefs.containsKey('camera_quality_cap'), isFalse);
      n.capQuality(CameraQuality.standard); // ignored in effect: auto is off
      expect(c.read(cameraSettingsProvider).effectiveQuality, CameraQuality.hd);
      n.setAutoQuality(true);
      expect(c.read(cameraSettingsProvider).speedCap, isNull);
      expect(c.read(cameraSettingsProvider).effectiveQuality, CameraQuality.hd);
    });
  });
}
