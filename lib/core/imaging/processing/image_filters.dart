import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/image_bytes.dart';

/// Document & ID card enhancement filters.
///
///  - [auto]   "Magic colour": per-channel tone curve, paper -> pure white,
///    coloured ink / stamps / pens keep their hue and stay vivid.
///  - [bw]     "Black & white": luminance, hard knee, crisp black on white.
///  - [gray]   "Grayscale": luminance through the document tone curve.
///  - [idCard] "ID card enhance": preserves portrait photos, skin tones, and
///    coloured card watermarks/backgrounds while removing glare/shadows and
///    crispening text and numbers.
///
/// Speed: works directly on the raw RGB bytes with look-up tables and
/// per-row interpolation; no per-pixel objects.
class ImageFilters {
  static const String original = 'original';
  static const String auto = 'auto';
  static const String bw = 'bw';
  static const String gray = 'gray';
  static const String idCard = 'idCard';

  /// Longest side of a filtered page. 2000 px is ~240 dpi on A4: sharp text,
  /// and about 30% fewer pixels to process than 2400.
  static const int maxSide = 2000;

  /// Filters that can be re-rendered from an original page.
  static bool isRenderable(String f) =>
      f == auto || f == bw || f == gray || f == idCard;

  /// Reads [inPath], writes the filtered JPEG to [outPath]. Runs off the UI
  /// thread. Throws if the image can't be decoded.
  static Future<void> apply(String inPath, String outPath, String filter) {
    return Isolate.run(() {
      final decoded = img.decodeImage(File(inPath).readAsBytesSync());
      if (decoded == null) {
        throw const FormatException('Unsupported image format');
      }
      final image = fitAndFilter(decoded, filter);
      File(outPath).writeAsBytesSync(img.encodeJpg(image, quality: 90));
    });
  }

  /// Orients, downsizes (if needed) and filters [decoded]. Pure and
  /// synchronous: call it inside an isolate.
  static img.Image fitAndFilter(img.Image decoded, String filter) {
    // Magic colour, B&W and Grayscale have ONE renderer, the one the Filter and
    // Adjust previews use, so what you see there is what gets saved.
    if (filter == auto || filter == bw || filter == gray) {
      return PageAdjuster.render(decoded, PageAdjust.forLook(filter));
    }
    var image = img.bakeOrientation(decoded);
    if (image.width > maxSide || image.height > maxSide) {
      image = image.width >= image.height
          ? img.copyResize(
              image,
              width: maxSide,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              image,
              height: maxSide,
              interpolation: img.Interpolation.average,
            );
    }
    // PNG with alpha, grey JPEG, 16-bit, paletted PNG: filterInPlace needs unpacked 8-bit RGB.
    image = ensurePackedRgb8(image);
    filterInPlace(image, filter);
    return image;
  }

  static void filterInPlace(img.Image image, String filter) {
    if (image.hasPalette ||
        image.numChannels != 3 ||
        image.format != img.Format.uint8 ||
        image.data == null ||
        image.data!.rowStride != image.width * 3) {
      throw StateError('filterInPlace needs an unpacked 8-bit RGB image');
    }
    final w = image.width, h = image.height;
    final px = packedRgb8View(image);
    final bg = PaperBackground.estimate(px, w, h);
    final isBw = filter == bw;
    final isGray = filter == gray;
    final isIdCard = filter == idCard;

    // Look-up tables over v = pixel / paper (0..2) in 1/255 steps.
    final lutCurve = Uint8List(600);
    final lutBw = Uint8List(600);
    for (var i = 0; i < 600; i++) {
      final v = i / 255.0;
      lutCurve[i] = (_curve(v) * 255.0).round();
      // Adaptive knee with crisp edge transition for clean B&W document text
      final bwVal = v < 0.72
          ? 0.0
          : (v > 0.84 ? 1.0 : _smoothstep(0.72, 0.84, v));
      lutBw[i] = (bwVal * 255.0).round();
    }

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
      for (var x = 0; x < w; x++, o += 3) {
        final a = x0[x], b = x1[x], t = tx[x];
        final curBgR = rowR[a] * (1 - t) + rowR[b] * t;
        final curBgG = rowG[a] * (1 - t) + rowG[b] * t;
        final curBgB = rowB[a] * (1 - t) + rowB[b] * t;

        if (isIdCard) {
          // ID Card: Do NOT bleach to white paper.
          // Gently lift shadows and glare, boost text clarity, keep portrait & colors natural.
          final curBgLum = 0.299 * curBgR + 0.587 * curBgG + 0.114 * curBgB;
          final origR = px[o].toDouble();
          final origG = px[o + 1].toDouble();
          final origB = px[o + 2].toDouble();
          final origLum = 0.299 * origR + 0.587 * origG + 0.114 * origB;

          final ratio = curBgLum > 10.0 ? (210.0 / curBgLum) : 1.0;
          final gain = (1.0 + 0.35 * (ratio - 1.0)).clamp(0.85, 1.35);
          final liftedLum = (origLum * gain).clamp(0.0, 255.0);

          // Subtle S-curve for ID card legibility without blown highlights
          final norm = liftedLum / 255.0;
          final double enhancedNorm;
          if (norm < 0.20) {
            enhancedNorm = norm * 0.90; // sharpen dark text & MRZ
          } else if (norm > 0.94) {
            enhancedNorm = 1.0;
          } else {
            enhancedNorm = (norm - 0.20) / (0.94 - 0.20) * 0.76 + 0.18;
          }

          final finalLum = (enhancedNorm * 255.0).clamp(0.0, 255.0);
          final colorScale = origLum > 1e-3 ? (finalLum / origLum) : 1.0;

          px[o] = (origR * colorScale).clamp(0.0, 255.0).toInt();
          px[o + 1] = (origG * colorScale).clamp(0.0, 255.0).toInt();
          px[o + 2] = (origB * colorScale).clamp(0.0, 255.0).toInt();
          continue;
        }

        final invR = 255.0 / curBgR;
        final invG = 255.0 / curBgG;
        final invB = 255.0 / curBgB;
        final r = px[o] * invR, g = px[o + 1] * invG, bl = px[o + 2] * invB;

        if (isBw) {
          final v = 0.299 * r + 0.587 * g + 0.114 * bl;
          final t8 = lutBw[v >= 599 ? 599 : v.toInt()];
          px[o] = t8;
          px[o + 1] = t8;
          px[o + 2] = t8;
        } else if (isGray) {
          final v = 0.299 * r + 0.587 * g + 0.114 * bl;
          final t8 = lutCurve[v >= 599 ? 599 : v.toInt()];
          px[o] = t8;
          px[o + 1] = t8;
          px[o + 2] = t8;
        } else {
          // "Magic colour" (Auto): preserve vibrant coloured ink, stamps & signatures
          // while whitening paper background cleanly. Chroma is judged AFTER the
          // paper colour is divided out, so warm-lit paper still turns white.
          final nr = r > 255.0 ? 255.0 : r;
          final ng = g > 255.0 ? 255.0 : g;
          final nb = bl > 255.0 ? 255.0 : bl;
          final chroma =
              math.max(nr, math.max(ng, nb)) - math.min(nr, math.min(ng, nb));

          if (chroma > 18.0) {
            final lum = 0.299 * r + 0.587 * g + 0.114 * bl;
            final target = lutCurve[lum >= 599 ? 599 : lum.toInt()].toDouble();
            final k = lum > 1.0 ? target / lum : 1.0;
            const satBoost = 1.15;
            px[o] = (target + (r * k - target) * satBoost)
                .clamp(0.0, 255.0)
                .toInt();
            px[o + 1] = (target + (g * k - target) * satBoost)
                .clamp(0.0, 255.0)
                .toInt();
            px[o + 2] = (target + (bl * k - target) * satBoost)
                .clamp(0.0, 255.0)
                .toInt();
          } else {
            px[o] = lutCurve[r >= 599 ? 599 : r.toInt()];
            px[o + 1] = lutCurve[g >= 599 ? 599 : g.toInt()];
            px[o + 2] = lutCurve[bl >= 599 ? 599 : bl.toInt()];
          }
        }
      }
    }
  }

  /// Tone curve: paper (>= 0.93 of local paper colour) -> pure white, deep ink
  /// (<= 0.15) -> black, lightly steepened midtones for crisp, legible text.
  static double _curve(double v) {
    if (v >= 0.93) return 1.0;
    if (v <= 0.15) return 0.0;
    final t = (v - 0.15) / (0.93 - 0.15);
    return math.pow(t, 1.1).toDouble().clamp(0.0, 1.0);
  }

  static double _smoothstep(double lo, double hi, double v) {
    final t = ((v - lo) / (hi - lo)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }
}

/// Coarse per-channel map of the local paper colour.
class PaperBackground {
  PaperBackground(this.gw, this.gh, this.cell, this.r, this.g, this.b);

  final int gw, gh, cell;
  final Float32List r, g, b;

  static PaperBackground estimate(Uint8List px, int w, int h) {
    // Grid of about 60 cells on the long side, fine enough to follow phone and
    // hand shadow gradients.
    final cell = math.max(3, (math.max(w, h) / 60).round());
    final gw = (w + cell - 1) ~/ cell, gh = (h + cell - 1) ~/ cell;
    final n = gw * gh;
    final sr = Float64List(n), sg = Float64List(n), sb = Float64List(n);
    final cnt = Int32List(n);
    for (var y = 0; y < h; y++) {
      final rowBase = (y ~/ cell) * gw;
      var o = y * w * 3;
      for (var x = 0; x < w; x++, o += 3) {
        final i = rowBase + x ~/ cell;
        sr[i] += px[o];
        sg[i] += px[o + 1];
        sb[i] += px[o + 2];
        cnt[i]++;
      }
    }
    Float32List mean(Float64List s) {
      final out = Float32List(n);
      for (var i = 0; i < n; i++) {
        out[i] = cnt[i] == 0 ? 255.0 : s[i] / cnt[i];
      }
      return out;
    }

    // Multi-pass dilation: ensures dense paragraphs, bold headers and stamps
    // do not drag down the paper background estimate, preventing dark halos.
    Float32List finish(Float32List a) {
      final m = _blur3(_dilate3(_dilate3(a, gw, gh), gw, gh), gw, gh);
      for (var i = 0; i < m.length; i++) {
        if (m[i] < 12.0) m[i] = 12.0; // avoid dividing by ~0 on black areas
      }
      return m;
    }

    return PaperBackground(
      gw,
      gh,
      cell,
      finish(mean(sr)),
      finish(mean(sg)),
      finish(mean(sb)),
    );
  }

  static Float32List _dilate3(Float32List a, int gw, int gh) {
    final out = Float32List(a.length);
    for (var y = 0; y < gh; y++) {
      for (var x = 0; x < gw; x++) {
        var m = 0.0;
        for (var dy = -1; dy <= 1; dy++) {
          final yy = y + dy;
          if (yy < 0 || yy >= gh) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final xx = x + dx;
            if (xx < 0 || xx >= gw) continue;
            final v = a[yy * gw + xx];
            if (v > m) m = v;
          }
        }
        out[y * gw + x] = m;
      }
    }
    return out;
  }

  static Float32List _blur3(Float32List a, int gw, int gh) {
    final out = Float32List(a.length);
    for (var y = 0; y < gh; y++) {
      for (var x = 0; x < gw; x++) {
        var s = 0.0;
        var c = 0;
        for (var dy = -1; dy <= 1; dy++) {
          final yy = y + dy;
          if (yy < 0 || yy >= gh) continue;
          for (var dx = -1; dx <= 1; dx++) {
            final xx = x + dx;
            if (xx < 0 || xx >= gw) continue;
            s += a[yy * gw + xx];
            c++;
          }
        }
        out[y * gw + x] = s / c;
      }
    }
    return out;
  }
}

class ImageTransforms {
  static Future<void> rotate(String inPath, String outPath, int quarterTurns) {
    return Isolate.run(() {
      final decoded = img.decodeImage(File(inPath).readAsBytesSync());
      if (decoded == null) {
        throw const FormatException('Unsupported image format');
      }
      final baked = img.bakeOrientation(decoded);
      final turns = ((quarterTurns % 4) + 4) % 4;
      final rotated = turns == 0
          ? baked
          : img.copyRotate(baked, angle: 90.0 * turns);
      File(outPath).writeAsBytesSync(img.encodeJpg(rotated, quality: 92));
    });
  }
}
