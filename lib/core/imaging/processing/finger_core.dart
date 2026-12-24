import 'dart:math' as math;
import 'dart:typed_data';

/// Where fingers were found, at a small working size (see [FingerCore.workLong]).
class FingerDetection {
  const FingerDetection({
    required this.count,
    required this.alpha,
    required this.width,
    required this.height,
    required this.skin,
    this.smallPlain,
  });

  final int count;

  /// Soft cover (0..1, row by row) of the fingers plus a margin for nails,
  /// creases and the contact shadow, feathered at the rim. [width] x [height].
  final Float32List alpha;
  final int width;
  final int height;

  /// 1 where a pixel is possibly skin, anywhere in the picture (also on fingers
  /// that were not removed). Kept out of the paper colour estimate.
  final Uint8List skin;

  /// The working-size copy of the picture detection ran on, before the light
  /// blur ([width] x [height], RGB floats). When the same picture is cleaned,
  /// [FingerCore.inpaint] reuses it instead of shrinking the picture again.
  final Float32List? smallPlain;

  FingerDetection withSmallPlain(Float32List plain) => FingerDetection(
    count: count,
    alpha: alpha,
    width: width,
    height: height,
    skin: skin,
    smallPlain: plain,
  );
}

/// Finger detection and clean-up on raw RGB bytes. Pure Dart (no Flutter, no
/// image package) so it runs in an isolate and can be tested on plain bytes.
///
/// 1. Skin is looked for in colours divided by the local paper colour, so warm
///    or shadowed paper is not skin. A strict test finds sure skin, a loose test
///    grows it over shaded sides, nails and creases (hysteresis).
/// 2. A region counts as a finger only if it touches the picture border, has
///    the size, border contact, depth, smoothness and saturation of a finger and
///    sits on paper-like surroundings. Printed art, wood and cardboard fail.
/// 3. The region is closed, grown and feathered into a soft cover.
/// 4. The cover is replaced by the local paper colour (estimated without the
///    fingers) plus matching grain, blended through the soft edge.
class FingerCore {
  FingerCore._();

  /// Longest side of the working copy that detection runs on.
  static const int workLong = 640;

  /// Looks for fingers along the borders of [rgb] ([w] x [h], 3 bytes a pixel).
  /// Returns null when there are none.
  static FingerDetection? detect(Uint8List rgb, int w, int h) {
    final size = _workSize(w, h);
    final ww = size.$1, hh = size.$2;
    final s = _areaResize(rgb, w, h, ww, hh);
    final plain = Float32List.fromList(s);
    _blur121(s, ww, hh);
    final det = detectSmall(s, ww, hh);
    return det?.withSmallPlain(plain);
  }

  /// [detect] on an already reduced, lightly blurred float copy (RGB, 0..255).
  static FingerDetection? detectSmall(Float32List s, int ww, int hh) {
    final total = ww * hh;
    final cell = math.max(4, (math.max(ww, hh) / 40).round());
    final grid = _paperGrid(s, ww, hh, cell, null);
    final gw = (ww + cell - 1) ~/ cell, gh = (hh + cell - 1) ~/ cell;

    // Per pixel: 2 = sure skin, 1 = possible skin, plus a paper-like flag.
    final cls = Uint8List(total);
    final paperlike = Uint8List(total);
    final gray = Float32List(total);
    final p = List<double>.filled(3, 0);
    for (var y = 0; y < hh; y++) {
      for (var x = 0; x < ww; x++) {
        final i = y * ww + x;
        final o = i * 3;
        final R = s[o], G = s[o + 1], B = s[o + 2];
        gray[i] = (0.299 * R + 0.587 * G + 0.114 * B).roundToDouble();
        _gridInto(grid, gw, gh, cell.toDouble(), cell.toDouble(), x, y, p);
        final r = R / math.max(p[0], 12.0);
        final g = G / math.max(p[1], 12.0);
        final b = B / math.max(p[2], 12.0);
        final mx = math.max(r, math.max(g, b));
        final mn = math.min(r, math.min(g, b));
        final lum = 0.299 * r + 0.587 * g + 0.114 * b;
        final sat = (mx - mn) / math.max(mx, 1e-3);
        if ((r - b).abs() < 0.22 && (r + g + b) / 3 > 0.62 && mx - mn < 0.25) {
          paperlike[i] = 1;
        }
        final gr = g / math.max(r, 1e-3);
        final br = b / math.max(r, 1e-3);
        final cr = 128 + 0.5 * R - 0.4187 * G - 0.0813 * B;
        final cb = 128 - 0.1687 * R - 0.3313 * G + 0.5 * B;
        final strict =
            r > g &&
            g >= b * 0.97 &&
            cr >= 131 &&
            cr <= 177 &&
            cb >= 72 &&
            cb <= 128 &&
            gr >= 0.55 &&
            gr <= 0.90 &&
            br >= 0.38 &&
            br <= 0.85 &&
            lum >= 0.30 &&
            lum <= 0.97 &&
            sat >= 0.14 &&
            sat <= 0.55;
        if (strict) {
          cls[i] = 2;
          continue;
        }
        final loose =
            r >= g * 0.99 &&
            g >= b * 0.93 &&
            cr >= 127 &&
            cr <= 180 &&
            cb >= 68 &&
            cb <= 132 &&
            gr >= 0.45 &&
            gr <= 0.97 &&
            br >= 0.30 &&
            br <= 0.95 &&
            lum >= 0.18 &&
            lum <= 1.02 &&
            sat >= 0.07 &&
            sat <= 0.70;
        if (loose) cls[i] = 1;
      }
    }

    // Sobel gradient of the gray picture (scaled like cv2: /8).
    final grad = Float32List(total);
    for (var y = 0; y < hh; y++) {
      final ym = y == 0 ? 0 : y - 1, yp = y == hh - 1 ? y : y + 1;
      for (var x = 0; x < ww; x++) {
        final xm = x == 0 ? 0 : x - 1, xp = x == ww - 1 ? x : x + 1;
        final a = gray[ym * ww + xm],
            b = gray[ym * ww + x],
            c = gray[ym * ww + xp];
        final d = gray[y * ww + xm], f = gray[y * ww + xp];
        final g0 = gray[yp * ww + xm],
            h0 = gray[yp * ww + x],
            i0 = gray[yp * ww + xp];
        final gx = (c + 2 * f + i0) - (a + 2 * d + g0);
        final gy = (g0 + 2 * h0 + i0) - (a + 2 * b + c);
        grad[y * ww + x] = math.sqrt(gx * gx + gy * gy) / 8;
      }
    }

    // Label "possible skin" regions (8-connected); keep those with sure skin.
    final label = Int32List(total);
    final stack = Int32List(total);
    final compStrict = <bool>[];
    final compArea = <int>[];
    for (var i0 = 0; i0 < total; i0++) {
      if (cls[i0] == 0 || label[i0] != 0) continue;
      final id = compArea.length + 1;
      var sp = 0;
      stack[sp++] = i0;
      label[i0] = id;
      var area = 0;
      var hasStrict = false;
      while (sp > 0) {
        final cur = stack[--sp];
        area++;
        if (cls[cur] == 2) hasStrict = true;
        final cx = cur % ww, cy = cur ~/ ww;
        for (var dy = -1; dy <= 1; dy++) {
          final ny = cy + dy;
          if (ny < 0 || ny >= hh) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final nx = cx + dx;
            if (nx < 0 || nx >= ww || (dx == 0 && dy == 0)) continue;
            final n = ny * ww + nx;
            if (cls[n] != 0 && label[n] == 0) {
              label[n] = id;
              stack[sp++] = n;
            }
          }
        }
      }
      compArea.add(area);
      compStrict.add(hasStrict);
    }

    final nComp = compArea.length;
    final cand = Int32List(nComp + 1)..fillRange(0, nComp + 1, -1);
    var nCand = 0;
    for (var c = 0; c < nComp; c++) {
      final a = compArea[c];
      if (compStrict[c] && a >= total * 0.0012 && a <= total * 0.07) {
        cand[c + 1] = nCand++;
      }
    }
    if (nCand == 0) return null;

    // One pass over the picture collecting the statistics of each candidate.
    final touches = List<bool>.filled(nCand, false);
    final top = Int32List(nCand), bottom = Int32List(nCand);
    final left = Int32List(nCand), right = Int32List(nCand);
    final depth = Int32List(nCand);
    final gradSum = Float64List(nCand);
    final satSum = Float64List(nCand);
    final edgeN = Int32List(nCand);
    final cnt = Int32List(nCand);
    final minX = Int32List(nCand)..fillRange(0, nCand, ww);
    final maxX = Int32List(nCand)..fillRange(0, nCand, -1);
    final minY = Int32List(nCand)..fillRange(0, nCand, hh);
    final maxY = Int32List(nCand)..fillRange(0, nCand, -1);
    for (var y = 0; y < hh; y++) {
      for (var x = 0; x < ww; x++) {
        final i = y * ww + x;
        final l = label[i];
        if (l == 0) continue;
        final k = cand[l];
        if (k < 0) continue;
        cnt[k]++;
        if (x < minX[k]) minX[k] = x;
        if (x > maxX[k]) maxX[k] = x;
        if (y < minY[k]) minY[k] = y;
        if (y > maxY[k]) maxY[k] = y;
        if (y == 0) top[k]++;
        if (y == hh - 1) bottom[k]++;
        if (x == 0) left[k]++;
        if (x == ww - 1) right[k]++;
        final d = math.min(math.min(x, ww - 1 - x), math.min(y, hh - 1 - y));
        if (d > depth[k]) depth[k] = d;
        gradSum[k] += grad[i];
        if (grad[i] > 12) edgeN[k]++;
        final o = i * 3;
        final mx = math.max(s[o], math.max(s[o + 1], s[o + 2]));
        final mn = math.min(s[o], math.min(s[o + 1], s[o + 2]));
        satSum[k] += (mx - mn) / math.max(mx, 1.0);
      }
    }

    final keep = Uint8List(total);
    var count = 0;
    // Pass 0: fingers of a usual size. Pass 1: small fingertips, only when a
    // finger was already found (a hand rarely shows just one small tip).
    for (var pass = 0; pass < 2; pass++) {
      if (pass == 1 && count == 0) break;
      for (var c = 0; c < nComp; c++) {
        final k = cand[c + 1];
        if (k < 0) continue;
        final big = cnt[k] >= total * 0.004;
        if (big != (pass == 0)) continue;
        if (minX[k] > 1 &&
            minY[k] > 1 &&
            maxX[k] < ww - 2 &&
            maxY[k] < hh - 2) {
          continue;
        }
        touches[k] = true;
        final n = cnt[k];
        final tex = gradSum[k] / n;
        final edge = edgeN[k] / n;
        final msat = satSum[k] / n;
        final contact = math.max(
          math.max(top[k], bottom[k]),
          math.max(left[k], right[k]),
        );
        final horizontal =
            math.max(top[k], bottom[k]) >= math.max(left[k], right[k]);
        final side = horizontal ? ww : hh;
        final cfrac = contact / side;
        final dratio = depth[k] / math.max(contact, 1);
        final shapeOk =
            tex < 9.0 &&
            msat < 0.58 &&
            cfrac <= 0.45 &&
            dratio >= 0.14 &&
            edge < 0.12;
        if (!shapeOk) continue;
        final pr = _ringPaperShare(
          label,
          c + 1,
          paperlike,
          ww,
          hh,
          minX[k],
          minY[k],
          maxX[k],
          maxY[k],
        );
        if (pr < 0.72) continue;
        count++;
        _addHull(
          keep,
          label,
          c + 1,
          ww,
          hh,
          minX[k],
          minY[k],
          maxX[k],
          maxY[k],
        );
        _growSkin(
          keep,
          label,
          cls,
          paperlike,
          s,
          c + 1,
          ww,
          hh,
          minX[k],
          minY[k],
          maxX[k],
          maxY[k],
        );
      }
    }
    if (count == 0) return null;
    var cover = 0;
    for (var i = 0; i < total; i++) {
      cover += keep[i];
    }
    // Fingers never cover this much of a page; it is something else.
    if (cover > total * 0.10) return null;

    return FingerDetection(
      count: count,
      alpha: _buildAlpha(keep, ww, hh),
      width: ww,
      height: hh,
      skin: _skinFlags(cls),
    );
  }

  /// Grows [keep] from the hull of region [id] into neighbouring pixels that
  /// have the same skin colour as the region's sure-skin pixels (its own mean
  /// and spread of the Cr/Cb colour channels), up to 6 % of the long side.
  /// This takes in shaded sides, nails and creases that the fixed colour test
  /// missed, whatever the person's skin tone.
  static void _growSkin(
    Uint8List keep,
    Int32List label,
    Uint8List cls,
    Uint8List paperlike,
    Float32List s,
    int id,
    int ww,
    int hh,
    int x0,
    int y0,
    int x1,
    int y1,
  ) {
    double crOf(int i) =>
        128 + 0.5 * s[i * 3] - 0.4187 * s[i * 3 + 1] - 0.0813 * s[i * 3 + 2];
    double cbOf(int i) =>
        128 - 0.1687 * s[i * 3] - 0.3313 * s[i * 3 + 1] + 0.5 * s[i * 3 + 2];
    var n = 0;
    var sr = 0.0, sb = 0.0, sr2 = 0.0, sb2 = 0.0;
    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final i = y * ww + x;
        if (label[i] != id || cls[i] != 2) continue;
        final cr = crOf(i), cb = cbOf(i);
        n++;
        sr += cr;
        sb += cb;
        sr2 += cr * cr;
        sb2 += cb * cb;
      }
    }
    if (n < 20) return;
    final mr = sr / n, mb = sb / n;
    final tr = math.max(8.0, 3 * math.sqrt(math.max(0.0, sr2 / n - mr * mr)));
    final tb = math.max(8.0, 3 * math.sqrt(math.max(0.0, sb2 / n - mb * mb)));
    final reach = math.max(4, (math.max(ww, hh) * 0.06).round());
    final bx0 = math.max(0, x0 - reach), by0 = math.max(0, y0 - reach);
    final bx1 = math.min(ww - 1, x1 + reach),
        by1 = math.min(hh - 1, y1 + reach);
    final depth = Int16List(ww * hh)..fillRange(0, ww * hh, -1);
    final queue = Int32List(ww * hh);
    var qh = 0, qt = 0;
    for (var y = by0; y <= by1; y++) {
      for (var x = bx0; x <= bx1; x++) {
        final i = y * ww + x;
        if (keep[i] == 0) continue;
        depth[i] = 0;
        queue[qt++] = i;
      }
    }
    while (qh < qt) {
      final cur = queue[qh++];
      final d = depth[cur];
      if (d >= reach) continue;
      final cx = cur % ww, cy = cur ~/ ww;
      for (var k = 0; k < 4; k++) {
        final nx = cx + (k == 0 ? -1 : (k == 1 ? 1 : 0));
        final ny = cy + (k == 2 ? -1 : (k == 3 ? 1 : 0));
        if (nx < bx0 || nx > bx1 || ny < by0 || ny > by1) continue;
        final ni = ny * ww + nx;
        if (depth[ni] >= 0) continue;
        if (keep[ni] == 0) {
          if (paperlike[ni] == 1) continue;
          final o = ni * 3;
          final mx = math.max(s[o], math.max(s[o + 1], s[o + 2]));
          final mn = math.min(s[o], math.min(s[o + 1], s[o + 2]));
          if ((mx - mn) / math.max(mx, 1.0) < 0.06) continue;
          if ((crOf(ni) - mr).abs() > tr || (cbOf(ni) - mb).abs() > tb) {
            continue;
          }
          keep[ni] = 1;
        }
        depth[ni] = d + 1;
        queue[qt++] = ni;
      }
    }
  }

  static Uint8List _skinFlags(Uint8List cls) {
    final out = Uint8List(cls.length);
    for (var i = 0; i < cls.length; i++) {
      if (cls[i] != 0) out[i] = 1;
    }
    return out;
  }

  /// Marks the convex hull of region [id] in [keep]. A shaded finger is often
  /// recognised only along its lit rim; the hull (together with the stretch of
  /// border the finger comes in from) covers the body that was not recognised.
  /// Over-reaching a little only replaces paper by paper.
  static void _addHull(
    Uint8List keep,
    Int32List label,
    int id,
    int ww,
    int hh,
    int x0,
    int y0,
    int x1,
    int y1,
  ) {
    final pts = <int>[]; // x * 65536 + y
    final perim = 2 * (ww + hh);
    final contacts = <int>[];
    int tOf(int x, int y) {
      if (y == 0) return x;
      if (x == ww - 1) return ww + y;
      if (y == hh - 1) return ww + hh + (ww - 1 - x);
      return 2 * ww + hh + (hh - 1 - y);
    }

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        if (label[y * ww + x] != id) continue;
        final onBorder = x == 0 || y == 0 || x == ww - 1 || y == hh - 1;
        final rim =
            onBorder ||
            label[y * ww + x - 1] != id ||
            label[y * ww + x + 1] != id ||
            label[(y - 1) * ww + x] != id ||
            label[(y + 1) * ww + x] != id;
        if (rim) pts.add(x * 65536 + y);
        if (onBorder) contacts.add(tOf(x, y));
      }
    }
    if (contacts.isNotEmpty) {
      contacts.sort();
      // Largest gap between contacts (around the border); the arc outside it is
      // the stretch the finger comes in along.
      var gapStart = contacts.last,
          gapLen = contacts.first + perim - contacts.last;
      for (var i = 1; i < contacts.length; i++) {
        final g = contacts[i] - contacts[i - 1];
        if (g > gapLen) {
          gapLen = g;
          gapStart = contacts[i - 1];
        }
      }
      final arcLen = perim - gapLen;
      if (arcLen <= perim * 0.4) {
        final from = (gapStart + gapLen) % perim;
        for (var d = 0; d <= arcLen; d++) {
          final t = (from + d) % perim;
          int x, y;
          if (t < ww) {
            x = t;
            y = 0;
          } else if (t < ww + hh) {
            x = ww - 1;
            y = t - ww;
          } else if (t < 2 * ww + hh) {
            x = ww - 1 - (t - ww - hh);
            y = hh - 1;
          } else {
            x = 0;
            y = hh - 1 - (t - 2 * ww - hh);
          }
          pts.add(x * 65536 + y);
        }
      }
    }
    pts.sort();
    // Andrew's monotone chain.
    final xs = [for (final p in pts) p >> 16],
        ys = [for (final p in pts) p & 0xFFFF];
    final n = pts.length;
    if (n < 3) return;
    double cross(int o, int a, int b) =>
        ((xs[a] - xs[o]) * (ys[b] - ys[o]) - (ys[a] - ys[o]) * (xs[b] - xs[o]))
            .toDouble();
    final hull = <int>[];
    for (var i = 0; i < n; i++) {
      while (hull.length >= 2 &&
          cross(hull[hull.length - 2], hull.last, i) <= 0) {
        hull.removeLast();
      }
      hull.add(i);
    }
    final lower = hull.length + 1;
    for (var i = n - 2; i >= 0; i--) {
      while (hull.length >= lower &&
          cross(hull[hull.length - 2], hull.last, i) <= 0) {
        hull.removeLast();
      }
      hull.add(i);
    }
    hull.removeLast();
    final m = hull.length;
    if (m < 3) return;
    for (var y = y0; y <= y1; y++) {
      var lo = ww.toDouble(), hi = -1.0;
      for (var e = 0; e < m; e++) {
        final a = hull[e], b = hull[(e + 1) % m];
        final ya = ys[a], yb = ys[b];
        if ((ya <= y && yb >= y) || (yb <= y && ya >= y)) {
          if (ya == yb) {
            lo = math.min(lo, math.min(xs[a], xs[b]).toDouble());
            hi = math.max(hi, math.max(xs[a], xs[b]).toDouble());
          } else {
            final x = xs[a] + (xs[b] - xs[a]) * (y - ya) / (yb - ya);
            lo = math.min(lo, x);
            hi = math.max(hi, x);
          }
        }
      }
      if (hi < lo) continue;
      final xa = math.max(0, lo.floor()), xb = math.min(ww - 1, hi.ceil());
      for (var x = xa; x <= xb; x++) {
        keep[y * ww + x] = 1;
      }
    }
  }

  /// Share of the pixels in a 7 px ring around region [id] that look like paper.
  static double _ringPaperShare(
    Int32List label,
    int id,
    Uint8List paperlike,
    int ww,
    int hh,
    int x0,
    int y0,
    int x1,
    int y1,
  ) {
    const r = 7;
    final bx0 = math.max(0, x0 - r), by0 = math.max(0, y0 - r);
    final bx1 = math.min(ww - 1, x1 + r), by1 = math.min(hh - 1, y1 + r);
    final bw = bx1 - bx0 + 1, bh = by1 - by0 + 1;
    final inComp = Uint8List(bw * bh);
    for (var y = 0; y < bh; y++) {
      for (var x = 0; x < bw; x++) {
        if (label[(by0 + y) * ww + bx0 + x] == id) inComp[y * bw + x] = 1;
      }
    }
    final tmp = Uint8List(bw * bh);
    for (var y = 0; y < bh; y++) {
      for (var x = 0; x < bw; x++) {
        var any = 0;
        for (var d = -r; d <= r && any == 0; d++) {
          final xx = x + d;
          if (xx >= 0 && xx < bw && inComp[y * bw + xx] == 1) any = 1;
        }
        tmp[y * bw + x] = any;
      }
    }
    var ring = 0, paper = 0;
    for (var y = 0; y < bh; y++) {
      for (var x = 0; x < bw; x++) {
        if (inComp[y * bw + x] == 1) continue;
        var any = false;
        for (var d = -r; d <= r && !any; d++) {
          final yy = y + d;
          if (yy >= 0 && yy < bh && tmp[yy * bw + x] == 1) any = true;
        }
        if (!any) continue;
        ring++;
        paper += paperlike[(by0 + y) * ww + bx0 + x];
      }
    }
    return ring == 0 ? 0 : paper / ring;
  }

  /// Fills holes, grows the region and feathers its rim into a soft cover.
  static Float32List _buildAlpha(Uint8List keep, int ww, int hh) {
    final total = ww * hh;
    final long = math.max(ww, hh);
    final m = Uint8List.fromList(keep);

    // Holes (nails, creases): background not reachable from the border.
    final reach = Uint8List(total);
    final stack = Int32List(total);
    var sp = 0;
    void seed(int x, int y) {
      final i = y * ww + x;
      if (m[i] == 0 && reach[i] == 0) {
        reach[i] = 1;
        stack[sp++] = i;
      }
    }

    for (var x = 0; x < ww; x++) {
      seed(x, 0);
      seed(x, hh - 1);
    }
    for (var y = 0; y < hh; y++) {
      seed(0, y);
      seed(ww - 1, y);
    }
    while (sp > 0) {
      final cur = stack[--sp];
      final cx = cur % ww, cy = cur ~/ ww;
      if (cx > 0) seed(cx - 1, cy);
      if (cx < ww - 1) seed(cx + 1, cy);
      if (cy > 0) seed(cx, cy - 1);
      if (cy < hh - 1) seed(cx, cy + 1);
    }
    for (var i = 0; i < total; i++) {
      if (m[i] == 0 && reach[i] == 0) m[i] = 1;
    }

    // Grow by a disc (about 1.2 % of the long side), stamping from the rim only.
    final r = math.max(2, (long * 0.012).round());
    final half = Int32List(2 * r + 1);
    for (var dy = -r; dy <= r; dy++) {
      half[dy + r] = math.sqrt((r * r - dy * dy).toDouble()).floor();
    }
    final grown = Uint8List.fromList(m);
    for (var y = 0; y < hh; y++) {
      for (var x = 0; x < ww; x++) {
        final i = y * ww + x;
        if (m[i] == 0) continue;
        final rim =
            x == 0 ||
            y == 0 ||
            x == ww - 1 ||
            y == hh - 1 ||
            m[i - 1] == 0 ||
            m[i + 1] == 0 ||
            m[i - ww] == 0 ||
            m[i + ww] == 0;
        if (!rim) continue;
        for (var dy = -r; dy <= r; dy++) {
          final yy = y + dy;
          if (yy < 0 || yy >= hh) continue;
          final hx = half[dy + r];
          final xa = math.max(0, x - hx), xb = math.min(ww - 1, x + hx);
          final base = yy * ww;
          for (var xx = xa; xx <= xb; xx++) {
            grown[base + xx] = 1;
          }
        }
      }
    }

    // Feather: three box blurs (about a Gaussian of 0.6 % of the long side).
    var a = Float32List(total);
    for (var i = 0; i < total; i++) {
      a[i] = grown[i].toDouble();
    }
    final rad = math.max(1, (long * 0.006 * 0.9).round());
    for (var pass = 0; pass < 3; pass++) {
      a = _boxBlur(a, ww, hh, rad);
    }
    for (var i = 0; i < total; i++) {
      a[i] = ((a[i] - 0.15) / 0.7).clamp(0.0, 1.0).toDouble();
    }
    return a;
  }

  /// Replaces the finger cover in [rgb] ([w] x [h]) by clean paper, in place.
  /// [rgb] may be any look of the page (colour, gray, black and white).
  ///
  /// Pass [sameImage] when [rgb] is the very picture [detect] ran on: its shrunk
  /// copy is then reused.
  static void inpaint(
    Uint8List rgb,
    int w,
    int h,
    FingerDetection d, {
    bool sameImage = false,
  }) {
    final aw = d.width, ah = d.height;
    final alpha = d.alpha;

    // Where the cover is, to skip the rest of the picture.
    var ax0 = aw, ay0 = ah, ax1 = -1, ay1 = -1;
    final excl = Uint8List(aw * ah);
    for (var y = 0; y < ah; y++) {
      for (var x = 0; x < aw; x++) {
        if (alpha[y * aw + x] > 0.02) {
          excl[y * aw + x] = 1;
          if (x < ax0) ax0 = x;
          if (x > ax1) ax1 = x;
          if (y < ay0) ay0 = y;
          if (y > ay1) ay1 = y;
        }
      }
    }
    if (ax1 < 0) return;

    // Paper colour without the fingers, on the working grid of this picture.
    final plain = d.smallPlain;
    final s = sameImage && plain != null && plain.length == aw * ah * 3
        ? plain
        : _areaResize(rgb, w, h, aw, ah);
    final cell = math.max(6, (math.max(aw, ah) / 50).round());
    // Wider than the cover: the halo and contact shadow around a finger must not
    // tint the paper colour that replaces it.
    final wide = _dilateBox(
      excl,
      aw,
      ah,
      math.max(3, (math.max(aw, ah) * 0.02).round()),
    );
    // And every skin-coloured pixel, also on fingers that were not removed.
    final skinWide = _dilateBox(d.skin, aw, ah, 2);
    for (var i = 0; i < wide.length; i++) {
      if (skinWide[i] != 0) wide[i] = 1;
    }
    final grid = _paperGrid(s, aw, ah, cell, wide, topShare: 0.55);
    final gw = (aw + cell - 1) ~/ cell, gh = (ah + cell - 1) ~/ cell;

    final sd = _grain(rgb, w, h, alpha, aw, ah);
    final rng = _Rng(0x5EED1234);
    final sx = aw / w, sy = ah / h;
    final x0 = math.max(0, ((ax0 - 2) / sx).floor()),
        x1 = math.min(w - 1, ((ax1 + 3) / sx).ceil());
    final y0 = math.max(0, ((ay0 - 2) / sy).floor()),
        y1 = math.min(h - 1, ((ay1 + 3) / sy).ceil());
    final bw = x1 - x0 + 1, bh = y1 - y0 + 1;

    // Cover at full size (bilinear from the working size), for the box only.
    final cover = Float32List(bw * bh);
    for (var y = y0; y <= y1; y++) {
      final fy = ((y + 0.5) * sy - 0.5).clamp(0.0, ah - 1.0).toDouble();
      final ya = fy.floor(), yb = math.min(ya + 1, ah - 1);
      final ty = fy - ya;
      for (var x = x0; x <= x1; x++) {
        final fx = ((x + 0.5) * sx - 0.5).clamp(0.0, aw - 1.0).toDouble();
        final xa = fx.floor(), xb = math.min(xa + 1, aw - 1);
        final tx = fx - xa;
        cover[(y - y0) * bw + (x - x0)] =
            (alpha[ya * aw + xa] * (1 - tx) + alpha[ya * aw + xb] * tx) *
                (1 - ty) +
            (alpha[yb * aw + xa] * (1 - tx) + alpha[yb * aw + xb] * tx) * ty;
      }
    }

    // Ruled lines and other long thin marks continue through the patch: the
    // darkening seen just outside the cover (median over a short window, so
    // isolated letters do not count) is carried across it, along rows and along
    // columns, and only ever darkens.
    final tmp = List<double>.filled(3, 0);
    double lumaDev(int x, int y) {
      final o = (y * w + x) * 3;
      _gridInto(grid, gw, gh, cell / sx, cell / sy, x, y, tmp);
      final lp = 0.299 * tmp[0] + 0.587 * tmp[1] + 0.114 * tmp[2];
      return 0.299 * rgb[o] + 0.587 * rgb[o + 1] + 0.114 * rgb[o + 2] - lp;
    }

    bool valid(int x, int y) {
      final ax = math.min(aw - 1, (x * sx).floor()),
          ay = math.min(ah - 1, (y * sy).floor());
      return wide[ay * aw + ax] == 0;
    }

    final win = math.max(10, (math.max(w, h) * 0.02).round());
    final lineH = Float32List(bw * bh);
    final lineV = Float32List(bw * bh);
    final buf = Float64List(win);

    /// 85th percentile of the deviations of up to [win] valid pixels from ([px],[py])
    /// stepping by ([dx],[dy]); NaN when too few.
    double edge(int px, int py, int dx, int dy) {
      var n = 0;
      var x = px, y = py;
      // Skip the halo band first (it is not valid), then take the next [win].
      for (
        var k = 0;
        k < win * 6 && n < win && x >= 0 && y >= 0 && x < w && y < h;
        k++
      ) {
        if (valid(x, y)) buf[n++] = lumaDev(x, y);
        x += dx;
        y += dy;
      }
      if (n < win ~/ 2) return double.nan;
      final v = buf.sublist(0, n)..sort();
      // A ruled line is dark along the whole window; text has paper between
      // its strokes. The brighter part tells them apart.
      return v[(n * 0.85).floor().clamp(0, n - 1)];
    }

    double dead(double d) => d.isNaN ? 0 : (d < -8 ? d + 8 : 0);

    void carry(bool horizontal) {
      final outer = horizontal ? bh : bw, inner = horizontal ? bw : bh;
      final target = horizontal ? lineH : lineV;
      for (var o = 0; o < outer; o++) {
        var i = 0;
        while (i < inner) {
          final idx = horizontal ? o * bw + i : i * bw + o;
          if (cover[idx] <= 0.5) {
            i++;
            continue;
          }
          var j = i;
          while (j < inner &&
              cover[horizontal ? o * bw + j : j * bw + o] > 0.5) {
            j++;
          }
          final len = j - i;
          final ox = horizontal ? x0 : x0 + o, oy = horizontal ? y0 + o : y0;
          // Window just before the run and just after it.
          final a = horizontal
              ? edge(ox + i - 1, oy, -1, 0)
              : edge(ox, oy + i - 1, 0, -1);
          final b = horizontal
              ? edge(ox + j, oy, 1, 0)
              : edge(ox, oy + j, 0, 1);
          if (!a.isNaN || !b.isNaN) {
            for (var k = i; k < j; k++) {
              final t = (k - i + 1) / (len + 1);
              final d = a.isNaN ? b : (b.isNaN ? a : a * (1 - t) + b * t);
              target[horizontal ? o * bw + k : k * bw + o] = dead(d);
            }
          }
          i = j;
        }
      }
    }

    carry(true);
    carry(false);

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final bi = (y - y0) * bw + (x - x0);
        final a = cover[bi];
        if (a <= 0.002) continue;
        _gridInto(grid, gw, gh, cell / sx, cell / sy, x, y, tmp);
        final nz = sd == 0 ? 0.0 : rng.gauss() * sd;
        final line = math.min(lineH[bi], lineV[bi]);
        final o = (y * w + x) * 3;
        for (var c = 0; c < 3; c++) {
          final v = rgb[o + c] * (1 - a) + (tmp[c] + nz + line) * a;
          rgb[o + c] = v < 0 ? 0 : (v > 255 ? 255 : v.round());
        }
      }
    }
  }

  /// Paper grain (noise level) of the untouched part of the page.
  static double _grain(
    Uint8List rgb,
    int w,
    int h,
    Float32List alpha,
    int aw,
    int ah,
  ) {
    final vals = <double>[];
    for (var y = 2; y < h - 2; y += 7) {
      final ay = math.min(ah - 1, (y * ah / h).floor());
      for (var x = 2; x < w - 2; x += 7) {
        final ax = math.min(aw - 1, (x * aw / w).floor());
        if (alpha[ay * aw + ax] > 0.02) continue;
        double g(int xx, int yy) {
          final o = (yy * w + xx) * 3;
          return 0.299 * rgb[o] + 0.587 * rgb[o + 1] + 0.114 * rgb[o + 2];
        }

        var m = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          for (var dx = -1; dx <= 1; dx++) {
            m += g(x + dx, y + dy);
          }
        }
        vals.add((g(x, y) - m / 9).abs());
      }
    }
    if (vals.length < 50) return 0;
    vals.sort();
    final mad = vals[vals.length ~/ 2];
    return (mad * 1.4826 * 0.6).clamp(0.0, 3.0).toDouble();
  }

  /// Square dilation of a 0/1 mask by [r] pixels (separable).
  static Uint8List _dilateBox(Uint8List m, int w, int h, int r) {
    final tmp = Uint8List(w * h);
    for (var y = 0; y < h; y++) {
      var last = -1000000;
      for (var x = 0; x < w; x++) {
        if (m[y * w + x] != 0) last = x;
        if (x - last <= r) tmp[y * w + x] = 1;
      }
      last = 1000000;
      for (var x = w - 1; x >= 0; x--) {
        if (m[y * w + x] != 0) last = x;
        if (last - x <= r) tmp[y * w + x] = 1;
      }
    }
    final out = Uint8List(w * h);
    for (var x = 0; x < w; x++) {
      var last = -1000000;
      for (var y = 0; y < h; y++) {
        if (tmp[y * w + x] != 0) last = y;
        if (y - last <= r) out[y * w + x] = 1;
      }
      last = 1000000;
      for (var y = h - 1; y >= 0; y--) {
        if (tmp[y * w + x] != 0) last = y;
        if (last - y <= r) out[y * w + x] = 1;
      }
    }
    return out;
  }

  static (int, int) _workSize(int w, int h) {
    final k = math.min(1.0, workLong / math.max(w, h));
    return (math.max(8, (w * k).round()), math.max(8, (h * k).round()));
  }

  /// Area-average resize of RGB bytes to [ow] x [oh] floats (0..255): every
  /// output pixel is the mean of the source area it covers, partial pixels
  /// counted by their share. Two passes with the weights worked out once and
  /// memory read row by row.
  static Float32List _areaResize(Uint8List src, int w, int h, int ow, int oh) {
    // Horizontal pass: h rows x ow columns.
    final xs = _areaWeights(w, ow);
    final tmp = Float32List(h * ow * 3);
    for (var y = 0; y < h; y++) {
      final row = y * w * 3;
      var t = y * ow * 3;
      for (var ox = 0; ox < ow; ox++) {
        var r = 0.0, g = 0.0, b = 0.0;
        final from = xs.start[ox], to = from + xs.count[ox];
        var wi = xs.offset[ox];
        for (var i = from; i < to; i++) {
          final wt = xs.weight[wi++];
          final o = row + i * 3;
          r += src[o] * wt;
          g += src[o + 1] * wt;
          b += src[o + 2] * wt;
        }
        tmp[t++] = r;
        tmp[t++] = g;
        tmp[t++] = b;
      }
    }
    // Vertical pass: oh rows, summed a whole row at a time.
    final ys = _areaWeights(h, oh);
    final out = Float32List(oh * ow * 3);
    final acc = Float64List(ow * 3);
    final rowLen = ow * 3;
    for (var oy = 0; oy < oh; oy++) {
      acc.fillRange(0, rowLen, 0.0);
      final from = ys.start[oy], to = from + ys.count[oy];
      var wi = ys.offset[oy];
      for (var j = from; j < to; j++) {
        final wt = ys.weight[wi++];
        final base = j * rowLen;
        for (var k = 0; k < rowLen; k++) {
          acc[k] += tmp[base + k] * wt;
        }
      }
      final ob = oy * rowLen;
      for (var k = 0; k < rowLen; k++) {
        out[ob + k] = acc[k];
      }
    }
    return out;
  }

  /// For each of [outN] output positions: the first source index, how many
  /// source pixels it covers and their weights (partial coverage at the ends,
  /// scaled so the weights add up to 1).
  static _AreaWeights _areaWeights(int srcN, int outN) {
    final k = srcN / outN;
    final start = Int32List(outN),
        count = Int32List(outN),
        offset = Int32List(outN);
    final weight = Float64List(srcN + 2 * outN + 2);
    var wi = 0;
    for (var o = 0; o < outN; o++) {
      final a = o * k, b = (o + 1) * k;
      final i0 = a.floor(), i1 = math.min(srcN - 1, (b - 1e-9).floor());
      start[o] = i0;
      count[o] = i1 - i0 + 1;
      offset[o] = wi;
      var sum = 0.0;
      for (var i = i0; i <= i1; i++) {
        final wt = math.min(b, i + 1.0) - math.max(a, i.toDouble());
        weight[wi++] = wt;
        sum += wt;
      }
      for (var q = offset[o]; q < wi; q++) {
        weight[q] /= sum;
      }
    }
    return _AreaWeights(start, count, offset, weight);
  }

  /// [1 2 1] / 4 blur of float RGB, edges repeated.
  static void _blur121(Float32List d, int w, int h) {
    final row = Float32List(math.max(w, h) * 3);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        final xm = x == 0 ? 0 : x - 1, xp = x == w - 1 ? x : x + 1;
        for (var c = 0; c < 3; c++) {
          row[x * 3 + c] =
              (d[(y * w + xm) * 3 + c] +
                  2 * d[(y * w + x) * 3 + c] +
                  d[(y * w + xp) * 3 + c]) /
              4;
        }
      }
      for (var x = 0; x < w * 3; x++) {
        d[y * w * 3 + x] = row[x];
      }
    }
    for (var x = 0; x < w; x++) {
      for (var y = 0; y < h; y++) {
        final ym = y == 0 ? 0 : y - 1, yp = y == h - 1 ? y : y + 1;
        for (var c = 0; c < 3; c++) {
          row[y * 3 + c] =
              (d[(ym * w + x) * 3 + c] +
                  2 * d[(y * w + x) * 3 + c] +
                  d[(yp * w + x) * 3 + c]) /
              4;
        }
      }
      for (var y = 0; y < h; y++) {
        for (var c = 0; c < 3; c++) {
          d[(y * w + x) * 3 + c] = row[y * 3 + c];
        }
      }
    }
  }

  static Float32List _boxBlur(Float32List a, int w, int h, int r) {
    final tmp = Float32List(w * h);
    final out = Float32List(w * h);
    final n = 2 * r + 1;
    for (var y = 0; y < h; y++) {
      var sum = 0.0;
      for (var k = -r; k <= r; k++) {
        sum += a[y * w + k.clamp(0, w - 1)];
      }
      for (var x = 0; x < w; x++) {
        tmp[y * w + x] = sum / n;
        sum +=
            a[y * w + math.min(w - 1, x + r + 1)] -
            a[y * w + math.max(0, x - r)];
      }
    }
    for (var x = 0; x < w; x++) {
      var sum = 0.0;
      for (var k = -r; k <= r; k++) {
        sum += tmp[k.clamp(0, h - 1) * w + x];
      }
      for (var y = 0; y < h; y++) {
        out[y * w + x] = sum / n;
        sum +=
            tmp[math.min(h - 1, y + r + 1) * w + x] -
            tmp[math.max(0, y - r) * w + x];
      }
    }
    return out;
  }

  /// Local paper colour on a grid of [cell] px cells: the mean of the brightest
  /// [topShare] (default 35 %) of the usable pixels of each cell (ink and fingers
  /// are darker).
  /// Pixels with [excl] set are not used. Empty cells are filled from their
  /// neighbours, then the grid is smoothed. RGB, [gw] x [gh] cells.
  static Float32List _paperGrid(
    Float32List s,
    int w,
    int h,
    int cell,
    Uint8List? excl, {
    double topShare = 0.35,
  }) {
    final gw = (w + cell - 1) ~/ cell, gh = (h + cell - 1) ~/ cell;
    final grid = Float32List(gw * gh * 3);
    final ok = Uint8List(gw * gh);
    final hist = Int32List(256);
    for (var gy = 0; gy < gh; gy++) {
      for (var gx = 0; gx < gw; gx++) {
        final xa = gx * cell, xb = math.min(w, xa + cell);
        final ya = gy * cell, yb = math.min(h, ya + cell);
        hist.fillRange(0, 256, 0);
        var n = 0;
        for (var y = ya; y < yb; y++) {
          for (var x = xa; x < xb; x++) {
            if (excl != null && excl[y * w + x] != 0) continue;
            final o = (y * w + x) * 3;
            final l = (0.299 * s[o] + 0.587 * s[o + 1] + 0.114 * s[o + 2])
                .round()
                .clamp(0, 255);
            hist[l]++;
            n++;
          }
        }
        if (n < cell * cell * 0.25) continue;
        var t = 255, acc = 0;
        final need = n * topShare;
        while (t > 0 && acc < need) {
          acc += hist[t];
          t--;
        }
        t++;
        var r = 0.0, g = 0.0, b = 0.0;
        var m = 0;
        for (var y = ya; y < yb; y++) {
          for (var x = xa; x < xb; x++) {
            if (excl != null && excl[y * w + x] != 0) continue;
            final o = (y * w + x) * 3;
            final l = (0.299 * s[o] + 0.587 * s[o + 1] + 0.114 * s[o + 2])
                .round()
                .clamp(0, 255);
            if (l < t) continue;
            r += s[o];
            g += s[o + 1];
            b += s[o + 2];
            m++;
          }
        }
        final gi = (gy * gw + gx) * 3;
        grid[gi] = r / m;
        grid[gi + 1] = g / m;
        grid[gi + 2] = b / m;
        ok[gy * gw + gx] = 1;
      }
    }
    var valid = 0;
    for (final v in ok) {
      valid += v;
    }
    if (valid == 0) {
      grid.fillRange(0, grid.length, 255);
      return grid;
    }
    // Fill empty cells from valid neighbours, ring by ring.
    for (var it = 0; it < math.max(gw, gh) && valid < gw * gh; it++) {
      final next = Uint8List.fromList(ok);
      for (var gy = 0; gy < gh; gy++) {
        for (var gx = 0; gx < gw; gx++) {
          if (ok[gy * gw + gx] == 1) continue;
          var r = 0.0, g = 0.0, b = 0.0, k = 0;
          void add(int nx, int ny) {
            if (nx < 0 ||
                ny < 0 ||
                nx >= gw ||
                ny >= gh ||
                ok[ny * gw + nx] == 0) {
              return;
            }
            final gi = (ny * gw + nx) * 3;
            r += grid[gi];
            g += grid[gi + 1];
            b += grid[gi + 2];
            k++;
          }

          add(gx - 1, gy);
          add(gx + 1, gy);
          add(gx, gy - 1);
          add(gx, gy + 1);
          if (k == 0) continue;
          final gi = (gy * gw + gx) * 3;
          grid[gi] = r / k;
          grid[gi + 1] = g / k;
          grid[gi + 2] = b / k;
          next[gy * gw + gx] = 1;
          valid++;
        }
      }
      for (var i = 0; i < ok.length; i++) {
        ok[i] = next[i];
      }
    }
    _blur121(grid, gw, gh);
    return grid;
  }

  /// Bilinear paper colour at pixel ([x], [y]) for a grid whose cells are
  /// [cellX] x [cellY] pixels wide, written into [out] (RGB).
  static void _gridInto(
    Float32List grid,
    int gw,
    int gh,
    double cellX,
    double cellY,
    int x,
    int y,
    List<double> out,
  ) {
    final fx = ((x + 0.5) / cellX - 0.5).clamp(0.0, gw - 1.0).toDouble();
    final fy = ((y + 0.5) / cellY - 0.5).clamp(0.0, gh - 1.0).toDouble();
    final xa = fx.floor(), xb = math.min(xa + 1, gw - 1);
    final ya = fy.floor(), yb = math.min(ya + 1, gh - 1);
    final tx = fx - xa, ty = fy - ya;
    for (var c = 0; c < 3; c++) {
      final a =
          grid[(ya * gw + xa) * 3 + c] * (1 - tx) +
          grid[(ya * gw + xb) * 3 + c] * tx;
      final b =
          grid[(yb * gw + xa) * 3 + c] * (1 - tx) +
          grid[(yb * gw + xb) * 3 + c] * tx;
      out[c] = a * (1 - ty) + b * ty;
    }
  }
}

class _AreaWeights {
  const _AreaWeights(this.start, this.count, this.offset, this.weight);
  final Int32List start;
  final Int32List count;
  final Int32List offset;
  final Float64List weight;
}

/// Small deterministic noise source (the same picture always gives the same
/// result).
class _Rng {
  _Rng(this._s);
  int _s;

  double _next() {
    _s ^= (_s << 13) & 0xFFFFFFFF;
    _s ^= _s >> 17;
    _s ^= (_s << 5) & 0xFFFFFFFF;
    _s &= 0xFFFFFFFF;
    return _s / 0xFFFFFFFF;
  }

  /// Roughly Gaussian, mean 0, std 1.
  double gauss() => (_next() + _next() + _next() - 1.5) * 2.0;
}
