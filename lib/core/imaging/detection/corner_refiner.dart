import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';

/// Brightness of a picture at sub-pixel positions. The refiner only needs this,
/// so it stays independent of the image library (and testable on its own).
abstract class LumaField {
  int get width;
  int get height;

  /// Brightness (0..255) at ([x], [y]) in pixel-edge coordinates (the picture
  /// spans 0..width, 0..height, pixel centres at +0.5), or NaN when the
  /// position is outside the picture.
  double at(double x, double y);
}

class RefineResult {
  const RefineResult({
    required this.quad,
    required this.edgesRefined,
    required this.meanShiftPx,
  });

  /// The corners to use (the input corners when nothing could be improved).
  final Quad quad;

  /// How many of the 4 edges were re-fitted to a real edge in the picture.
  final int edgesRefined;

  /// Mean distance the 4 corners moved, in pixels of the picture.
  final double meanShiftPx;

  bool get changed => edgesRefined > 0;
}

/// Snaps the corners of a roughly right quad onto the real page edges.
///
/// Page detection runs on a small copy of the photo (about 384 px wide), so
/// its corners can be several pixels off on a 3000 px photo. This looks at the
/// full-resolution picture instead: along each of the four edges it takes
/// profiles across the edge, finds where brightness steps most (to sub-pixel
/// accuracy), fits a straight line through those points while ignoring
/// outliers (text lines, shadows, a thumb), and takes the new corners where
/// neighbouring lines meet.
///
/// It only ever corrects; it never invents. An edge with weak or inconsistent
/// evidence keeps its original line, and a result that is not a sane quad of
/// about the same size is dropped, so the worst case is the input unchanged.
class CornerRefiner {
  const CornerRefiner({
    this.searchFraction = 0.015,
    this.samplesPerEdge = 21,
    this.minContrast = 8.0,
    this.maxAngleChange = 0.09,
  });

  /// How far (as a share of the long side) to look either side of an edge.
  final double searchFraction;

  /// Profiles taken along each edge.
  final int samplesPerEdge;

  /// Smallest brightness step (0..255) accepted as an edge.
  final double minContrast;

  /// Largest turn (radians, ~5 degrees) an edge may take from its input line.
  final double maxAngleChange;

  RefineResult refine(LumaField f, Quad q) {
    final unchanged = RefineResult(quad: q, edgesRefined: 0, meanShiftPx: 0);
    if (q.length != 4 || f.width < 64 || f.height < 64) return unchanged;
    final w = f.width.toDouble(), h = f.height.toDouble();
    final long = math.max(w, h);
    final r = (long * searchFraction).clamp(6.0, 80.0);
    final pts = [for (final p in q) _P(p.x * w, p.y * h)];

    final fitted = List<_Line?>.filled(4, null);
    var edges = 0;
    for (var i = 0; i < 4; i++) {
      fitted[i] = _fitEdge(f, pts[i], pts[(i + 1) % 4], r, long);
      if (fitted[i] != null) edges++;
    }
    if (edges == 0) return unchanged;

    final out = <_P>[];
    var shift = 0.0;
    for (var i = 0; i < 4; i++) {
      // Corner i joins edge i-1 and edge i; an edge without a fit keeps its
      // input line.
      final prev =
          fitted[(i + 3) % 4] ?? _Line.through(pts[(i + 3) % 4], pts[i]);
      final next = fitted[i] ?? _Line.through(pts[i], pts[(i + 1) % 4]);
      var c = prev.intersect(next);
      if (c == null ||
          c.dist(pts[i]) > r * 1.6 ||
          c.x < -r ||
          c.y < -r ||
          c.x > w + r ||
          c.y > h + r) {
        c = pts[i];
      }
      out.add(c);
      shift += c.dist(pts[i]);
    }

    final result = [
      for (final p in out)
        (x: (p.x / w).clamp(0.0, 1.0), y: (p.y / h).clamp(0.0, 1.0)),
    ];
    if (!_sane(q, result, w, h)) return unchanged;
    return RefineResult(
      quad: result,
      edgesRefined: edges,
      meanShiftPx: shift / 4,
    );
  }

  /// Clockwise, convex and within ~15-18 % of the input's area.
  static bool _sane(Quad before, Quad after, double w, double h) {
    double cross(int a, int b, int c) =>
        (after[b].x - after[a].x) * (after[c].y - after[b].y) -
        (after[b].y - after[a].y) * (after[c].x - after[b].x);
    if (![
      cross(0, 1, 2),
      cross(1, 2, 3),
      cross(2, 3, 0),
      cross(3, 0, 1),
    ].every((v) => v > 1e-12)) {
      return false;
    }
    double area(Quad p) {
      var s = 0.0;
      for (var i = 0; i < 4; i++) {
        final a = p[i], b = p[(i + 1) % 4];
        s += a.x * b.y - b.x * a.y;
      }
      return s.abs() / 2;
    }

    final a0 = area(before), a1 = area(after);
    if (a0 <= 0) return false;
    final ratio = a1 / a0;
    return ratio > 0.85 && ratio < 1.18;
  }

  /// A straight line through the evidence for the edge a -> b, or null when
  /// the picture does not support one.
  _Line? _fitEdge(LumaField f, _P a, _P b, double r, double long) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 0.1 * long) return null;
    final tx = dx / len, ty = dy / len;
    final nx = ty, ny = -tx; // outward for a clockwise quad

    final n = samplesPerEdge;
    final tapHalf = math.max(1, (long / 1200).round()); // taps along the edge
    final win = math.max(2, (long / 900).round()); // averaging width per side
    final steps = (2 * r).round();
    if (steps < 2 * win + 4) return null;

    // One brightness-step profile per sample: g[j] = outer mean - inner mean,
    // centred half a pixel past position j.
    final centres = <_P>[];
    final ts = <double>[];
    final grads = <List<double>>[];
    for (var k = 0; k < n; k++) {
      final t = 0.10 + 0.80 * k / (n - 1);
      final c = _P(a.x + dx * t, a.y + dy * t);
      final prof = List<double>.filled(steps + 1, double.nan);
      var anyNaN = false;
      for (var j = 0; j <= steps; j++) {
        final s = -r + j;
        var sum = 0.0;
        var ok = true;
        for (var m = -tapHalf; m <= tapHalf; m++) {
          final v = f.at(c.x + nx * s + tx * m, c.y + ny * s + ty * m);
          if (v.isNaN) {
            ok = false;
            break;
          }
          sum += v;
        }
        if (ok) {
          prof[j] = sum / (2 * tapHalf + 1);
        } else {
          anyNaN = true;
        }
      }
      if (anyNaN) {
        // Part of the profile is outside the picture (page touches the
        // border here): no usable evidence at this position.
        continue;
      }
      final g = List<double>.filled(steps + 1, 0.0);
      for (var j = win; j <= steps - win; j++) {
        var outer = 0.0, inner = 0.0;
        for (var m = 1; m <= win; m++) {
          outer += prof[j + m];
          inner += prof[j - m + 1];
        }
        g[j] = (outer - inner) / win;
      }
      centres.add(c);
      ts.add(t);
      grads.add(g);
    }
    if (grads.length < math.max(7, (0.4 * n).ceil())) return null;

    // Pass 1: strongest step per profile; the dominant sign is the edge's
    // polarity (bright page on dark table or the reverse).
    // Steps near where the detector already put the edge count for more than
    // distant ones (a printed border or text block deeper inside the page can
    // be a stronger step than the page edge itself).
    double penalty(int j) {
      final u = (-r + j) / (0.55 * r);
      return math.exp(-u * u);
    }

    var vote = 0.0;
    for (final g in grads) {
      var best = -1;
      var bestScore = 0.0;
      for (var j = win; j <= steps - win; j++) {
        final sc = g[j].abs() * penalty(j);
        if (sc > bestScore) {
          bestScore = sc;
          best = j;
        }
      }
      if (best >= 0 && g[best].abs() >= minContrast) {
        vote += g[best] * penalty(best);
      }
    }
    if (vote == 0) return null;
    final sign = vote > 0 ? 1.0 : -1.0;

    // Pass 2: best local step of that polarity, to sub-pixel accuracy.
    final points = <_P>[];
    final tOf = <double>[];
    for (var k = 0; k < grads.length; k++) {
      final g = grads[k];
      var best = -1;
      var bestScore = 0.0;
      for (var j = win + 1; j <= steps - win - 1; j++) {
        final v = g[j] * sign;
        if (v < minContrast) continue;
        if (v < g[j - 1] * sign || v < g[j + 1] * sign) continue; // local max
        final sc = v * penalty(j);
        if (sc > bestScore) {
          bestScore = sc;
          best = j;
        }
      }
      if (best < 0) continue;
      final y0 = g[best - 1] * sign,
          y1 = g[best] * sign,
          y2 = g[best + 1] * sign;
      final den = y0 - 2 * y1 + y2;
      final off = den.abs() < 1e-9
          ? 0.0
          : (0.5 * (y0 - y2) / den).clamp(-0.5, 0.5);
      final s = -r + best + off + 0.5;
      points.add(_P(centres[k].x + nx * s, centres[k].y + ny * s));
      tOf.add(ts[k]);
    }
    if (points.length < math.max(7, (0.4 * n).ceil())) return null;

    var keep = List<int>.generate(points.length, (i) => i);
    _Line? line;
    for (var it = 0; it < 4; it++) {
      final l = _Line.fit([for (final i in keep) points[i]]);
      if (l == null) return null;
      line = l;
      final res = [for (final p in points) l.distance(p).abs()];
      final sorted = [for (final i in keep) res[i]]..sort();
      final mad = sorted[sorted.length ~/ 2];
      final thr = math.max(1.0, 3.0 * 1.4826 * mad);
      final next = [
        for (var i = 0; i < points.length; i++)
          if (res[i] <= thr) i,
      ];
      if (next.length < 6) break;
      final same = next.length == keep.length;
      keep = next;
      if (same) break;
    }
    if (line == null) return null;
    if (keep.length < math.max(7, (0.4 * n).ceil())) return null;
    var tMin = 2.0, tMax = -1.0;
    for (final i in keep) {
      tMin = math.min(tMin, tOf[i]);
      tMax = math.max(tMax, tOf[i]);
    }
    if (tMax - tMin < 0.35) return null; // too short a stretch to trust

    // The new line must still be "the same edge".
    var dAngle = math
        .atan2(line.dx * ty - line.dy * tx, line.dx * tx + line.dy * ty)
        .abs();
    if (dAngle > math.pi / 2) dAngle = math.pi - dAngle;
    if (dAngle > maxAngleChange) return null;
    final mid = _P((a.x + b.x) / 2, (a.y + b.y) / 2);
    if (line.distance(mid).abs() > r * 1.25 ||
        line.distance(a).abs() > r * 1.5 ||
        line.distance(b).abs() > r * 1.5) {
      return null;
    }
    return line;
  }
}

class _P {
  const _P(this.x, this.y);
  final double x, y;
  double dist(_P o) {
    final dx = x - o.x, dy = y - o.y;
    return math.sqrt(dx * dx + dy * dy);
  }
}

class _Line {
  const _Line(this.cx, this.cy, this.dx, this.dy);

  final double cx, cy, dx, dy;

  factory _Line.through(_P a, _P b) {
    final dx = b.x - a.x, dy = b.y - a.y;
    final len = math.sqrt(dx * dx + dy * dy);
    return len < 1e-9
        ? _Line(a.x, a.y, 1, 0)
        : _Line(a.x, a.y, dx / len, dy / len);
  }

  /// Total-least-squares line through [pts].
  static _Line? fit(List<_P> pts) {
    if (pts.length < 2) return null;
    var mx = 0.0, my = 0.0;
    for (final p in pts) {
      mx += p.x;
      my += p.y;
    }
    mx /= pts.length;
    my /= pts.length;
    var sxx = 0.0, syy = 0.0, sxy = 0.0;
    for (final p in pts) {
      final x = p.x - mx, y = p.y - my;
      sxx += x * x;
      syy += y * y;
      sxy += x * y;
    }
    final th = 0.5 * math.atan2(2 * sxy, sxx - syy);
    return _Line(mx, my, math.cos(th), math.sin(th));
  }

  double distance(_P p) => (p.x - cx) * -dy + (p.y - cy) * dx;

  _P? intersect(_Line o) {
    final cross = dx * o.dy - dy * o.dx;
    if (cross.abs() < 0.2) return null; // nearly parallel
    final t = ((o.cx - cx) * o.dy - (o.cy - cy) * o.dx) / cross;
    return _P(cx + dx * t, cy + dy * t);
  }
}
