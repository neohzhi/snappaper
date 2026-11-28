import 'package:snappaper/core/providers/service_providers.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Light, dark, or follow the phone. Remembered between launches.
final themeModeProvider = NotifierProvider<ThemeModeController, ThemeMode>(
  ThemeModeController.new,
);

class ThemeModeController extends Notifier<ThemeMode> {
  static const _key = 'theme_mode';

  @override
  ThemeMode build() {
    final name = ref.read(sharedPreferencesProvider).getString(_key);
    return ThemeMode.values.firstWhere(
      (m) => m.name == name,
      orElse: () => ThemeMode.system,
    );
  }

  void select(ThemeMode mode) {
    if (mode == state) return;
    state = mode;
    ref.read(sharedPreferencesProvider).setString(_key, mode.name);
  }
}

/// What the camera screen does by default. The camera's own quick toggles
/// (the "Auto" pill and "Sharper quality") change the same values.
@immutable
class CameraSettings {
  const CameraSettings({this.autoCapture = true, this.hdQuality = false});

  /// Take the photo by itself once the page has been held steady.
  final bool autoCapture;

  /// Use the camera's maximum resolution (sharper scans, slower live outline)
  /// instead of 1080p.
  final bool hdQuality;

  CameraSettings copyWith({bool? autoCapture, bool? hdQuality}) =>
      CameraSettings(
        autoCapture: autoCapture ?? this.autoCapture,
        hdQuality: hdQuality ?? this.hdQuality,
      );

  @override
  bool operator ==(Object other) =>
      other is CameraSettings &&
      other.autoCapture == autoCapture &&
      other.hdQuality == hdQuality;

  @override
  int get hashCode => Object.hash(autoCapture, hdQuality);
}

final cameraSettingsProvider =
    NotifierProvider<CameraSettingsController, CameraSettings>(
      CameraSettingsController.new,
    );

class CameraSettingsController extends Notifier<CameraSettings> {
  // Same key the camera screen has always used, so nobody loses their choice.
  static const _autoKey = 'camera_auto_capture';
  static const _hdKey = 'camera_hd_quality';

  @override
  CameraSettings build() {
    final prefs = ref.read(sharedPreferencesProvider);
    return CameraSettings(
      autoCapture: prefs.getBool(_autoKey) ?? true,
      hdQuality: prefs.getBool(_hdKey) ?? false,
    );
  }

  void setAutoCapture(bool value) {
    if (value == state.autoCapture) return;
    state = state.copyWith(autoCapture: value);
    ref.read(sharedPreferencesProvider).setBool(_autoKey, value);
  }

  void setHdQuality(bool value) {
    if (value == state.hdQuality) return;
    state = state.copyWith(hdQuality: value);
    ref.read(sharedPreferencesProvider).setBool(_hdKey, value);
  }
}
