import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';

/// Fills a rotated rectangle into a [PageModelPost.size] x [PageModelPost.size] map.
Float32List _rect(double cx, double cy, double w, double h, double deg) {
  final s = PageModelPost.size;
  final p = Float32List(s * s);
  final a = deg * math.pi / 180, c = math.cos(a), sn = math.sin(a);
  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      final dx = x - cx, dy = y - cy;
      if ((dx * c + dy * sn).abs() <= w / 2 &&
          (-dx * sn + dy * c).abs() <= h / 2) {
        p[y * s + x] = 1;
      }
    }
  }
  return p;
}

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

  test('four distinct corners, clockwise, at every page rotation (including 45 degrees)', () {
    for (var deg = 0; deg < 180; deg += 3) {
      for (final d in [
        [150.0, 200.0],
        [170.0, 170.0],
        [100.0, 200.0],
      ]) {
        final f = PageModelPost.maskToFlat(
          _rect(128, 128, d[0], d[1], deg.toDouble()),
          256,
          256,
        )!;
        final pts = [for (var i = 0; i < 8; i += 2) math.Point(f[i], f[i + 1])];
        final distinct = {
          for (final p in pts)
            '${(p.x * 1000).round()},${(p.y * 1000).round()}',
        };
        expect(distinct.length, 4, reason: 'rotation $deg, ${d[0]}x${d[1]}');
        var area = 0.0;
        for (var i = 0; i < 4; i++) {
          final p = pts[i], q = pts[(i + 1) % 4];
          area += p.x * q.y - q.x * p.y;
        }
        expect(area, greaterThan(0), reason: 'clockwise at rotation $deg');
      }
    }
  });

  group('PageModelPost.quadIou', () {
    const sq = [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0];

    test('identical quads overlap fully', () {
      expect(PageModelPost.quadIou(sq, sq), closeTo(1.0, 1e-9));
    });

    test('half of the square gives 0.5', () {
      expect(
        PageModelPost.quadIou(sq, const [
          0.0,
          0.0,
          0.5,
          0.0,
          0.5,
          1.0,
          0.0,
          1.0,
        ]),
        closeTo(0.5, 0.01),
      );
    });

    test('disjoint quads and bad input give 0', () {
      expect(
        PageModelPost.quadIou(sq, const [
          2.0,
          2.0,
          3.0,
          2.0,
          3.0,
          3.0,
          2.0,
          3.0,
        ]),
        0,
      );
      expect(PageModelPost.quadIou(sq, const [0.0, 0.0, 1.0]), 0);
    });

    test('the starting corner does not matter', () {
      expect(
        PageModelPost.quadIou(sq, const [
          1.0,
          0.0,
          1.0,
          1.0,
          0.0,
          1.0,
          0.0,
          0.0,
        ]),
        closeTo(1.0, 1e-9),
      );
    });
  });

  group('zoom window', () {
    const sq = [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0];

    test('widens the bounding box by the margin on each side', () {
      final w = PageModelPost.zoomWindow(const [
        0.2,
        0.2,
        0.6,
        0.2,
        0.6,
        0.8,
        0.2,
        0.8,
      ]);
      expect(w.x0, closeTo(0.168, 1e-9));
      expect(w.x1, closeTo(0.632, 1e-9));
      expect(w.y0, closeTo(0.152, 1e-9));
      expect(w.y1, closeTo(0.848, 1e-9));
    });

    test('is clamped to the photo', () {
      final w = PageModelPost.zoomWindow(sq);
      expect([w.x0, w.y0, w.x1, w.y1], [0.0, 0.0, 1.0, 1.0]);
    });

    test('fromCrop maps crop coordinates back to the photo', () {
      final b = PageModelPost.fromCrop(
        const [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0],
        100,
        50,
        200,
        100,
        1000,
        500,
      );
      expect(b[0], closeTo(0.1, 1e-9));
      expect(b[2], closeTo(0.3, 1e-9));
      expect(b[5], closeTo(0.3, 1e-9));
    });
  });

  group('PageModelGate', () {
    test('missing or doubtful outline hands over to the model', () {
      expect(PageModelGate.shouldUseModel(null), isTrue);
      expect(PageModelGate.shouldUseModel(0.0), isTrue);
      expect(PageModelGate.shouldUseModel(0.44), isTrue);
      expect(PageModelGate.shouldUseModel(0.45), isFalse);
      expect(PageModelGate.shouldUseModel(0.9), isFalse);
    });

    test('doubtful or missing fused outline: the model wins', () {
      expect(PageModelGate.modelWins(0.2, 0.99), isTrue);
      expect(PageModelGate.modelWins(null, null), isTrue);
    });

    test('confident fused outline: only a clear disagreement overrules it', () {
      expect(PageModelGate.modelWins(0.9, 0.85), isFalse);
      expect(PageModelGate.modelWins(0.9, 0.79), isTrue);
    });

    test('the zoom pass is skipped only for a confident fused outline the model agrees with', () {
      bool skips(double? conf, double iou) =>
          !PageModelGate.shouldUseModel(conf) &&
          iou >= PageModelGate.zoomSkipIou;
      expect(skips(0.9, 0.95), isTrue);
      expect(skips(0.9, 0.85), isFalse);
      expect(skips(0.3, 0.99), isFalse);
      expect(skips(null, 0.99), isFalse);
      expect(PageModelGate.modelWins(0.9, PageModelGate.zoomSkipIou), isFalse);
    });
  });
}
