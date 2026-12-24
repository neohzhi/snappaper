import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;

import 'dart:typed_data';

import 'package:snappaper/core/imaging/processing/handwriting_core.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/image_bytes.dart';

class EraseStroke {
  const EraseStroke({
    required this.points,
    required this.strokeWidth,
    this.smartPaperMatch = true,
    this.inkOnly = false,
  });

  /// Normalized coordinates (0..1) of vertices along the stroke.
  final List<({double x, double y})> points;

  /// Brush stroke diameter as a fraction of page width (e.g. 0.035).
  final double strokeWidth;

  /// True: samples and blends local paper background tone (CamScanner style).
  /// False: pure whiteout (#FFFFFF).
  final bool smartPaperMatch;

  /// True: the brush only marks where to look. Pen strokes (dark or coloured)
  /// inside it are removed and the paper, its ruled lines and the print
  /// outside the brush stay (see [HandwritingCore]). [smartPaperMatch] is
  /// ignored.
  final bool inkOnly;
}

/// CamScanner-style Smart Document Eraser Engine.
///
/// Removes unwanted handwriting, stains, confidential numbers, or stamps
/// by inpainting with the local paper texture or applying pure whiteout.
class ImageEraser {
  /// Reads [inPath], renders every stroke in [strokes] onto it, and writes
  /// the finished JPEG to [outPath]. Runs off the UI thread. Returns the share
  /// (0..1) of the page that pen removal ([EraseStroke.inkOnly]) filled, 0 when
  /// there were no such strokes or no pen under them.
  static Future<double> eraseFile(
    String inPath,
    String outPath,
    List<EraseStroke> strokes,
  ) {
    if (strokes.isEmpty) {
      return File(inPath).copy(outPath).then((_) => 0.0);
    }

    return Isolate.run(() {
      final decoded = img.decodeImage(File(inPath).readAsBytesSync());
      if (decoded == null) throw const FormatException('Unsupported image');
      final base = ensurePackedRgb8(img.bakeOrientation(decoded));

      final share = applyStrokesInPlace(base, strokes);
      File(outPath).writeAsBytesSync(img.encodeJpg(base, quality: 92));
      return share;
    });
  }

  /// Burns [strokes] directly onto [image] in place. Returns the share of the
  /// page that pen removal filled (see [eraseFile]).
  static double applyStrokesInPlace(
    img.Image image,
    List<EraseStroke> strokes,
  ) {
    if (strokes.isEmpty) return 0;
    if (image.hasPalette ||
        image.numChannels != 3 ||
        image.format != img.Format.uint8 ||
        image.data == null ||
        image.data!.rowStride != image.width * 3) {
      throw StateError('applyStrokesInPlace needs an unpacked 8-bit RGB image');
    }
    final w = image.width;
    final h = image.height;
    final px = packedRgb8View(image);

    final needsBg = strokes.any((s) => s.smartPaperMatch);
    final bg = needsBg ? PaperBackground.estimate(px, w, h) : null;

    var inkShare = 0.0;
    final pendingInk = <EraseStroke>[];
    void flushInk() {
      if (pendingInk.isEmpty) return;
      final region = _regionOf(pendingInk, w, h);
      pendingInk.clear();
      // pen removal rebuilds its paper estimate from the page as it is now
      inkShare += HandwritingCore.clean(
        px,
        w,
        h,
        coloured: false,
        region: region,
      );
    }

    for (final stroke in strokes) {
      if (stroke.inkOnly) {
        pendingInk.add(stroke);
        continue;
      }
      flushInk();
      final pts = stroke.points;
      if (pts.isEmpty) continue;

      final radiusPx = (stroke.strokeWidth * w / 2.0).clamp(2.0, 150.0);
      final rSq = radiusPx * radiusPx;

      void stampCircle(double cx, double cy) {
        final xMin = (cx - radiusPx).floor().clamp(0, w - 1);
        final xMax = (cx + radiusPx).ceil().clamp(0, w - 1);
        final yMin = (cy - radiusPx).floor().clamp(0, h - 1);
        final yMax = (cy + radiusPx).ceil().clamp(0, h - 1);

        for (var y = yMin; y <= yMax; y++) {
          final dy = y - cy;
          final dySq = dy * dy;
          final row = y * w;

          for (var x = xMin; x <= xMax; x++) {
            final dx = x - cx;
            if (dx * dx + dySq > rSq) continue;

            final o = (row + x) * 3;
            if (stroke.smartPaperMatch && bg != null) {
              final gw = bg.gw, gh = bg.gh, cell = bg.cell;
              var fx = (x + 0.5) / cell - 0.5;
              if (fx < 0) fx = 0;
              if (fx > gw - 1) fx = gw - 1.0;
              final x0 = fx.floor();
              final x1 = x0 + 1 < gw ? x0 + 1 : x0;
              final tx = fx - x0;

              var fy = (y + 0.5) / cell - 0.5;
              if (fy < 0) fy = 0;
              if (fy > gh - 1) fy = gh - 1.0;
              final y0 = fy.floor();
              final y1 = y0 + 1 < gh ? y0 + 1 : y0;
              final ty = fy - y0;

              final r00 = bg.r[y0 * gw + x0], r01 = bg.r[y0 * gw + x1];
              final r10 = bg.r[y1 * gw + x0], r11 = bg.r[y1 * gw + x1];
              final pr =
                  (r00 * (1 - tx) + r01 * tx) * (1 - ty) +
                  (r10 * (1 - tx) + r11 * tx) * ty;

              final g00 = bg.g[y0 * gw + x0], g01 = bg.g[y0 * gw + x1];
              final g10 = bg.g[y1 * gw + x0], g11 = bg.g[y1 * gw + x1];
              final pg =
                  (g00 * (1 - tx) + g01 * tx) * (1 - ty) +
                  (g10 * (1 - tx) + g11 * tx) * ty;

              final b00 = bg.b[y0 * gw + x0], b01 = bg.b[y0 * gw + x1];
              final b10 = bg.b[y1 * gw + x0], b11 = bg.b[y1 * gw + x1];
              final pb =
                  (b00 * (1 - tx) + b01 * tx) * (1 - ty) +
                  (b10 * (1 - tx) + b11 * tx) * ty;

              px[o] = pr.round().clamp(0, 255);
              px[o + 1] = pg.round().clamp(0, 255);
              px[o + 2] = pb.round().clamp(0, 255);
            } else {
              px[o] = 255;
              px[o + 1] = 255;
              px[o + 2] = 255;
            }
          }
        }
      }

      stampCircle(pts[0].x * w, pts[0].y * h);

      for (var k = 0; k < pts.length - 1; k++) {
        final p0x = pts[k].x * w, p0y = pts[k].y * h;
        final p1x = pts[k + 1].x * w, p1y = pts[k + 1].y * h;
        final dist = math.sqrt(
          (p1x - p0x) * (p1x - p0x) + (p1y - p0y) * (p1y - p0y),
        );
        final step = math.max(1.0, radiusPx * 0.35);
        final steps = (dist / step).ceil();

        for (var s = 1; s <= steps; s++) {
          final t = s / steps;
          stampCircle(p0x + (p1x - p0x) * t, p0y + (p1y - p0y) * t);
        }
      }
    }
    flushInk();
    return inkShare;
  }

  /// Everything the brushes in [strokes] cover, as a w x h 0/1 mask.
  static Uint8List _regionOf(List<EraseStroke> strokes, int w, int h) {
    final mask = Uint8List(w * h);
    for (final stroke in strokes) {
      final pts = stroke.points;
      if (pts.isEmpty) continue;
      final r = (stroke.strokeWidth * w / 2.0).clamp(2.0, 150.0);
      final rSq = r * r;
      void stamp(double cx, double cy) {
        final xMin = (cx - r).floor().clamp(0, w - 1);
        final xMax = (cx + r).ceil().clamp(0, w - 1);
        final yMin = (cy - r).floor().clamp(0, h - 1);
        final yMax = (cy + r).ceil().clamp(0, h - 1);
        for (var y = yMin; y <= yMax; y++) {
          final dy = y - cy;
          for (var x = xMin; x <= xMax; x++) {
            final dx = x - cx;
            if (dx * dx + dy * dy <= rSq) mask[y * w + x] = 1;
          }
        }
      }

      stamp(pts[0].x * w, pts[0].y * h);
      for (var k = 0; k < pts.length - 1; k++) {
        final p0x = pts[k].x * w, p0y = pts[k].y * h;
        final p1x = pts[k + 1].x * w, p1y = pts[k + 1].y * h;
        final dist = math.sqrt(
          (p1x - p0x) * (p1x - p0x) + (p1y - p0y) * (p1y - p0y),
        );
        final steps = (dist / math.max(1.0, r * 0.35)).ceil();
        for (var i = 1; i <= steps; i++) {
          final t = i / steps;
          stamp(p0x + (p1x - p0x) * t, p0y + (p1y - p0y) * t);
        }
      }
    }
    return mask;
  }
}
