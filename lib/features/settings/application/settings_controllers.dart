import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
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
    final name = ref.watch(sharedPreferencesProvider).getString(_key);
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

/// What the camera screen does by default. The camera's own quick options
/// (the "Auto" pill and the quality entries) change the same values.
@immutable
class CameraSettings {
  const CameraSettings({
    this.autoCapture = true,
    this.quality = CameraQuality.hd,
    this.autoQuality = true,
    this.speedCap,
  });

  /// Take the photo by itself once the page has been held steady.
  final bool autoCapture;

  /// The level the person chose (default: HD / 4K).
  final CameraQuality quality;

  /// Let the app lower the quality by itself when this phone cannot keep up.
  /// Off: the camera always runs at [quality].
  final bool autoQuality;

  /// Set when the camera screen found this phone too slow at [quality] and
  /// stepped down. Never faster than the choice; cleared by choosing again.
  final CameraQuality? speedCap;

  /// What the camera actually runs at: the choice, held back by the cap while
  /// [autoQuality] is on.
  CameraQuality get effectiveQuality =>
      autoQuality ? CameraQuality.slowerOf(quality, speedCap) : quality;

  CameraSettings copyWith({
    bool? autoCapture,
    CameraQuality? quality,
    bool? autoQuality,
    CameraQuality? speedCap,
    bool clearSpeedCap = false,
  }) => CameraSettings(
    autoCapture: autoCapture ?? this.autoCapture,
    quality: quality ?? this.quality,
    autoQuality: autoQuality ?? this.autoQuality,
    speedCap: clearSpeedCap ? null : (speedCap ?? this.speedCap),
  );

  @override
  bool operator ==(Object other) =>
      other is CameraSettings &&
      other.autoCapture == autoCapture &&
      other.quality == quality &&
      other.autoQuality == autoQuality &&
      other.speedCap == speedCap;

  @override
  int get hashCode => Object.hash(autoCapture, quality, autoQuality, speedCap);
}

final cameraSettingsProvider =
    NotifierProvider<CameraSettingsController, CameraSettings>(
      CameraSettingsController.new,
    );

class CameraSettingsController extends Notifier<CameraSettings> {
  // Same key the camera screen has always used, so nobody loses their choice.
  static const _autoKey = 'camera_auto_capture';
  // The old on/off "HD quality" switch (1080p / camera maximum). Only read, to
  // carry an earlier choice over to [_qualityKey].
  static const _legacyHdKey = 'camera_hd_quality';
  static const _qualityKey = 'camera_quality';
  static const _capKey = 'camera_quality_cap';
  static const _autoQualityKey = 'camera_auto_quality';

  @override
  CameraSettings build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return CameraSettings(
      autoCapture: prefs.getBool(_autoKey) ?? true,
      quality: CameraQuality.initial(
        stored: prefs.getString(_qualityKey),
        legacyHd: prefs.getBool(_legacyHdKey),
      ),
      autoQuality: prefs.getBool(_autoQualityKey) ?? true,
      speedCap: CameraQuality.parse(prefs.getString(_capKey)),
    );
  }

  void setAutoCapture(bool value) {
    if (value == state.autoCapture) return;
    state = state.copyWith(autoCapture: value);
    ref.read(sharedPreferencesProvider).setBool(_autoKey, value);
  }

  /// The person picked a level: it is used as chosen, and a speed cap from an
  /// earlier step down is forgotten.
  void setQuality(CameraQuality value) {
    if (value == state.quality && state.speedCap == null) return;
    state = state.copyWith(quality: value, clearSpeedCap: true);
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setString(_qualityKey, value.name);
    prefs.remove(_capKey);
  }

  /// The Settings switch for stepping down by itself. Switching it off drops
  /// an earlier step down, and switching it on starts fresh, so an old verdict
  /// never comes back by surprise.
  void setAutoQuality(bool value) {
    if (value == state.autoQuality) return;
    state = state.copyWith(autoQuality: value, clearSpeedCap: true);
    final prefs = ref.read(sharedPreferencesProvider);
    prefs.setBool(_autoQualityKey, value);
    prefs.remove(_capKey);
  }

  /// The camera screen found the phone too slow and runs at [value] instead.
  void capQuality(CameraQuality value) {
    if (value == state.speedCap) return;
    state = state.copyWith(speedCap: value);
    ref.read(sharedPreferencesProvider).setString(_capKey, value.name);
  }
}
