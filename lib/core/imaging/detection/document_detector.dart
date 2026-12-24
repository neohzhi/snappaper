import 'dart:math' as math;
import 'dart:typed_data';

/// Edge/line based page detector. Works on a luminance plane only, so it can
/// run on camera preview frames as well as on photos, and it finds a page even
/// when the page and the surface are almost the same brightness (white paper on
/// a light floor), where thresholding cannot.
///
/// Idea: find the long straight edges (Hough transform), build every plausible
/// four-line quadrilateral, and keep the one whose sides are best backed by a
/// *consistent* brightness step (page brighter than surroundings on all four
/// sides, or darker on all four). Text and floor tiles give edges of both
/// polarities, so they do not satisfy that.
class DocumentDetector {
  static final Float64List _scratch = Float64List(20);
  static final Int32List _cornerLines = Int32List(8), _sideKeys = Int32List(4);
  static const double _edgeMin = 1.3; // weakest gradient (grey levels / px) treated as an edge (lowered to catch faint white-on-white)
  static const double _alignMin =
      1.1; // gradient needed along a quad side to count as support
  /// Returns TL, TR, BR, BL as normalised x,y pairs (8 doubles), or null.
  static List<double>? detect(
    Uint8List lum,
    int w,
    int h, {
    int maxLines = 18,
    bool isCard = false,
    double? expectedAspect,
  }) {
    if (w < 48 || h < 48) return null;
    final g = _Gradients(lum, w, h);
    final lines = _houghLines(g, w, h, maxLines);
    if (lines.length < 4) return null;
    return _bestQuad(
      lines,
      g,
      w,
      h,
      isCard: isCard,
      expectedAspect: expectedAspect,
    );
  }

  /// Classic Hough transform over thin edge pixels that are not inside busy
  /// (text / logo) areas. Lines are picked with a cap per orientation bucket so
  /// that faint page borders are not crowded out by a few strong ones.
  static List<_Line> _houghLines(_Gradients g, int w, int h, int maxLines) {
    const nT = 90; // 2 degree bins over 0..180
    final rMax = math.sqrt(w * w + h * h).ceil();
    final nR = 2 * rMax + 1;
    final acc = Float32List(nT * nR);
    final cosT = Float64List.fromList([
      for (var k = 0; k < nT; k++) math.cos(k * math.pi / nT),
    ]);
    final sinT = Float64List.fromList([
      for (var k = 0; k < nT; k++) math.sin(k * math.pi / nT),
    ]);

    final sparse = g.sparseEdges(w, h);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        if (sparse[i] == 0) continue;
        final m = g.mag[i];
        var phi = math.atan2(g.gy[i], g.gx[i]);
        if (phi < 0) phi += math.pi;
        final k0 = (phi / math.pi * nT).round();

        // CamScanner-style Specular Glare attenuation:
        // Sharp brightness steps bordering a saturated glare hotspot (overhead reflection)
        // are specular artifacts, NOT true document borders. Attenuate their voting weight.
        final bool isGlareBorder =
            g.isGlare(i) ||
            g.isGlare(i - 1) ||
            g.isGlare(i + 1) ||
            g.isGlare(i - w) ||
            g.isGlare(i + w);
        final wgt = isGlareBorder
            ? math.min(m * 0.20, 3.0)
            : (m > 30.0 ? 30.0 : m);

        for (var dk = -4; dk <= 4; dk++) {
          final k = (k0 + dk) % nT;
          final kk = k < 0 ? k + nT : k;
          final rho = x * cosT[kk] + y * sinT[kk];
          acc[kk * nR + rho.round() + rMax] += wgt * (1.0 - dk.abs() * 0.18);
        }
      }
    }

    var maxAcc = 0.0;
    for (var i = 0; i < acc.length; i++) {
      if (acc[i] > maxAcc) maxAcc = acc[i];
    }
    if (maxAcc <= 0) return const [];
    final minW = math.max(0.04 * maxAcc, 0.16 * math.min(w, h));

    double at(int k, int r) {
      var kk = k, rr = r;
      if (kk < 0) {
        kk += nT;
        rr = -rr + 2 * rMax;
      }
      if (kk >= nT) {
        kk -= nT;
        rr = -rr + 2 * rMax;
      }
      if (rr < 0 || rr >= nR) return 0;
      return acc[kk * nR + rr];
    }

    final peaks = <_Line>[];
    for (var k = 0; k < nT; k++) {
      for (var r = 0; r < nR; r++) {
        final v = acc[k * nR + r];
        if (v < minW) continue;
        var isMax = true;
        // Interior cells (no angle wrap, no rho edge): plain indexing, same test.
        final interior = k >= 3 && k < nT - 3 && r >= 4 && r < nR - 4;
        for (var dk = -3; dk <= 3 && isMax; dk++) {
          for (var dr = -4; dr <= 4; dr++) {
            if (dk == 0 && dr == 0) continue;
            final o = interior
                ? acc[(k + dk) * nR + r + dr]
                : at(k + dk, r + dr);
            if (o > v || (o == v && (dk < 0 || (dk == 0 && dr < 0)))) {
              isMax = false;
              break;
            }
          }
        }
        if (isMax) peaks.add(_Line(cosT[k], sinT[k], (r - rMax).toDouble(), v));
      }
    }
    peaks.sort((a, b) => b.weight.compareTo(a.weight));

    final out = <_Line>[];
    final bucket = List<int>.filled(15, 0); // 12 degree buckets
    for (final p in peaks) {
      var ang = math.atan2(p.s, p.c);
      if (ang < 0) ang += math.pi;
      final bi = (ang / math.pi * 15).floor() % 15;
      if (bucket[bi] >= 5) continue;
      var dup = false;
      for (final q in out) {
        final dot = p.c * q.c + p.s * q.s;
        if (dot.abs() > 0.9945) {
          final d = (p.rho - (dot < 0 ? -q.rho : q.rho)).abs();
          if (d < 6) {
            dup = true;
            break;
          }
        }
      }
      if (dup) continue;
      out.add(p);
      bucket[bi]++;
      if (out.length >= maxLines) break;
    }
    return out;
  }

  /// Card mode pairing: partners kept per line and the pair budget (see
  /// _bestQuad).
  static const int _cardPartners = 4;
  static const int _cardMaxPairs = 110;

  /// The best few DISTINCT outlines, best (by the detector's own score) first;
  /// the first is what [detect] returns. The detector's score is overconfident
  /// when it is wrong, so callers can re-rank these with an independent measure
  /// (QuadEvidence.confidence): the right outline of two overlapping sheets can
  /// sit a few ranks below an outer one. Costs one more detection run.
  static List<List<double>> detectPool(
    Uint8List lum,
    int w,
    int h, {
    int maxLines = 18,
    bool isCard = false,
    double? expectedAspect,
    int k = 12,
  }) {
    if (w < 48 || h < 48) return const [];
    final g = _Gradients(lum, w, h);
    final lines = _houghLines(g, w, h, maxLines);
    if (lines.length < 4) return const [];
    final pool = <(double, List<double>)>[];
    _bestQuad(
      lines,
      g,
      w,
      h,
      isCard: isCard,
      expectedAspect: expectedAspect,
      pool: pool,
    );
    pool.sort((a, b) => b.$1.compareTo(a.$1));
    final diag = math.sqrt(w * w + h * h.toDouble());
    final out = <List<double>>[];
    for (final c in pool) {
      var distinct = true;
      for (final o in out) {
        var d = 0.0;
        for (var i = 0; i < 4; i++) {
          final dx = (c.$2[2 * i] - o[2 * i]) * w,
              dy = (c.$2[2 * i + 1] - o[2 * i + 1]) * h;
          d += math.sqrt(dx * dx + dy * dy);
        }
        if (d / 4 / diag < 0.015) {
          distinct = false;
          break;
        }
      }
      if (distinct) out.add(c.$2);
      if (out.length >= k) break;
    }
    return out;
  }

  static List<double>? _bestQuad(
    List<_Line> lines,
    _Gradients g,
    int w,
    int h, {
    bool isCard = false,
    double? expectedAspect,
    List<(double, List<double>)>? pool,
  }) {
    final minDim = math.min(w, h).toDouble();
    final frameArea = (w * h).toDouble();
    final targetAspect = expectedAspect ?? (isCard ? 1.586 : 1.414);

    // "Parallel-ish" pairs that are far enough apart to be opposite sides.
    // Convergence up to ~45 degrees allowed so perspective shots work reliably.
    final pairs = <(int, int)>[];
    final minSep = isCard ? 0.04 * minDim : 0.06 * minDim;
    // Every line keeps its few MOST parallel partners (documents and cards alike).
    // Taking the first pairs in line-strength order would let the strongest 2-3 lines
    // use the whole budget (a line pairs with every other line up to ~55 degrees
    // away before it reaches its own opposite edge), so when those were a desk edge
    // or a door frame the page's outline was never even built.
    final seen = <int>{};
    for (var i = 0; i < lines.length; i++) {
      final cand = <(double, int)>[];
      for (var j = 0; j < lines.length; j++) {
        if (j == i) continue;
        final a = lines[i], b = lines[j];
        final dot = a.c * b.c + a.s * b.s;
        if (dot.abs() < 0.58) continue;
        final sep = (a.rho - (dot < 0 ? -b.rho : b.rho)).abs();
        if (sep < minSep) continue;
        cand.add((dot.abs(), j));
      }
      cand.sort(
        (x, y) => y.$1 != x.$1 ? y.$1.compareTo(x.$1) : x.$2.compareTo(y.$2),
      );
      for (var k = 0; k < math.min(_cardPartners, cand.length); k++) {
        final j = cand[k].$2;
        final key = i < j ? i * 1000 + j : j * 1000 + i;
        if (seen.add(key)) pairs.add(i < j ? (i, j) : (j, i));
      }
      if (pairs.length >= _cardMaxPairs) break;
    }

    double bestScore = 0;
    List<double>? best;
    final memo = <int, Float64List>{};
    for (var p = 0; p < pairs.length; p++) {
      final (a1, a2) = pairs[p];
      for (var q = p + 1; q < pairs.length; q++) {
        final (b1, b2) = pairs[q];
        if (b1 == a1 || b1 == a2 || b2 == a1 || b2 == a2) continue;
        final la = lines[a1], lb = lines[b1];
        if ((la.c * lb.c + la.s * lb.s).abs() > 0.85) continue; // ~32..148 deg

        final pts = <math.Point<double>>[];
        final c1 = _intersect(lines[a1], lines[b1]);
        final c2 = _intersect(lines[a1], lines[b2]);
        final c3 = _intersect(lines[a2], lines[b2]);
        final c4 = _intersect(lines[a2], lines[b1]);
        if (c1 == null || c2 == null || c3 == null || c4 == null) continue;
        pts.addAll([c1, c2, c3, c4]);

        if (!_plausible(pts, w, h, minDim, frameArea, isCard: isCard)) continue;
        final area = _area(pts);
        if (area < 0) pts.setAll(0, pts.reversed.toList());
        final a = area.abs();

        // Side identities for the per-frame cache: corner k of [pts] is the
        // crossing of two lines; a side is (shared line, other line at its
        // start, other line at its end).
        final cl = _cornerLines;
        cl[0] = a1;
        cl[1] = b1;
        cl[2] = a1;
        cl[3] = b2;
        cl[4] = a2;
        cl[5] = b2;
        cl[6] = a2;
        cl[7] = b1;
        final rev = area < 0;
        for (var k = 0; k < 4; k++) {
          final from = rev ? 3 - k : k,
              to = rev ? 3 - ((k + 1) % 4) : (k + 1) % 4;
          final fa = cl[from * 2],
              fb = cl[from * 2 + 1],
              ta = cl[to * 2],
              tb = cl[to * 2 + 1];
          final shared = (fa == ta || fa == tb) ? fa : fb;
          final fromOther = shared == fa ? fb : fa,
              toOther = shared == ta ? tb : ta;
          _sideKeys[k] = (shared * 1024 + fromOther) * 1024 + toOther;
        }
        final s = _support(pts, g, w, h, keys: _sideKeys, memo: memo);
        if (s == null) continue;

        // Tolerance for white-on-white and light reflections:
        // If 3 sides have strong support (mean >= 0.38), allow the 4th glare-washed side down to 0.12.
        final minAllowed = s.mean >= 0.38 ? 0.12 : 0.18;
        if (s.mean < 0.28 || s.min < minAllowed) continue;

        final s0x = pts[1].x - pts[0].x, s0y = pts[1].y - pts[0].y;
        final s1x = pts[2].x - pts[1].x, s1y = pts[2].y - pts[1].y;
        final s2x = pts[3].x - pts[2].x, s2y = pts[3].y - pts[2].y;
        final s3x = pts[0].x - pts[3].x, s3y = pts[0].y - pts[3].y;
        final len0 = math.sqrt(s0x * s0x + s0y * s0y);
        final len1 = math.sqrt(s1x * s1x + s1y * s1y);
        final len2 = math.sqrt(s2x * s2x + s2y * s2y);
        final len3 = math.sqrt(s3x * s3x + s3y * s3y);
        final avgW = (len0 + len2) / 2.0;
        final avgH = (len1 + len3) / 2.0;
        final aspect = avgW > avgH
            ? (avgW / math.max(avgH, 1.0))
            : (avgH / math.max(avgW, 1.0));

        final areaNorm = (a / frameArea).clamp(0.04, 1.0);
        final isCardCandidate =
            isCard || (aspect >= 1.35 && aspect <= 1.80 && areaNorm < 0.50);

        var aspectBonus = 1.0;
        if (isCard || expectedAspect != null) {
          final diff = (aspect - targetAspect).abs();
          if (diff < 0.12) {
            aspectBonus = 1.45; // exact card ratio match bonus
          } else if (diff < 0.25) {
            aspectBonus = 1.25;
          } else if (diff > 0.45) {
            aspectBonus = 0.60;
          }
        } else {
          if (aspect >= 1.20 && aspect <= 1.65) {
            aspectBonus = 1.30; // standard document ratio bonus
          } else if (aspect > 1.90) {
            aspectBonus = 0.65; // penalty for non-document irregular shapes
          }
        }

        final double areaFactor;
        if (isCard) {
          // Cards occupy ~12% to 45% of the frame; penalize giant background frames
          const targetCardArea = 0.28;
          final dist = (areaNorm - targetCardArea).abs();
          areaFactor = (1.0 - math.min(dist * 1.5, 0.45));
        } else {
          areaFactor = math.pow(areaNorm, 0.20).toDouble();
        }

        final score = s.mean * math.pow(s.min, 0.75) * aspectBonus * areaFactor;
        if (pool != null && score > 0) {
          // Same acceptance test as the winner below, so the pool only holds
          // outlines the detector itself would have accepted.
          final of = _outsideStrongFraction(pts, g, w, h);
          if (of <= (isCardCandidate ? 0.96 : 0.76)) {
            pool.add((score, _toTlTrBrBl(pts, w, h, g: g)));
          }
        }
        if (score > bestScore) {
          // A text document has internal text edges, so outside edges should
          // not dominate. A black bank card or minimalist ID has almost no
          // internal edges while the desk may have wood grain, laptop edges or
          // shadows, so cards must not be rejected by the strict 0.75 outside
          // threshold.
          final outsideFrac = _outsideStrongFraction(pts, g, w, h);
          final maxAllowedOutside = isCardCandidate ? 0.96 : 0.76;
          if (outsideFrac > maxAllowedOutside) continue;

          bestScore = score;
          best = _toTlTrBrBl(pts, w, h, g: g);
        }
      }
    }
    return best;
  }

  /// Fraction of strong edge pixels (text, logos, figures) that lie OUTSIDE the
  /// quad. A real page contains most of the busy content of the picture; a
  /// smaller rectangle cut through the middle of the text does not.
  static double _outsideStrongFraction(
    List<math.Point<double>> pts,
    _Gradients g,
    int w,
    int h,
  ) {
    final p = _area(pts) >= 0 ? pts : pts.reversed.toList();
    final abx = List<double>.filled(4, 0), aby = List<double>.filled(4, 0);
    final invLen = List<double>.filled(4, 0);
    for (var k = 0; k < 4; k++) {
      final a = p[k], b = p[(k + 1) % 4];
      final dx = b.x - a.x, dy = b.y - a.y;
      abx[k] = dx;
      aby[k] = dy;
      final len = math.sqrt(dx * dx + dy * dy);
      invLen[k] = len > 1e-4 ? 1.0 / len : 0.0;
    }

    var inside = 0, outside = 0;
    for (var y = 2; y < h - 2; y += 2) {
      final row = y * w;
      for (var x = 2; x < w - 2; x += 2) {
        if (g.mag[row + x] < 10.0) continue;
        var ok = true;
        for (var k = 0; k < 4 && ok; k++) {
          final a = p[k];
          final cross = abx[k] * (y - a.y) - aby[k] * (x - a.x);
          if (cross * invLen[k] < -4.0) ok = false;
        }
        if (ok) {
          inside++;
        } else {
          outside++;
        }
      }
    }
    final total = inside + outside;
    return total == 0 ? 0 : outside / total;
  }

  static math.Point<double>? _intersect(_Line a, _Line b) {
    final det = a.c * b.s - a.s * b.c;
    if (det.abs() < 0.16) return null;
    return math.Point(
      (a.rho * b.s - a.s * b.rho) / det,
      (a.c * b.rho - a.rho * b.c) / det,
    );
  }

  static double _area(List<math.Point<double>> p) {
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4];
      s += a.x * b.y - b.x * a.y;
    }
    return s / 2;
  }

  static bool _plausible(
    List<math.Point<double>> p,
    int w,
    int h,
    double minDim,
    double frameArea, {
    bool isCard = false,
  }) {
    for (final c in p) {
      if (c.x < -0.16 * w ||
          c.x > 1.16 * w ||
          c.y < -0.16 * h ||
          c.y > 1.16 * h) {
        return false;
      }
    }
    final area = _area(p).abs();
    // Allow ID cards & bank cards down to 3.5% of frame, full documents up to 135%
    final minArea = isCard ? 0.035 * frameArea : 0.05 * frameArea;
    if (area < minArea || area > 1.35 * frameArea) return false;
    final sign = _area(p) >= 0 ? 1.0 : -1.0;
    for (var i = 0; i < 4; i++) {
      final a = p[i], b = p[(i + 1) % 4], c = p[(i + 2) % 4];
      final abx = b.x - a.x, aby = b.y - a.y, bcx = c.x - b.x, bcy = c.y - b.y;
      final cross = (abx * bcy - aby * bcx) * sign;
      if (cross <= 0) return false;
      final lab = math.sqrt(abx * abx + aby * aby),
          lbc = math.sqrt(bcx * bcx + bcy * bcy);
      final minSide = isCard ? 0.05 * minDim : 0.08 * minDim;
      if (lab < minSide || lbc < minSide) return false;
      final cosA =
          -(abx * bcx + aby * bcy) / (lab * lbc); // interior angle at b
      final ang = math.acos(cosA.clamp(-1.0, 1.0)) * 180 / math.pi;
      // Allow perspective foreshortening (angles between 35 deg and 145 deg)
      if (ang < 35 || ang > 145) return false;
    }
    return true;
  }

  /// [keys] / [memo] (both or neither): identity of each side of [pts] (the three
  /// lines that define it, in walking order) and a cache of the per-side counts
  /// for this frame. Quads built from the same lines share sides; the counts of a
  /// side depend only on its end points and direction, so reusing them gives
  /// exactly the numbers a fresh evaluation would.
  static _Support? _support(
    List<math.Point<double>> pts,
    _Gradients g,
    int w,
    int h, {
    Int32List? keys,
    Map<int, Float64List>? memo,
  }) {
    // pts are in either winding; make clockwise (y down) for outward normals
    // (indexing instead of building a reversed copy).
    final flip = _area(pts) < 0;
    // Counters live in one reusable scratch buffer (isolate-local, never shared
    // across calls): this runs for hundreds of candidate quads per frame.
    final sc = _scratch;
    sc.fillRange(0, 20, 0.0);
    // sc layout: [0..3] positive-edge counts, [4..7] negative, [8..11] glare, [12..15] counted, [16..19] nominal
    final useMemo = memo != null && keys != null && !flip;
    for (var k = 0; k < 4; k++) {
      if (useMemo) {
        final hit = memo[keys[k]];
        if (hit != null) {
          sc[k] = hit[0];
          sc[4 + k] = hit[1];
          sc[8 + k] = hit[2];
          sc[12 + k] = hit[3];
          sc[16 + k] = hit[4];
          continue;
        }
      }
      final a = flip ? pts[3 - k] : pts[k],
          b = flip ? pts[3 - ((k + 1) % 4)] : pts[(k + 1) % 4];
      final dx = b.x - a.x, dy = b.y - a.y;
      final len = math.sqrt(dx * dx + dy * dy);
      final nx = dy / len, ny = -dx / len; // outward for clockwise in y-down
      final steps = (len * 0.84).floor();
      sc[16 + k] = steps.toDouble();
      for (var s = 0; s < steps; s++) {
        final t = 0.08 + 0.84 * (s / steps);
        final x = a.x + dx * t, y = a.y + dy * t;
        if (x < 3 || y < 3 || x > w - 4 || y > h - 4) continue;
        sc[12 + k]++;
        var bestPos = false, bestNeg = false;
        var inGlareZone = false;
        for (var o = -2; o <= 2; o++) {
          final xi = (x + nx * o).round(), yi = (y + ny * o).round();
          if (xi < 1 || yi < 1 || xi >= w - 1 || yi >= h - 1) continue;
          final i = yi * w + xi;
          if (g.isGlare(i)) inGlareZone = true;
          final gn = g.gx[i] * nx + g.gy[i] * ny;
          final m = g.mag[i];
          if (m < 1e-6 || gn.abs() < 0.72 * m) {
            continue; // not aligned with the side
          }
          if (gn >= DocumentDetector._alignMin) bestPos = true;
          if (gn <= -DocumentDetector._alignMin) bestNeg = true;
        }
        if (inGlareZone && !bestPos && !bestNeg) {
          // Specular reflection washed out physical edge; treat as neutral-supported
          sc[8 + k]++;
        }
        if (bestPos) sc[k]++;
        if (bestNeg) sc[4 + k]++;
      }
      if (useMemo) {
        memo[keys[k]] = Float64List.fromList([
          sc[k],
          sc[4 + k],
          sc[8 + k],
          sc[12 + k],
          sc[16 + k],
        ]);
      }
    }
    // Each side may have its own polarity (a floor can be lighter than the
    // page on one side and darker on another; black card is darker than desk).
    // Glare points are added to the dominant edge polarity to prevent glare dropout.
    var mean = 0.0, mn = 1.0;
    for (var k = 0; k < 4; k++) {
      final hi = math.max(sc[k], sc[4 + k]) + sc[8 + k] * 0.85;
      final lo = math.min(sc[k], sc[4 + k]);
      final f = _frac(hi - 0.4 * lo, sc[12 + k], sc[16 + k]);
      mean += f;
      if (f < mn) mn = f;
    }
    return _Support(mean / 4, mn);
  }

  /// Fraction of a side backed by an edge. A side that is mostly outside the
  /// picture (page bigger than the frame) cannot be judged: treat as neutral.
  static double _frac(double sup, double counted, double nominal) {
    if (nominal <= 0) return 0;
    if (counted < 0.3 * nominal) return 0.6;
    return sup / counted;
  }

  static List<double> _toTlTrBrBl(
    List<math.Point<double>> pts,
    int w,
    int h, {
    _Gradients? g,
  }) {
    final p = _area(pts) >= 0 ? List.of(pts) : pts.reversed.toList();
    // Start at the vertex closest to the top-left corner.
    var start = 0;
    var best = double.infinity;
    for (var i = 0; i < 4; i++) {
      final v = p[i].x + p[i].y;
      if (v < best) {
        best = v;
        start = i;
      }
    }

    final corners = <math.Point<double>>[];
    for (var i = 0; i < 4; i++) {
      corners.add(p[(start + i) % 4]);
    }

    // CamScanner-style Geometry Sanity Check:
    // Prevent the "big space underneath one corner" bug caused by shadows
    // or underlying stacked paper pulling one bottom corner way down.
    var tl = corners[0], tr = corners[1], br = corners[2], bl = corners[3];
    final leftH = bl.y - tl.y;
    final rightH = br.y - tr.y;

    // If one side is more than 30% longer than the other, check for an outlier bottom corner
    if (g != null && (leftH - rightH).abs() > 0.25 * math.max(leftH, rightH)) {
      if (rightH > leftH * 1.30) {
        // BR shot way down into a shadow or stacked paper underneath.
        // Search upward along the right vertical line for the true paper edge transition.
        final targetY = tr.y + leftH; // expected Y based on left side
        var bestSeamY = targetY;
        var maxGrad = 0.0;
        final checkX = br.x.round().clamp(1, w - 2);
        for (
          var testY = (tr.y + leftH * 0.85).round();
          testY <= br.y.round();
          testY++
        ) {
          if (testY < 1 || testY >= h - 1) continue;
          final m = g.mag[testY * w + checkX];
          if (m > maxGrad) {
            maxGrad = m;
            bestSeamY = testY.toDouble();
          }
        }
        br = math.Point(br.x, bestSeamY);
      } else if (leftH > rightH * 1.30) {
        // BL shot way down into a shadow or stacked paper underneath.
        final targetY = tl.y + rightH;
        var bestSeamY = targetY;
        var maxGrad = 0.0;
        final checkX = bl.x.round().clamp(1, w - 2);
        for (
          var testY = (tl.y + rightH * 0.85).round();
          testY <= bl.y.round();
          testY++
        ) {
          if (testY < 1 || testY >= h - 1) continue;
          final m = g.mag[testY * w + checkX];
          if (m > maxGrad) {
            maxGrad = m;
            bestSeamY = testY.toDouble();
          }
        }
        bl = math.Point(bl.x, bestSeamY);
      }
      corners[2] = br;
      corners[3] = bl;
    }

    final out = <double>[];
    for (var i = 0; i < 4; i++) {
      var c = corners[i];
      // Sub-pixel snap of the corner onto the gradient peak.
      if (g != null) {
        var bestMag = 0.0;
        var bestX = c.x, bestY = c.y;
        final cx = c.x.round(), cy = c.y.round();
        for (var dy = -3; dy <= 3; dy++) {
          final ny = cy + dy;
          if (ny < 1 || ny >= h - 1) continue;
          final row = ny * w;
          for (var dx = -3; dx <= 3; dx++) {
            final nx = cx + dx;
            if (nx < 1 || nx >= w - 1) continue;
            final m = g.mag[row + nx];
            if (m > bestMag) {
              bestMag = m;
              bestX = nx.toDouble();
              bestY = ny.toDouble();
            }
          }
        }
        if (bestMag > 12.0) {
          c = math.Point(c.x * 0.4 + bestX * 0.6, c.y * 0.4 + bestY * 0.6);
        }
      }
      out.add((c.x / w).clamp(0.0, 1.0));
      out.add((c.y / h).clamp(0.0, 1.0));
    }
    return out;
  }
}

class _Line {
  _Line(this.c, this.s, this.rho, this.weight);
  final double c, s, rho, weight; // c*x + s*y = rho
}

class _Support {
  _Support(this.mean, this.min);
  final double mean, min;
}

class _Gradients {
  _Gradients(Uint8List lum, int w, int h)
    : gx = Float32List(w * h),
      gy = Float32List(w * h),
      mag = Float32List(w * h),
      glare = Uint8List(w * h) {
    // Glare hotspots (lum >= 246) cause false edges and wash out real borders.
    for (var i = 0; i < lum.length; i++) {
      if (lum[i] >= 246) glare[i] = 1;
    }

    // Low-contrast scenes (white paper on a white floor or table): check the
    // dynamic range in the upper quadrant of the histogram.
    var minL = 255, maxL = 0;
    var highCount = 0;
    for (var i = 0; i < lum.length; i += 4) {
      final v = lum[i];
      if (v < minL) minL = v;
      if (v > maxL) maxL = v;
      if (v > 180) highCount++;
    }
    final isWhiteOnWhite =
        minL > 90 && (maxL - minL) < 145 && (highCount * 4 / lum.length) > 0.40;

    if (!isWhiteOnWhite) {
      _sobelExact(lum, w, h);
      return;
    }

    // White-on-white scenes: stretch the dynamic range first, through a
    // 256-entry table instead of a divide per sample.
    final span = math.max(1, maxL - minL);
    final lut = Float64List(256);
    for (var v = 0; v < 256; v++) {
      lut[v] = ((v.toDouble() - minL) / span) * 255.0;
    }
    final tmp = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final xm1 = x == 0 ? 0 : x - 1;
        final xp1 = x == w - 1 ? w - 1 : x + 1;
        tmp[row + x] =
            (lut[lum[row + xm1]] +
                2.0 * lut[lum[row + x]] +
                lut[lum[row + xp1]]) /
            4.0;
      }
    }

    final b = Float32List(w * h);
    for (var y = 0; y < h; y++) {
      final ym1 = (y == 0 ? 0 : y - 1) * w;
      final row = y * w;
      final yp1 = (y == h - 1 ? h - 1 : y + 1) * w;
      for (var x = 0; x < w; x++) {
        b[row + x] = (tmp[ym1 + x] + 2.0 * tmp[row + x] + tmp[yp1 + x]) / 4.0;
      }
    }

    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        final sx =
            ((b[i - w + 1] + 2 * b[i + 1] + b[i + w + 1]) -
                (b[i - w - 1] + 2 * b[i - 1] + b[i + w - 1])) /
            8.0;
        final sy =
            ((b[i + w - 1] + 2 * b[i + w] + b[i + w + 1]) -
                (b[i - w - 1] + 2 * b[i - w] + b[i - w + 1])) /
            8.0;
        gx[i] = sx;
        gy[i] = sy;
        mag[i] = math.sqrt(sx * sx + sy * sy);
      }
    }
  }
  final Float32List gx, gy, mag;

  /// Blur [1,2,1]/4 twice and Sobel/8, in integer arithmetic. Bit-identical to
  /// the float code for a plain (not range-expanded) plane: every intermediate
  /// value is a small dyadic number, exact in float32 and double, so
  /// numerator / 128 reproduces it. No per-pixel clamp calls, no float
  /// temporaries (two Int16 planes instead of two Float32 planes).
  void _sobelExact(Uint8List lum, int w, int h) {
    final t = Int16List(w * h); // horizontal sums v1 + 2 v2 + v3, 0..1020
    for (var y = 0; y < h; y++) {
      final row = y * w;
      if (w == 1) {
        t[row] = lum[row] * 4;
        continue;
      }
      t[row] = lum[row] * 3 + lum[row + 1];
      for (var x = 1; x < w - 1; x++) {
        t[row + x] = lum[row + x - 1] + 2 * lum[row + x] + lum[row + x + 1];
      }
      t[row + w - 1] = lum[row + w - 2] + lum[row + w - 1] * 3;
    }
    final b = Int16List(
      w * h,
    ); // vertical sums of t, 0..4080 (= 16 x the blurred value)
    for (var y = 0; y < h; y++) {
      final up = (y == 0 ? 0 : y - 1) * w,
          row = y * w,
          dn = (y == h - 1 ? h - 1 : y + 1) * w;
      for (var x = 0; x < w; x++) {
        b[row + x] = t[up + x] + 2 * t[row + x] + t[dn + x];
      }
    }
    const k = 1.0 / 128.0; // exact power of two
    for (var y = 1; y < h - 1; y++) {
      var i = y * w + 1;
      for (var x = 1; x < w - 1; x++, i++) {
        final nx =
            (b[i - w + 1] + 2 * b[i + 1] + b[i + w + 1]) -
            (b[i - w - 1] + 2 * b[i - 1] + b[i + w - 1]);
        final ny =
            (b[i + w - 1] + 2 * b[i + w] + b[i + w + 1]) -
            (b[i - w - 1] + 2 * b[i - w] + b[i - w + 1]);
        final sx = nx * k, sy = ny * k;
        gx[i] = sx;
        gy[i] = sy;
        mag[i] = math.sqrt(sx * sx + sy * sy);
      }
    }
  }

  final Uint8List glare;

  bool isGlare(int i) => i >= 0 && i < glare.length && glare[i] == 1;

  /// 1 for thin (non-maximum-suppressed) edge pixels that are NOT inside a
  /// busy area (text, logos, figures). A page border is a lone line; text is a
  /// dense cloud of edges. Hough only listens to the lone lines.
  Uint8List? _sparse;
  Uint8List sparseEdges(int w, int h) {
    final cached = _sparse;
    if (cached != null) return cached;
    final thin = Uint8List(w * h);
    for (var y = 1; y < h - 1; y++) {
      for (var x = 1; x < w - 1; x++) {
        final i = y * w + x;
        final m = mag[i];
        if (m < DocumentDetector._edgeMin) continue;
        // Compare with the two neighbours along the gradient direction.
        final ax = gx[i].abs(), ay = gy[i].abs();
        int n1, n2;
        if (ay <= 0.4142 * ax) {
          n1 = i - 1;
          n2 = i + 1;
        } else if (ax <= 0.4142 * ay) {
          n1 = i - w;
          n2 = i + w;
        } else if ((gx[i] > 0) == (gy[i] > 0)) {
          n1 = i - w - 1;
          n2 = i + w + 1;
        } else {
          n1 = i - w + 1;
          n2 = i + w - 1;
        }
        if (m >= mag[n1] && m > mag[n2]) thin[i] = 1;
      }
    }
    // Local density of STRONG thin edges (text/logos are strong; floor noise
    // and a faint page border are not) with an integral image, window 11x11.
    final ii = Int32List((w + 1) * (h + 1));
    for (var y = 0; y < h; y++) {
      var row = 0;
      for (var x = 0; x < w; x++) {
        row += (thin[y * w + x] == 1 && mag[y * w + x] >= 8.0) ? 1 : 0;
        ii[(y + 1) * (w + 1) + x + 1] = ii[y * (w + 1) + x + 1] + row;
      }
    }
    const r = 5;
    final out = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final y0 = y - r < 0 ? 0 : y - r, y1 = y + r + 1 > h ? h : y + r + 1;
      for (var x = 0; x < w; x++) {
        if (thin[y * w + x] == 0) continue;
        final x0 = x - r < 0 ? 0 : x - r, x1 = x + r + 1 > w ? w : x + r + 1;
        final cnt =
            ii[y1 * (w + 1) + x1] -
            ii[y0 * (w + 1) + x1] -
            ii[y1 * (w + 1) + x0] +
            ii[y0 * (w + 1) + x0];
        final area = (y1 - y0) * (x1 - x0);
        if (cnt / area < 0.17) out[y * w + x] = 1;
      }
    }
    return _sparse = out;
  }
}
