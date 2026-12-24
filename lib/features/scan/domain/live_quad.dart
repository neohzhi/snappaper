import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';

/// Frame coordinates to upright (portrait) preview coordinates, with index 0
/// at the top-left corner of the upright page so captures are not rotated.
Quad toDisplayQuad(Quad q, int rotation) {
  ({double x, double y}) m(({double x, double y}) p) => switch (rotation) {
    90 => (x: 1 - p.y, y: p.x),
    180 => (x: 1 - p.x, y: 1 - p.y),
    270 => (x: p.y, y: 1 - p.x),
    _ => p,
  };
  return _clockwiseFromTopLeft([for (final p in q) m(p)]);
}

Quad _clockwiseFromTopLeft(Quad q) {
  if (q.length != 4) return q;
  var area = 0.0;
  for (var i = 0; i < 4; i++) {
    final a = q[i], b = q[(i + 1) % 4];
    area += a.x * b.y - b.x * a.y;
  }
  final pts = area >= 0 ? List.of(q) : q.reversed.toList();
  var start = 0;
  var minScore = double.infinity;
  for (var i = 0; i < 4; i++) {
    final score = pts[i].x + pts[i].y;
    if (score < minScore) {
      minScore = score;
      start = i;
    }
  }
  return [for (var i = 0; i < 4; i++) pts[(start + i) % 4]];
}

/// The card frame drawn for ID scans. [previewAspect] is the width over the
/// height of the portrait preview, which differs between cameras.
Quad idGuideQuad(double aspect, {double previewAspect = 9 / 16}) {
  const width = 0.88;
  final height = (width / aspect * previewAspect).clamp(0.20, 0.70);
  const left = (1.0 - width) / 2;
  const right = left + width;
  final top = (1.0 - height) / 2;
  final bottom = top + height;
  return [
    (x: left, y: top),
    (x: right, y: top),
    (x: right, y: bottom),
    (x: left, y: bottom),
  ];
}

/// One step of the drawn outline [from] towards the tracked one, [dt] seconds
/// after the last (about a 70 ms time constant: smooth, never visibly behind).
/// Returns [to] itself once it has arrived.
Quad glideQuad(Quad from, Quad to, double dt) {
  var worst = 0.0;
  for (var i = 0; i < 4; i++) {
    final dx = to[i].x - from[i].x, dy = to[i].y - from[i].y;
    worst = math.max(worst, math.sqrt(dx * dx + dy * dy));
  }
  if (worst < 0.0004) return to;
  final k = 1 - math.exp(-dt / 0.07);
  return [
    for (var i = 0; i < 4; i++)
      (
        x: from[i].x + (to[i].x - from[i].x) * k,
        y: from[i].y + (to[i].y - from[i].y) * k,
      ),
  ];
}
