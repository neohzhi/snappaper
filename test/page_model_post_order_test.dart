import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';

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

void main() {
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
}
