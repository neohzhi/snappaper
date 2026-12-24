import 'dart:math' as math;

/// Picks the best of several outlines found for the same photo.
///
/// Different detector settings (image size, brightness recipe, line budget)
/// fail on different photos, and no single one wins everywhere. The choice is made
/// without knowing the truth: each candidate is scored by how far
/// `QuadEvidence.confidence` trusts it, weighted by how many of the *other*
/// candidates found (nearly) the same outline. Agreement is what stops one
/// confident-looking outlier (a frame, a stack silhouette found at one scale
/// only) from winning.
class QuadFusion {
  QuadFusion._();

  /// Two outlines "agree" when their mean corner distance is below this
  /// fraction of the image diagonal.
  static const double agreeWithin = 0.03;

  /// 0 = confidence only, 1 = agreement only. 0.5 gave 17/28 good with the
  /// worst outline 8.0 % off; 0 gave 17/28 but one 16 % miss, 0.8 gave 16/28.
  static const double agreeWeight = 0.5;

  /// Index of the winning candidate, or null when there is none.
  ///
  /// [quads] and [confidences] are parallel: a null quad means that setting
  /// found nothing; a null confidence means it could not be measured (such a
  /// candidate is only used when no other can be scored). Quads are 8
  /// normalised numbers (TL,TR,BR,BL) of an image of [w] x [h] pixels. Ties
  /// go to the earlier candidate, so list the preferred setting first.
  static int? choose(
    List<List<double>?> quads,
    List<double?> confidences,
    int w,
    int h,
  ) {
    assert(quads.length == confidences.length);
    final present = [
      for (var i = 0; i < quads.length; i++)
        if (quads[i] != null && quads[i]!.length == 8) i,
    ];
    if (present.isEmpty) return null;

    int? best;
    var bestScore = -1.0;
    for (final i in present) {
      final c = confidences[i];
      if (c == null) continue;
      final others = present.where((j) => j != i).toList();
      var agree = 0;
      for (final j in others) {
        if (distance(quads[i]!, quads[j]!, w, h) < agreeWithin) agree++;
      }
      final frac = others.isEmpty ? 0.0 : agree / others.length;
      final score = c * ((1 - agreeWeight) + agreeWeight * frac);
      if (score > bestScore) {
        bestScore = score;
        best = i;
      }
    }
    return best ?? present.first;
  }

  /// Confidence needed to stop after the first two settings (see [earlyChoice]).
  static const double earlyExitConfidence = 0.6;

  /// For a cascade: after running only a couple of settings, is the answer
  /// already clear? Yes when every one of them found an outline, they all agree
  /// within [agreeWithin], and the best is trusted at least [earlyExitConfidence].
  /// Returns the index of the most trusted (earlier wins ties), else null, in
  /// which case the caller runs the remaining settings and uses [choose].
  static int? earlyChoice(
    List<List<double>?> quads,
    List<double?> confidences,
    int w,
    int h,
  ) {
    assert(quads.length == confidences.length);
    if (quads.length < 2) return null;
    for (var i = 0; i < quads.length; i++) {
      if (quads[i] == null || quads[i]!.length != 8 || confidences[i] == null) {
        return null;
      }
    }
    for (var i = 1; i < quads.length; i++) {
      if (distance(quads[0]!, quads[i]!, w, h) >= agreeWithin) return null;
    }
    var best = 0;
    for (var i = 1; i < quads.length; i++) {
      if (confidences[i]! > confidences[best]!) best = i;
    }
    return confidences[best]! >= earlyExitConfidence ? best : null;
  }

  /// How much more trusted a pool candidate must be than a low-confidence
  /// winner to replace it (see [rescueFromPool]).
  static const double rescueMargin = 0.2;

  /// Below this confidence a winner is "doubtful" and worth a second look at
  /// the detector's pool of candidates (the tracker's `unsureBelow`, the
  /// boundary of the mid tier).
  static const double rescueBelow = 0.45;

  /// The winner of a detection run is doubtful ([winnerConfidence] below
  /// [rescueBelow]): re-rank the detector's other distinct candidates
  /// ([poolConfidences], null = could not be measured) by the independent
  /// evidence. Returns the index of the most trusted one if it beats the winner
  /// by at least [rescueMargin], else null. The margin is what keeps a near-tie
  /// from replacing a good winner; only a clear difference (two overlapping sheets,
  /// the outer one picked) is a real rescue.
  static int? rescueFromPool(
    List<double?> poolConfidences,
    double winnerConfidence,
  ) {
    if (winnerConfidence >= rescueBelow) return null;
    int? best;
    var bestConf = -1.0;
    for (var i = 0; i < poolConfidences.length; i++) {
      final c = poolConfidences[i];
      if (c != null && c > bestConf) {
        bestConf = c;
        best = i;
      }
    }
    return best != null && bestConf >= winnerConfidence + rescueMargin
        ? best
        : null;
  }

  /// Lowest confidence a candidate needs to be considered by [preferLargerCard].
  static const double cardMinConfidence = 0.3;

  /// ...and the share of the best candidate's confidence it must still reach.
  static const double cardRelativeConfidence = 0.4;

  /// ...and how far its aspect may be from an ID card's (fraction of 1.586).
  static const double cardAspectTolerance = 0.08;

  /// ID-1 card (ISO/IEC 7810): 85.60 x 53.98 mm.
  static const double cardAspect = 1.586;

  /// A larger candidate is the SAME card (extended past a printed-art boundary)
  /// only if it is at most this many times the area of the best one and
  /// contains it. A sheet under a card is several times larger than the card.
  static const double cardMaxGrowth = 2.6;

  /// How far (fraction of the image diagonal) a corner of the best candidate
  /// may stick out of the larger one and still count as "contained".
  static const double containTolerance = 0.03;

  /// Cards only. A candidate that stops at a printed-art boundary inside the
  /// card (or at the edge of a bright part of it) has clean, well supported
  /// edges, while the true outline, whose far side may be a black card on a
  /// black table, has an invisible side and a low confidence. So among the
  /// candidates that look like a card (aspect within [cardAspectTolerance] of
  /// 1.586) and are still reasonably supported, the larger one wins. Returns
  /// the index to use; [best] (from [choose]) when no candidate qualifies.
  ///
  /// A candidate counts only if it plausibly is the best one extended: it
  /// contains the best outline (within [containTolerance]) and is at most
  /// [cardMaxGrowth] times its area. Without this a card lying on a sheet of
  /// paper would be replaced by the sheet.
  static int preferLargerCard(
    List<List<double>?> quads,
    List<double?> confidences,
    int w,
    int h,
    int best, {
    double aspect = cardAspect,
  }) {
    final bestConf = confidences[best] ?? 0.0;
    final bestQuad = quads[best];
    if (bestQuad == null || bestQuad.length != 8) return best;
    final bestArea = pixelArea(bestQuad, w, h);
    int? pick;
    var pickArea = -1.0;
    for (var i = 0; i < quads.length; i++) {
      final q = quads[i];
      final c = confidences[i];
      if (q == null || q.length != 8 || c == null) continue;
      if (i != best) {
        final grown = pixelArea(q, w, h);
        if (grown > cardMaxGrowth * bestArea || !contains(q, bestQuad, w, h)) {
          continue;
        }
      }
      if (c < cardMinConfidence || c < cardRelativeConfidence * bestConf) {
        continue;
      }
      final asp = pixelAspect(q, w, h);
      if (asp == null || (asp / aspect - 1).abs() > cardAspectTolerance) {
        continue;
      }
      final a = pixelArea(q, w, h);
      if (a > pickArea) {
        pickArea = a;
        pick = i;
      }
    }
    return pick ?? best;
  }

  /// Whether every corner of [inner] lies inside [outer] (a convex outline,
  /// either winding), allowing [containTolerance] of the image diagonal.
  static bool contains(List<double> outer, List<double> inner, int w, int h) {
    final tol = containTolerance * math.sqrt(w * w + h * h.toDouble());
    var sign = 0.0;
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      sign +=
          outer[2 * i] * w * outer[2 * j + 1] * h -
          outer[2 * j] * w * outer[2 * i + 1] * h;
    }
    sign = sign >= 0 ? 1.0 : -1.0;
    for (var k = 0; k < 4; k++) {
      final px = inner[2 * k] * w, py = inner[2 * k + 1] * h;
      for (var i = 0; i < 4; i++) {
        final j = (i + 1) % 4;
        final ax = outer[2 * i] * w, ay = outer[2 * i + 1] * h;
        final bx = outer[2 * j] * w, by = outer[2 * j + 1] * h;
        final len = math.sqrt((bx - ax) * (bx - ax) + (by - ay) * (by - ay));
        if (len < 1e-9) return false;
        // signed distance of the point to the side, positive = inside
        final d = sign * ((bx - ax) * (py - ay) - (by - ay) * (px - ax)) / len;
        if (d < -tol) return false;
      }
    }
    return true;
  }

  /// Long side over short side of the outline, from the mean of opposite sides
  /// in pixels; null for a degenerate outline.
  static double? pixelAspect(List<double> q, int w, int h) {
    double side(int a, int b) {
      final dx = (q[2 * a] - q[2 * b]) * w,
          dy = (q[2 * a + 1] - q[2 * b + 1]) * h;
      return math.sqrt(dx * dx + dy * dy);
    }

    final a = (side(0, 1) + side(3, 2)) / 2, b = (side(1, 2) + side(0, 3)) / 2;
    if (a < 1e-6 || b < 1e-6) return null;
    return math.max(a, b) / math.min(a, b);
  }

  /// Area of the outline in pixels (shoelace).
  static double pixelArea(List<double> q, int w, int h) {
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      s += q[2 * i] * w * q[2 * j + 1] * h - q[2 * j] * w * q[2 * i + 1] * h;
    }
    return s.abs() / 2;
  }

  /// Mean corner distance as a fraction of the image diagonal, best of the 4
  /// cyclic corner matches (like QuadMetrics.cornerError).
  static double distance(List<double> a, List<double> b, int w, int h) {
    final diag = math.sqrt(w * w + h * h.toDouble());
    var best = double.infinity;
    for (var s = 0; s < 4; s++) {
      var sum = 0.0;
      for (var k = 0; k < 4; k++) {
        final j = (k + s) % 4;
        final dx = (a[2 * k] - b[2 * j]) * w;
        final dy = (a[2 * k + 1] - b[2 * j + 1]) * h;
        sum += math.sqrt(dx * dx + dy * dy);
      }
      best = math.min(best, sum / 4 / diag);
    }
    return best;
  }
}
