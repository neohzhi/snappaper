import 'dart:typed_data';

import 'package:snappaper/core/imaging/detection/corner_refiner.dart';
import 'package:snappaper/core/imaging/detection/live_frame.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

/// [LumaField] over an 8-bit luma plane (the live detection plane).
class BytesLumaField implements LumaField {
  BytesLumaField(this.bytes, this.width, this.height);

  final Uint8List bytes;
  @override
  final int width;
  @override
  final int height;

  @override
  double at(double x, double y) {
    final fx = x - 0.5, fy = y - 0.5;
    if (!(fx >= 0 && fy >= 0 && fx <= width - 1 && fy <= height - 1)) {
      return double.nan;
    }
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = x0 + 1 < width ? x0 + 1 : width - 1;
    final y1 = y0 + 1 < height ? y0 + 1 : height - 1;
    final tx = fx - x0, ty = fy - y0;
    final top = bytes[y0 * width + x0] * (1 - tx) + bytes[y0 * width + x1] * tx;
    final bot = bytes[y1 * width + x0] * (1 - tx) + bytes[y1 * width + x1] * tx;
    return top * (1 - ty) + bot * ty;
  }
}

/// The learned page model on live camera frames, so the preview outline comes
/// from the same detector as the final scan.
///
/// Frame handling lives in [LiveFrame] (pure Dart, unit tested):
/// [LiveFrame.uprightRgb] turns the camera planes into a small UPRIGHT RGB picture
/// (the model is not rotation tolerant, so a frame left in sensor orientation
/// finds far fewer pages), the model's outline is mapped back to frame
/// coordinates ([LiveFrame.uprightToFrame]) and snapped to the edges of the live
/// luma plane ([snap]). A 320 px live input is as good as the full photo.
class LiveModel {
  const LiveModel._();

  /// Smallest overlap between the model outline and its snapped version.
  static const double snapMinIou = 0.9;

  /// [flat] (frame coordinates) snapped to the edges of the luma plane
  /// ([plane], [pw] x [ph]); the input when the picture supports nothing better.
  static List<double> snap(Uint8List plane, int pw, int ph, List<double> flat) {
    try {
      final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
      final r = const CornerRefiner().refine(BytesLumaField(plane, pw, ph), q);
      if (!r.changed || !PerspectiveCrop.isUsable(r.quad)) return flat;
      final s = [
        for (final p in r.quad) ...[p.x, p.y],
      ];
      return PageModelPost.quadIou(flat, s) >= snapMinIou ? s : flat;
    } catch (_) {
      return flat;
    }
  }

  /// The model's outline of a camera frame in frame coordinates (snapped to the
  /// luma [plane]), or null: no model, nothing convincing, implausible shape.
  /// Needs [PageModelRuntime.modelPath] (and [PageModelRuntime.threads]) set in
  /// this isolate.
  static List<double>? outline({
    required Uint8List y,
    required int width,
    required int height,
    required int yStride,
    Uint8List? u,
    Uint8List? v,
    int uvRowStride = 0,
    int uvPixelStride = 1,
    bool bgra = false,
    int rotation = 0,
    required Uint8List plane,
    required int planeWidth,
    required int planeHeight,
  }) {
    final p = LiveFrame.uprightRgb(
      y: y,
      width: width,
      height: height,
      yStride: yStride,
      u: u,
      v: v,
      uvRowStride: uvRowStride,
      uvPixelStride: uvPixelStride,
      bgra: bgra,
      rotation: rotation,
    );
    if (p == null) return null;
    final upright = PageModelRuntime.detectFlatRgb(p.rgb, p.width, p.height);
    if (upright == null) return null;
    final frame = LiveFrame.uprightToFrame(upright, rotation);
    if (!PerspectiveCrop.isUsable([
      for (var i = 0; i < 8; i += 2) (x: frame[i], y: frame[i + 1]),
    ])) {
      return null;
    }
    return snap(plane, planeWidth, planeHeight, frame);
  }
}
