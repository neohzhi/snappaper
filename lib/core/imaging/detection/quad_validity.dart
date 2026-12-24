import 'dart:math' as math;

/// Geometric sanity check for a detected page / card outline.
///
/// A real sheet or card photographed by hand is a slightly skewed rectangle:
/// interior angles close to 90 degrees and opposite sides of similar length.
/// Detections that violate this badly (long thin triangles, bow-ties made of
/// stray blob corners) are never correct, so callers should drop them and fall
/// back to the live outline or the default inset instead.
///
/// The limits are deliberately generous: they reject only outlines that are
/// clearly not a page.
class QuadValidity {
  QuadValidity._();

  /// Smallest accepted interior angle, degrees.
  static const double minAngle = 60;

  /// Largest accepted interior angle, degrees.
  static const double maxAngle = 125;

  /// Largest accepted ratio between two opposite sides (long / short).
  static const double maxOppositeSideRatio = 1.8;

  /// [flat] is 8 doubles `[x0,y0,...,x3,y3]` in 0..1 (TL, TR, BR, BL) and
  /// [width] x [height] is the pixel size of the image they refer to (the
  /// angles are only meaningful in pixel space, not in normalised space).
  static bool isPlausibleShape(List<double> flat, int width, int height) {
    if (flat.length != 8 || width <= 0 || height <= 0) return false;
    final px = [for (var i = 0; i < 4; i++) flat[2 * i] * width];
    final py = [for (var i = 0; i < 4; i++) flat[2 * i + 1] * height];

    final side = <double>[];
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      side.add(
        math.sqrt(math.pow(px[j] - px[i], 2) + math.pow(py[j] - py[i], 2)),
      );
    }
    if (side.any((s) => s < 1e-6)) return false;
    if (math.max(side[0] / side[2], side[2] / side[0]) > maxOppositeSideRatio) {
      return false;
    }
    if (math.max(side[1] / side[3], side[3] / side[1]) > maxOppositeSideRatio) {
      return false;
    }

    for (var i = 0; i < 4; i++) {
      final a = (i + 3) % 4, c = (i + 1) % 4;
      final v1x = px[a] - px[i], v1y = py[a] - py[i];
      final v2x = px[c] - px[i], v2y = py[c] - py[i];
      final cosA =
          (v1x * v2x + v1y * v2y) /
          (math.sqrt(v1x * v1x + v1y * v1y) * math.sqrt(v2x * v2x + v2y * v2y));
      final deg = math.acos(cosA.clamp(-1.0, 1.0)) * 180 / math.pi;
      if (deg < minAngle || deg > maxAngle) return false;
    }
    return true;
  }
}
