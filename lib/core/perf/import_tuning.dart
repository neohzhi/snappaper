import 'dart:io' show Platform;

/// Knobs of the import / scan pipeline that are worth measuring on a device.
///
/// They are set from Settings -> Developer options (see
/// `DeveloperSettingsStore.apply`); nothing is read at build time any more.
/// The values live in the main isolate, which is the only place that reads
/// them.
class ImportTuning {
  ImportTuning._();

  /// Photos processed at the same time, chosen in the developer options; 0 =
  /// automatic ([autoWorkers]).
  static int workersOverride = 0;

  /// Workers when the choice is "Auto": 3 on phones with 8 or more cores, 2
  /// otherwise.
  static int get autoWorkers => Platform.numberOfProcessors >= 8 ? 3 : 2;

  /// Photos processed at the same time (and long-lived worker isolates). Each
  /// worker holds one decoded 12 MP photo and its copies (roughly 150 MB), so
  /// more is faster only while the phone has the cores and memory for it.
  static int get workers => workersOverride > 0 ? workersOverride : autoWorkers;

  /// Shows a timing summary after a gallery import (decode / detect / warp /
  /// encode ... per page). Developer option; the default is
  /// `DeveloperSettings.defaultPerfLog`.
  static bool perfLog = true;

  /// Decode and encode photos with the phone's own codec (Android) instead of
  /// the pure-Dart one. Developer option; the default is
  /// `DeveloperSettings.defaultNativeCodec`. Read in the main isolate and
  /// handed to the workers with each job.
  static bool nativeCodec = true;

  /// The phone keeps the full photo and cuts the page out of it, while Dart
  /// looks for the page in a half-size copy (see `ScanPipeline._runNative`).
  /// Needs [nativeCodec]. Developer option; the default is
  /// `DeveloperSettings.defaultNativeWarp`.
  static bool nativeWarp = true;
}
