import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/corner_refiner.dart';

/// A synthetic photo: a bright (or dark) page on a plain background, edges
/// softened over ~2 px, plus a little deterministic noise.
class _Photo implements LumaField {
  _Photo(
    this.width,
    this.height,
    this.page, {
    this.bg = 40.0,
    this.fg = 225.0,
    this.noise = 3.0,
    this.stripe = false,
  });

  @override
  final int width;
  @override
  final int height;

  /// Page corners in pixels, clockwise.
  final List<({double x, double y})> page;
  final double bg, fg, noise;

  /// Adds a strong dark line 25 px inside the top edge (text-like distractor).
  final bool stripe;

  double _inside(double x, double y) {
    // Signed distance (positive inside) to the nearest edge of the convex page.
    var d = double.infinity;
    for (var i = 0; i < 4; i++) {
      final a = page[i], b = page[(i + 1) % 4];
      final ex = b.x - a.x, ey = b.y - a.y;
      final len = math.sqrt(ex * ex + ey * ey);
      final s = ((x - a.x) * -ey + (y - a.y) * ex) / len; // + on the inner side
      d = math.min(d, s);
    }
    return d;
  }

  double _noise(int ix, int iy) {
    var h = (ix * 73856093) ^ (iy * 19349663);
    h = (h ^ (h >> 13)) * 1274126177;
    return (((h & 0xffff) / 0xffff) - 0.5) * 2 * noise;
  }

  @override
  double at(double x, double y) {
    final fx = x - 0.5, fy = y - 0.5;
    if (fx < 0 || fy < 0 || fx > width - 1 || fy > height - 1) {
      return double.nan;
    }
    final x0 = fx.floor(), y0 = fy.floor();
    final tx = fx - x0, ty = fy - y0;
    double px(int ix, int iy) {
      final d = _inside(ix + 0.5, iy + 0.5);
      final k = ((d + 1.0) / 2.0).clamp(0.0, 1.0); // 2 px soft edge
      var v = bg + (fg - bg) * k;
      if (stripe && d > 22 && d < 28) v = 20;
      return v + _noise(ix, iy);
    }

    final x1 = math.min(x0 + 1, width - 1), y1 = math.min(y0 + 1, height - 1);
    return (px(x0, y0) * (1 - tx) + px(x1, y0) * tx) * (1 - ty) +
        (px(x0, y1) * (1 - tx) + px(x1, y1) * tx) * ty;
  }
}

Quad _norm(List<({double x, double y})> p, int w, int h) => [
  for (final c in p) (x: c.x / w, y: c.y / h),
];

double _meanErr(Quad a, Quad b, int w, int h) {
  var s = 0.0;
  for (var i = 0; i < 4; i++) {
    final dx = (a[i].x - b[i].x) * w, dy = (a[i].y - b[i].y) * h;
    s += math.sqrt(dx * dx + dy * dy);
  }
  return s / 4;
}

Quad _shifted(Quad q, List<List<double>> d, int w, int h) => [
  for (var i = 0; i < 4; i++)
    (x: q[i].x + d[i][0] / w, y: q[i].y + d[i][1] / h),
];

void main() {
  const w = 1200, h = 1600;
  // A tilted page with some perspective.
  const pagePx = [
    (x: 170.0, y: 210.0),
    (x: 1010.0, y: 170.0),
    (x: 1060.0, y: 1390.0),
    (x: 130.0, y: 1330.0),
  ];
  final truth = _norm(pagePx, w, h);
  // Detector-sized mistakes: up to ~1 % of the long side (16 px).
  final off = [
    [9.0, -7.0],
    [-11.0, 8.0],
    [10.0, 12.0],
    [-8.0, -10.0],
  ];
  const refiner = CornerRefiner();

  group('CornerRefiner', () {
    test('snaps off-by-several-pixels corners onto the real page', () {
      final photo = _Photo(w, h, pagePx);
      final start = _shifted(truth, off, w, h);
      final r = refiner.refine(photo, start);
      final before = _meanErr(truth, start, w, h);
      final after = _meanErr(truth, r.quad, w, h);
      expect(r.edgesRefined, 4);
      expect(after, lessThan(1.5));
      expect(after, lessThan(before / 4));
    });

    test('works on a dark card on a bright background (reversed polarity)', () {
      final photo = _Photo(w, h, pagePx, bg: 215, fg: 35);
      final r = refiner.refine(photo, _shifted(truth, off, w, h));
      expect(r.edgesRefined, 4);
      expect(_meanErr(truth, r.quad, w, h), lessThan(1.5));
    });

    test('works at low contrast', () {
      final photo = _Photo(w, h, pagePx, bg: 190, fg: 215, noise: 1.5);
      final r = refiner.refine(photo, _shifted(truth, off, w, h));
      expect(r.edgesRefined, greaterThanOrEqualTo(3));
      expect(_meanErr(truth, r.quad, w, h), lessThan(2.5));
    });

    test('ignores a strong text-like line just inside the edge', () {
      final photo = _Photo(w, h, pagePx, stripe: true);
      final r = refiner.refine(photo, _shifted(truth, off, w, h));
      expect(_meanErr(truth, r.quad, w, h), lessThan(2.0));
    });

    test('leaves the corners alone when there is no edge at all', () {
      final flat = _Photo(w, h, pagePx, bg: 120, fg: 120, noise: 1);
      final start = _shifted(truth, off, w, h);
      final r = refiner.refine(flat, start);
      expect(r.changed, isFalse);
      expect(_meanErr(start, r.quad, w, h), lessThan(1e-9));
    });

    test('keeps an edge it cannot see (page touching the picture border)', () {
      // Page runs off the left side of the picture: that edge has no evidence.
      const bleed = [
        (x: -40.0, y: 210.0),
        (x: 1010.0, y: 170.0),
        (x: 1060.0, y: 1390.0),
        (x: -40.0, y: 1330.0),
      ];
      final photo = _Photo(w, h, bleed);
      final startPx = [
        (x: 0.0, y: 212.0),
        (x: 1004.0, y: 176.0),
        (x: 1052.0, y: 1396.0),
        (x: 0.0, y: 1334.0),
      ];
      final start = _norm(startPx, w, h);
      final r = refiner.refine(photo, start);
      expect(r.edgesRefined, lessThanOrEqualTo(3));
      // The corners on the border stay on the border.
      expect(r.quad[0].x, closeTo(0, 0.02));
      expect(r.quad[3].x, closeTo(0, 0.02));
      // The visible corners still improve.
      final tr = truth[1];
      final dx = (r.quad[1].x - 1010 / w) * w, dy = (r.quad[1].y - 170 / h) * h;
      expect(math.sqrt(dx * dx + dy * dy), lessThan(2.5));
      expect(tr.x, closeTo(1010 / w, 1e-9));
    });

    test('is idempotent: refining a good result changes almost nothing', () {
      final photo = _Photo(w, h, pagePx);
      final first = refiner.refine(photo, _shifted(truth, off, w, h));
      final second = refiner.refine(photo, first.quad);
      expect(second.meanShiftPx, lessThan(0.8));
    });

    test('rejects a result that would reshape the page', () {
      // Evidence says the page is far smaller than the input quad.
      const small = [
        (x: 400.0, y: 500.0),
        (x: 800.0, y: 500.0),
        (x: 800.0, y: 1000.0),
        (x: 400.0, y: 1000.0),
      ];
      final photo = _Photo(w, h, small);
      final r = refiner.refine(photo, truth);
      expect(r.changed, isFalse);
    });
  });
}
