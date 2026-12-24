/// The developer options: switches for the page model, the import workers and
/// the timing log, plus the page model's thread count. Plain Dart (no Flutter),
/// so it is unit tested without a device.
///
/// The options only count while [developerMode] is on: [effective] gives the
/// defaults otherwise.
class DeveloperSettings {
  const DeveloperSettings({
    this.developerMode = false,
    this.warningAcknowledged = false,
    this.pageModel = defaultPageModel,
    this.importWorkers = defaultImportWorkers,
    this.modelThreads = defaultModelThreads,
    this.perfLog = defaultPerfLog,
    this.liveModel = defaultLiveModel,
    this.nativeCodec = defaultNativeCodec,
    this.nativeWarp = defaultNativeWarp,
  });

  // Defaults: what the app does with developer mode off. Set [defaultPerfLog]
  // to false before a public release.

  /// Learned page model on every scan and import. It only decides when the
  /// classical outline is doubtful or disagrees. Without a model file nothing
  /// changes.
  static const bool defaultPageModel = true;

  /// 0 = automatic.
  static const int defaultImportWorkers = 0;

  /// TFLite threads per worker.
  static const int defaultModelThreads = 2;

  /// Timing summary after an import.
  static const bool defaultPerfLog = false;

  /// The learned model also finds the page in the live preview, so the preview
  /// outline comes from the same detector as the final scan.
  static const bool defaultLiveModel = true;

  /// Photos are decoded and encoded by the phone's own codec (Android); the
  /// Dart codec is the fallback and what other platforms use.
  static const bool defaultNativeCodec = true;

  /// The phone keeps the full photo and cuts the page out of it; Dart looks for
  /// the page in a half-size copy.
  static const bool defaultNativeWarp = true;

  static const List<int> workerChoices = [0, 1, 2, 3, 4];
  static const List<int> threadChoices = [1, 2, 4];

  /// The developer options have been unlocked.
  final bool developerMode;

  /// The one-time "these options are for testing" dialog has been confirmed.
  final bool warningAcknowledged;

  final bool pageModel;
  final int importWorkers;
  final int modelThreads;
  final bool perfLog;
  final bool liveModel;
  final bool nativeCodec;
  final bool nativeWarp;

  /// What the app really uses: the stored options with developer mode on, the
  /// defaults with it off.
  DeveloperSettings get effective => developerMode
      ? this
      : DeveloperSettings(warningAcknowledged: warningAcknowledged);

  /// Same unlock state, every option back to its default.
  DeveloperSettings get optionsReset => DeveloperSettings(
    developerMode: developerMode,
    warningAcknowledged: warningAcknowledged,
  );

  static int normalizeWorkers(int? v) =>
      workerChoices.contains(v) ? v! : defaultImportWorkers;

  static int normalizeThreads(int? v) =>
      threadChoices.contains(v) ? v! : defaultModelThreads;

  DeveloperSettings copyWith({
    bool? developerMode,
    bool? warningAcknowledged,
    bool? pageModel,
    int? importWorkers,
    int? modelThreads,
    bool? perfLog,
    bool? liveModel,
    bool? nativeCodec,
    bool? nativeWarp,
  }) => DeveloperSettings(
    developerMode: developerMode ?? this.developerMode,
    warningAcknowledged: warningAcknowledged ?? this.warningAcknowledged,
    pageModel: pageModel ?? this.pageModel,
    importWorkers: normalizeWorkers(importWorkers ?? this.importWorkers),
    modelThreads: normalizeThreads(modelThreads ?? this.modelThreads),
    perfLog: perfLog ?? this.perfLog,
    liveModel: liveModel ?? this.liveModel,
    nativeCodec: nativeCodec ?? this.nativeCodec,
    nativeWarp: nativeWarp ?? this.nativeWarp,
  );

  @override
  bool operator ==(Object other) =>
      other is DeveloperSettings &&
      other.developerMode == developerMode &&
      other.warningAcknowledged == warningAcknowledged &&
      other.pageModel == pageModel &&
      other.importWorkers == importWorkers &&
      other.modelThreads == modelThreads &&
      other.perfLog == perfLog &&
      other.liveModel == liveModel &&
      other.nativeCodec == nativeCodec &&
      other.nativeWarp == nativeWarp;

  @override
  int get hashCode => Object.hash(
    developerMode,
    warningAcknowledged,
    pageModel,
    importWorkers,
    modelThreads,
    perfLog,
    liveModel,
    nativeCodec,
    nativeWarp,
  );
}
