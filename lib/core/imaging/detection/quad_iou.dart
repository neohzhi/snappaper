import 'package:snappaper/core/geometry/quad.dart';

/// Intersection-over-union of two quads, in any consistent coordinate units.
///
/// Used by `QuadTracker` to decide whether two detections are "the same
/// border": unlike a corner distance in normalised units, IoU is scale-aware (a
/// 0.08 jump is small for a page and huge for a card) and punishes a single
/// flying corner as much as a shifted edge. Quads are convex, so the overlap is
/// found by clipping one polygon with the other (Sutherland-Hodgman).
class QuadIou {
  const QuadIou._();

  static double iou(Quad a, Quad b) {
    if (a.length != 4 || b.length != 4) return 0.0;
    final pa = _ccw(a), pb = _ccw(b);
    final areaA = _area(pa), areaB = _area(pb);
    if (areaA < 1e-12 || areaB < 1e-12) return 0.0;
    var poly = pa;
    for (var i = 0; i < 4 && poly.isNotEmpty; i++) {
      final c0 = pb[i], c1 = pb[(i + 1) % 4];
      final input = poly;
      poly = <({double x, double y})>[];
      for (var j = 0; j < input.length; j++) {
        final p = input[j], q = input[(j + 1) % input.length];
        final pin = _side(c0, c1, p) >= 0, qin = _side(c0, c1, q) >= 0;
        if (pin) poly.add(p);
        if (pin != qin) poly.add(_cross(p, q, c0, c1));
      }
    }
    if (poly.length < 3) return 0.0;
    final inter = _area(poly);
    final union = areaA + areaB - inter;
    return union <= 0 ? 0.0 : (inter / union).clamp(0.0, 1.0);
  }

  static double _side(
    ({double x, double y}) a,
    ({double x, double y}) b,
    ({double x, double y}) p,
  ) => (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);

  static ({double x, double y}) _cross(
    ({double x, double y}) p,
    ({double x, double y}) q,
    ({double x, double y}) a,
    ({double x, double y}) b,
  ) {
    final sp = _side(a, b, p), sq = _side(a, b, q);
    final t = sp / (sp - sq);
    return (x: p.x + (q.x - p.x) * t, y: p.y + (q.y - p.y) * t);
  }

  static double _area(List<({double x, double y})> p) {
    var s = 0.0;
    for (var i = 0; i < p.length; i++) {
      final a = p[i], b = p[(i + 1) % p.length];
      s += a.x * b.y - b.x * a.y;
    }
    return s.abs() / 2;
  }

  /// Counter-clockwise copy (the clip test above assumes it).
  static List<({double x, double y})> _ccw(Quad q) {
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = q[i], b = q[(i + 1) % 4];
      s += a.x * b.y - b.x * a.y;
    }
    return s >= 0 ? List.of(q) : q.reversed.toList();
  }
}
