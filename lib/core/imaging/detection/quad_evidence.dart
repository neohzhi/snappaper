import 'dart:math' as math;
import 'dart:typed_data';

import 'package:snappaper/core/imaging/detection/quad_validity.dart';

/// How far a detected outline can be trusted.
enum ConfidenceTier { low, mid, high }

/// What a luminance plane says about one side of an outline.
class SideEvidence {
  const SideEvidence({
    required this.score,
    required this.step,
    required this.inlier,
    required this.inside,
    required this.outside,
  });

  /// |mean step| x [inlier]: how strong and how continuous the edge is.
  final double score;

  /// Mean brightness change across the edge (outside minus inside).
  final double step;

  /// Fraction of the side's length on which that change is clearly present.
  final double inlier;

  /// Median brightness of a strip just inside / just outside the side.
  final double inside;
  final double outside;
}

/// Independent re-measurement of an outline (4 corners TL,TR,BR,BL as 8
/// normalised doubles) on the luminance plane it was found in.
///
/// Why: the detector's own score is overconfident when it is wrong, whereas how
/// *continuously* a step edge runs along every full side separates good from bad
/// outlines well. Two uses:
///  * [confidence] / [tier] for gating auto-capture and warning the user;
///  * [pageContinuesSides] + [expandFlagged]: a side whose outside strip looks
///    like the page interior while the inside strip does not (e.g. a printed
///    banner picked as the border) is moved outward to the next real edge.
class QuadEvidence {
  QuadEvidence._(this.paper, this.sides, this.pageContinuesSides);

  /// Median brightness of the outline's interior.
  final double paper;
  final List<SideEvidence> sides;

  /// Indices (0 = top, 1 = right, 2 = bottom, 3 = left) of sides beyond which
  /// the page seems to continue.
  final List<int> pageContinuesSides;

  /// 0..1. Minimum along-side edge continuity, capped when a side has hardly
  /// any edge and halved when the page seems to continue past a side.
  double get confidence {
    var c = sides.map((s) => s.inlier).reduce(math.min);
    if (sides.map((s) => s.score).reduce(math.min) < 8) c = math.min(c, 0.35);
    if (pageContinuesSides.isNotEmpty) c *= 0.5;
    return c;
  }

  ConfidenceTier get tier {
    final c = confidence;
    if (c >= highThreshold) return ConfidenceTier.high;
    if (c >= midThreshold) return ConfidenceTier.mid;
    return ConfidenceTier.low;
  }

  /// Tier limits: outlines above this are nearly always right, below the low limit
  /// mostly wrong.
  static const double highThreshold = 0.75;
  static const double midThreshold = 0.45;

  static double _sample(Uint8List l, int w, int h, double x, double y) {
    x = x.clamp(0.0, w - 1.0);
    y = y.clamp(0.0, h - 1.0);
    final x0 = x.floor(), y0 = y.floor();
    final x1 = math.min(x0 + 1, w - 1), y1 = math.min(y0 + 1, h - 1);
    final fx = x - x0, fy = y - y0;
    final a = l[y0 * w + x0] * (1 - fx) + l[y0 * w + x1] * fx;
    final b = l[y1 * w + x0] * (1 - fx) + l[y1 * w + x1] * fx;
    return a * (1 - fy) + b * fy;
  }

  static double _median(List<double> v) {
    v.sort();
    final n = v.length;
    return n.isOdd ? v[n ~/ 2] : (v[n ~/ 2 - 1] + v[n ~/ 2]) / 2;
  }

  /// Measures [flat] on [lum] (w x h). Null for a malformed outline.
  static QuadEvidence? measure(Uint8List lum, int w, int h, List<double> flat) {
    if (flat.length != 8 || w < 16 || h < 16 || lum.length < w * h) return null;
    final px = [for (var i = 0; i < 4; i++) flat[2 * i] * w];
    final py = [for (var i = 0; i < 4; i++) flat[2 * i + 1] * h];

    // Interior brightness: median of a grid inside the outline.
    final inner = <double>[];
    for (var a = 0; a < 24; a++) {
      final v = 0.04 + 0.92 * a / 23;
      for (var b = 0; b < 24; b++) {
        final u = 0.04 + 0.92 * b / 23;
        final x =
            (1 - v) * ((1 - u) * px[0] + u * px[1]) +
            v * ((1 - u) * px[3] + u * px[2]);
        final y =
            (1 - v) * ((1 - u) * py[0] + u * py[1]) +
            v * ((1 - u) * py[3] + u * py[2]);
        inner.add(_sample(lum, w, h, x, y));
      }
    }
    final paper = _median(inner);

    final sides = <SideEvidence>[];
    for (var k = 0; k < 4; k++) {
      final s = _side(lum, w, h, px, py, k);
      if (s == null) return null;
      sides.add(s);
    }
    final flagged = <int>[
      for (var k = 0; k < 4; k++)
        if (_continues(sides[k], paper)) k,
    ];
    return QuadEvidence._(paper, sides, flagged);
  }

  static bool _continues(SideEvidence s, double paper) =>
      (s.outside - paper).abs() < 0.5 * (s.inside - paper).abs() &&
      (s.inside - paper).abs() > 25;

  static const int _taps = 64;
  static const double _half = 3;

  static SideEvidence? _side(
    Uint8List l,
    int w,
    int h,
    List<double> px,
    List<double> py,
    int k,
  ) {
    final a = k, b = (k + 1) % 4;
    final dx = px[b] - px[a], dy = py[b] - py[a];
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 4) return null;
    final ux = dx / len, uy = dy / len;
    final nx = uy, ny = -ux; // outward normal (clockwise outline, y down)
    final mx = (px[a] + px[b]) / 2, my = (py[a] + py[b]) / 2;

    double bestScore = -1, bestStep = 0, bestInl = 0;
    var bwx = nx, bwy = ny, bvx = ux, bvy = uy, bd = 0.0;
    for (final tilt in const [-1.0, 0.0, 1.0]) {
      final th = tilt * math.pi / 180;
      final vx = ux * math.cos(th) + nx * math.sin(th);
      final vy = uy * math.cos(th) + ny * math.sin(th);
      final wx = vy, wy = -vx;
      for (var d = -2; d <= 2; d++) {
        var sum = 0.0;
        final o = List<double>.filled(_taps, 0);
        for (var i = 0; i < _taps; i++) {
          final t = (0.10 + 0.80 * i / (_taps - 1) - 0.5) * len;
          final x = mx + vx * t + wx * d, y = my + vy * t + wy * d;
          o[i] =
              _sample(l, w, h, x + wx * _half, y + wy * _half) -
              _sample(l, w, h, x - wx * _half, y - wy * _half);
          sum += o[i];
        }
        final m = sum / _taps;
        final sg = m >= 0 ? 1.0 : -1.0;
        var n = 0;
        for (final v in o) {
          if (v * sg > 4) n++;
        }
        final inl = n / _taps;
        final sc = m.abs() * inl;
        if (sc > bestScore) {
          bestScore = sc;
          bestStep = m;
          bestInl = inl;
          bwx = wx;
          bwy = wy;
          bvx = vx;
          bvy = vy;
          bd = d.toDouble();
        }
      }
    }
    final strip = math.max(6, (0.03 * math.min(w, h)).floor());
    final off = strip / 2 + _half;
    final ins = <double>[], outs = <double>[];
    for (var i = 0; i < _taps; i++) {
      final t = (0.10 + 0.80 * i / (_taps - 1) - 0.5) * len;
      final x = mx + bvx * t + bwx * bd, y = my + bvy * t + bwy * bd;
      ins.add(_sample(l, w, h, x - bwx * off, y - bwy * off));
      outs.add(_sample(l, w, h, x + bwx * off, y + bwy * off));
    }
    return SideEvidence(
      score: bestScore,
      step: bestStep,
      inlier: bestInl,
      inside: _median(ins),
      outside: _median(outs),
    );
  }

  /// Corrects every flagged side. First it looks outward for the next real
  /// edge (the outline stopped at a banner inside the page; up to 22 % of the
  /// short side). If there is none it looks inward (the outline sits on a frame
  /// or a mat around the page: the strip inside the side is not page but the
  /// strip inside the new edge is; up to 12 %). An edge must have the same
  /// polarity as the sides that are not flagged, tilt up to 4 degrees, and be
  /// strong and continuous along its length. Returns the new outline, or null
  /// when nothing moved or the result is not a sane outline of the same page.
  static List<double>? expandFlagged(
    Uint8List lum,
    int w,
    int h,
    List<double> flat,
  ) {
    final ev = measure(lum, w, h, flat);
    if (ev == null || ev.pageContinuesSides.isEmpty) return null;
    final px = [for (var i = 0; i < 4; i++) flat[2 * i] * w];
    final py = [for (var i = 0; i < 4; i++) flat[2 * i + 1] * h];

    var polSum = 0.0, polN = 0;
    for (var k = 0; k < 4; k++) {
      if (!ev.pageContinuesSides.contains(k)) {
        polSum += ev.sides[k].step;
        polN++;
      }
    }
    final pol = polN == 0 ? -1.0 : (polSum / polN >= 0 ? 1.0 : -1.0);

    // Each side as (point, direction); flagged sides get replaced.
    final lp = [
      for (var k = 0; k < 4; k++) [px[k], py[k]],
    ];
    final ld = [
      for (var k = 0; k < 4; k++)
        [px[(k + 1) % 4] - px[k], py[(k + 1) % 4] - py[k]],
    ];
    var moved = false;
    final maxD = (0.22 * math.min(w, h)).floor();
    for (final k in ev.pageContinuesSides) {
      final r =
          _searchOutward(lum, w, h, px, py, k, pol, maxD) ??
          _searchInward(
            lum,
            w,
            h,
            px,
            py,
            k,
            pol,
            ev.paper,
            (0.12 * math.min(w, h)).floor(),
          );
      if (r != null) {
        lp[k] = r.$1;
        ld[k] = r.$2;
        moved = true;
      }
    }
    if (!moved) return null;

    final out = <double>[];
    for (var k = 0; k < 4; k++) {
      final p = _intersect(lp[(k + 3) % 4], ld[(k + 3) % 4], lp[k], ld[k]);
      if (p == null) return null;
      out
        ..add(p[0] / w)
        ..add(p[1] / h);
    }
    // Sanity: inside the frame (small tolerance), plausible shape, and a
    // larger but not absurdly larger area than the outline it replaces.
    for (final v in out) {
      if (!v.isFinite || v < -0.01 || v > 1.01) return null;
    }
    final clamped = [for (final v in out) v.clamp(0.0, 1.0).toDouble()];
    if (!QuadValidity.isPlausibleShape(clamped, w, h)) return null;
    final ratio = _area(clamped) / math.max(_area(flat), 1e-9);
    if (ratio < 0.6 || ratio > 2.0) return null;
    return clamped;
  }

  static double _area(List<double> f) {
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      s += f[2 * i] * f[2 * j + 1] - f[2 * j] * f[2 * i + 1];
    }
    return s.abs() / 2;
  }

  static List<double>? _intersect(
    List<double> p1,
    List<double> d1,
    List<double> p2,
    List<double> d2,
  ) {
    final det = d1[0] * d2[1] - d1[1] * d2[0];
    if (det.abs() < 1e-9) return null;
    final t = ((p2[0] - p1[0]) * d2[1] - (p2[1] - p1[1]) * d2[0]) / det;
    return [p1[0] + d1[0] * t, p1[1] + d1[1] * t];
  }

  /// Like [_searchOutward] but towards the inside of the outline, and the edge
  /// must separate page (strip inside it looks like [paper]) from something
  /// else (strip outside it does not).
  static (List<double>, List<double>)? _searchInward(
    Uint8List l,
    int w,
    int h,
    List<double> px,
    List<double> py,
    int k,
    double pol,
    double paper,
    int maxD,
  ) {
    final a = k, b = (k + 1) % 4;
    final dx = px[b] - px[a], dy = py[b] - py[a];
    final len = math.sqrt(dx * dx + dy * dy);
    final ux = dx / len, uy = dy / len, nx = uy, ny = -ux;
    final mx = (px[a] + px[b]) / 2, my = (py[a] + py[b]) / 2;
    final strip = math.max(6, (0.03 * math.min(w, h)).floor());
    final off = strip / 2 + _half;
    double best = 0;
    (List<double>, List<double>)? out;
    for (var tilt = -4; tilt <= 4; tilt++) {
      final th = tilt * math.pi / 180;
      final vx = ux * math.cos(th) + nx * math.sin(th);
      final vy = uy * math.cos(th) + ny * math.sin(th);
      final wx = vy, wy = -vx;
      for (var d = 3; d <= maxD; d++) {
        final dd = -d.toDouble();
        var sum = 0.0;
        final o = List<double>.filled(_taps, 0);
        for (var i = 0; i < _taps; i++) {
          final t = (0.10 + 0.80 * i / (_taps - 1) - 0.5) * len;
          final x = mx + vx * t + wx * dd, y = my + vy * t + wy * dd;
          o[i] =
              _sample(l, w, h, x + wx * _half, y + wy * _half) -
              _sample(l, w, h, x - wx * _half, y - wy * _half);
          sum += o[i];
        }
        final m = sum / _taps;
        if ((m >= 0 ? 1.0 : -1.0) != pol) continue;
        var n = 0;
        for (final v in o) {
          if (v * pol > 4) n++;
        }
        final inl = n / _taps;
        final sc = m.abs() * inl;
        if (inl < 0.6 || sc < 30 || sc <= best) continue;
        final ins = <double>[], outs = <double>[];
        for (var i = 0; i < _taps; i++) {
          final t = (0.10 + 0.80 * i / (_taps - 1) - 0.5) * len;
          final x = mx + vx * t + wx * dd, y = my + vy * t + wy * dd;
          ins.add(_sample(l, w, h, x - wx * off, y - wy * off));
          outs.add(_sample(l, w, h, x + wx * off, y + wy * off));
        }
        final mi = _median(ins), mo = _median(outs);
        if ((mi - paper).abs() < 0.5 * (mo - paper).abs() &&
            (mo - paper).abs() > 25) {
          best = sc;
          out = ([mx + wx * dd, my + wy * dd], [vx, vy]);
        }
      }
    }
    return out;
  }

  static (List<double>, List<double>)? _searchOutward(
    Uint8List l,
    int w,
    int h,
    List<double> px,
    List<double> py,
    int k,
    double pol,
    int maxD,
  ) {
    final a = k, b = (k + 1) % 4;
    final dx = px[b] - px[a], dy = py[b] - py[a];
    final len = math.sqrt(dx * dx + dy * dy);
    final ux = dx / len, uy = dy / len, nx = uy, ny = -ux;
    final mx = (px[a] + px[b]) / 2, my = (py[a] + py[b]) / 2;
    double best = 0;
    (List<double>, List<double>)? out;
    for (var tilt = -4; tilt <= 4; tilt++) {
      final th = tilt * math.pi / 180;
      final vx = ux * math.cos(th) + nx * math.sin(th);
      final vy = uy * math.cos(th) + ny * math.sin(th);
      final wx = vy, wy = -vx;
      for (var d = 3; d <= maxD; d++) {
        var sum = 0.0;
        final o = List<double>.filled(_taps, 0);
        for (var i = 0; i < _taps; i++) {
          final t = (0.10 + 0.80 * i / (_taps - 1) - 0.5) * len;
          final x = mx + vx * t + wx * d, y = my + vy * t + wy * d;
          o[i] =
              _sample(l, w, h, x + wx * _half, y + wy * _half) -
              _sample(l, w, h, x - wx * _half, y - wy * _half);
          sum += o[i];
        }
        final m = sum / _taps;
        if ((m >= 0 ? 1.0 : -1.0) != pol) continue;
        var n = 0;
        for (final v in o) {
          if (v * pol > 4) n++;
        }
        final inl = n / _taps;
        final sc = m.abs() * inl;
        if (inl >= 0.6 && sc >= 30 && sc > best) {
          best = sc;
          out = ([mx + wx * d, my + wy * d], [vx, vy]);
        }
      }
    }
    return out;
  }
}
