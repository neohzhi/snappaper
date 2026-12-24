import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';

class ModelSpeedResult {
  const ModelSpeedResult({
    required this.loadMs,
    required this.medianMs,
    required this.minMs,
    required this.maxMs,
    required this.threads,
    required this.runs,
  });

  /// Time to open the model file in a fresh isolate.
  final double loadMs;

  /// Steady-state cost of one call (photo -> mask -> outline), model already
  /// loaded: the number that decides whether the model can run in the live
  /// preview.
  final double medianMs;
  final double minMs, maxMs;
  final int threads, runs;

  String get summary =>
      'Model load ${loadMs.round()} ms. One call: median ${medianMs.toStringAsFixed(1)} ms '
      '(min ${minMs.toStringAsFixed(1)}, max ${maxMs.toStringAsFixed(1)}), $threads thread${threads == 1 ? '' : 's'}, '
      '$runs runs. Photo-to-mask only; the live preview would add the colour conversion of the frame.';
}

/// Times the page model on this phone, in a worker isolate like the real
/// scans (Developer options -> Measure model speed).
class ModelSpeedTest {
  ModelSpeedTest._();

  static const int warmUpRuns = 3;
  static const int measuredRuns = 20;

  /// Null when there is no model file or it cannot be opened.
  static Future<ModelSpeedResult?> run() async {
    final r = await PageModelRuntime.inIsolate(_work);
    if (r.length < 6) return null;
    return ModelSpeedResult(
      loadMs: r[0],
      medianMs: r[1],
      minMs: r[2],
      maxMs: r[3],
      threads: r[4].round(),
      runs: r[5].round(),
    );
  }

  // Top level of the isolate: captures nothing.
  static List<double> _work() {
    final sw = Stopwatch()..start();
    if (!PageModelRuntime.warmUp()) return const [];
    final load = sw.elapsedMicroseconds / 1000;

    // A dark "table" with a light "page": the mask has a real blob to turn into
    // corners, like a scan.
    final im = img.Image(width: 640, height: 480);
    img.fill(im, color: img.ColorRgb8(60, 50, 40));
    img.fillRect(
      im,
      x1: 120,
      y1: 60,
      x2: 520,
      y2: 420,
      color: img.ColorRgb8(235, 235, 230),
    );

    for (var i = 0; i < warmUpRuns; i++) {
      PageModelRuntime.detectFlat(im);
    }
    final times = <double>[];
    for (var i = 0; i < measuredRuns; i++) {
      sw
        ..reset()
        ..start();
      PageModelRuntime.detectFlat(im);
      times.add(sw.elapsedMicroseconds / 1000);
    }
    times.sort();
    return [
      load,
      times[times.length ~/ 2],
      times.first,
      times.last,
      PageModelRuntime.threads.toDouble(),
      measuredRuns.toDouble(),
    ];
  }
}
