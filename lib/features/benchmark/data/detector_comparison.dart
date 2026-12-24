import 'package:snappaper/features/benchmark/data/benchmark_store.dart';

/// How much two detectors' results must differ, as a share of the image
/// diagonal, before a photo counts as better or worse. 0.1 % is about 5 px on a
/// 3000 x 4000 photo: below that it is measurement noise.
const double kComparisonNoise = 0.001;

/// What a step that is applied to a detector's outline ("before" → "after",
/// for example snapping to the page edges) did on every labelled photo where
/// both found a page.
class DetectorComparison {
  const DetectorComparison({
    required this.beforeId,
    required this.afterId,
    required this.compared,
    required this.helped,
    required this.worse,
    required this.same,
    required this.passedBefore,
    required this.passedAfter,
    required this.rescued,
    required this.lost,
    required this.meanBefore,
    required this.meanAfter,
    required this.worst,
    required this.best,
  });

  final String beforeId, afterId;

  /// Labelled photos where both detectors returned a page.
  final int compared;
  final int helped, worse, same;

  /// Photos within `DetectorOutcome.passError`, before and after.
  final int passedBefore, passedAfter;

  /// Bad before, good after / good before, bad after.
  final int rescued, lost;

  /// Mean corner error (share of the diagonal) over the compared photos.
  final double? meanBefore, meanAfter;

  /// The photos it hurt / helped most: photo number (as on the screen) and the
  /// change in error (after minus before; positive is worse).
  final List<({int number, double change})> worst, best;

  /// The change of the mean error (after minus before).
  double? get meanChange =>
      meanBefore == null || meanAfter == null ? null : meanAfter! - meanBefore!;

  /// One line: did the step help?
  String get verdict {
    final change = meanChange;
    if (compared == 0 || change == null) return 'Nothing to compare yet';
    if (change < -0.0005 && lost <= rescued) return 'It helps';
    if (change > 0.0005 || lost > rescued) return 'It makes things worse';
    return 'It makes little difference';
  }

  /// Compares [beforeId] with [afterId] over the labelled, non-card photos of
  /// [cases] that have a result for both. Null when none has.
  static DetectorComparison? compare(
    List<BenchmarkCase> cases,
    Map<BenchmarkCase, Map<String, DetectorOutcome>> outcomes,
    String beforeId,
    String afterId, {
    int listLength = 5,
  }) {
    final deltas = <({int number, double change})>[];
    var helped = 0, worse = 0, same = 0;
    var passedBefore = 0, passedAfter = 0, rescued = 0, lost = 0;
    var sumBefore = 0.0, sumAfter = 0.0;
    for (var i = 0; i < cases.length; i++) {
      final c = cases[i];
      if (c.truth == null || c.isCard) continue;
      final b = outcomes[c]?[beforeId];
      final a = outcomes[c]?[afterId];
      if (b?.error == null || a?.error == null) continue;
      final change = a!.error! - b!.error!;
      deltas.add((number: i + 1, change: change));
      sumBefore += b.error!;
      sumAfter += a.error!;
      if (change < -kComparisonNoise) {
        helped++;
      } else if (change > kComparisonNoise) {
        worse++;
      } else {
        same++;
      }
      if (b.pass) passedBefore++;
      if (a.pass) passedAfter++;
      if (!b.pass && a.pass) rescued++;
      if (b.pass && !a.pass) lost++;
    }
    if (deltas.isEmpty) return null;
    final byChange = [...deltas]..sort((x, y) => y.change.compareTo(x.change));
    return DetectorComparison(
      beforeId: beforeId,
      afterId: afterId,
      compared: deltas.length,
      helped: helped,
      worse: worse,
      same: same,
      passedBefore: passedBefore,
      passedAfter: passedAfter,
      rescued: rescued,
      lost: lost,
      meanBefore: sumBefore / deltas.length,
      meanAfter: sumAfter / deltas.length,
      worst: [
        for (final d in byChange.take(listLength))
          if (d.change > kComparisonNoise) d,
      ],
      best: [
        for (final d in byChange.reversed.take(listLength))
          if (d.change < -kComparisonNoise) d,
      ],
    );
  }
}
