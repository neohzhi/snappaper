import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:snappaper/features/benchmark/data/benchmark_store.dart';

/// Owns the benchmark run, so it is not tied to the benchmark screen: leave the
/// screen (or use other parts of the app) and the run keeps going; come back
/// and the screen shows the live progress. One instance for the whole app.
///
/// This keeps the run alive while the APP is alive. If the system pauses or
/// ends the app (it was sent to the background for long, the phone slept), the
/// run stops; results are saved every 20 photos, so the next Run continues
/// where it stopped.
class BenchmarkRunner extends ChangeNotifier {
  BenchmarkRunner._();

  static final BenchmarkRunner instance = BenchmarkRunner._();

  BenchmarkStore? store;

  /// Results of the last run (and the saved ones, loaded when the store opens).
  final Map<BenchmarkCase, Map<String, DetectorOutcome>> outcomes = {};

  bool running = false;
  String? progress;
  double? progressValue;

  /// One photo at a time gives clean per-detector milliseconds; the default
  /// runs a few photos at once, several times faster, with indicative times.
  bool accurateTiming = false;

  bool _cancel = false;
  Future<BenchmarkStore>? _opening;

  /// Opens the store once and shows the saved results straight away (no need
  /// to press Run to see the last numbers).
  Future<BenchmarkStore> ensureOpen() =>
      _opening ??= BenchmarkStore.open().then((s) {
        store = s;
        for (final c in s.cases) {
          if (c.truth == null) continue;
          final o = s.cachedOutcome(c);
          if (o != null) outcomes[c] = o;
        }
        notifyListeners();
        return s;
      });

  void setAccurateTiming(bool v) {
    accurateTiming = v;
    notifyListeners();
  }

  /// Fast mode (1600 px copies) or the original photos; see [BenchmarkStore.fast].
  bool get fast => store?.fast ?? true;

  /// Switches the mode and shows the saved results of that mode.
  Future<void> setFast(bool v) async {
    if (running) return;
    final s = await ensureOpen();
    s.fast = v;
    outcomes.clear();
    for (final c in s.cases) {
      if (c.truth == null) continue;
      final o = s.cachedOutcome(c);
      if (o != null) outcomes[c] = o;
    }
    notifyListeners();
  }

  /// Removes the first [count] photos (all of them with `count >= cases`);
  /// null while a run is going.
  Future<int?> removeFirst(int count) async {
    if (running) return null;
    final s = await ensureOpen();
    final n = await s.removeFirst(count);
    outcomes.removeWhere((c, _) => !s.cases.contains(c));
    notifyListeners();
    return n;
  }

  void stop() {
    _cancel = true;
    notifyListeners();
  }

  /// Runs every labelled photo; null when a run is already going. Returns how
  /// many results were reused from the saved ones.
  Future<int?> start({bool force = false}) async {
    if (running) return null;
    final s = await ensureOpen();
    final todo = [
      for (final c in s.cases)
        if (c.truth != null) c,
    ];
    running = true;
    _cancel = false;
    progress = '0 / ${todo.length}';
    progressValue = 0;
    outcomes.clear();
    notifyListeners();
    var reused = 0;
    try {
      reused = await s.runAll(
        todo,
        // Fast mode: small pictures, up to 3 at once. Full size: ~400 MB a photo, so
        // at most 2 (3 at once, each with its own model, is what filled the memory).
        concurrency: accurateTiming
            ? 1
            : (s.fast
                  ? math.max(1, math.min(3, Platform.numberOfProcessors ~/ 2))
                  : 2),
        useCache: !force,
        cancelled: () => _cancel,
        onResult: (c, out, done) {
          // Keep the result only when the photo's corners are still the ones it
          // was scored with (you may fix a label while the run goes on).
          if (identical(s.cachedOutcome(c), out)) outcomes[c] = out;
          progress = '$done / ${todo.length}';
          progressValue = todo.isEmpty ? null : done / todo.length;
          notifyListeners();
        },
      );
    } finally {
      running = false;
      progress = null;
      progressValue = null;
      notifyListeners();
    }
    return reused;
  }
}
