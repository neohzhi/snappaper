import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';

/// A deterministic page: tinted paper with a shadow gradient and a glare patch,
/// dark "text" blocks, a coloured stamp and noise, so every branch of the
/// renderer (shadow, glare, coloured ink, tone curve) is exercised.
img.Image makePage(int w, int h) {
  final out = Uint8List(w * h * 3);
  var seed = 12345;
  int rnd() {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return seed >> 16;
  }

  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final o = (y * w + x) * 3;
      final shade = 0.72 + 0.28 * (x / w) * (1 - 0.4 * (y / h));
      var r = 238 * shade, g = 232 * shade, b = 214 * shade;
      final gx = (x - w * 0.7) / (w * 0.12), gy = (y - h * 0.25) / (h * 0.1);
      if (gx * gx + gy * gy < 1) {
        r += 14;
        g += 16;
        b += 22;
      }
      if ((x ~/ 23 + y ~/ 17) % 5 == 0 && (y % 40) < 9) {
        r = 40;
        g = 38;
        b = 46;
      }
      final sx = x - w * 0.3, sy = y - h * 0.6;
      if (sx * sx + sy * sy < (w * 0.05) * (w * 0.05)) {
        r = 190;
        g = 40;
        b = 50;
      }
      final n = (rnd() % 9) - 4;
      out[o] = (r + n).clamp(0, 255).toInt();
      out[o + 1] = (g + n).clamp(0, 255).toInt();
      out[o + 2] = (b + n).clamp(0, 255).toInt();
    }
  }
  return img.Image.fromBytes(
    width: w,
    height: h,
    bytes: out.buffer,
    numChannels: 3,
    order: img.ChannelOrder.rgb,
  );
}

Uint8List pixels(img.Image im) => im.buffer.asUint8List(
  im.data!.toUint8List().offsetInBytes,
  im.width * im.height * 3,
);

int hash(img.Image im) {
  var h = 0x811c9dc5;
  for (final v in pixels(im)) {
    h = ((h ^ v) * 0x01000193) & 0xffffffff;
  }
  return h;
}

const custom = PageAdjust(
  look: ImageFilters.auto,
  brightness: .3,
  contrast: -.2,
  sharpness: .5,
  shadow: .6,
  glare: .7,
  showThrough: .4,
);

final looks = <String, PageAdjust>{
  'auto': PageAdjust.forLook(ImageFilters.auto),
  'bw': PageAdjust.forLook(ImageFilters.bw),
  'gray': PageAdjust.forLook(ImageFilters.gray),
  'original': PageAdjust.forLook(ImageFilters.original),
  'custom': custom,
};

/// (look, source width, source height) -> (width, height, checksum of the
/// pixels) as produced by the renderer BEFORE it was sped up. Any change here
/// means the saved pages and the previews changed; update it only on purpose.
const golden = <(String, int, int), (int, int, int)>{
  ('auto', 2300, 1700): (2000, 1478, 0x2e319af1),
  ('bw', 2300, 1700): (2000, 1478, 0x2c6b81a5),
  ('gray', 2300, 1700): (2000, 1478, 0x316cec1e),
  ('original', 2300, 1700): (2000, 1478, 0x49ea1b2d),
  ('custom', 2300, 1700): (2000, 1478, 0x9d35987),
  ('auto', 1700, 2300): (1478, 2000, 0x12544782),
  ('bw', 1700, 2300): (1478, 2000, 0xc583f94b),
  ('gray', 1700, 2300): (1478, 2000, 0x7f2b38f7),
  ('original', 1700, 2300): (1478, 2000, 0x6e4b4213),
  ('custom', 1700, 2300): (1478, 2000, 0xf4fdedff),
  ('auto', 1200, 900): (1200, 900, 0x8971f3f0),
  ('bw', 1200, 900): (1200, 900, 0xb5d1b402),
  ('gray', 1200, 900): (1200, 900, 0xf02be3a8),
  ('original', 1200, 900): (1200, 900, 0x70adb1bd),
  ('custom', 1200, 900): (1200, 900, 0x7b2e23f6),
};

void main() {
  group('PageAdjuster.render keeps its output', () {
    for (final size in const [(2300, 1700), (1700, 2300), (1200, 900)]) {
      final page = makePage(size.$1, size.$2);
      for (final e in looks.entries) {
        test('${e.key} ${size.$1}x${size.$2}', () {
          final out = PageAdjuster.render(page, e.value);
          final want = golden[(e.key, size.$1, size.$2)]!;
          expect(out.width, want.$1);
          expect(out.height, want.$2);
          expect(hash(out), want.$3);
        });
      }
    }
  });

  group('the page is shrunk exactly like the image package does', () {
    // Reference: the package's own area-average resize, then the renderer.
    // render() uses its own typed-list version; the pixels must be the same.
    Uint8List reference(img.Image src, PageAdjust a, {required bool wide}) {
      final small = wide
          ? img.copyResize(
              src,
              width: 2000,
              interpolation: img.Interpolation.average,
            )
          : img.copyResize(
              src,
              height: 2000,
              interpolation: img.Interpolation.average,
            );
      final px = Uint8List.fromList(pixels(small));
      PageAdjuster.renderRgb(px, small.width, small.height, a);
      return px;
    }

    for (final size in const [
      (2600, 1840), // a typical page cut
      (1840, 2600),
      (2001, 1999), // just over the limit
      (2301, 2577), // odd sizes, no common factor
      (4032, 3024), // a whole photo
    ]) {
      test('${size.$1}x${size.$2}', () {
        final page = makePage(size.$1, size.$2);
        final a = looks['auto']!;
        final out = PageAdjuster.render(page, a);
        final want = reference(page, a, wide: size.$1 >= size.$2);
        expect(out.width * out.height * 3, want.length);
        final got = pixels(out);
        var differing = 0;
        for (var i = 0; i < want.length; i++) {
          if (got[i] != want[i]) differing++;
        }
        expect(differing, 0);
      });
    }
  });
}
