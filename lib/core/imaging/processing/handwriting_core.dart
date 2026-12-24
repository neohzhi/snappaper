import 'dart:math' as math;
import 'dart:typed_data';

import 'package:snappaper/core/imaging/processing/image_filters.dart'
    show PaperBackground;

/// Removes pen strokes from a page and puts clean paper back. Pure Dart on raw
/// RGB bytes (no Flutter, no image package), so it runs in an isolate and can
/// be tested on plain bytes.
///
/// Two ways to tell "ink" from the page:
///  * [clean] with `coloured: true`: ink is anything clearly coloured next to
///    the local paper colour (blue, red, green, purple pens). Black and
///    blue-black ink, black print and grey pencil are not touched.
///  * [clean] with `coloured: false`: ink is anything clearly darker than the
///    local paper (black or blue-black pen, dark pencil). Printed black text is
///    just as dark, so it goes too; use it on pages that hold handwriting only
///    (notebook paper, a blank form). Faint ruled lines stay.
///
/// How:
/// 1. Each pixel is compared with the local paper colour (the same grid the
///    filters use), so shadows and warm paper are not ink.
/// 2. A strict test finds sure ink, a loose test grows it over the soft edge of
///    each stroke (hysteresis).
/// 3. Only thin things are ink: a connected shape that holds a solid block
///    wider than a pen stroke (a finger, a photo, a logo, a dark border) is
///    left alone.
/// 4. The strokes are grown a little and every row is filled by running the
///    pixels on its two sides across the gap. A ruled line that a stroke
///    crossed is joined up again; blank paper stays blank. Paper grain is
///    added so the patch does not look smooth.
///
/// Known limits: a straight line drawn by hand that touches a printed line is
/// taken for part of it and stays (take it out with the Eraser); a printed line
/// that lies wholly inside the brush goes with the writing.
class HandwritingCore {
  /// Sure ink, as a share of the local paper brightness (dark mode).
  static const double darkSeed = 0.62;

  /// Ink edge, anti-aliasing and thin light strokes (dark mode). Printed ruled
  /// lines are lighter than this on ordinary notebook paper.
  static const double darkGrow = 0.76;

  /// Coloured ink. How tinted a stroke looks falls as it gets thinner (paper
  /// shows through and adds neutral light), but the colour spread divided by the
  /// darkness (1 - brightness against the paper) does not: 0.02-0.05 for black
  /// print, pen and pencil, 0.5 and up for blue, red, green or purple pens. A
  /// pixel above [colourStrong] is coloured ink, and a connected stroke is kept
  /// when [colourSeedShare] of it is such pixels. The ink edge and the tinted
  /// halo that JPEG chroma subsampling spreads around a stroke are taken when
  /// slightly tinted ([colourHalo]). Dark ink with only a slight tint
  /// (blue-black) cannot be told from tinted print (navy or grey toner under a
  /// warm light), so it is left to the brush.
  static const double colourStrong = 0.50;
  static const double colourStrongV = 0.90;
  static const double colourStrongSpread = 0.08;
  static const double colourGrowV = 0.95;
  static const double colourHalo = 0.05;
  static const double colourSeedShare = 0.30;

  /// A straight run of coloured pixels this long (share of the page across) is a
  /// ruled line, not ink; a pen stroke crossing it may break it by [rulingGap].
  static const double rulingLength = 0.20;
  static const double rulingGap = 0.08;

  /// Share of such a run that must be coloured: a ruled line is nearly solid,
  /// the pen strokes along a line of writing are not.
  static const double rulingFill = 0.55;

  /// Brushed colour must be this much darker than paper (ruled lines are not).
  static const double colourBrushV = 0.80;

  /// Brushed area: the person chose where to look, so paler pen counts too
  /// (sure ink and ink edge, against the local paper). Printed lines are
  /// found as described at [_lineGuard].
  static const double brushSeed = 0.78;
  static const double brushGrow = 0.93;
  static const double lineMin = 0.05;
  static const double lineFill = 0.85;
  static const double linePaleV = 0.97;
  static const double lineDarkV = 0.55;

  /// Tilts (rows per column; 0.017 is one degree) tried for printed lines.
  static const List<double> lineTilts = [-0.1, -0.05, 0.0, 0.05, 0.1];

  /// Thickest stroke that is still ink, as a share of the long side.
  static const double maxStrokeFrac = 0.0045;

  /// How far the ink is grown before it is filled, as a share of the long side.
  static const double growFrac = 0.0016;

  /// Below this share of the page nothing is changed (no ink to speak of).
  static const double minShare = 0.0003;

  /// Above this share it is not handwriting (a dark picture, a photo of a
  /// screen): nothing is changed. Coloured ink is held to a lower limit: a page
  /// that is a tenth coloured is coloured print (a poster, a menu with colour
  /// art). A page of dense pen writing is about 5 %, so a coloured menu still
  /// gets through: the person sees before / after and decides.
  static const double maxShare = 0.25;
  static const double maxColourShare = 0.10;

  /// Removes the ink from [rgb] ([w] x [h], 3 bytes a pixel) in place. Returns
  /// the share (0..1) of the page that was filled, or 0 when the page was left
  /// as it was.
  ///
  /// With [region] (a w x h mask, non-zero = brushed by the person) only ink
  /// inside it is taken, dark and coloured alike, and the page-wide guards
  /// (too little, too much) do not apply: the person chose where to look, so
  /// print outside the brush is never touched. Without it the whole page is
  /// searched by [coloured] (colour only) or dark ink.
  static double clean(
    Uint8List rgb,
    int w,
    int h, {
    required bool coloured,
    Uint8List? region,
  }) {
    if (w < 64 || h < 64) return 0;
    final n = w * h;
    final long = math.max(w, h);
    final scoped = region != null;
    final _Grid bg;
    if (scoped) {
      // Brushed: shadows and dense writing must not make ink look pale.
      bg = _paperGrid(rgb, w, h, null, topShare: 0.4, dilate: true);
    } else {
      final b = PaperBackground.estimate(rgb, w, h);
      bg = _Grid(b.gw, b.gh, b.cell, b.r, b.g, b.b);
    }
    final useColour = coloured || scoped;

    // 1. brightness (v) and colour spread (c) against the local paper, 8-bit.
    final vq = Uint8List(n);
    final cq = useColour ? Uint8List(n) : null;
    final sq = useColour ? Uint8List(n) : null;
    _compare(rgb, w, h, bg, vq, cq, sq);

    // 2. and 3. the thin strokes that are ink
    final rThick = math.max(3, (maxStrokeFrac * long).ceil());
    final Uint8List ink;
    if (coloured && !scoped) {
      ink = _colouredInk(vq, cq!, sq!, w, h, rThick);
    } else {
      final seed = Uint8List(n), grow = Uint8List(n);
      final keep = scoped ? _lineGuard(vq, region, w, h) : null;
      for (var i = 0; i < n; i++) {
        if (scoped && (region[i] == 0 || keep![i] != 0)) continue;
        final v = vq[i];
        var sd = v < (scoped ? brushSeed : darkSeed) * 200,
            gr = v < (scoped ? brushGrow : darkGrow) * 200;
        if (scoped) {
          final c = cq![i];
          if (v < colourBrushV * 200 &&
              c > colourStrongSpread * 255 &&
              sq![i] > colourStrong * 127.5) {
            sd = true;
          }
          if (v < colourGrowV * 200 && c > colourHalo * 255) gr = true;
        }
        if (sd) seed[i] = 1;
        if (gr) grow[i] = 1;
      }
      final cur = _grow(seed, grow, w, h);
      final core = _box(cur, w, h, rThick, erode: true);
      if (scoped) {
        // Brushed: take thin parts only, so writing over a bold heading still
        // goes while the heading's solid strokes stay.
        final solid = _box(
          _box(core, w, h, rThick + 1, erode: false),
          w,
          h,
          1,
          erode: false,
        );
        ink = Uint8List(n);
        for (var i = 0; i < n; i++) {
          ink[i] = (cur[i] != 0 && solid[i] == 0) ? 1 : 0;
        }
      } else {
        ink = _components(cur, core, w, h, (_, _) => true);
      }
    }

    // 4. grow, check the amount, fill
    final rGrow = math.max(1, (growFrac * long).round()) + (scoped ? 1 : 0);
    final mask = _box(ink, w, h, rGrow, erode: false);
    var count = 0;
    for (var i = 0; i < n; i++) {
      if (mask[i] != 0) count++;
    }
    final share = count / n;
    if (scoped) {
      if (count < 8) return 0;
    } else if (share < minShare ||
        share > (coloured ? maxColourShare : maxShare)) {
      return 0;
    }

    final sigma = _grain(rgb, w, h, mask, vq);
    _fill(
      rgb,
      w,
      h,
      mask,
      _paperGrid(rgb, w, h, mask, reference: bg),
      sigma,
      down: _linesRunDown(vq, w, h),
    );
    return share;
  }

  /// Brightness against the paper (v = mean of the colours / mean of the paper
  /// colours, stored x200) and, when [cq] and [sq] are given, the colour spread
  /// of the pixel divided by the paper colour (max - min, stored x255) and that
  /// spread over the darkness (stored x127.5, capped at 2).
  static void _compare(
    Uint8List px,
    int w,
    int h,
    _Grid bg,
    Uint8List vq,
    Uint8List? cq,
    Uint8List? sq,
  ) {
    final gw = bg.gw, gh = bg.gh, cell = bg.cell;
    final x0 = Int32List(w), x1 = Int32List(w);
    final tx = Float32List(w);
    for (var x = 0; x < w; x++) {
      var f = (x + 0.5) / cell - 0.5;
      if (f < 0) f = 0;
      if (f > gw - 1) f = gw - 1.0;
      final i0 = f.floor();
      x0[x] = i0;
      x1[x] = i0 + 1 < gw ? i0 + 1 : i0;
      tx[x] = f - i0;
    }
    final rowR = Float32List(gw),
        rowG = Float32List(gw),
        rowB = Float32List(gw);
    for (var y = 0; y < h; y++) {
      var f = (y + 0.5) / cell - 0.5;
      if (f < 0) f = 0;
      if (f > gh - 1) f = gh - 1.0;
      final y0 = f.floor();
      final y1 = y0 + 1 < gh ? y0 + 1 : y0;
      final ty = f - y0;
      for (var gx = 0; gx < gw; gx++) {
        rowR[gx] = bg.r[y0 * gw + gx] * (1 - ty) + bg.r[y1 * gw + gx] * ty;
        rowG[gx] = bg.g[y0 * gw + gx] * (1 - ty) + bg.g[y1 * gw + gx] * ty;
        rowB[gx] = bg.b[y0 * gw + gx] * (1 - ty) + bg.b[y1 * gw + gx] * ty;
      }
      var o = y * w * 3;
      var i = y * w;
      for (var x = 0; x < w; x++, o += 3, i++) {
        final a = x0[x], b = x1[x], t = tx[x];
        final pr = rowR[a] * (1 - t) + rowR[b] * t;
        final pg = rowG[a] * (1 - t) + rowG[b] * t;
        final pb = rowB[a] * (1 - t) + rowB[b] * t;
        final r = px[o], g = px[o + 1], bl = px[o + 2];
        final v = (r + g + bl) / (pr + pg + pb);
        final vi = (v * 200).round();
        vq[i] = vi < 0 ? 0 : (vi > 255 ? 255 : vi);
        if (cq != null) {
          final nr = r / pr, ng = g / pg, nb = bl / pb;
          final hi = math.max(nr, math.max(ng, nb));
          final lo = math.min(nr, math.min(ng, nb));
          final ci = ((hi - lo) * 255).round();
          cq[i] = ci < 0 ? 0 : (ci > 255 ? 255 : ci);
          final dark = 1 - (nr + ng + nb) / 3;
          final si = ((hi - lo) / math.max(dark, 0.02) * 127.5).round();
          sq![i] = si < 0 ? 0 : (si > 255 ? 255 : si);
        }
      }
    }
  }

  /// Square dilation (or erosion, outside counts as empty) of a 0/1 mask by
  /// [r] pixels, separable, with running sums.
  static Uint8List _box(
    Uint8List m,
    int w,
    int h,
    int r, {
    required bool erode,
  }) {
    final full = 2 * r + 1;
    final hz = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      final row = y * w;
      var sum = 0;
      for (var x = 0; x < math.min(r, w); x++) {
        sum += m[row + x];
      }
      for (var x = 0; x < w; x++) {
        final add = x + r;
        if (add < w) sum += m[row + add];
        final sub = x - r - 1;
        if (sub >= 0) sum -= m[row + sub];
        hz[row + x] = erode ? (sum == full ? 1 : 0) : (sum > 0 ? 1 : 0);
      }
    }
    final out = Uint8List(w * h);
    final col = Int32List(w);
    for (var y = 0; y < math.min(r, h); y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        col[x] += hz[row + x];
      }
    }
    for (var y = 0; y < h; y++) {
      final add = y + r;
      if (add < h) {
        final row = add * w;
        for (var x = 0; x < w; x++) {
          col[x] += hz[row + x];
        }
      }
      final sub = y - r - 1;
      if (sub >= 0) {
        final row = sub * w;
        for (var x = 0; x < w; x++) {
          col[x] -= hz[row + x];
        }
      }
      final row = y * w;
      if (erode) {
        for (var x = 0; x < w; x++) {
          out[row + x] = col[x] == full ? 1 : 0;
        }
      } else {
        for (var x = 0; x < w; x++) {
          out[row + x] = col[x] > 0 ? 1 : 0;
        }
      }
    }
    return out;
  }

  /// [seed] grown into [grow] (hysteresis), three pixels at most.
  static Uint8List _grow(Uint8List seed, Uint8List grow, int w, int h) {
    final cur = Uint8List.fromList(seed);
    for (var it = 0; it < 3; it++) {
      final d = _box(cur, w, h, 1, erode: false);
      for (var i = 0; i < cur.length; i++) {
        cur[i] = (seed[i] != 0 || (d[i] != 0 && grow[i] != 0)) ? 1 : 0;
      }
    }
    return cur;
  }

  /// The connected shapes of [cur] (8 neighbours) that hold no pixel of [core]
  /// (strokes thinner than a pen stroke) and that [accept] takes. [accept] gets
  /// the shape's pixel indices as the first `count` entries of a queue.
  static Uint8List _components(
    Uint8List cur,
    Uint8List core,
    int w,
    int h,
    bool Function(Int32List queue, int count) accept,
  ) {
    final n = w * h;
    final seen = Uint8List(n);
    final ink = Uint8List(n);
    final queue = Int32List(n);
    for (var s = 0; s < n; s++) {
      if (cur[s] == 0 || seen[s] != 0) continue;
      var head = 0, tail = 0;
      queue[tail++] = s;
      seen[s] = 1;
      var thick = false;
      while (head < tail) {
        final p = queue[head++];
        if (core[p] != 0) thick = true;
        final px = p % w, py = p ~/ w;
        for (var dy = -1; dy <= 1; dy++) {
          final yy = py + dy;
          if (yy < 0 || yy >= h) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final xx = px + dx;
            if (xx < 0 || xx >= w) continue;
            final q = yy * w + xx;
            if (cur[q] != 0 && seen[q] == 0) {
              seen[q] = 1;
              queue[tail++] = q;
            }
          }
        }
      }
      if (!thick && accept(queue, tail)) {
        for (var k = 0; k < tail; k++) {
          ink[queue[k]] = 1;
        }
      }
    }
    return ink;
  }

  /// Pixels of [mask] on a long straight run, across the page or down it: the
  /// ruled lines and margins of coloured notebook paper, the borders of a
  /// printed table. A run is at least [lengthFrac] of the page across and at
  /// least [fillFrac] covered; a pen stroke crossing it may break it by up to
  /// [gapFrac] of the page. Each of [slopes] (rows per column, columns per row)
  /// is tried, because a page is rarely exactly square to the photo.
  static Uint8List _rulings(
    Uint8List mask,
    int w,
    int h, {
    double lengthFrac = rulingLength,
    double gapFrac = rulingGap,
    double fillFrac = rulingFill,
    List<double> slopes = const [0.0],
    (int, int, int, int)? roi,
  }) {
    final out = Uint8List(w * h);
    final gap = math.max(4, (gapFrac * math.max(w, h)).round());
    for (final sl in slopes) {
      // across: row r at column k is y = r + sl * k
      final drift = (sl * (w - 1)).round();
      var first = -drift.abs(), last = h + drift.abs();
      if (roi != null) {
        first = math.max(first, roi.$2 - math.max(0, drift));
        last = math.min(last, roi.$4 + 1 - math.min(0, drift));
      }
      _runs(
        mask,
        out,
        first,
        last,
        w,
        (lengthFrac * w).round(),
        gap,
        fillFrac,
        (r, k) {
          final y = r + (sl * k).round();
          return y < 0 || y >= h ? -1 : y * w + k;
        },
      );
      // down: column c at row k is x = c + sl * k
      final driftV = (sl * (h - 1)).round();
      var firstV = -driftV.abs(), lastV = w + driftV.abs();
      if (roi != null) {
        firstV = math.max(firstV, roi.$1 - math.max(0, driftV));
        lastV = math.min(lastV, roi.$3 + 1 - math.min(0, driftV));
      }
      _runs(
        mask,
        out,
        firstV,
        lastV,
        h,
        (lengthFrac * h).round(),
        gap,
        fillFrac,
        (c, k) {
          final x = c + (sl * k).round();
          return x < 0 || x >= w ? -1 : k * w + x;
        },
      );
    }
    return out;
  }

  /// Marks, in [out], the pixels of [mask] on solid runs along every line from
  /// [first] to [last]; [index] maps (line, position) to a pixel, or -1.
  static void _runs(
    Uint8List mask,
    Uint8List out,
    int first,
    int last,
    int length,
    int minRun,
    int gap,
    double fillFrac,
    int Function(int line, int k) index,
  ) {
    for (var line = first; line < last; line++) {
      var start = -1, end = -1, filled = 0;
      void close() {
        final span = end - start + 1;
        if (start >= 0 && span >= minRun && filled >= fillFrac * span) {
          for (var k = start; k <= end; k++) {
            final i = index(line, k);
            if (i >= 0 && mask[i] != 0) out[i] = 1;
          }
        }
        start = -1;
        filled = 0;
      }

      for (var k = 0; k < length; k++) {
        final i = index(line, k);
        if (i < 0 || mask[i] == 0) continue;
        if (start >= 0 && k - end > gap) close();
        if (start < 0) start = k;
        end = k;
        filled++;
      }
      close();
    }
  }

  /// Pixels on or next to a printed line (a table border, a rule) in the brushed
  /// area: brushed pen removal never takes these.
  ///
  /// A line is a straight, thin run of pixels off the paper colour. Photographed
  /// tables are rarely square and their lines bend, so short runs ([lineMin] of
  /// the page) are accepted at a few spread tilts instead of fitting one long
  /// line. Runs joined across small gaps form one shape; the shape is print when
  /// it carries on outside the brush and writing (an underline, a long stroke of
  /// a letter) when it lies wholly inside. Heavy strokes are never lines.
  static Uint8List _lineGuard(Uint8List vq, Uint8List region, int w, int h) {
    var x0 = w, y0 = h, x1 = -1, y1 = -1;
    for (var i = 0; i < region.length; i++) {
      if (region[i] == 0) continue;
      final x = i % w, y = i ~/ w;
      if (x < x0) x0 = x;
      if (x > x1) x1 = x;
      if (y < y0) y0 = y;
      if (y > y1) y1 = y;
    }
    final keep = Uint8List(w * h);
    if (x1 < 0) return keep;
    final n = w * h;

    // pixels clearly off the paper colour, and the really dark ones
    final pale = Uint8List(n), dark = Uint8List(n);
    for (var i = 0; i < n; i++) {
      final v = vq[i];
      if (v < linePaleV * 200) pale[i] = 1;
      if (v < lineDarkV * 200) dark[i] = 1;
    }

    // lines are thin: wide patches of the mask (a shadow the paper estimate did
    // not follow, the body of a bold letter) are not
    final rb = math.max(3, (0.002 * math.max(w, h)).round());
    final blob = _box(
      _box(pale, w, h, rb, erode: true),
      w,
      h,
      rb + 1,
      erode: false,
    );
    for (var i = 0; i < n; i++) {
      if (blob[i] != 0) pale[i] = 0;
    }

    // straight runs at a few spread tilts, across and down
    final lineLike = Uint8List(n);
    for (final tilt in lineTilts) {
      final marked = _rulings(
        pale,
        w,
        h,
        lengthFrac: lineMin,
        gapFrac: 0.004,
        fillFrac: lineFill,
        slopes: [tilt],
        roi: (x0, y0, x1, y1),
      );
      for (var i = 0; i < n; i++) {
        if (marked[i] != 0) lineLike[i] = 1;
      }
    }
    final rt = math.max(2, (0.0015 * math.max(w, h)).round());
    final heavy = _box(
      _box(dark, w, h, rt, erode: true),
      w,
      h,
      rt + 1,
      erode: false,
    );
    for (var i = 0; i < n; i++) {
      if (heavy[i] != 0) lineLike[i] = 0;
    }

    // shapes of runs (a stroke crossing a line does not break its run, since the
    // stroke is off the paper colour too), kept when they carry on outside the brush
    final bridged = _box(lineLike, w, h, 1, erode: false);
    final printed = _components(bridged, Uint8List(n), w, h, (q, count) {
      for (var k = 0; k < count; k++) {
        if (region[q[k]] == 0) return true;
      }
      return false;
    });
    for (var i = 0; i < n; i++) {
      if (printed[i] != 0 && lineLike[i] != 0) keep[i] = 1;
    }
    return _box(keep, w, h, 1, erode: false);
  }

  /// Coloured pen over the whole page, see the constants above.
  static Uint8List _colouredInk(
    Uint8List vq,
    Uint8List cq,
    Uint8List sq,
    int w,
    int h,
    int rThick,
  ) {
    final n = w * h;
    final seed = Uint8List(n), grow = Uint8List(n);
    for (var i = 0; i < n; i++) {
      final v = vq[i], c = cq[i];
      if (v < colourStrongV * 200 &&
          c > colourStrongSpread * 255 &&
          sq[i] > colourStrong * 127.5) {
        seed[i] = 1;
      }
      if (v < colourGrowV * 200 && c > colourHalo * 255) grow[i] = 1;
    }
    // Coloured ruled lines and margins are paper, not ink.
    final rules = _rulings(grow, w, h, slopes: const [-0.03, 0.0, 0.03]);
    for (var i = 0; i < n; i++) {
      if (rules[i] != 0) {
        seed[i] = 0;
        grow[i] = 0;
      }
    }
    final colourCur = _grow(seed, grow, w, h);
    final colourInk = _components(
      colourCur,
      _box(colourCur, w, h, rThick, erode: true),
      w,
      h,
      (q, count) {
        var seeds = 0;
        for (var k = 0; k < count; k++) {
          seeds += seed[q[k]];
        }
        return seeds >= 6 && seeds >= colourSeedShare * count;
      },
    );

    return colourInk;
  }

  /// Paper grain: the typical (median, so specks and print edges do not count)
  /// pixel-to-neighbours noise on clean bright pixels, as a standard deviation.
  /// Some pages are very flat (an enhanced photo): adding more grain than the
  /// paper has leaves a visible textured patch where the writing was.
  static double _grain(
    Uint8List px,
    int w,
    int h,
    Uint8List mask,
    Uint8List vq,
  ) {
    final bins = Int32List(64);
    var cnt = 0;
    for (var y = 1; y < h - 1; y += 2) {
      for (var x = 1; x < w - 1; x += 2) {
        final i = y * w + x;
        if (mask[i - 1] != 0 || mask[i] != 0 || mask[i + 1] != 0) continue;
        if (vq[i] < 0.93 * 200 ||
            vq[i - 1] < 0.93 * 200 ||
            vq[i + 1] < 0.93 * 200) {
          continue;
        }
        final o = i * 3;
        final l = (px[o] + px[o + 1] + px[o + 2]) / 3;
        final l0 = (px[o - 3] + px[o - 2] + px[o - 1]) / 3;
        final l1 = (px[o + 3] + px[o + 4] + px[o + 5]) / 3;
        final d = (l - (l0 + l1) / 2).abs();
        bins[math.min(63, (d * 4).round())]++;
        cnt++;
      }
    }
    if (cnt < 50) return 0;
    var acc = 0, bin = 0;
    while (bin < 63 && acc + bins[bin] < cnt / 2) {
      acc += bins[bin];
      bin++;
    }
    // median of |d| for Gaussian noise is 0.6745 sigma_d, and d has 1.5x the
    // noise variance (it is a pixel minus the mean of two neighbours)
    final sigma = (bin / 4 + 0.125) / 0.6745 / math.sqrt(1.5);
    return math.min(sigma, 3.0);
  }

  /// Paper colour grid from the brighter [topShare] of the pixels outside
  /// [mask] (none = all pixels), per cell: the ink on a page is the minority,
  /// so the bright pixels are the paper, however dense the writing or dark the
  /// shadow. With [dilate] each cell also takes the brightest of its 8
  /// neighbours, for cells that are mostly ink (a big bold letter). A cell whose
  /// bright pixels are much darker than the same cell of [reference] holds only
  /// ink (what is left untouched of a dense patch), and counts as unusable.
  /// Unusable cells are interpolated from the usable ones.
  static _Grid _paperGrid(
    Uint8List px,
    int w,
    int h,
    Uint8List? mask, {
    double topShare = 0.5,
    bool dilate = false,
    _Grid? reference,
  }) {
    final cell = math.max(6, math.max(w, h) ~/ 100);
    final gw = (w + cell - 1) ~/ cell, gh = (h + cell - 1) ~/ cell;
    final cells = gw * gh;
    final hist = Int32List(cells * 64), total = Int32List(cells);
    for (var y = 0; y < h; y++) {
      final crow = (y ~/ cell) * gw;
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (mask != null && mask[i] != 0) continue;
        final o = i * 3;
        final c = crow + x ~/ cell;
        hist[c * 64 + ((px[o] + px[o + 1] + px[o + 2]) ~/ 3 >> 2)]++;
        total[c]++;
      }
    }
    final cut = Int32List(cells);
    for (var c = 0; c < cells; c++) {
      var acc = 0, bin = 0;
      while (bin < 63 && acc + hist[c * 64 + bin] < total[c] * (1 - topShare)) {
        acc += hist[c * 64 + bin];
        bin++;
      }
      cut[c] = bin;
    }
    final sr = Float64List(cells),
        sg = Float64List(cells),
        sb = Float64List(cells);
    final cnt = Int32List(cells);
    for (var y = 0; y < h; y++) {
      final crow = (y ~/ cell) * gw;
      for (var x = 0; x < w; x++) {
        final i = y * w + x;
        if (mask != null && mask[i] != 0) continue;
        final o = i * 3;
        final c = crow + x ~/ cell;
        if (((px[o] + px[o + 1] + px[o + 2]) ~/ 3 >> 2) < cut[c]) continue;
        sr[c] += px[o];
        sg[c] += px[o + 1];
        sb[c] += px[o + 2];
        cnt[c]++;
      }
    }
    final r = Float32List(cells),
        g = Float32List(cells),
        b = Float32List(cells);
    final valid = Uint8List(cells);
    for (var c = 0; c < cells; c++) {
      if (cnt[c] < 8) continue;
      r[c] = sr[c] / cnt[c];
      g[c] = sg[c] / cnt[c];
      b[c] = sb[c] / cnt[c];
      if (reference != null &&
          reference.cell == cell &&
          reference.gw == gw &&
          reference.gh == gh) {
        final own = r[c] + g[c] + b[c],
            ref = reference.r[c] + reference.g[c] + reference.b[c];
        if (own < 0.75 * ref) continue;
      }
      valid[c] = 1;
    }
    // Cells with no usable pixels (a patch of dense writing) take a straight
    // run between the nearest usable cells along their row and along their
    // column, so a shadow gradient carries on across the patch.
    var anyValid = false;
    for (var c = 0; c < cells; c++) {
      if (valid[c] != 0) {
        anyValid = true;
        break;
      }
    }
    if (!anyValid) {
      for (var c = 0; c < cells; c++) {
        r[c] = g[c] = b[c] = 235;
      }
    } else {
      final filled = Uint8List.fromList(valid);
      final r0 = Float32List.fromList(r),
          g0 = Float32List.fromList(g),
          b0 = Float32List.fromList(b);
      for (var c = 0; c < cells; c++) {
        if (valid[c] != 0) continue;
        final cx = c % gw, cy = c ~/ gw;
        var sr2 = 0.0, sg2 = 0.0, sb2 = 0.0, sw = 0.0;
        void run(int step, int steps, int pos, int stride) {
          // nearest usable cell before and after along this line
          var lo = -1, hi = -1;
          for (var k = pos - 1; k >= 0; k--) {
            if (valid[c + (k - pos) * stride] != 0) {
              lo = k;
              break;
            }
          }
          for (var k = pos + 1; k < steps; k++) {
            if (valid[c + (k - pos) * stride] != 0) {
              hi = k;
              break;
            }
          }
          if (lo < 0 && hi < 0) return;
          double pick(Float32List v, int k) =>
              v[c + (k - pos) * stride].toDouble();
          double r1, g1, b1;
          if (lo >= 0 && hi >= 0) {
            final t = (pos - lo) / (hi - lo);
            r1 = pick(r0, lo) * (1 - t) + pick(r0, hi) * t;
            g1 = pick(g0, lo) * (1 - t) + pick(g0, hi) * t;
            b1 = pick(b0, lo) * (1 - t) + pick(b0, hi) * t;
          } else {
            final k = lo >= 0 ? lo : hi;
            r1 = pick(r0, k);
            g1 = pick(g0, k);
            b1 = pick(b0, k);
          }
          // the nearer the usable cells, the more the line counts
          final wgt =
              1.0 /
              ((lo >= 0 ? pos - lo : steps) + (hi >= 0 ? hi - pos : steps));
          sr2 += r1 * wgt;
          sg2 += g1 * wgt;
          sb2 += b1 * wgt;
          sw += wgt;
        }

        run(1, gw, cx, 1);
        run(1, gh, cy, gw);
        if (sw > 0) {
          r[c] = sr2 / sw;
          g[c] = sg2 / sw;
          b[c] = sb2 / sw;
          filled[c] = 1;
        }
      }
      // anything still unset (an isolated cell in an empty grid) takes white
      for (var c = 0; c < cells; c++) {
        if (filled[c] == 0) r[c] = g[c] = b[c] = 235;
      }
    }
    if (dilate) {
      final r2 = Float32List.fromList(r),
          g2 = Float32List.fromList(g),
          b2 = Float32List.fromList(b);
      for (var c = 0; c < cells; c++) {
        final cx = c % gw, cy = c ~/ gw;
        var best = r[c] + g[c] + b[c], bi = c;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            final nx = cx + dx, ny = cy + dy;
            if (nx < 0 || ny < 0 || nx >= gw || ny >= gh) continue;
            final q = ny * gw + nx;
            final sum = r[q] + g[q] + b[q];
            if (sum > best) {
              best = sum;
              bi = q;
            }
          }
        }
        r2[c] = r[bi];
        g2[c] = g[bi];
        b2[c] = b[bi];
      }
      return _Grid(gw, gh, cell, r2, g2, b2);
    }
    return _Grid(gw, gh, cell, r, g, b);
  }

  /// Local paper colour at a pixel (bilinear between the grid cells).
  static void _paperAt(_Grid bg, int x, int y, List<double> out) {
    final gw = bg.gw, gh = bg.gh, cell = bg.cell;
    var fx = (x + 0.5) / cell - 0.5;
    if (fx < 0) fx = 0;
    if (fx > gw - 1) fx = gw - 1.0;
    final x0 = fx.floor();
    final x1 = x0 + 1 < gw ? x0 + 1 : x0;
    final tx = fx - x0;
    var fy = (y + 0.5) / cell - 0.5;
    if (fy < 0) fy = 0;
    if (fy > gh - 1) fy = gh - 1.0;
    final y0 = fy.floor();
    final y1 = y0 + 1 < gh ? y0 + 1 : y0;
    final ty = fy - y0;
    double mix(Float32List g) =>
        (g[y0 * gw + x0] * (1 - tx) + g[y0 * gw + x1] * tx) * (1 - ty) +
        (g[y1 * gw + x0] * (1 - tx) + g[y1 * gw + x1] * tx) * ty;
    out[0] = mix(bg.r);
    out[1] = mix(bg.g);
    out[2] = mix(bg.b);
  }

  /// Whether the long lines of the page (ruled lines, table borders) run down
  /// the picture rather than across it (a notebook photographed sideways).
  static bool _linesRunDown(Uint8List vq, int w, int h) {
    final dark = Uint8List(w * h);
    for (var i = 0; i < dark.length; i++) {
      if (vq[i] < brushGrow * 200) dark[i] = 1;
    }
    final across = Uint8List(w * h), down = Uint8List(w * h);
    final gap = math.max(4, (0.01 * math.max(w, h)).round());
    _runs(
      dark,
      across,
      0,
      h,
      w,
      (0.15 * w).round(),
      gap,
      0.7,
      (r, k) => r * w + k,
    );
    _runs(
      dark,
      down,
      0,
      w,
      h,
      (0.15 * h).round(),
      gap,
      0.7,
      (c, k) => k * w + c,
    );
    var a = 0, d = 0;
    for (var i = 0; i < dark.length; i++) {
      a += across[i];
      d += down[i];
    }
    return d > 1.5 * a;
  }

  /// Fills every run of [mask] along rows, or along columns when [down] (so a
  /// sideways notebook keeps its ruled lines). What runs across the gap is the
  /// pixels' ratio to the local paper colour (taken from the untouched pixels
  /// on both sides), multiplied back by the paper colour at each pixel. A ruled
  /// line the pen crossed is joined up again, and a shadow gradient carries on
  /// through the patch instead of leaving a streak. Grain is added.
  static void _fill(
    Uint8List px,
    int w,
    int h,
    Uint8List mask,
    _Grid bg,
    double sigma, {
    required bool down,
  }) {
    var rng = 0x9E3779B9;
    double noise() {
      // sum of three uniforms, scaled to unit spread
      var s = 0.0;
      for (var k = 0; k < 3; k++) {
        rng ^= (rng << 13) & 0xFFFFFFFF;
        rng ^= rng >> 17;
        rng ^= (rng << 5) & 0xFFFFFFFF;
        s += (rng & 0xFFFF) / 65535.0;
      }
      return (s - 1.5) * 2.0;
    }

    final lines = down ? w : h, length = down ? h : w;
    int at(int line, int k) => down ? k * w + line : line * w + k;
    final p = <double>[0, 0, 0];
    // ratio (pixel / paper) of up to 3 untouched pixels, averaged, per channel
    void sample(int line, int from, int step, List<double> acc) {
      var n = 0;
      acc[0] = acc[1] = acc[2] = 0;
      // up to 3 untouched pixels that look like paper or a pale ruled line; a
      // dark neighbour (a table border) is not carried across the patch
      for (
        var k = from, seen = 0;
        k >= 0 && k < length && seen < 16 && n < 3 && mask[at(line, k)] == 0;
        k += step, seen++
      ) {
        _paperAt(bg, down ? line : k, down ? k : line, p);
        final o = at(line, k) * 3;
        final ratio =
            (px[o] + px[o + 1] + px[o + 2]) / math.max(p[0] + p[1] + p[2], 3.0);
        if (ratio < 0.72) continue;
        for (var ch = 0; ch < 3; ch++) {
          acc[ch] += px[o + ch] / math.max(p[ch], 1.0);
        }
        n++;
      }
      if (n == 0) {
        acc[0] = acc[1] = acc[2] = -1;
        return;
      }
      for (var ch = 0; ch < 3; ch++) {
        acc[ch] /= n;
      }
    }

    final left = <double>[0, 0, 0], right = <double>[0, 0, 0];
    for (var line = 0; line < lines; line++) {
      var k = 0;
      while (k < length) {
        if (mask[at(line, k)] == 0) {
          k++;
          continue;
        }
        final a = k;
        while (k < length && mask[at(line, k)] != 0) {
          k++;
        }
        final b = k; // run is [a, b)
        sample(line, a - 1, -1, left);
        sample(line, b, 1, right);
        final hasL = left[0] >= 0, hasR = right[0] >= 0;
        if (!hasL && !hasR) {
          left[0] = left[1] = left[2] = 1.0;
          right[0] = right[1] = right[2] = 1.0;
        } else if (!hasL) {
          for (var ch = 0; ch < 3; ch++) {
            left[ch] = right[ch];
          }
        } else if (!hasR) {
          for (var ch = 0; ch < 3; ch++) {
            right[ch] = left[ch];
          }
        }
        final len = b - a + 1;
        for (var j = a; j < b; j++) {
          final t = (j - a + 1) / len;
          _paperAt(bg, down ? line : j, down ? j : line, p);
          final nz = sigma > 0 ? noise() * sigma : 0.0;
          final o = at(line, j) * 3;
          for (var ch = 0; ch < 3; ch++) {
            final ratio = (left[ch] * (1 - t) + right[ch] * t).clamp(0.3, 1.3);
            px[o + ch] = (p[ch] * ratio + nz).round().clamp(0, 255);
          }
        }
      }
    }
  }
}

/// A coarse grid of paper colours: [gw] x [gh] cells of [cell] px.
class _Grid {
  _Grid(this.gw, this.gh, this.cell, this.r, this.g, this.b);
  final int gw, gh, cell;
  final Float32List r, g, b;
}
