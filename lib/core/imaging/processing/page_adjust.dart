import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:image/image.dart' as img;

/// Everything the Adjust screen can change on one page.
///
/// All sliders are plain doubles so they map 1:1 onto [Slider]s:
///  - [brightness], [contrast]: -1..1 (0 = untouched)
///  - [sharpness], [shadow], [glare], [showThrough]: 0..1
///
/// [look] is the base colour treatment: [ImageFilters.original],
/// [ImageFilters.auto] (magic colour), [ImageFilters.bw] or [ImageFilters.gray].
class PageAdjust {
  const PageAdjust({
    this.look = ImageFilters.auto,
    this.brightness = 0,
    this.contrast = 0,
    this.sharpness = 0,
    this.shadow = 1,
    this.glare = 0,
    this.showThrough = 0,
  });

  final String look;
  final double brightness;
  final double contrast;
  final double sharpness;

  /// How much of the uneven lighting / shadow is divided out (1 = fully, which
  /// is what the Magic colour, B&W and Grayscale filters have always done).
  final double shadow;

  /// Restores text that is washed out by a bright reflection.
  final double glare;

  /// Whitens the faint ghost of the text printed on the other side of a sheet.
  final double showThrough;

  /// What a freshly picked [look] starts with: the filters whiten the paper
  /// (full shadow removal), "original" leaves the lighting alone.
  factory PageAdjust.forLook(String look) =>
      PageAdjust(look: look, shadow: look == ImageFilters.original ? 0 : 1);

  PageAdjust copyWith({
    String? look,
    double? brightness,
    double? contrast,
    double? sharpness,
    double? shadow,
    double? glare,
    double? showThrough,
  }) => PageAdjust(
    look: look ?? this.look,
    brightness: brightness ?? this.brightness,
    contrast: contrast ?? this.contrast,
    sharpness: sharpness ?? this.sharpness,
    shadow: shadow ?? this.shadow,
    glare: glare ?? this.glare,
    showThrough: showThrough ?? this.showThrough,
  );

  /// Same look with every slider back at its starting value.
  PageAdjust get reset => PageAdjust.forLook(look);

  /// Switches to [newLook] and keeps every slider. The shadow level follows
  /// the new look's own default unless the user moved it (the filters whiten
  /// the paper, "original" does not).
  PageAdjust withLook(String newLook) {
    final oldDefault = PageAdjust.forLook(look).shadow;
    return copyWith(
      look: newLook,
      shadow: shadow == oldDefault
          ? PageAdjust.forLook(newLook).shadow
          : shadow,
    );
  }

  /// True when nothing differs from the plain filter [look].
  bool get isDefault => this == reset;

  @override
  bool operator ==(Object other) =>
      other is PageAdjust &&
      other.look == look &&
      other.brightness == brightness &&
      other.contrast == contrast &&
      other.sharpness == sharpness &&
      other.shadow == shadow &&
      other.glare == glare &&
      other.showThrough == showThrough;

  @override
  int get hashCode => Object.hash(
    look,
    brightness,
    contrast,
    sharpness,
    shadow,
    glare,
    showThrough,
  );

  Map<String, dynamic> toJson() => {
    'look': look,
    'brightness': brightness,
    'contrast': contrast,
    'sharpness': sharpness,
    'shadow': shadow,
    'glare': glare,
    'showThrough': showThrough,
  };

  static PageAdjust? fromJson(Object? json) {
    if (json is! Map) return null;
    double d(String k, double fallback) {
      final v = json[k];
      return v is num ? v.toDouble() : fallback;
    }

    final look = json['look'];
    return PageAdjust(
      look: look is String ? look : ImageFilters.auto,
      brightness: d('brightness', 0).clamp(-1.0, 1.0),
      contrast: d('contrast', 0).clamp(-1.0, 1.0),
      sharpness: d('sharpness', 0).clamp(0.0, 1.0),
      shadow: d('shadow', 1).clamp(0.0, 1.0),
      glare: d('glare', 0).clamp(0.0, 1.0),
      showThrough: d('showThrough', 0).clamp(0.0, 1.0),
    );
  }
}

/// Renders a [PageAdjust] onto a page. Pure Dart, no plugins.
///
/// One pass over the pixels with a look-up table for the tone curve, so a
/// 2000 px page takes a fraction of a second, and the same code serves the
/// live (downscaled) preview and the final full-size render.
class PageAdjuster {
  /// Applies [a] to the raw 8-bit RGB buffer [px] (w * h * 3 bytes) in place.
  static void renderRgb(Uint8List px, int w, int h, PageAdjust a) {
    if (w < 2 || h < 2) return;
    final useBg = a.shadow > 0 || a.glare > 0;
    final bg = useBg ? PaperBackground.estimate(px, w, h) : null;

    // Estimated before sharpening so the paper map is not affected by it.
    final glareRef = bg == null ? 255.0 : _medianLuma(bg);

    if (a.sharpness > 0) _unsharp(px, w, h, a.sharpness * 1.6);

    final lut = _toneLut(a);
    final isGray = a.look == ImageFilters.gray;
    final isBw = a.look == ImageFilters.bw;
    final isAuto = a.look == ImageFilters.auto;
    final shadow = a.shadow;
    final glareK = a.glare * 1.3;

    // Glare mask thresholds: paper that is clearly brighter than the page's
    // typical paper is a reflection.
    final gLo = math.min(glareRef + 4.0, 238.0);
    final gHi = math.max(gLo + 8.0, math.min(glareRef + 36.0, 252.0));

    // Horizontal interpolation tables for the coarse paper map.
    final x0 = Int32List(w), x1 = Int32List(w);
    final tx = Float32List(w);
    final gridW = bg?.gw ?? 1;
    final rowR = Float32List(gridW),
        rowG = Float32List(gridW),
        rowB = Float32List(gridW);
    if (bg != null) {
      for (var x = 0; x < w; x++) {
        var f = (x + 0.5) / bg.cell - 0.5;
        if (f < 0) f = 0;
        if (f > bg.gw - 1) f = bg.gw - 1.0;
        final i0 = f.floor();
        x0[x] = i0;
        x1[x] = i0 + 1 < bg.gw ? i0 + 1 : i0;
        tx[x] = f - i0;
      }
    }

    for (var y = 0; y < h; y++) {
      if (bg != null) {
        var f = (y + 0.5) / bg.cell - 0.5;
        if (f < 0) f = 0;
        if (f > bg.gh - 1) f = bg.gh - 1.0;
        final y0 = f.floor();
        final y1 = y0 + 1 < bg.gh ? y0 + 1 : y0;
        final ty = f - y0;
        for (var gx = 0; gx < bg.gw; gx++) {
          rowR[gx] =
              bg.r[y0 * bg.gw + gx] * (1 - ty) + bg.r[y1 * bg.gw + gx] * ty;
          rowG[gx] =
              bg.g[y0 * bg.gw + gx] * (1 - ty) + bg.g[y1 * bg.gw + gx] * ty;
          rowB[gx] =
              bg.b[y0 * bg.gw + gx] * (1 - ty) + bg.b[y1 * bg.gw + gx] * ty;
        }
      }

      var o = y * w * 3;
      for (var x = 0; x < w; x++, o += 3) {
        var r = px[o].toDouble();
        var g = px[o + 1].toDouble();
        var b = px[o + 2].toDouble();
        // Coloured ink, stamps and pens. Judged AFTER the paper colour has been
        // divided out (below), exactly like the original filters did, so a
        // warm-lit sheet still turns white instead of being read as "ink".
        var chroma = math.max(r, math.max(g, b)) - math.min(r, math.min(g, b));

        if (bg != null) {
          final p = x0[x], q = x1[x], t = tx[x];
          final bgR = rowR[p] * (1 - t) + rowR[q] * t;
          final bgG = rowG[p] * (1 - t) + rowG[q] * t;
          final bgB = rowB[p] * (1 - t) + rowB[q] * t;

          // Shadow removal: divide by the local paper colour, blended by the
          // slider (0 = leave the lighting alone, 1 = flat white paper).
          if (shadow > 0) {
            r *= 1 + shadow * (255.0 / bgR - 1);
            g *= 1 + shadow * (255.0 / bgG - 1);
            b *= 1 + shadow * (255.0 / bgB - 1);
          }

          final cr = r > 255.0 ? 255.0 : r;
          final cg = g > 255.0 ? 255.0 : g;
          final cb = b > 255.0 ? 255.0 : b;
          chroma =
              math.max(cr, math.max(cg, cb)) - math.min(cr, math.min(cg, cb));

          // Glare: a reflection washes ink out towards the paper colour, so
          // inside a glare patch the distance from white is stretched back.
          if (glareK > 0) {
            final bgL = 0.299 * bgR + 0.587 * bgG + 0.114 * bgB;
            final m = _smoothstep(gLo, gHi, bgL);
            if (m > 0) {
              final k = 1 + glareK * m;
              if (r < 255) r = math.max(0.0, 255 - (255 - r) * k);
              if (g < 255) g = math.max(0.0, 255 - (255 - g) * k);
              if (b < 255) b = math.max(0.0, 255 - (255 - b) * k);
            }
          }
        }

        if (isBw || isGray) {
          final v = 0.299 * r + 0.587 * g + 0.114 * b;
          final t8 = lut[v >= 599 ? 599 : v.toInt()];
          px[o] = t8;
          px[o + 1] = t8;
          px[o + 2] = t8;
        } else if (isAuto && chroma > 18.0) {
          // Magic colour keeps coloured ink vivid: tone the brightness through
          // the curve, then push the colour away from grey a little.
          final lum = 0.299 * r + 0.587 * g + 0.114 * b;
          final target = lut[lum >= 599 ? 599 : lum.toInt()].toDouble();
          final k = lum > 1.0 ? target / lum : 1.0;
          px[o] = (target + (r * k - target) * 1.15).clamp(0.0, 255.0).toInt();
          px[o + 1] = (target + (g * k - target) * 1.15)
              .clamp(0.0, 255.0)
              .toInt();
          px[o + 2] = (target + (b * k - target) * 1.15)
              .clamp(0.0, 255.0)
              .toInt();
        } else {
          px[o] = lut[r >= 599 ? 599 : r.toInt()];
          px[o + 1] = lut[g >= 599 ? 599 : g.toInt()];
          px[o + 2] = lut[b >= 599 ? 599 : b.toInt()];
        }
      }
    }
  }

  /// Orients, downsizes to [maxSide] and renders [a]. Run inside an isolate.
  static img.Image render(
    img.Image decoded,
    PageAdjust a, {
    int maxSide = ImageFilters.maxSide,
  }) {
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
    image = _asRgb8(image);
    final w = image.width, h = image.height;
    final px = image.buffer.asUint8List(
      image.data!.toUint8List().offsetInBytes,
      w * h * 3,
    );
    renderRgb(px, w, h, a);
    return image;
  }

  /// Reads [inPath], writes the adjusted JPEG to [outPath]. Off the UI thread.
  static Future<void> renderFile(String inPath, String outPath, PageAdjust a) {
    return Isolate.run(() {
      final decoded = img.decodeImage(File(inPath).readAsBytesSync());
      if (decoded == null) {
        throw const FormatException('Unsupported image format');
      }
      final out = render(decoded, a);
      File(outPath).writeAsBytesSync(img.encodeJpg(out, quality: 90));
    });
  }

  /// A small working copy for the live preview: raw RGB, longest side
  /// [maxSide]. Decode once, then call [previewRgba] on every slider change.
  static Future<PreviewBase> loadPreviewBase(
    String path, {
    int maxSide = 1000,
  }) {
    return Isolate.run(() {
      final decoded = img.decodeImage(File(path).readAsBytesSync());
      if (decoded == null) {
        throw const FormatException('Unsupported image format');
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
      image = _asRgb8(image);
      final w = image.width, h = image.height;
      final rgb = Uint8List.fromList(
        image.buffer.asUint8List(
          image.data!.toUint8List().offsetInBytes,
          w * h * 3,
        ),
      );
      return PreviewBase(w, h, rgb);
    });
  }

  /// Renders [a] on a copy of [base] and returns RGBA bytes ready for
  /// `ui.decodeImageFromPixels`.
  static Future<Uint8List> previewRgba(PreviewBase base, PageAdjust a) {
    return Isolate.run(() {
      final px = Uint8List.fromList(base.rgb);
      renderRgb(px, base.width, base.height, a);
      return rgbToRgba(px, base.width, base.height);
    });
  }

  /// Untouched pixels as RGBA, for the "hold to compare" view.
  static Uint8List baseRgba(PreviewBase base) =>
      rgbToRgba(base.rgb, base.width, base.height);

  static Uint8List rgbToRgba(Uint8List rgb, int w, int h) {
    final out = Uint8List(w * h * 4);
    var s = 0, d = 0;
    for (var i = 0; i < w * h; i++, s += 3, d += 4) {
      out[d] = rgb[s];
      out[d + 1] = rgb[s + 1];
      out[d + 2] = rgb[s + 2];
      out[d + 3] = 255;
    }
    return out;
  }

  static img.Image _asRgb8(img.Image image) {
    if (image.numChannels == 3 && image.format == img.Format.uint8) {
      return image;
    }
    return image.convert(format: img.Format.uint8, numChannels: 3);
  }

  // ---- Tone curve ----

  /// 600-entry table over x = value / paper colour (1.0 = paper), in 1/255
  /// steps, holding the final 8-bit output.
  static Uint8List _toneLut(PageAdjust a) {
    final lut = Uint8List(600);
    final isBw = a.look == ImageFilters.bw;
    final isOriginal = a.look == ImageFilters.original;

    // Show-through: anything lighter than this (relative to the paper) is
    // forced to white. Real ink is far darker than the ghost of the reverse
    // side, so lowering the white point removes the ghost and keeps the text.
    final white = 0.93 - 0.14 * a.showThrough;
    const black = 0.15;

    final contrast = a.contrast >= 0 ? 1 + a.contrast : 1 + a.contrast * 0.7;
    final gamma = math.pow(2.0, -a.brightness).toDouble();

    // Black & white is a threshold, so brightness moves the threshold and
    // contrast sharpens or softens its edge instead of tinting the greys.
    final bwCenter = 0.78 - 0.12 * a.brightness - 0.10 * a.showThrough;
    final bwHalf = 0.06 * (1 - 0.6 * a.contrast);

    for (var i = 0; i < 600; i++) {
      final x = i / 255.0;
      if (isBw) {
        lut[i] = (_smoothstep(bwCenter - bwHalf, bwCenter + bwHalf, x) * 255.0)
            .round();
        continue;
      }
      double y;
      if (isOriginal) {
        y = math.min(x, 1.0);
        // With show-through removal the paper side of the curve still goes
        // to white, otherwise "original" would ignore the slider.
        if (a.showThrough > 0 && x >= white) y = 1.0;
        if (a.showThrough > 0 && x < white && x > white - 0.12) {
          final t = (x - (white - 0.12)) / 0.12;
          y = x + (1.0 - x) * t * t * a.showThrough;
        }
      } else if (x >= white) {
        y = 1.0;
      } else if (x <= black) {
        y = 0.0;
      } else {
        y = math.pow((x - black) / (white - black), 1.1).toDouble();
      }
      y = ((y - 0.5) * contrast + 0.5).clamp(0.0, 1.0);
      y = math.pow(y, gamma).toDouble();
      lut[i] = (y * 255.0).round().clamp(0, 255);
    }
    return lut;
  }

  static double _smoothstep(double lo, double hi, double v) {
    final t = ((v - lo) / (hi - lo)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  static double _medianLuma(PaperBackground bg) {
    final n = bg.gw * bg.gh;
    final l = Float32List(n);
    for (var i = 0; i < n; i++) {
      l[i] = 0.299 * bg.r[i] + 0.587 * bg.g[i] + 0.114 * bg.b[i];
    }
    l.sort();
    return l[n ~/ 2];
  }

  // ---- Sharpening ----

  /// Unsharp mask on brightness only, so colours do not shift. The blur radius
  /// follows the image size so the preview and the final page look alike.
  static void _unsharp(Uint8List px, int w, int h, double amount) {
    final radius = math.max(1, (math.max(w, h) / 1000).round());
    final win = 2 * radius + 1;
    final n = w * h;

    final lum = Uint8List(n);
    for (var i = 0, o = 0; i < n; i++, o += 3) {
      lum[i] = (77 * px[o] + 150 * px[o + 1] + 29 * px[o + 2]) >> 8;
    }

    // Separable box blur with clamped edges: rows, then columns.
    final tmp = Int32List(n);
    for (var y = 0; y < h; y++) {
      final row = y * w;
      var sum = 0;
      for (var k = -radius; k <= radius; k++) {
        sum += lum[row + k.clamp(0, w - 1)];
      }
      for (var x = 0; x < w; x++) {
        tmp[row + x] = sum;
        sum +=
            lum[row + math.min(x + radius + 1, w - 1)] -
            lum[row + math.max(x - radius, 0)];
      }
    }
    final col = Int32List(w);
    for (var k = -radius; k <= radius; k++) {
      final row = k.clamp(0, h - 1) * w;
      for (var x = 0; x < w; x++) {
        col[x] += tmp[row + x];
      }
    }
    final div = win * win;
    for (var y = 0; y < h; y++) {
      final row = y * w;
      for (var x = 0; x < w; x++) {
        final blur = col[x] / div;
        final d = lum[row + x] - blur;
        // Small differences are mostly sensor noise: leave them alone.
        if (d > 3 || d < -3) {
          final add = d * amount;
          final o = (row + x) * 3;
          px[o] = (px[o] + add).clamp(0, 255).toInt();
          px[o + 1] = (px[o + 1] + add).clamp(0, 255).toInt();
          px[o + 2] = (px[o + 2] + add).clamp(0, 255).toInt();
        }
      }
      final addRow = math.min(y + radius + 1, h - 1) * w;
      final subRow = math.max(y - radius, 0) * w;
      for (var x = 0; x < w; x++) {
        col[x] += tmp[addRow + x] - tmp[subRow + x];
      }
    }
  }
}

/// A downscaled copy of a page for the live preview.
class PreviewBase {
  const PreviewBase(this.width, this.height, this.rgb);
  final int width, height;
  final Uint8List rgb;
}
