import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';

Future<ProviderContainer> _start([
  Map<String, Object> stored = const {},
]) async {
  SharedPreferences.setMockInitialValues(stored);
  final prefs = await SharedPreferences.getInstance();
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  test('a new install runs at HD (4K)', () async {
    final c = await _start();
    final s = c.read(cameraSettingsProvider);
    expect(s.quality, CameraQuality.hd);
    expect(s.effectiveQuality, CameraQuality.hd);
  });

  test('an earlier "HD quality" switch carries over', () async {
    final on = await _start({'camera_hd_quality': true});
    expect(on.read(cameraSettingsProvider).quality, CameraQuality.max);
    final off = await _start({'camera_hd_quality': false});
    expect(off.read(cameraSettingsProvider).quality, CameraQuality.standard);
  });

  test('a speed cap holds the camera back but not the choice', () async {
    final c = await _start({'camera_quality': 'max'});
    c.read(cameraSettingsProvider.notifier).capQuality(CameraQuality.hd);
    final s = c.read(cameraSettingsProvider);
    expect(s.quality, CameraQuality.max);
    expect(s.effectiveQuality, CameraQuality.hd);
  });

  test('auto-adjust is on by default and can be switched off', () async {
    final c = await _start();
    expect(c.read(cameraSettingsProvider).autoQuality, isTrue);
    c.read(cameraSettingsProvider.notifier).setAutoQuality(false);
    expect(c.read(cameraSettingsProvider).autoQuality, isFalse);
    expect(
      c.read(sharedPreferencesProvider).getBool('camera_auto_quality'),
      isFalse,
    );
  });

  test('with auto-adjust off the camera ignores a speed cap', () async {
    final c = await _start({
      'camera_quality': 'max',
      'camera_quality_cap': 'standard',
    });
    expect(
      c.read(cameraSettingsProvider).effectiveQuality,
      CameraQuality.standard,
    );
    c.read(cameraSettingsProvider.notifier).setAutoQuality(false);
    final s = c.read(cameraSettingsProvider);
    expect(s.effectiveQuality, CameraQuality.max);
    expect(s.speedCap, isNull);
  });

  test('switching auto-adjust back on starts without an old cap', () async {
    final c = await _start({'camera_auto_quality': false});
    c.read(cameraSettingsProvider.notifier).setAutoQuality(true);
    expect(c.read(cameraSettingsProvider).speedCap, isNull);
  });

  test('the cap is remembered between launches', () async {
    final c = await _start();
    c.read(cameraSettingsProvider.notifier).capQuality(CameraQuality.standard);
    final prefs = c.read(sharedPreferencesProvider);
    final again = ProviderContainer(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
    );
    addTearDown(again.dispose);
    expect(
      again.read(cameraSettingsProvider).effectiveQuality,
      CameraQuality.standard,
    );
  });

  test('choosing a level, even the same one, clears the cap', () async {
    final c = await _start();
    final n = c.read(cameraSettingsProvider.notifier);
    n.capQuality(CameraQuality.standard);
    n.setQuality(CameraQuality.hd);
    final s = c.read(cameraSettingsProvider);
    expect(s.speedCap, isNull);
    expect(s.effectiveQuality, CameraQuality.hd);
    expect(
      c.read(sharedPreferencesProvider).getString('camera_quality_cap'),
      isNull,
    );
  });
}
