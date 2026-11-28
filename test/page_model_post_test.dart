import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';

/// Fills the polygon (canvas pixel coordinates) into a 256 x 256 map.
Float32List poly(List<math.Point<double>> p) {
  final m = Float32List(256 * 256);
  for (var y = 0; y < 256; y++) {
    for (var x = 0; x < 256; x++) {
      var inside = false;
      for (var i = 0, j = p.length - 1; i < p.length; j = i++) {
        if ((p[i].y > y) != (p[j].y > y) &&
            x < (p[j].x - p[i].x) * (y - p[i].y) / (p[j].y - p[i].y) + p[i].x) {
          inside = !inside;
        }
      }
      if (inside) m[y * 256 + x] = 1;
    }
  }
  return m;
}

math.Point<double> pt(double x, double y) => math.Point(x, y);

void main() {
  test('letterbox matches the training canvas', () {
    final l = PageModelPost.letterbox(3000, 4000);
    expect((l.w, l.h, l.padX, l.padY), (192, 256, 32, 0));
    final s = PageModelPost.letterbox(4000, 3000);
    expect((s.w, s.h, s.padX, s.padY), (256, 192, 0, 32));
  });

  test(
    'upright rectangle in a portrait photo -> its four corners, normalised',
    () {
      // photo 3000x4000 -> 192x256 at x offset 32; page occupies 20..170 x 30..220 of the photo area
      final m = poly([pt(52, 30), pt(202, 30), pt(202, 220), pt(52, 220)]);
      final f = PageModelPost.maskToFlat(m, 3000, 4000)!;
      final want = [
        20 / 192,
        30 / 256,
        170 / 192,
        30 / 256,
        170 / 192,
        220 / 256,
        20 / 192,
        220 / 256,
      ];
      for (var i = 0; i < 8; i++) {
        expect(f[i], closeTo(want[i], 0.012));
      }
    },
  );

  test('skewed quadrilateral keeps TL, TR, BR, BL order', () {
    final m = poly([pt(40, 60), pt(210, 30), pt(230, 200), pt(25, 230)]);
    final f = PageModelPost.maskToFlat(m, 256, 256)!;
    final want = [
      40,
      60,
      210,
      30,
      230,
      200,
      25,
      230,
    ].map((v) => v / 256).toList();
    for (var i = 0; i < 8; i++) {
      expect(f[i], closeTo(want[i], 0.012));
    }
  });

  test('rounded corners grow back to the page corners', () {
    final m = poly([pt(40, 40), pt(200, 40), pt(200, 220), pt(40, 220)]);
    // cut each corner by 8 px (a rounded page)
    for (var y = 0; y < 256; y++) {
      for (var x = 0; x < 256; x++) {
        final dx = math.min((x - 40).abs(), (x - 200).abs()),
            dy = math.min((y - 40).abs(), (y - 220).abs());
        if (dx + dy < 8) m[y * 256 + x] = 0;
      }
    }
    final f = PageModelPost.maskToFlat(m, 256, 256)!;
    final want = [
      40,
      40,
      200,
      40,
      200,
      220,
      40,
      220,
    ].map((v) => v / 256).toList();
    for (var i = 0; i < 8; i++) {
      expect(f[i], closeTo(want[i], 0.02));
    }
  });

  test('largest blob wins; tiny or empty maps give null', () {
    final m = poly([pt(40, 40), pt(200, 40), pt(200, 220), pt(40, 220)]);
    for (var y = 5; y < 15; y++) {
      for (var x = 5; x < 15; x++) {
        m[y * 256 + x] = 1; // a speck far from the page
      }
    }
    final f = PageModelPost.maskToFlat(m, 256, 256)!;
    expect(f[0], closeTo(40 / 256, 0.012));
    expect(PageModelPost.maskToFlat(Float32List(256 * 256), 256, 256), isNull);
    final tiny = poly([pt(100, 100), pt(110, 100), pt(110, 110), pt(100, 110)]);
    expect(PageModelPost.maskToFlat(tiny, 256, 256), isNull);
    expect(PageModelPost.maskToFlat(Float32List(10), 256, 256), isNull);
  });

  test('gate: missing or doubtful outline hands over to the model', () {
    expect(PageModelGate.shouldUseModel(null), isTrue);
    expect(PageModelGate.shouldUseModel(0.0), isTrue);
    expect(PageModelGate.shouldUseModel(0.44), isTrue);
    expect(PageModelGate.shouldUseModel(0.45), isFalse);
    expect(PageModelGate.shouldUseModel(0.9), isFalse);
  });
}
