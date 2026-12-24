import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';

/// Scores a detected quad against a hand-corrected one.
class QuadMetrics {
  const QuadMetrics._();

  /// Mean distance between matching corners as a fraction of the image
  /// diagonal (0.01 = 1 %). [w] and [h] are the image size in pixels, needed
  /// because the quads are normalised and the image is not square. Corner
  /// order may be rotated between the two quads, so the best of the four
  /// cyclic matches is used.
  static double cornerError(Quad truth, Quad found, int w, int h) {
    final diag = math.sqrt(w * w + h * h.toDouble());
    var best = double.infinity;
    for (var s = 0; s < 4; s++) {
      var sum = 0.0;
      for (var i = 0; i < 4; i++) {
        final a = truth[i], b = found[(i + s) % 4];
        final dx = (a.x - b.x) * w, dy = (a.y - b.y) * h;
        sum += math.sqrt(dx * dx + dy * dy);
      }
      best = math.min(best, sum / 4);
    }
    return best / diag;
  }

  /// Intersection over union of two convex quads (0..1).
  static double iou(Quad a, Quad b) {
    final areaA = _area(a), areaB = _area(b);
    if (areaA < 1e-12 || areaB < 1e-12) return 0;
    final inter = _area(_clip(a, b));
    final union = areaA + areaB - inter;
    return union <= 0 ? 0 : (inter / union).clamp(0.0, 1.0);
  }

  static double _signedArea(List<({double x, double y})> p) {
    var s = 0.0;
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      s += a.x * b.y - b.x * a.y;
    }
    return s / 2;
  }

  static double _area(List<({double x, double y})> p) =>
      p.length < 3 ? 0 : _signedArea(p).abs();

  /// Sutherland-Hodgman: [subject] clipped by the convex polygon [clip].
  static List<({double x, double y})> _clip(
    List<({double x, double y})> subject,
    List<({double x, double y})> clip,
  ) {
    final orient = _signedArea(clip) >= 0 ? 1.0 : -1.0;
    bool inside(
      ({double x, double y}) p,
      ({double x, double y}) a,
      ({double x, double y}) b,
    ) => orient * ((b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x)) >= 0;
    ({double x, double y}) cut(
      ({double x, double y}) p,
      ({double x, double y}) q,
      ({double x, double y}) a,
      ({double x, double y}) b,
    ) {
      final a1 = q.y - p.y, b1 = p.x - q.x, c1 = a1 * p.x + b1 * p.y;
      final a2 = b.y - a.y, b2 = a.x - b.x, c2 = a2 * a.x + b2 * a.y;
      final det = a1 * b2 - a2 * b1;
      if (det.abs() < 1e-18) return q;
      return (x: (c1 * b2 - c2 * b1) / det, y: (a1 * c2 - a2 * c1) / det);
    }

    var out = List<({double x, double y})>.of(subject);
    for (var i = 0; i < clip.length && out.isNotEmpty; i++) {
      final a = clip[i], b = clip[(i + 1) % clip.length];
      final input = out;
      out = [];
      for (var j = 0; j < input.length; j++) {
        final cur = input[j],
            prev = input[(j + input.length - 1) % input.length];
        final curIn = inside(cur, a, b), prevIn = inside(prev, a, b);
        if (curIn) {
          if (!prevIn) out.add(cut(prev, cur, a, b));
          out.add(cur);
        } else if (prevIn) {
          out.add(cut(prev, cur, a, b));
        }
      }
    }
    return out;
  }
}
