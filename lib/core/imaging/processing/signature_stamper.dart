import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Where a saved signature sits on a page. Everything is relative to the page
/// so it means the same thing on the on-screen preview and on the full-size
/// image.
class SignaturePlacement {
  const SignaturePlacement({
    required this.signaturePath,
    required this.cx,
    required this.cy,
    required this.width,
    this.rotation = 0,
  });

  /// Transparent PNG of the signature.
  final String signaturePath;

  /// Centre of the signature, 0..1 of the page width / height.
  final double cx, cy;

  /// Signature width as a fraction of the page width.
  final double width;

  /// Clockwise rotation in radians.
  final double rotation;

  SignaturePlacement copyWith({
    String? signaturePath,
    double? cx,
    double? cy,
    double? width,
    double? rotation,
  }) => SignaturePlacement(
    signaturePath: signaturePath ?? this.signaturePath,
    cx: cx ?? this.cx,
    cy: cy ?? this.cy,
    width: width ?? this.width,
    rotation: rotation ?? this.rotation,
  );
}

/// Burns a signature into a page image.
class SignatureStamper {
  /// Reads [pagePath], draws every signature in [placements] onto it and
  /// writes a JPEG to [outPath]. Off the UI thread. The page keeps its
  /// resolution.
  static Future<void> stampFile(
    String pagePath,
    String outPath,
    List<SignaturePlacement> placements,
  ) {
    return Isolate.run(() {
      final page = img.decodeImage(File(pagePath).readAsBytesSync());
      if (page == null) throw const FormatException('Unsupported page image');

      var base = img.bakeOrientation(page);
      if (base.numChannels != 3 || base.format != img.Format.uint8) {
        base = base.convert(format: img.Format.uint8, numChannels: 3);
      }
      final w = base.width, h = base.height;
      final px = base.buffer.asUint8List(
        base.data!.toUint8List().offsetInBytes,
        w * h * 3,
      );

      for (final p in placements) {
        final sigImage = img.decodePng(File(p.signaturePath).readAsBytesSync());
        if (sigImage == null) {
          throw const FormatException('The signature file is damaged');
        }
        var sig = sigImage;
        if (sig.numChannels != 4 || sig.format != img.Format.uint8) {
          sig = sig.convert(format: img.Format.uint8, numChannels: 4);
        }
        final sw = sig.width, sh = sig.height;
        final sigPx = sig.buffer.asUint8List(
          sig.data!.toUint8List().offsetInBytes,
          sw * sh * 4,
        );
        stampRgb(
          px,
          w,
          h,
          sigPx,
          sw,
          sh,
          cx: p.cx,
          cy: p.cy,
          widthFrac: p.width,
          rotation: p.rotation,
        );
      }
      File(outPath).writeAsBytesSync(img.encodeJpg(base, quality: 92));
    });
  }

  /// Composites straight-alpha RGBA [sig] (sw x sh) over the RGB buffer [px]
  /// (w x h), in place. Each output pixel averages 2x2 samples of the
  /// signature, with bilinear filtering on premultiplied colour, so the strokes
  /// stay smooth and have no dark fringe after scaling or rotating.
  static void stampRgb(
    Uint8List px,
    int w,
    int h,
    Uint8List sig,
    int sw,
    int sh, {
    required double cx,
    required double cy,
    required double widthFrac,
    double rotation = 0,
  }) {
    if (sw < 1 || sh < 1 || w < 1 || h < 1 || widthFrac <= 0) return;
    final targetW = widthFrac * w;
    final scale = targetW / sw; // page pixels per signature pixel
    final targetH = sh * scale;
    final cxp = cx * w, cyp = cy * h;
    final cosT = math.cos(rotation), sinT = math.sin(rotation);

    final halfW = targetW / 2, halfH = targetH / 2;
    final boundX = halfW * cosT.abs() + halfH * sinT.abs() + 2;
    final boundY = halfW * sinT.abs() + halfH * cosT.abs() + 2;
    final x0 = math.max(0, (cxp - boundX).floor());
    final x1 = math.min(w - 1, (cxp + boundX).ceil());
    final y0 = math.max(0, (cyp - boundY).floor());
    final y1 = math.min(h - 1, (cyp + boundY).ceil());
    const offsets = [0.25, 0.75];
    final inv = 1 / scale;

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        var accA = 0.0, accR = 0.0, accG = 0.0, accB = 0.0;
        for (final oy in offsets) {
          for (final ox in offsets) {
            final dx = x + ox - cxp, dy = y + oy - cyp;
            // Inverse rotation, then into signature pixels.
            final u = dx * cosT + dy * sinT;
            final v = -dx * sinT + dy * cosT;
            final fx = u * inv + sw / 2 - 0.5;
            final fy = v * inv + sh / 2 - 0.5;
            final ix = fx.floor(), iy = fy.floor();
            final tx = fx - ix, ty = fy - iy;
            for (var j = 0; j < 2; j++) {
              final yy = iy + j;
              if (yy < 0 || yy >= sh) continue;
              final wy = j == 0 ? 1 - ty : ty;
              for (var i = 0; i < 2; i++) {
                final xx = ix + i;
                if (xx < 0 || xx >= sw) continue;
                final wgt = (i == 0 ? 1 - tx : tx) * wy;
                final o = (yy * sw + xx) * 4;
                final a = sig[o + 3] / 255.0 * wgt;
                accA += a;
                accR += sig[o] * a;
                accG += sig[o + 1] * a;
                accB += sig[o + 2] * a;
              }
            }
          }
        }
        if (accA <= 0) continue;
        final a = accA / 4; // 0..1 coverage
        final o = (y * w + x) * 3;
        px[o] = (accR / 4 + px[o] * (1 - a)).round().clamp(0, 255);
        px[o + 1] = (accG / 4 + px[o + 1] * (1 - a)).round().clamp(0, 255);
        px[o + 2] = (accB / 4 + px[o + 2] * (1 - a)).round().clamp(0, 255);
      }
    }
  }
}
