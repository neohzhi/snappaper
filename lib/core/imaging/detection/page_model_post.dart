import 'dart:math' as math;
import 'dart:typed_data';

/// When the learned page model is asked to take over from the classical
/// detector.
///
/// The model wins when the fused confidence is below [threshold], and also when
/// it disagrees with a confident fused outline (IoU below [arbitrationIou]). It is
/// run a second time on a crop around its own outline (see
/// `PageModelRuntime.detectZoomed`).
class PageModelGate {
  PageModelGate._();

  /// Same constant as [QuadFusion.rescueBelow]: below it the fused winner is
  /// doubtful (for example the outer sheet of a pile).
  static const double threshold = 0.45;

  /// The second ("zoom") model pass is skipped when the fused outline is
  /// confident AND the model's first outline overlaps it at least this much:
  /// the decision could not turn out differently. Saves one model pass and one
  /// full-photo conversion on the many easy pages.
  static const double zoomSkipIou = 0.9;

  /// A confident fused outline is overruled by the model when the two overlap
  /// less than this (intersection over union).
  static const double arbitrationIou = 0.8;

  /// [fusedConfidence] is [QuadEvidence.confidence] of the final (refined)
  /// outline measured on a 512 px copy; null = no outline or not measurable.
  static bool shouldUseModel(double? fusedConfidence) =>
      fusedConfidence == null || fusedConfidence < threshold;

  /// The model is run for every document photo; this decides who wins.
  /// [iou] = [PageModelPost.quadIou] of the fused and the model outline (null
  /// when there is no fused outline).
  static bool modelWins(double? fusedConfidence, double? iou) =>
      shouldUseModel(fusedConfidence) || iou == null || iou < arbitrationIou;
}

/// Turns the page model's probability map into four corners. Pure Dart, no
/// dependencies: the model itself (LiteRT) is in `page_model_runtime.dart`.
///
/// Training used a [size] x [size] canvas with the photo letterboxed in it
/// (long side = [size], grey padding), so the map is mapped back the same way.
class PageModelPost {
  PageModelPost._();

  static const int size = 256;

  /// Where a [srcW] x [srcH] photo sits inside the [size] canvas.
  static ({int w, int h, int padX, int padY}) letterbox(int srcW, int srcH) {
    final k = size / math.max(srcW, srcH);
    final w = math.max(1, (srcW * k).round()),
        h = math.max(1, (srcH * k).round());
    return (w: w, h: h, padX: (size - w) ~/ 2, padY: (size - h) ~/ 2);
  }

  /// Largest connected blob of [prob] > [threshold] (8-neighbourhood), reduced
  /// to a quadrilateral (TL, TR, BR, BL), returned as 8 normalised numbers of
  /// the ORIGINAL photo. Null when the blob covers less than [minCanvasArea]
  /// of the canvas or is degenerate.
  ///
  /// The corners are those of the blob's convex hull reduced to four points by
  /// adding the least area, so the quadrilateral always CIRCUMSCRIBES the blob and
  /// sits slightly outside the real page edge. See [maskToFlatLines] for the
  /// version that fits the edges.
  static List<double>? maskToFlat(
    Float32List prob,
    int srcW,
    int srcH, {
    double threshold = 0.5,
    double minCanvasArea = 0.02,
  }) {
    final q = _hullQuad(prob, threshold, minCanvasArea);
    return q == null ? null : _normalise(q, srcW, srcH);
  }

  /// Hull quadrilateral (TL, TR, BR, BL) of the largest blob, in canvas pixel
  /// coordinates (the leftmost mask pixel of a row is at x = its index).
  static List<math.Point<double>>? _hullQuad(
    Float32List prob,
    double threshold,
    double minCanvasArea,
  ) {
    if (prob.length != size * size) return null;
    final blob = _largestBlob(prob, threshold);
    if (blob == null || blob.area < minCanvasArea * size * size) return null;
    // Hull of the blob's row extremes (the same hull as of all its pixels).
    final pts = <math.Point<double>>[];
    for (var y = blob.top; y <= blob.bottom; y++) {
      if (blob.rowMin[y] < 0) continue;
      pts.add(math.Point(blob.rowMin[y].toDouble(), y.toDouble()));
      if (blob.rowMax[y] != blob.rowMin[y]) {
        pts.add(math.Point(blob.rowMax[y].toDouble(), y.toDouble()));
      }
    }
    var hull = _hull(pts);
    if (hull.length < 3) return null;
    hull = _reduceTo4(hull);
    if (hull.length != 4) return null;
    return _order(hull);
  }

  static List<double> _normalise(
    List<math.Point<double>> q,
    int srcW,
    int srcH,
  ) {
    final lb = letterbox(srcW, srcH);
    return [
      for (final p in q) ...[
        ((p.x - lb.padX) / lb.w).clamp(0.0, 1.0),
        ((p.y - lb.padY) / lb.h).clamp(0.0, 1.0),
      ],
    ];
  }

  /// [maskToFlat], then the four sides FITTED to the blob's boundary instead of
  /// circumscribed: the boundary is sampled to sub-pixel precision where the
  /// map crosses [lineThreshold] (every row and every column), the samples
  /// near each side of the hull quadrilateral (away from the rounded corners)
  /// are fitted by a robust line, and neighbouring lines are intersected. A
  /// side without enough samples keeps the hull's side; a corner that moves
  /// implausibly far keeps the hull's corner, so the worst case is [maskToFlat].
  static List<double>? maskToFlatLines(
    Float32List prob,
    int srcW,
    int srcH, {
    double threshold = 0.5,
    double lineThreshold = 0.7,
    double minCanvasArea = 0.02,
  }) {
    final q0 = _hullQuad(prob, threshold, minCanvasArea);
    if (q0 == null) return null;
    final lb = letterbox(srcW, srcH);
    final q =
        _fitLines(prob, q0, lineThreshold, lb.w, lb.h, lb.padX, lb.padY) ?? q0;
    return _normalise(q, srcW, srcH);
  }

  static const double _lineTolerance = 0.05; // of the photo's long side
  static const double _lineTrim = 0.08; // of a side's length, at each end
  static const int _lineMinPoints = 10;

  /// Largest 8-connected blob of `prob > t` as a 0/1 mask, or null.
  static Uint8List? _blobMask(Float32List p, double t) {
    final seen = Uint8List(size * size);
    final stack = Int32List(size * size);
    var bestArea = 0;
    Uint8List? best;
    for (var s = 0; s < size * size; s++) {
      if (seen[s] != 0 || p[s] <= t) continue;
      final members = <int>[];
      var sp = 0;
      stack[sp++] = s;
      seen[s] = 1;
      while (sp > 0) {
        final c = stack[--sp];
        members.add(c);
        final x = c % size, y = c ~/ size;
        for (var dy = -1; dy <= 1; dy++) {
          final ny = y + dy;
          if (ny < 0 || ny >= size) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final nx = x + dx;
            if (nx < 0 || nx >= size) continue;
            final n = ny * size + nx;
            if (seen[n] == 0 && p[n] > t) {
              seen[n] = 1;
              stack[sp++] = n;
            }
          }
        }
      }
      if (members.length > bestArea) {
        bestArea = members.length;
        best = Uint8List(size * size);
        for (final m in members) {
          best[m] = 1;
        }
      }
    }
    return best;
  }

  /// Sub-pixel boundary samples of the blob: for every row the first and last
  /// position where the map falls below [t] (linear interpolation between two
  /// pixels), and the same for every column. Canvas coordinates, pixel EDGES
  /// (a pixel centre is at index + 0.5).
  static List<math.Point<double>> _boundarySamples(
    Float32List p,
    Uint8List mask,
    double t,
  ) {
    final pts = <math.Point<double>>[];
    for (var y = 0; y < size; y++) {
      var lo = -1, hi = -1;
      for (var x = 0; x < size; x++) {
        if (mask[y * size + x] != 0) {
          if (lo < 0) lo = x;
          hi = x;
        }
      }
      if (lo < 0) continue;
      final yy = y + 0.5;
      if (lo > 0 && p[y * size + lo - 1] < t && t <= p[y * size + lo]) {
        final a = p[y * size + lo - 1], b = p[y * size + lo];
        pts.add(math.Point(lo - 1 + (t - a) / (b - a) + 0.5, yy));
      } else {
        pts.add(math.Point(lo.toDouble(), yy));
      }
      if (hi < size - 1 && p[y * size + hi + 1] < t && t <= p[y * size + hi]) {
        final a = p[y * size + hi], b = p[y * size + hi + 1];
        pts.add(math.Point(hi + (a - t) / (a - b) + 0.5, yy));
      } else {
        pts.add(math.Point(hi + 1.0, yy));
      }
    }
    for (var x = 0; x < size; x++) {
      var lo = -1, hi = -1;
      for (var y = 0; y < size; y++) {
        if (mask[y * size + x] != 0) {
          if (lo < 0) lo = y;
          hi = y;
        }
      }
      if (lo < 0) continue;
      final xx = x + 0.5;
      if (lo > 0 && p[(lo - 1) * size + x] < t && t <= p[lo * size + x]) {
        final a = p[(lo - 1) * size + x], b = p[lo * size + x];
        pts.add(math.Point(xx, lo - 1 + (t - a) / (b - a) + 0.5));
      } else {
        pts.add(math.Point(xx, lo.toDouble()));
      }
      if (hi < size - 1 &&
          p[(hi + 1) * size + x] < t &&
          t <= p[hi * size + x]) {
        final a = p[hi * size + x], b = p[(hi + 1) * size + x];
        pts.add(math.Point(xx, hi + (a - t) / (a - b) + 0.5));
      } else {
        pts.add(math.Point(xx, hi + 1.0));
      }
    }
    return pts;
  }

  static ({math.Point<double> p, math.Point<double> d})? _fitLine(
    List<math.Point<double>> pts,
  ) {
    if (pts.length < 2) return null;
    var mx = 0.0, my = 0.0;
    for (final q in pts) {
      mx += q.x;
      my += q.y;
    }
    mx /= pts.length;
    my /= pts.length;
    var sxx = 0.0, syy = 0.0, sxy = 0.0;
    for (final q in pts) {
      final dx = q.x - mx, dy = q.y - my;
      sxx += dx * dx;
      syy += dy * dy;
      sxy += dx * dy;
    }
    final th = 0.5 * math.atan2(2 * sxy, sxx - syy);
    return (p: math.Point(mx, my), d: math.Point(math.cos(th), math.sin(th)));
  }

  static math.Point<double>? _meetLines(
    ({math.Point<double> p, math.Point<double> d}) l1,
    ({math.Point<double> p, math.Point<double> d}) l2,
  ) {
    final det = l1.d.x * -l2.d.y - (-l2.d.x) * l1.d.y;
    if (det.abs() < 1e-6) return null;
    final bx = l2.p.x - l1.p.x, by = l2.p.y - l1.p.y;
    final t = (bx * -l2.d.y - (-l2.d.x) * by) / det;
    return math.Point(l1.p.x + l1.d.x * t, l1.p.y + l1.d.y * t);
  }

  /// The hull quadrilateral [q0] with its sides replaced by lines fitted to the
  /// boundary samples; null when there is no blob at [lineThreshold].
  static List<math.Point<double>>? _fitLines(
    Float32List prob,
    List<math.Point<double>> q0,
    double lineThreshold,
    int photoW,
    int photoH,
    int padX,
    int padY,
  ) {
    final mask = _blobMask(prob, lineThreshold);
    if (mask == null) return null;
    final samples = _boundarySamples(prob, mask, lineThreshold);
    final tol = _lineTolerance * math.max(photoW, photoH);
    final lengths = [
      for (var i = 0; i < 4; i++)
        math.sqrt(
          math.pow(q0[(i + 1) % 4].x - q0[i].x, 2) +
              math.pow(q0[(i + 1) % 4].y - q0[i].y, 2),
        ),
    ];
    if (lengths.any((l) => l < 1e-3)) return null;
    // Each sample belongs to the nearest side of q0.
    final dist = List.generate(4, (_) => Float64List(samples.length));
    final proj = List.generate(4, (_) => Float64List(samples.length));
    for (var i = 0; i < 4; i++) {
      final a = q0[i], b = q0[(i + 1) % 4];
      final dx = (b.x - a.x) / lengths[i], dy = (b.y - a.y) / lengths[i];
      for (var k = 0; k < samples.length; k++) {
        final rx = samples[k].x - a.x, ry = samples[k].y - a.y;
        proj[i][k] = (rx * dx + ry * dy) / lengths[i];
        dist[i][k] = (rx * dy - ry * dx).abs();
      }
    }
    final lines = <({math.Point<double> p, math.Point<double> d})>[];
    for (var i = 0; i < 4; i++) {
      final a = q0[i], b = q0[(i + 1) % 4];
      final ux = (b.x - a.x) / lengths[i], uy = (b.y - a.y) / lengths[i];
      final chosen = <math.Point<double>>[];
      for (var k = 0; k < samples.length; k++) {
        var near = 0;
        for (var j = 1; j < 4; j++) {
          if (dist[j][k] < dist[near][k]) near = j;
        }
        if (near == i &&
            dist[i][k] < tol &&
            proj[i][k] > _lineTrim &&
            proj[i][k] < 1 - _lineTrim) {
          chosen.add(samples[k]);
        }
      }
      if (chosen.length < _lineMinPoints) {
        lines.add((p: a, d: math.Point(ux, uy)));
        continue;
      }
      var keepMask = List<bool>.filled(chosen.length, true);
      for (var it = 0; it < 4; it++) {
        final l = _fitLine([
          for (var k = 0; k < chosen.length; k++)
            if (keepMask[k]) chosen[k],
        ]);
        if (l == null) break;
        final res = [
          for (final q in chosen)
            ((q.x - l.p.x) * l.d.y - (q.y - l.p.y) * l.d.x).abs(),
        ];
        final kept = [
          for (var k = 0; k < chosen.length; k++)
            if (keepMask[k]) res[k],
        ]..sort();
        final s = math.max(0.35, 1.4826 * kept[kept.length ~/ 2] * 2.5);
        final next = [for (final r in res) r <= s];
        if (next.where((e) => e).length < 8) break;
        keepMask = next;
      }
      final l = _fitLine([
        for (var k = 0; k < chosen.length; k++)
          if (keepMask[k]) chosen[k],
      ])!;
      var d = l.d;
      if (d.x * ux + d.y * uy < 0) d = math.Point(-d.x, -d.y);
      lines.add((p: l.p, d: d));
    }
    final maxMove = 0.12 * math.max(photoW, photoH);
    final out = <math.Point<double>>[];
    for (var i = 0; i < 4; i++) {
      final c = _meetLines(lines[(i + 3) % 4], lines[i]);
      final ok =
          c != null &&
          c.x.isFinite &&
          c.y.isFinite &&
          c.distanceTo(q0[i]) <= maxMove;
      final p = ok ? c : q0[i];
      out.add(
        math.Point(
          p.x.clamp(padX.toDouble(), (padX + photoW).toDouble()),
          p.y.clamp(padY.toDouble(), (padY + photoH).toDouble()),
        ),
      );
    }
    return out;
  }

  /// Intersection over union of two quadrilaterals given as 8 normalised
  /// numbers (any winding), measured on a [grid] x [grid] raster of the unit
  /// square (even-odd fill, pixel centres). 0 when either is degenerate.
  static double quadIou(List<double> a, List<double> b, {int grid = 128}) {
    if (a.length != 8 || b.length != 8) return 0;
    var inter = 0, union = 0;
    for (var y = 0; y < grid; y++) {
      final py = (y + 0.5) / grid;
      for (var x = 0; x < grid; x++) {
        final px = (x + 0.5) / grid;
        final ia = _inside(a, px, py), ib = _inside(b, px, py);
        if (ia || ib) union++;
        if (ia && ib) inter++;
      }
    }
    return union == 0 ? 0 : inter / union;
  }

  static bool _inside(List<double> q, double px, double py) {
    var c = false;
    for (var i = 0, j = 3; i < 4; j = i++) {
      final xi = q[2 * i], yi = q[2 * i + 1], xj = q[2 * j], yj = q[2 * j + 1];
      if ((yi > py) != (yj > py) &&
          px < (xj - xi) * (py - yi) / (yj - yi) + xi) {
        c = !c;
      }
    }
    return c;
  }

  /// The crop window of the second ("zoom") pass: the bounding box of [flat]
  /// widened by [margin] of its own size on each side, clamped to the photo
  /// (normalised x0, y0, x1, y1).
  static ({double x0, double y0, double x1, double y1}) zoomWindow(
    List<double> flat, {
    double margin = 0.08,
  }) {
    var x0 = 1.0, y0 = 1.0, x1 = 0.0, y1 = 0.0;
    for (var i = 0; i < 8; i += 2) {
      x0 = math.min(x0, flat[i]);
      x1 = math.max(x1, flat[i]);
      y0 = math.min(y0, flat[i + 1]);
      y1 = math.max(y1, flat[i + 1]);
    }
    final mx = (x1 - x0) * margin, my = (y1 - y0) * margin;
    return (
      x0: math.max(0.0, x0 - mx),
      y0: math.max(0.0, y0 - my),
      x1: math.min(1.0, x1 + mx),
      y1: math.min(1.0, y1 + my),
    );
  }

  /// Maps an outline found in a crop (normalised to the crop) back to the
  /// whole photo. [cropX], [cropY], [cropW], [cropH] are the crop's integer
  /// pixel window in the [photoW] x [photoH] photo.
  static List<double> fromCrop(
    List<double> q,
    int cropX,
    int cropY,
    int cropW,
    int cropH,
    int photoW,
    int photoH,
  ) => [
    for (var i = 0; i < 8; i += 2) ...[
      (cropX + q[i] * cropW) / photoW,
      (cropY + q[i + 1] * cropH) / photoH,
    ],
  ];

  static ({int area, int top, int bottom, List<int> rowMin, List<int> rowMax})?
  _largestBlob(Float32List p, double t) {
    final seen = Uint8List(size * size);
    final stack = Int32List(size * size);
    var bestArea = 0;
    Int32List? bestMin, bestMax;
    var bestTop = 0, bestBottom = 0;
    for (var s = 0; s < size * size; s++) {
      if (seen[s] != 0 || p[s] <= t) continue;
      var sp = 0, area = 0, top = size, bottom = 0;
      final rmin = Int32List(size)..fillRange(0, size, -1);
      final rmax = Int32List(size)..fillRange(0, size, -1);
      stack[sp++] = s;
      seen[s] = 1;
      while (sp > 0) {
        final c = stack[--sp];
        final x = c % size, y = c ~/ size;
        area++;
        if (y < top) top = y;
        if (y > bottom) bottom = y;
        if (rmin[y] < 0 || x < rmin[y]) rmin[y] = x;
        if (x > rmax[y]) rmax[y] = x;
        for (var dy = -1; dy <= 1; dy++) {
          final ny = y + dy;
          if (ny < 0 || ny >= size) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final nx = x + dx;
            if (nx < 0 || nx >= size) continue;
            final n = ny * size + nx;
            if (seen[n] == 0 && p[n] > t) {
              seen[n] = 1;
              stack[sp++] = n;
            }
          }
        }
      }
      if (area > bestArea) {
        bestArea = area;
        bestMin = rmin;
        bestMax = rmax;
        bestTop = top;
        bestBottom = bottom;
      }
    }
    if (bestMin == null) return null;
    return (
      area: bestArea,
      top: bestTop,
      bottom: bestBottom,
      rowMin: bestMin,
      rowMax: bestMax!,
    );
  }

  static double _cross(
    math.Point<double> o,
    math.Point<double> a,
    math.Point<double> b,
  ) => (a.x - o.x) * (b.y - o.y) - (a.y - o.y) * (b.x - o.x);

  /// Andrew's monotone chain (counter-clockwise in a y-up frame; the same
  /// polygon, clockwise on screen).
  static List<math.Point<double>> _hull(List<math.Point<double>> points) {
    final p = [...points]
      ..sort((a, b) => a.x != b.x ? a.x.compareTo(b.x) : a.y.compareTo(b.y));
    final u = <math.Point<double>>[];
    for (final pt in p) {
      while (u.length >= 2 && _cross(u[u.length - 2], u.last, pt) <= 0) {
        u.removeLast();
      }
      u.add(pt);
    }
    final l = <math.Point<double>>[];
    for (final pt in p.reversed) {
      while (l.length >= 2 && _cross(l[l.length - 2], l.last, pt) <= 0) {
        l.removeLast();
      }
      l.add(pt);
    }
    u.removeLast();
    l.removeLast();
    return [...u, ...l];
  }

  static double _polyArea(List<math.Point<double>> v) {
    var a = 0.0;
    for (var i = 0; i < v.length; i++) {
      final p = v[i], q = v[(i + 1) % v.length];
      a += p.x * q.y - q.x * p.y;
    }
    return a.abs() / 2;
  }

  /// Intersection of line (a, b) with line (c, d); null when parallel.
  static math.Point<double>? _meet(
    math.Point<double> a,
    math.Point<double> b,
    math.Point<double> c,
    math.Point<double> d,
  ) {
    final r = b - a, s = d - c;
    final den = r.x * s.y - r.y * s.x;
    if (den.abs() < 1e-9) return null;
    final t = ((c.x - a.x) * s.y - (c.y - a.y) * s.x) / den;
    return math.Point(a.x + t * r.x, a.y + t * r.y);
  }

  /// Reduces the hull to four vertices by eliminating edges: the edge whose
  /// two neighbours, extended until they meet, add the least area is replaced
  /// by that meeting point, so a rounded or cut corner grows out to the true
  /// page corner instead of being clipped. Falls back to dropping the vertex
  /// with the smallest triangle when no pair of neighbours meets outside.
  static List<math.Point<double>> _reduceTo4(List<math.Point<double>> hull) {
    final v = [...hull];
    while (v.length > 4) {
      final n = v.length;
      var cx = 0.0, cy = 0.0;
      for (final p in v) {
        cx += p.x;
        cy += p.y;
      }
      final centre = math.Point(cx / n, cy / n);
      var best = -1;
      var bestAdd = double.infinity;
      math.Point<double>? bestPt;
      for (var i = 0; i < n; i++) {
        final a = v[(i - 1 + n) % n],
            b = v[i],
            c = v[(i + 1) % n],
            d = v[(i + 2) % n];
        final m = _meet(a, b, c, d);
        if (m == null) continue;
        // m must lie on the far side of edge b-c from the polygon.
        if (_cross(b, c, m) * _cross(b, c, centre) >= 0) continue;
        final add = _polyArea([b, m, c]);
        if (add < bestAdd) {
          bestAdd = add;
          best = i;
          bestPt = m;
        }
      }
      if (best < 0) {
        var bi = 0;
        var ba = double.infinity;
        for (var i = 0; i < n; i++) {
          final t = _polyArea([v[(i - 1 + n) % n], v[i], v[(i + 1) % n]]);
          if (t < ba) {
            ba = t;
            bi = i;
          }
        }
        v.removeAt(bi);
      } else {
        final j = (best + 1) % n;
        v[best] = bestPt!;
        v.removeAt(j);
      }
    }
    return v;
  }

  /// TL, TR, BR, BL: the four corners sorted clockwise (image coordinates, y
  /// down) by angle around their centroid, starting at the one nearest the
  /// top-left. Sorting by angle, rather than taking the extremes of x + y and y
  /// - x, avoids picking the same vertex twice on a page turned about 45
  /// degrees.
  static List<math.Point<double>> _order(List<math.Point<double>> v) {
    var cx = 0.0, cy = 0.0;
    for (final p in v) {
      cx += p.x;
      cy += p.y;
    }
    cx /= v.length;
    cy /= v.length;
    final sorted = [...v]
      ..sort(
        (a, b) => math
            .atan2(a.y - cy, a.x - cx)
            .compareTo(math.atan2(b.y - cy, b.x - cx)),
      );
    var start = 0;
    for (var i = 1; i < sorted.length; i++) {
      final s = sorted[i].x + sorted[i].y,
          t = sorted[start].x + sorted[start].y;
      if (s < t - 1e-9 ||
          ((s - t).abs() <= 1e-9 && sorted[i].y < sorted[start].y)) {
        start = i;
      }
    }
    return [
      for (var i = 0; i < sorted.length; i++)
        sorted[(start + i) % sorted.length],
    ];
  }
}
