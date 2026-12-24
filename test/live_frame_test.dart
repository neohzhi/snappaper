import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/live_frame.dart';

/// Frame -> upright turn as the camera screen's `_toDisplay` does it.
({double x, double y}) _toDisplay(double x, double y, int rotation) =>
    switch (rotation) {
      90 => (x: 1 - y, y: x),
      180 => (x: 1 - x, y: 1 - y),
      270 => (x: y, y: 1 - x),
      _ => (x: x, y: y),
    };

void main() {
  const w = 64, h = 48;

  for (final rot in [0, 90, 180, 270]) {
    test('upright picture and outline mapping, rotation $rot', () {
      // Dark frame with a bright block in the frame's top-right region.
      final y = Uint8List(w * h);
      for (var j = 0; j < h; j++) {
        for (var i = 0; i < w; i++) {
          y[j * w + i] = (i >= w * 0.5 && i < w * 0.75 && j < h * 0.25)
              ? 250
              : 10;
        }
      }
      final f = LiveFrame.uprightRgb(
        y: y,
        width: w,
        height: h,
        yStride: w,
        rotation: rot,
        target: 64,
      )!;
      final turned = rot == 90 || rot == 270;
      expect(f.width, turned ? h : w);
      expect(f.height, turned ? w : h);

      var sx = 0.0, sy = 0.0, n = 0;
      for (var j = 0; j < f.height; j++) {
        for (var i = 0; i < f.width; i++) {
          if (f.rgb[(j * f.width + i) * 3] > 128) {
            sx += (i + 0.5) / f.width;
            sy += (j + 0.5) / f.height;
            n++;
          }
        }
      }
      expect(n, greaterThan(0));
      final want = _toDisplay(0.625, 0.125, rot);
      expect(sx / n, closeTo(want.x, 0.04));
      expect(sy / n, closeTo(want.y, 0.04));

      // An outline in upright coordinates mapped to the frame and turned like
      // the screen does must come back unchanged.
      final q = [0.1, 0.2, 0.8, 0.15, 0.85, 0.9, 0.12, 0.8];
      final fr = LiveFrame.uprightToFrame(q, rot);
      for (var k = 0; k < 8; k += 2) {
        final d = _toDisplay(fr[k], fr[k + 1], rot);
        expect(d.x, closeTo(q[k], 1e-9));
        expect(d.y, closeTo(q[k + 1], 1e-9));
      }
    });
  }

  test(
    '4:2:0 chroma becomes colour, no chroma becomes grey, BGRA is read as is',
    () {
      final y = Uint8List(w * h)..fillRange(0, w * h, 128);
      final u = Uint8List(w * h ~/ 4)..fillRange(0, w * h ~/ 4, 128);
      final v = Uint8List(w * h ~/ 4)..fillRange(0, w * h ~/ 4, 200);
      final c = LiveFrame.uprightRgb(
        y: y,
        width: w,
        height: h,
        yStride: w,
        u: u,
        v: v,
        uvRowStride: w ~/ 2,
        target: 32,
      )!;
      expect(c.rgb[0], greaterThan(200)); // red up
      expect(c.rgb[1], lessThan(100)); // green down
      final g = LiveFrame.uprightRgb(
        y: y,
        width: w,
        height: h,
        yStride: w,
        target: 32,
      )!;
      expect(g.rgb.sublist(0, 3), [128, 128, 128]);
      final b = Uint8List(w * h * 4);
      for (var i = 0; i < w * h; i++) {
        b[i * 4] = 10; // B
        b[i * 4 + 1] = 20; // G
        b[i * 4 + 2] = 30; // R
        b[i * 4 + 3] = 255;
      }
      final bf = LiveFrame.uprightRgb(
        y: b,
        width: w,
        height: h,
        yStride: w * 4,
        bgra: true,
        target: 32,
      )!;
      expect(bf.rgb.sublist(0, 3), [30, 20, 10]);

      // iOS 2-plane NV12: interleaved CbCr passed via u with v == null.
      final nv12 = Uint8List((w ~/ 2) * (h ~/ 2) * 2);
      for (var i = 0; i < nv12.length; i += 2) {
        nv12[i] = 128; // Cb
        nv12[i + 1] = 200; // Cr
      }
      final nvf = LiveFrame.uprightRgb(
        y: y,
        width: w,
        height: h,
        yStride: w,
        u: nv12,
        v: null,
        uvRowStride: w,
        uvPixelStride: 2,
        target: 32,
      )!;
      expect(nvf.rgb[0], greaterThan(200)); // red up
      expect(nvf.rgb[1], lessThan(100)); // green down
    },
  );

  test('row padding is ignored and a tiny frame gives nothing', () {
    final yp = Uint8List(80 * h);
    for (var j = 0; j < h; j++) {
      for (var i = 0; i < 80; i++) {
        yp[j * 80 + i] = i < w ? 100 : 255;
      }
    }
    final f = LiveFrame.uprightRgb(
      y: yp,
      width: w,
      height: h,
      yStride: 80,
      target: 32,
    )!;
    expect(f.rgb.every((e) => e == 100), isTrue);
    expect(
      LiveFrame.uprightRgb(y: Uint8List(16), width: 4, height: 4, yStride: 4),
      isNull,
    );
  });
}
