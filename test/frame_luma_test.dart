import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/frame_luma.dart';

void main() {
  test('dims never enlarge and keep the aspect', () {
    expect(FrameLuma.dims(1920, 1080, 640), (width: 640, height: 360));
    expect(FrameLuma.dims(1080, 1920, 640), (width: 360, height: 640));
    expect(FrameLuma.dims(320, 240, 640), (width: 320, height: 240));
  });

  test('thumbnail of a flat plane is flat, padding is ignored', () {
    const w = 64, h = 48, stride = 80;
    final b = Uint8List(stride * h);
    for (var y = 0; y < h; y++) {
      for (var x = 0; x < w; x++) {
        b[y * stride + x] = 120;
      }
      for (var x = w; x < stride; x++) {
        b[y * stride + x] = 255; // padding must not leak in
      }
    }
    final t = FrameLuma.thumbnail(b, w, h, stride, 1, target: 32)!;
    expect(t.width, 32);
    expect(t.bytes.every((v) => v == 120), isTrue);
  });

  test('tiny frames give no plane; sharpness of a flat plane is 0', () {
    expect(FrameLuma.thumbnail(Uint8List(16), 4, 4, 4, 1), isNull);
    expect(FrameLuma.laplacianVariance(Uint8List(100), 10, 10), 0.0);
  });
}
