import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/perf/import_tuning.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/settings/application/developer_settings.dart';

/// Reads, saves and applies [DeveloperSettings].
///
/// "Applies" means copying the effective values into the static switches the
/// pipeline reads ([PageModelRuntime.enabled], [PageModelRuntime.threads],
/// [ImportTuning.workersOverride], [ImportTuning.perfLog]). Statics belong to
/// the main isolate; the worker pool receives them when it starts (see
/// `ScanPipeline.prewarm`), so a change takes effect on the next import.
class DeveloperSettingsStore {
  DeveloperSettingsStore._();

  static const _mode = 'developer_mode';
  static const _ack = 'developer_warning_ack';
  static const _model = 'dev_page_model';
  static const _workers = 'dev_import_workers';
  static const _threads = 'dev_model_threads';
  static const _perf = 'dev_perf_log';
  static const _live = 'dev_live_model';
  static const _native = 'dev_native_codec';
  static const _warp = 'dev_native_warp';

  static DeveloperSettings load(SharedPreferences p) => DeveloperSettings(
    developerMode: p.getBool(_mode) ?? false,
    warningAcknowledged: p.getBool(_ack) ?? false,
    pageModel: p.getBool(_model) ?? DeveloperSettings.defaultPageModel,
    importWorkers: DeveloperSettings.normalizeWorkers(p.getInt(_workers)),
    modelThreads: DeveloperSettings.normalizeThreads(p.getInt(_threads)),
    perfLog: p.getBool(_perf) ?? DeveloperSettings.defaultPerfLog,
    liveModel: p.getBool(_live) ?? DeveloperSettings.defaultLiveModel,
    nativeCodec: p.getBool(_native) ?? DeveloperSettings.defaultNativeCodec,
    nativeWarp: p.getBool(_warp) ?? DeveloperSettings.defaultNativeWarp,
  );

  static Future<void> save(SharedPreferences p, DeveloperSettings s) =>
      Future.wait([
        p.setBool(_mode, s.developerMode),
        p.setBool(_ack, s.warningAcknowledged),
        p.setBool(_model, s.pageModel),
        p.setInt(_workers, s.importWorkers),
        p.setInt(_threads, s.modelThreads),
        p.setBool(_perf, s.perfLog),
        p.setBool(_live, s.liveModel),
        p.setBool(_native, s.nativeCodec),
        p.setBool(_warp, s.nativeWarp),
      ]);

  /// Copies the effective options into the statics the pipeline reads.
  static void apply(DeveloperSettings s) {
    final e = s.effective;
    PageModelRuntime.enabled = e.pageModel;
    PageModelRuntime.threads = e.modelThreads;
    ImportTuning.workersOverride = e.importWorkers;
    ImportTuning.perfLog = e.perfLog;
    PageModelRuntime.liveEnabled = e.liveModel;
    ImportTuning.nativeCodec = e.nativeCodec;
    ImportTuning.nativeWarp = e.nativeWarp;
  }
}

final developerSettingsProvider =
    NotifierProvider<DeveloperSettingsController, DeveloperSettings>(
      DeveloperSettingsController.new,
    );

class DeveloperSettingsController extends Notifier<DeveloperSettings> {
  @override
  DeveloperSettings build() {
    final s = DeveloperSettingsStore.load(ref.watch(sharedPreferencesProvider));
    DeveloperSettingsStore.apply(s);
    return s;
  }

  void _set(DeveloperSettings next) {
    if (next == state) return;
    state = next;
    DeveloperSettingsStore.apply(next);
    DeveloperSettingsStore.save(ref.read(sharedPreferencesProvider), next);
  }

  /// Unlocks developer mode and records that the warning was confirmed.
  void enableAfterWarning() =>
      _set(state.copyWith(developerMode: true, warningAcknowledged: true));

  /// Turns developer mode off and puts every option back to its default.
  void disable() =>
      _set(DeveloperSettings(warningAcknowledged: state.warningAcknowledged));

  void resetOptions() => _set(state.optionsReset);

  void setPageModel(bool v) => _set(state.copyWith(pageModel: v));

  void setImportWorkers(int v) => _set(state.copyWith(importWorkers: v));

  void setModelThreads(int v) => _set(state.copyWith(modelThreads: v));

  void setPerfLog(bool v) => _set(state.copyWith(perfLog: v));

  void setLiveModel(bool v) => _set(state.copyWith(liveModel: v));

  void setNativeCodec(bool v) => _set(state.copyWith(nativeCodec: v));

  void setNativeWarp(bool v) => _set(state.copyWith(nativeWarp: v));
}
