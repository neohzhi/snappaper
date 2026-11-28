import 'dart:typed_data';

/// Contrast-limited adaptive histogram equalisation (CLAHE) of an 8-bit grey
/// plane. Pure Dart, no dependencies.
///
/// Used by the document detector as an extra candidate pass for scenes where the
/// page and its surroundings are almost the same brightness (white paper held
/// against a white wall): there the edge steps are a few grey levels, and
/// equalising each tile's histogram turns them into steps the line detector can
/// see. The detector's *evidence* (confidence) is always measured on the
/// original plane, so enhancement cannot make a wrong outline look better.
///
/// Same scheme as the common CLAHE: the plane is cut into [tiles] x [tiles]
/// tiles, each tile's histogram is clipped at [clipLimit] x (average bin height)
/// and the clipped part is spread over all bins, the clipped CDFs become
/// per-tile look-up tables, and every pixel is mapped by bilinear interpolation
/// between the four nearest tile tables (no visible tile seams).
class LocalContrast {
  const LocalContrast._();

  static Uint8List clahe(
    Uint8List src,
    int width,
    int height, {
    double clipLimit = 3.0,
    int tiles = 8,
  }) {
    assert(src.length >= width * height);
    final tx = tiles < 1 ? 1 : (tiles > width ? width : tiles);
    final ty = tiles < 1 ? 1 : (tiles > height ? height : tiles);
    // Tile edges (rounded, cover the plane exactly).
    final xEdge = List<int>.generate(tx + 1, (i) => (i * width) ~/ tx);
    final yEdge = List<int>.generate(ty + 1, (i) => (i * height) ~/ ty);

    // One 256-entry look-up table per tile.
    final luts = Uint8List(tx * ty * 256);
    final hist = Int32List(256);
    for (var j = 0; j < ty; j++) {
      for (var i = 0; i < tx; i++) {
        hist.fillRange(0, 256, 0);
        final x0 = xEdge[i],
            x1 = xEdge[i + 1],
            y0 = yEdge[j],
            y1 = yEdge[j + 1];
        for (var y = y0; y < y1; y++) {
          final row = y * width;
          for (var x = x0; x < x1; x++) {
            hist[src[row + x]]++;
          }
        }
        final area = (x1 - x0) * (y1 - y0);
        if (area <= 0) continue;
        var clip = (clipLimit * area / 256).floor();
        if (clip < 1) clip = 1;
        var excess = 0;
        for (var b = 0; b < 256; b++) {
          if (hist[b] > clip) {
            excess += hist[b] - clip;
            hist[b] = clip;
          }
        }
        final add = excess ~/ 256;
        var rest = excess - add * 256;
        for (var b = 0; b < 256; b++) {
          hist[b] += add;
        }
        if (rest > 0) {
          final step = (256 ~/ rest) < 1 ? 1 : 256 ~/ rest;
          for (var b = 0; b < 256 && rest > 0; b += step) {
            hist[b]++;
            rest--;
          }
        }
        final base = (j * tx + i) * 256;
        var sum = 0;
        final scale = 255.0 / area;
        for (var b = 0; b < 256; b++) {
          sum += hist[b];
          final v = (sum * scale).round();
          luts[base + b] = v > 255 ? 255 : v;
        }
      }
    }

    // Bilinear blend of the four nearest tile tables.
    final out = Uint8List(width * height);
    final tw = width / tx, th = height / ty;
    // Per column / row: left and right tile and the weight of the right one.
    final cx0 = Int32List(width), cx1 = Int32List(width);
    final cw = Float64List(width);
    for (var x = 0; x < width; x++) {
      final f = (x + 0.5) / tw - 0.5;
      var a = f.floor();
      final w = f - a;
      var b = a + 1;
      if (a < 0) a = 0;
      if (b > tx - 1) b = tx - 1;
      if (a > tx - 1) a = tx - 1;
      cx0[x] = a;
      cx1[x] = b;
      cw[x] = w;
    }
    for (var y = 0; y < height; y++) {
      final f = (y + 0.5) / th - 0.5;
      var a = f.floor();
      final wy = f - a;
      var b = a + 1;
      if (a < 0) a = 0;
      if (b > ty - 1) b = ty - 1;
      if (a > ty - 1) a = ty - 1;
      final rowA = a * tx, rowB = b * tx;
      final row = y * width;
      for (var x = 0; x < width; x++) {
        final v = src[row + x];
        final l00 = luts[(rowA + cx0[x]) * 256 + v];
        final l01 = luts[(rowA + cx1[x]) * 256 + v];
        final l10 = luts[(rowB + cx0[x]) * 256 + v];
        final l11 = luts[(rowB + cx1[x]) * 256 + v];
        final wx = cw[x];
        final top = l00 + (l01 - l00) * wx;
        final bot = l10 + (l11 - l10) * wx;
        final r = (top + (bot - top) * wy).round();
        out[row + x] = r < 0 ? 0 : (r > 255 ? 255 : r);
      }
    }
    return out;
  }
}
