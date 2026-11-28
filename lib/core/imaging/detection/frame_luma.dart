import 'dart:typed_data';

/// Luma planes and sharpness of a live camera frame, pure Dart.
///
/// Runs in the live worker isolate (see `LiveDocumentDetector.detectFrame`):
/// the UI isolate only hands over the raw Y plane (one memcpy) instead of
/// averaging 640 px and 256 px thumbnails itself every frame. The code is moved
/// unchanged from the camera screen, so the planes are bit-identical to before
/// (checked by `test/frame_luma_test.dart`).
class FrameLuma {
  const FrameLuma._();

  /// Output size of [thumbnail] for a [srcW] x [srcH] frame (never enlarges).
  static ({int width, int height}) dims(int srcW, int srcH, int target) {
    final long = srcW >= srcH ? srcW : srcH;
    final t = target < long ? target : long;
    final tw = srcW >= srcH ? t : (t * srcW / srcH).round().clamp(8, srcW);
    final th = srcW >= srcH ? (t * srcH / srcW).round().clamp(8, srcH) : t;
    return (width: tw, height: th);
  }

  /// Luminance plane of a frame scaled so its long side is [target] px.
  /// With [average] each output pixel is the mean of a small block of source
  /// pixels (at most 3 x 3 samples per block, so cost stays bounded), which
  /// removes the aliasing that nearest-neighbour subsampling puts on edges.
  /// Independent of row padding. [bytesPerPixel] 1 = Y plane, 4 = BGRA.
  static ({Uint8List bytes, int width, int height})? thumbnail(
    Uint8List bytes,
    int srcW,
    int srcH,
    int stride,
    int bytesPerPixel, {
    int target = 256,
    bool average = true,
  }) {
    if (srcW < 8 || srcH < 8) return null;
    final px = bytesPerPixel; // 1 = Y plane, 4 = BGRA
    final off = px == 4 ? 1 : 0; // green channel is a good luma stand-in
    final d = dims(srcW, srcH, target);
    final tw = d.width, th = d.height;
    final len = bytes.length;
    final lum = Uint8List(tw * th);

    if (!average) {
      for (var y = 0; y < th; y++) {
        final row = (y * srcH ~/ th) * stride;
        for (var x = 0; x < tw; x++) {
          final i = row + (x * srcW ~/ tw) * px + off;
          lum[y * tw + x] = i < len ? bytes[i] : 0;
        }
      }
      return (bytes: lum, width: tw, height: th);
    }

    // Source block covered by each output pixel; sampled on a grid of at most
    // 3 x 3 points inside it.
    final bw = srcW / tw, bh = srcH / th;
    final nx = bw < 1.5 ? 1 : (bw < 2.5 ? 2 : 3);
    final ny = bh < 1.5 ? 1 : (bh < 2.5 ? 2 : 3);
    final xs = List<int>.filled(tw * nx, 0);
    for (var x = 0; x < tw; x++) {
      for (var k = 0; k < nx; k++) {
        final sx = ((x + (k + 0.5) / nx) * bw).floor();
        xs[x * nx + k] = (sx < srcW ? sx : srcW - 1) * px + off;
      }
    }
    final count = nx * ny;
    for (var y = 0; y < th; y++) {
      for (var x = 0; x < tw; x++) {
        var sum = 0;
        for (var j = 0; j < ny; j++) {
          final sy = ((y + (j + 0.5) / ny) * bh).floor();
          final row = (sy < srcH ? sy : srcH - 1) * stride;
          for (var k = 0; k < nx; k++) {
            final i = row + xs[x * nx + k];
            if (i < len) sum += bytes[i];
          }
        }
        lum[y * tw + x] = sum ~/ count;
      }
    }
    return (bytes: lum, width: tw, height: th);
  }

  /// Sharpness: variance of the discrete Laplacian. Blurry frames (motion blur,
  /// defocus) yield low variance (< 50.0).
  static double laplacianVariance(Uint8List lum, int w, int h) {
    if (w < 4 || h < 4) return 0.0;
    var sum = 0.0, sumSq = 0.0;
    var count = 0;
    for (var y = 2; y < h - 2; y += 2) {
      final row = y * w;
      for (var x = 2; x < w - 2; x += 2) {
        final center = lum[row + x];
        final lap =
            4 * center -
            lum[row + x - 1] -
            lum[row + x + 1] -
            lum[(y - 1) * w + x] -
            lum[(y + 1) * w + x];
        final l = lap.toDouble();
        sum += l;
        sumSq += l * l;
        count++;
      }
    }
    if (count == 0) return 0.0;
    final mean = sum / count;
    return (sumSq / count) - (mean * mean);
  }

  /// Detection plane + sharpness of one raw frame, the way the camera screen
  /// used to build them on the UI isolate: the detection plane is the
  /// averaged [target]-px thumbnail, sharpness comes from a separate 256 px
  /// nearest-neighbour plane (its thresholds were tuned on that).
  static ({Uint8List bytes, int width, int height, double sharpness})? frame(
    Uint8List bytes,
    int srcW,
    int srcH,
    int stride,
    int bytesPerPixel, {
    required int target,
  }) {
    final thumb = thumbnail(
      bytes,
      srcW,
      srcH,
      stride,
      bytesPerPixel,
      target: target,
    );
    if (thumb == null) return null;
    final small =
        thumbnail(
          bytes,
          srcW,
          srcH,
          stride,
          bytesPerPixel,
          target: 256,
          average: false,
        ) ??
        thumb;
    return (
      bytes: thumb.bytes,
      width: thumb.width,
      height: thumb.height,
      sharpness: laplacianVariance(small.bytes, small.width, small.height),
    );
  }
}
