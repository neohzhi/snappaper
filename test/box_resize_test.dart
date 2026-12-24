import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/box_resize.dart';

Uint8List solid(int w, int h, int r, int g, int b, {int channels = 3}) {
  final d = Uint8List(w * h * channels);
  for (var i = 0; i < w * h; i++) {
    d[i * channels] = r;
    d[i * channels + 1] = g;
    d[i * channels + 2] = b;
    if (channels == 4) d[i * channels + 3] = 7; // alpha must be ignored
  }
  return d;
}

void main() {
  group('BoxResize.toWidths', () {
    test('sizes follow the requested widths and the aspect ratio', () {
      final out = BoxResize.toWidths(
        solid(1200, 900, 10, 20, 30),
        1200,
        900,
        3,
        const [384, 512, 640],
      );
      expect([for (final i in out) i.width], [384, 512, 640]);
      expect([for (final i in out) i.height], [288, 384, 480]); // 4:3
    });

    test('a flat colour stays exactly that colour, for RGB and RGBA input', () {
      for (final ch in [3, 4]) {
        final out = BoxResize.toWidths(
          solid(1000, 700, 200, 100, 50, channels: ch),
          1000,
          700,
          ch,
          const [384],
        );
        final px = out.first.rgb;
        for (var i = 0; i < px.length; i += 3) {
          expect(px[i], 200);
          expect(px[i + 1], 100);
          expect(px[i + 2], 50);
        }
      }
    });

    test('a width wider than the photo gives the photo itself', () {
      final out = BoxResize.toWidths(
        solid(100, 80, 1, 2, 3),
        100,
        80,
        3,
        const [384],
      );
      expect([out.first.width, out.first.height], [100, 80]);
    });

    test('the mean brightness is preserved by shrinking', () {
      // Left half black, right half white: mean 127.5 in any copy.
      const w = 1000, h = 500;
      final d = Uint8List(w * h * 3);
      for (var y = 0; y < h; y++) {
        for (var x = w ~/ 2; x < w; x++) {
          final p = (y * w + x) * 3;
          d[p] = d[p + 1] = d[p + 2] = 255;
        }
      }
      final im = BoxResize.toWidths(d, w, h, 3, const [384]).first;
      var sum = 0;
      for (var i = 0; i < im.rgb.length; i += 3) {
        sum += im.rgb[i];
      }
      expect(sum / (im.rgb.length / 3), closeTo(127.5, 1.0));
    });

    test('an edge stays where it was (within a pixel of the copy)', () {
      const w = 1200, h = 400;
      final d = Uint8List(w * h * 3);
      for (var y = 0; y < h; y++) {
        for (var x = 300; x < w; x++) {
          final p = (y * w + x) * 3;
          d[p] = d[p + 1] = d[p + 2] = 255;
        }
      }
      final im = BoxResize.toWidths(d, w, h, 3, const [
        400,
      ]).first; // 3x smaller: edge at x = 100
      final row = [for (var x = 0; x < im.width; x++) im.rgb[x * 3]];
      final firstBright = row.indexWhere((v) => v > 127);
      expect(firstBright, inInclusiveRange(99, 101));
    });
  });

  group('BoxResize planes', () {
    const px = [
      [255, 255, 255], // white paper
      [0, 0, 0],
      [200, 100, 50], // wood-ish
    ];
    RgbImage three() =>
        RgbImage(3, 1, Uint8List.fromList([for (final p in px) ...p]));

    test('plain brightness is 0.299 R + 0.587 G + 0.114 B', () {
      final y = BoxResize.luma(three(), chroma: false);
      expect(y[0], 255);
      expect(y[1], 0);
      expect(y[2], (0.299 * 200 + 0.587 * 100 + 0.114 * 50).round());
    });

    test('the chroma recipe darkens coloured pixels but not neutral ones', () {
      final y = BoxResize.luma(three(), chroma: true);
      expect(y[0], 255);
      expect(y[1], 0);
      final plain = (0.299 * 200 + 0.587 * 100 + 0.114 * 50).round();
      expect(y[2], (plain - 0.65 * 150).round());
    });

    test('saturation is twice max-min, capped at 255', () {
      final s = BoxResize.saturation(three());
      expect(s[0], 0);
      expect(s[1], 0);
      expect(s[2], 255); // 2 x 150 = 300 -> 255
      final mild = BoxResize.saturation(
        RgbImage(1, 1, Uint8List.fromList([120, 100, 90])),
      );
      expect(mild[0], 60);
    });
  });
}
