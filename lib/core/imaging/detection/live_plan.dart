import 'dart:typed_data';

import 'package:snappaper/core/imaging/detection/live_step.dart';
import 'package:snappaper/core/imaging/detection/quad_evidence.dart';
import 'package:snappaper/core/imaging/processing/local_contrast.dart';
import 'package:snappaper/core/imaging/processing/luma_resize.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

/// Live detection that uses the SAME recipes as the photo path, one per frame.
///
/// The photo path (`detectUprightFused`) runs several passes on one still and
/// fuses them. The live loop cannot afford that per frame (~270 ms per pass on a
/// phone), but consecutive frames show the same page, so the passes are spread
/// over time ("anytime" detection): every full detection runs the next recipe,
/// every candidate found is re-scored on the newest frame (one [QuadEvidence]
/// call, ~12 ms) and the best one is returned. A recipe that already gives a
/// trusted outline is simply repeated, so easy pages cost what they did before.
///
/// Recipes (luma only: the camera preview has no colour plane):
///  0. plain, the whole 640 px plane, 18 lines
///  1. sparse: 384 px, 12 lines (busy pages: only the strongest lines remain)
///  2. contrast: 512 px, CLAHE, 12 lines (white paper on a white wall)
/// Cards use recipe 0 only (their detector is a different one).
class LivePlan {
  LivePlan({this.isCard = false, this.expectedAspect});

  final bool isCard;
  final double? expectedAspect;

  /// Confidence from which an outline is trusted: the plan then keeps using the
  /// recipe that found it instead of rotating on.
  static const double trusted = 0.75;

  /// Detections a candidate stays in the pool. After that the recipe that made it
  /// must find it again.
  static const int maxAge = 3;

  static const int recipes = 3;

  int _next = 0;
  int _clock = 0;
  final List<_Cand> _pool = [];

  /// Recipe that the next full detection will run (0..recipes-1); for tests.
  int get nextRecipe => _next;

  void reset() {
    _next = 0;
    _pool.clear();
  }

  LiveStepResult step(Uint8List luma, int w, int h, {List<double>? previous}) {
    if (previous != null && previous.length == 8) {
      final ev = QuadEvidence.measure(luma, w, h, previous);
      if (ev != null && ev.confidence >= LiveStep.verifyMin) {
        return LiveStepResult(previous, ev.confidence, verified: true);
      }
    }
    final recipe = isCard ? 0 : _next;
    _clock++;
    final found = _detect(luma, w, h, recipe);
    if (found != null) _pool.add(found);

    // Re-score what is in the pool on this frame; contrast candidates keep the
    // confidence measured on their own enhanced plane.
    _pool.removeWhere((c) => _clock - c.born > maxAge);
    for (final c in _pool) {
      if (!c.onOriginal) continue;
      c.conf = QuadEvidence.measure(luma, w, h, c.flat)?.confidence ?? 0.0;
    }
    _pool.removeWhere((c) => c.onOriginal && c.conf <= 0.0);

    _Cand? best;
    for (final c in _pool) {
      // Ties go to the newer candidate (it was found on a newer frame).
      if (best == null || c.conf >= best.conf) best = c;
    }
    if (!isCard) {
      _next = best != null && best.conf >= trusted
          ? best.recipe
          : (_next + 1) % recipes;
    }
    return LiveStepResult(best?.flat, best?.conf);
  }

  _Cand? _detect(Uint8List luma, int w, int h, int recipe) {
    switch (recipe) {
      case 0:
        final q = PerspectiveCrop.detectFromLuma(
          luma,
          w,
          h,
          isLive: true,
          isCard: isCard,
          expectedAspect: expectedAspect,
        );
        return _make(
          q,
          QuadEvidence.measure(luma, w, h, _flat(q))?.confidence,
          recipe,
          true,
        );
      case 1:
        final s = LumaResize.toWidth(luma, w, h, 384);
        final q = PerspectiveCrop.detectFromLuma(
          s.bytes,
          s.width,
          s.height,
          expand: false,
          maxLines: 12,
        );
        return _make(
          q,
          QuadEvidence.measure(luma, w, h, _flat(q))?.confidence,
          recipe,
          true,
        );
      default:
        final s = LumaResize.toWidth(luma, w, h, 512);
        final plane = LocalContrast.clahe(s.bytes, s.width, s.height);
        final q = PerspectiveCrop.detectFromLuma(
          plane,
          s.width,
          s.height,
          expand: false,
          maxLines: 12,
        );
        return _make(
          q,
          QuadEvidence.measure(plane, s.width, s.height, _flat(q))?.confidence,
          recipe,
          false,
        );
    }
  }

  static List<double> _flat(List<({double x, double y})>? q) => q == null
      ? const []
      : [
          for (final p in q) ...[p.x, p.y],
        ];

  _Cand? _make(
    List<({double x, double y})>? q,
    double? conf,
    int recipe,
    bool onOriginal,
  ) {
    if (q == null || conf == null) return null;
    return _Cand(_flat(q), conf, recipe, _clock, onOriginal);
  }
}

class _Cand {
  _Cand(this.flat, this.conf, this.recipe, this.born, this.onOriginal);
  final List<double> flat;
  double conf;
  final int recipe;
  final int born;
  final bool onOriginal;
}
