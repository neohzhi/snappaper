import 'dart:typed_data';

/// Camera-frame handling of the live model, pure Dart (unit tested without a
/// device): planes -> small upright RGB picture, and the outline back to frame
/// coordinates.
class LiveFrame {
  const LiveFrame._();

  /// Long side of the picture given to the model (it resizes to 256 itself).
  static const int inputLongSide = 320;

  /// Upright RGB picture (long side [target] px) of a camera frame, or null for
  /// a frame that is too small.
  ///
  /// [y] is the first plane: luma ([bgra] false) or BGRA pixels ([bgra] true),
  /// [yStride] its row length in bytes. [u] / [v] are the chroma planes of a
  /// 4:2:0 frame (row length [uvRowStride], bytes between samples
  /// [uvPixelStride]); without them the picture is grey (it still works, a
  /// little less well). [rotation] (0, 90, 180, 270) is the turn from the frame
  /// to the upright screen, as in the camera screen.
  static ({Uint8List rgb, int width, int height})? uprightRgb({
    required Uint8List y,
    required int width,
    required int height,
    required int yStride,
    Uint8List? u,
    Uint8List? v,
    int uvRowStride = 0,
    int uvPixelStride = 1,
    bool bgra = false,
    int rotation = 0,
    int target = inputLongSide,
  }) {
    if (width < 8 || height < 8) return null;
    final turned = rotation == 90 || rotation == 270;
    final uw = turned ? height : width, uh = turned ? width : height;
    final k = target < (uw > uh ? uw : uh) ? target / (uw > uh ? uw : uh) : 1.0;
    final ow = (uw * k).round().clamp(8, uw),
        oh = (uh * k).round().clamp(8, uh);
    final rgb = Uint8List(ow * oh * 3);
    // Frame pixels covered by one output pixel along the frame's x and y.
    final stepX = (turned ? width / oh : width / ow),
        stepY = (turned ? height / ow : height / oh);
    final hasChroma = !bgra && u != null && uvRowStride > 0;
    final interleavedUv = hasChroma && v == null;
    final yLen = y.length;
    int clampX(num p) => p < 0 ? 0 : (p >= width ? width - 1 : p.floor());
    int clampY(num p) => p < 0 ? 0 : (p >= height ? height - 1 : p.floor());
    int at(int sx, int sy) {
      final i = sy * yStride + sx;
      return i < yLen ? y[i] : 0;
    }

    var o = 0;
    for (var oy = 0; oy < oh; oy++) {
      final ny = (oy + 0.5) / oh;
      for (var ox = 0; ox < ow; ox++) {
        final nx = (ox + 0.5) / ow;
        // upright -> frame (normalised)
        final double fx, fy;
        switch (rotation) {
          case 90:
            fx = ny;
            fy = 1 - nx;
          case 180:
            fx = 1 - nx;
            fy = 1 - ny;
          case 270:
            fx = 1 - ny;
            fy = nx;
          default:
            fx = nx;
            fy = ny;
        }
        final cx = fx * width, cy = fy * height;
        if (bgra) {
          final i = clampY(cy) * yStride + clampX(cx) * 4;
          if (i + 2 < yLen) {
            rgb[o] = y[i + 2];
            rgb[o + 1] = y[i + 1];
            rgb[o + 2] = y[i];
          }
          o += 3;
          continue;
        }
        // Luma: mean of a 2 x 2 grid inside the block this pixel covers.
        final x0 = clampX(cx - stepX * 0.25), x1 = clampX(cx + stepX * 0.25);
        final y0 = clampY(cy - stepY * 0.25), y1 = clampY(cy + stepY * 0.25);
        final lum = (at(x0, y0) + at(x1, y0) + at(x0, y1) + at(x1, y1)) >> 2;
        if (!hasChroma) {
          rgb[o] = rgb[o + 1] = rgb[o + 2] = lum;
        } else {
          final ci =
              (clampY(cy) >> 1) * uvRowStride +
              (clampX(cx) >> 1) * uvPixelStride;
          final int cb, cr;
          if (interleavedUv) {
            cb = ci < u.length ? u[ci] - 128 : 0;
            cr = ci + 1 < u.length ? u[ci + 1] - 128 : 0;
          } else {
            cb = ci < u.length ? u[ci] - 128 : 0;
            cr = ci < v!.length ? v[ci] - 128 : 0;
          }
          final r = lum + 1.402 * cr;
          final g = lum - 0.344136 * cb - 0.714136 * cr;
          final b = lum + 1.772 * cb;
          rgb[o] = r < 0 ? 0 : (r > 255 ? 255 : r.round());
          rgb[o + 1] = g < 0 ? 0 : (g > 255 ? 255 : g.round());
          rgb[o + 2] = b < 0 ? 0 : (b > 255 ? 255 : b.round());
        }
        o += 3;
      }
    }
    return (rgb: rgb, width: ow, height: oh);
  }

  /// An outline in upright coordinates (8 normalised numbers) in frame
  /// coordinates: the inverse of the camera screen's frame -> upright turn.
  static List<double> uprightToFrame(List<double> flat, int rotation) {
    final out = List<double>.filled(8, 0);
    for (var i = 0; i < 8; i += 2) {
      final nx = flat[i], ny = flat[i + 1];
      switch (rotation) {
        case 90:
          out[i] = ny;
          out[i + 1] = 1 - nx;
        case 180:
          out[i] = 1 - nx;
          out[i + 1] = 1 - ny;
        case 270:
          out[i] = 1 - ny;
          out[i + 1] = nx;
        default:
          out[i] = nx;
          out[i + 1] = ny;
      }
    }
    return out;
  }
}
