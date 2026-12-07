import 'dart:math' as math;
import 'dart:typed_data';

/// An 8-bit RGB picture, 3 interleaved bytes per pixel.
class RgbImage {
  const RgbImage(this.width, this.height, this.rgb);
  final int width;
  final int height;
  final Uint8List rgb;
}

/// Fast area-average (box) downscaling of a big photo to a few small copies.
///
/// `img.copyResize(..., Interpolation.average)` walks every pixel of a 12 MP
/// photo through generic pixel objects, once per copy; the fused detector needs
/// three or more copies. Here the photo is read ONCE, with typed lists, and
/// shrunk by a whole factor (exact integer box averages) to a picture about
/// twice as wide as the biggest copy wanted; every copy is then an exact
/// fractional area average (each output pixel is the mean of the source area it
/// covers, with partial pixels weighted by coverage, like PIL's BOX filter) of
/// that smaller picture.
class BoxResize {
  BoxResize._();

  /// [src] holds [channels] (3 = RGB, 4 = RGBA, alpha ignored) interleaved
  /// bytes per pixel. Returns one picture per entry of [widths] (a width wider
  /// than the source gives the source size), in the same order.
  static List<RgbImage> toWidths(
    Uint8List src,
    int w,
    int h,
    int channels,
    List<int> widths,
  ) {
    assert(channels == 3 || channels == 4);
    var maxW = 1;
    for (final x in widths) {
      maxW = math.max(maxW, math.min(x, w));
    }
    // Whole-number reduction keeping at least 2x the biggest target width, so
    // that the partial-pixel blur of the second stage stays below a pixel of
    // the smallest copy.
    final k = math.max(1, w ~/ (2 * maxW));
    final base = k == 1
        ? _toRgb(src, w, h, channels)
        : _reduce(src, w, h, channels, k);
    return [for (final x in widths) _toWidth(base, math.min(x, w))];
  }

  static RgbImage _toRgb(Uint8List src, int w, int h, int channels) {
    if (channels == 3) return RgbImage(w, h, src);
    final out = Uint8List(w * h * 3);
    for (var i = 0, o = 0; i < w * h * 4; i += 4) {
      out[o++] = src[i];
      out[o++] = src[i + 1];
      out[o++] = src[i + 2];
    }
    return RgbImage(w, h, out);
  }

  /// Exact k x k box average (partial blocks at the right / bottom edge average
  /// the pixels they have).
  static RgbImage _reduce(Uint8List src, int w, int h, int channels, int k) {
    final ow = (w + k - 1) ~/ k, oh = (h + k - 1) ~/ k;
    final out = Uint8List(ow * oh * 3);
    final rowSum = Int32List(ow * 3);
    for (var oy = 0; oy < oh; oy++) {
      rowSum.fillRange(0, rowSum.length, 0);
      final y0 = oy * k, y1 = math.min(y0 + k, h);
      for (var y = y0; y < y1; y++) {
        var p = y * w * channels;
        for (var ox = 0; ox < ow; ox++) {
          final x1 = math.min((ox + 1) * k, w);
          var r = 0, g = 0, b = 0;
          for (var x = ox * k; x < x1; x++, p += channels) {
            r += src[p];
            g += src[p + 1];
            b += src[p + 2];
          }
          final s = ox * 3;
          rowSum[s] += r;
          rowSum[s + 1] += g;
          rowSum[s + 2] += b;
        }
      }
      final rows = y1 - y0;
      var o = oy * ow * 3;
      for (var ox = 0; ox < ow; ox++) {
        final cols = math.min((ox + 1) * k, w) - ox * k;
        final n = rows * cols;
        final s = ox * 3;
        out[o++] = (rowSum[s] + n ~/ 2) ~/ n;
        out[o++] = (rowSum[s + 1] + n ~/ 2) ~/ n;
        out[o++] = (rowSum[s + 2] + n ~/ 2) ~/ n;
      }
    }
    return RgbImage(ow, oh, out);
  }

  /// Fractional area average to [ow] pixels wide (height from the aspect, rounded).
  static RgbImage _toWidth(RgbImage s, int ow) {
    if (ow >= s.width) return s;
    final oh = math.max(1, (s.height * ow / s.width).round());
    final sx = s.width / ow, sy = s.height / oh;
    // horizontal pass -> Float32 [s.height][ow][3]
    final tmp = Float32List(s.height * ow * 3);
    final hStart = Int32List(ow), hEnd = Int32List(ow);
    final hOff = Int32List(ow + 1);
    final hw = <double>[];
    for (var x = 0; x < ow; x++) {
      final a = x * sx, b = (x + 1) * sx;
      final i0 = a.floor(), i1 = math.min(b.ceil(), s.width);
      hStart[x] = i0;
      hEnd[x] = i1;
      hOff[x] = hw.length;
      for (var i = i0; i < i1; i++) {
        hw.add((math.min(b, i + 1.0) - math.max(a, i.toDouble())) / sx);
      }
    }
    hOff[ow] = hw.length;
    final hWeights = Float32List.fromList(hw);
    for (var y = 0; y < s.height; y++) {
      final row = y * s.width * 3;
      var o = y * ow * 3;
      for (var x = 0; x < ow; x++) {
        var r = 0.0, g = 0.0, b = 0.0;
        var wi = hOff[x];
        for (var i = hStart[x]; i < hEnd[x]; i++, wi++) {
          final p = row + i * 3;
          final wt = hWeights[wi];
          r += s.rgb[p] * wt;
          g += s.rgb[p + 1] * wt;
          b += s.rgb[p + 2] * wt;
        }
        tmp[o++] = r;
        tmp[o++] = g;
        tmp[o++] = b;
      }
    }
    // vertical pass
    final out = Uint8List(ow * oh * 3);
    final acc = Float32List(ow * 3);
    for (var y = 0; y < oh; y++) {
      final a = y * sy, b = (y + 1) * sy;
      final j0 = a.floor(), j1 = math.min(b.ceil(), s.height);
      acc.fillRange(0, acc.length, 0);
      for (var j = j0; j < j1; j++) {
        final wt = (math.min(b, j + 1.0) - math.max(a, j.toDouble())) / sy;
        final row = j * ow * 3;
        for (var i = 0; i < acc.length; i++) {
          acc[i] += tmp[row + i] * wt;
        }
      }
      final o = y * ow * 3;
      for (var i = 0; i < acc.length; i++) {
        final v = (acc[i] + 0.5).floor();
        out[o + i] = v < 0 ? 0 : (v > 255 ? 255 : v);
      }
    }
    return RgbImage(ow, oh, out);
  }

  /// Brightness plane, the same recipe as `PerspectiveCrop.lumaOf`: with
  /// [chroma] the colourfulness of a pixel is subtracted (paper is neutral,
  /// floors and tables are not).
  static Uint8List luma(RgbImage im, {required bool chroma}) {
    final n = im.width * im.height;
    final out = Uint8List(n);
    final c = im.rgb;
    for (var i = 0, p = 0; i < n; i++, p += 3) {
      final r = c[p], g = c[p + 1], b = c[p + 2];
      final y = (0.299 * r + 0.587 * g + 0.114 * b).round();
      if (chroma) {
        final hi = r > g ? (r > b ? r : b) : (g > b ? g : b);
        final lo = r < g ? (r < b ? r : b) : (g < b ? g : b);
        final v = (y - 0.65 * (hi - lo)).round();
        out[i] = v < 0 ? 0 : (v > 255 ? 255 : v);
      } else {
        out[i] = y > 255 ? 255 : y;
      }
    }
    return out;
  }

  /// Colour-saturation plane (max - min of R,G,B, doubled): bright where the
  /// picture is colourful, dark where it is grey, white or black.
  static Uint8List saturation(RgbImage im) {
    final n = im.width * im.height;
    final out = Uint8List(n);
    final c = im.rgb;
    for (var i = 0, p = 0; i < n; i++, p += 3) {
      final r = c[p], g = c[p + 1], b = c[p + 2];
      final hi = r > g ? (r > b ? r : b) : (g > b ? g : b);
      final lo = r < g ? (r < b ? r : b) : (g < b ? g : b);
      final v = 2 * (hi - lo);
      out[i] = v > 255 ? 255 : v;
    }
    return out;
  }
}
