import 'dart:typed_data';

/// Area-average (box) resize of one 8-bit plane to a given width, keeping the
/// aspect ratio. Every output pixel is the mean of the source area it covers
/// (partial pixels weighted by coverage), like [BoxResize] does for RGB.
class LumaResize {
  const LumaResize._();

  static ({Uint8List bytes, int width, int height}) toWidth(
    Uint8List src,
    int w,
    int h,
    int ow,
  ) {
    if (ow >= w) return (bytes: src, width: w, height: h);
    final oh = (h * ow / w).round().clamp(1, h);
    final tmp = Float32List(ow * h);
    final sx = w / ow;
    for (var x = 0; x < ow; x++) {
      final a = x * sx, b = (x + 1) * sx;
      final i0 = a.floor(), i1 = b.ceil() > w ? w : b.ceil();
      for (var y = 0; y < h; y++) {
        final row = y * w;
        var sum = 0.0;
        for (var i = i0; i < i1; i++) {
          final cover = (i + 1 < b ? i + 1 : b) - (i > a ? i : a);
          sum += src[row + i] * cover;
        }
        tmp[y * ow + x] = sum / sx;
      }
    }
    final out = Uint8List(ow * oh);
    final sy = h / oh;
    for (var y = 0; y < oh; y++) {
      final a = y * sy, b = (y + 1) * sy;
      final j0 = a.floor(), j1 = b.ceil() > h ? h : b.ceil();
      for (var x = 0; x < ow; x++) {
        var sum = 0.0;
        for (var j = j0; j < j1; j++) {
          final cover = (j + 1 < b ? j + 1 : b) - (j > a ? j : a);
          sum += tmp[j * ow + x] * cover;
        }
        final v = (sum / sy).round();
        out[y * ow + x] = v < 0 ? 0 : (v > 255 ? 255 : v);
      }
    }
    return (bytes: out, width: ow, height: oh);
  }
}
