import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

/// Pure geometry for the crop editor (no Flutter types, so it is unit-testable).
/// All points are normalised 0..1 image coordinates.
class CropGeometry {
  /// Moves corner [i] to ([x], [y]). Returns [q] unchanged if the result would
  /// not be a valid convex shape, so a handle "sticks" instead of producing a
  /// twisted selection.
  static Quad moveCorner(Quad q, int i, double x, double y) {
    final next = List<({double x, double y})>.of(q);
    next[i] = (x: x.clamp(0.0, 1.0), y: y.clamp(0.0, 1.0));
    return PerspectiveCrop.isUsable(next) ? next : q;
  }

  /// Slides edge [edge] (0 top, 1 right, 2 bottom, 3 left) of the quad [start]
  /// along its own normal by the finger movement ([dx], [dy]) given in
  /// normalised units. [aspect] is image width / height, needed so that
  /// "perpendicular" is measured in real pixels, not stretched units.
  static Quad moveEdge(
    Quad start,
    int edge,
    double dx,
    double dy,
    double aspect,
  ) {
    final ia = edge, ib = (edge + 1) % 4;
    final a = start[ia], b = start[ib];
    // Work in a space where one unit of x and y are the same length.
    final ex = (b.x - a.x) * aspect, ey = b.y - a.y;
    final len = math.sqrt(ex * ex + ey * ey);
    if (len < 1e-9) return start;
    final nx = -ey / len, ny = ex / len;
    var t = (dx * aspect) * nx + dy * ny;

    // Keep both end points inside the image: limit t.
    double lo = -double.infinity, hi = double.infinity;
    void limit(double p, double n) {
      // 0 <= p + n*t <= 1
      if (n.abs() < 1e-12) return;
      final t0 = (0.0 - p) / n, t1 = (1.0 - p) / n;
      lo = math.max(lo, math.min(t0, t1));
      hi = math.min(hi, math.max(t0, t1));
    }

    limit(a.x, nx / aspect);
    limit(b.x, nx / aspect);
    limit(a.y, ny);
    limit(b.y, ny);
    if (lo > hi) return start;
    t = t.clamp(lo, hi);

    final next = List<({double x, double y})>.of(start);
    next[ia] = (
      x: (a.x + nx * t / aspect).clamp(0.0, 1.0),
      y: (a.y + ny * t).clamp(0.0, 1.0),
    );
    next[ib] = (
      x: (b.x + nx * t / aspect).clamp(0.0, 1.0),
      y: (b.y + ny * t).clamp(0.0, 1.0),
    );
    return PerspectiveCrop.isUsable(next) ? next : start;
  }

  // The crop editor can show the picture turned in 90 degree steps. The quad is
  // edited in the DISPLAY frame; the cut is made in the SOURCE frame. Because
  // the vertex ORDER decides which way up the flattened result comes out,
  // rotating the display is free: no extra pass over the pixels.

  /// Rotates the display 90 degrees clockwise; the list is re-ordered so index 0
  /// is again the top-left corner of the turned picture.
  static Quad rotateCw(Quad q) {
    ({double x, double y}) t(({double x, double y}) p) => (x: 1 - p.y, y: p.x);
    return [t(q[3]), t(q[0]), t(q[1]), t(q[2])];
  }

  static Quad rotateCcw(Quad q) {
    ({double x, double y}) t(({double x, double y}) p) => (x: p.y, y: 1 - p.x);
    return [t(q[1]), t(q[2]), t(q[3]), t(q[0])];
  }

  /// Source-frame quad (as stored/detected) -> what the editor shows after
  /// [turns] clockwise quarter turns.
  static Quad toDisplayFrame(Quad source, int turns) {
    var q = source;
    for (var i = 0; i < turns % 4; i++) {
      q = rotateCw(q);
    }
    return q;
  }

  /// A saved source-frame quad -> what the editor should show to reopen it:
  /// the quarter turns that make its vertex 0 the top-left corner again (so
  /// the picture appears the way the finished page looks) and the quad in
  /// that display frame. Exact inverse of [toSourceFrame] for the returned
  /// turns, so confirming without touching anything cuts the same page.
  static ({Quad quad, int turns}) toEditorFrame(Quad source) {
    ({double x, double y}) fwd(({double x, double y}) p) =>
        (x: 1 - p.y, y: p.x);
    var q = source;
    var best = source;
    var bestTurns = 0;
    var bestScore = double.infinity;
    for (var k = 0; k < 4; k++) {
      final score = q[0].x + q[0].y; // smallest = closest to the top-left
      if (score < bestScore - 1e-9) {
        bestScore = score;
        best = q;
        bestTurns = k;
      }
      q = [for (final p in q) fwd(p)];
    }
    return (quad: best, turns: bestTurns);
  }

  /// Display-frame quad -> source-frame quad to cut. Vertex 0 stays the vertex
  /// the user sees top-left, so the flattened page comes out as displayed.
  static Quad toSourceFrame(Quad display, int turns) {
    ({double x, double y}) back(({double x, double y}) p) =>
        (x: p.y, y: 1 - p.x);
    var q = display;
    for (var i = 0; i < turns % 4; i++) {
      q = [for (final p in q) back(p)];
    }
    return q;
  }
}
