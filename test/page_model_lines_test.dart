import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';

/// Soft probability map of a rotated rectangle (probability 0.5 exactly on its edge).
Float32List _softRect(
  double cx,
  double cy,
  double w,
  double h,
  double deg, {
  bool irregular = false,
}) {
  final s = PageModelPost.size;
  final p = Float32List(s * s);
  final a = deg * math.pi / 180, c = math.cos(a), sn = math.sin(a);
  for (var y = 0; y < s; y++) {
    for (var x = 0; x < s; x++) {
      final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
      final d = math.min(
        w / 2 - (dx * c + dy * sn).abs(),
        h / 2 - (-dx * sn + dy * c).abs(),
      ); // + inside
      p[y * s + x] = 1 / (1 + math.exp(-d * 1.6));
      if (irregular) {
        // Like a real mask: a bump outside the top edge and a ragged corner.
        final u = dx * c + dy * sn, v = -dx * sn + dy * c;
        if (v < -95 && v > -99 && u.abs() < 6) p[y * s + x] = 0.95;
        if (u > 69 && u < 80 && v > 90 && v < 100 && (u + v).round() % 3 == 0) {
          p[y * s + x] = 0.9;
        }
      }
    }
  }
  return p;
}

List<math.Point<double>> _corners(
  double cx,
  double cy,
  double w,
  double h,
  double deg,
) {
  final a = deg * math.pi / 180, c = math.cos(a), sn = math.sin(a);
  return [
    for (final k in [(-1, -1), (1, -1), (1, 1), (-1, 1)])
      math.Point(
        cx + k.$1 * w / 2 * c - k.$2 * h / 2 * sn,
        cy + k.$1 * w / 2 * sn + k.$2 * h / 2 * c,
      ),
  ];
}

double _meanError(List<double> flat, List<math.Point<double>> truth) {
  // flat is normalised to a 256 x 256 photo (no padding); compare in canvas pixels, any cyclic start
  var best = double.infinity;
  for (var r = 0; r < 4; r++) {
    var sum = 0.0;
    for (var k = 0; k < 4; k++) {
      final t = truth[(k + r) % 4];
      sum += math.sqrt(
        math.pow(flat[2 * k] * 256 - t.x, 2) +
            math.pow(flat[2 * k + 1] * 256 - t.y, 2),
      );
    }
    best = math.min(best, sum / 4);
  }
  return best;
}

void main() {
  test('clean mask: hull and fitted sides both land on the true corners', () {
    for (final deg in [0.0, 15.0, 45.0, 80.0]) {
      final p = _softRect(128, 128, 150, 190, deg);
      final truth = _corners(128, 128, 150, 190, deg);
      expect(
        _meanError(PageModelPost.maskToFlat(p, 256, 256)!, truth),
        lessThan(1.5),
      );
      expect(
        _meanError(PageModelPost.maskToFlatLines(p, 256, 256)!, truth),
        lessThan(1.5),
      );
    }
  });

  test(
    'irregular mask: fitted sides stay on the page, the hull is pulled out',
    () {
      var hullTotal = 0.0, linesTotal = 0.0, n = 0;
      for (final deg in [0.0, 7.0, 15.0, 33.0, 45.0, 62.0, 80.0]) {
        final p = _softRect(128, 128, 150, 190, deg, irregular: true);
        final truth = _corners(128, 128, 150, 190, deg);
        final el = _meanError(
          PageModelPost.maskToFlatLines(p, 256, 256)!,
          truth,
        );
        expect(el, lessThan(1.5), reason: 'lines at $deg degrees: $el px');
        hullTotal += _meanError(PageModelPost.maskToFlat(p, 256, 256)!, truth);
        linesTotal += el;
        n++;
      }
      expect(linesTotal / n, lessThan(0.8 * hullTotal / n));
    },
  );

  test(
    'falls back to the hull quadrilateral when the mask is too small for lines',
    () {
      final p = _softRect(128, 128, 40, 40, 0);
      final hull = PageModelPost.maskToFlat(p, 256, 256)!;
      final lines = PageModelPost.maskToFlatLines(p, 256, 256)!;
      for (var i = 0; i < 8; i++) {
        expect((hull[i] - lines[i]).abs(), lessThan(0.05));
      }
    },
  );

  test('no blob, no outline', () {
    expect(
      PageModelPost.maskToFlatLines(Float32List(256 * 256), 256, 256),
      isNull,
    );
  });
}
