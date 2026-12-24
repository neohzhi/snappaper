import 'dart:typed_data';

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/quad_evidence.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

/// Result of one live frame: the outline (8 numbers, normalised TL,TR,BR,BL), its
/// confidence, and whether it was only *verified* (the previous outline still
/// fits the frame) instead of detected from scratch.
class LiveStepResult {
  const LiveStepResult(this.flat, this.confidence, {this.verified = false});
  final List<double>? flat;
  final double? confidence;
  final bool verified;
}

/// One step of the live detector, pure Dart (runs in the worker isolate and in
/// the offline lab).
///
/// While the phone is held steady the page does not move between frames, and
/// looking at where the outline was is ~30x cheaper than finding it again:
/// [QuadEvidence.measure] checks the four sides of [previous] on the new frame.
/// If every side still has a clear, continuous edge ([verifyMin] = the minimum
/// along-side continuity) the previous outline is returned as it is; otherwise
/// the full detection runs. The caller limits consecutive verifications so the
/// outline is re-fitted from scratch regularly (see the camera screen).
class LiveStep {
  const LiveStep._();

  /// Continuity every side must show for a previous outline to be reused. Above
  /// the 'unsure' limits (0.45 pages / 0.40 cards) and at the 'mid' tier.
  static const double verifyMin = 0.70;

  static LiveStepResult run(
    Uint8List luma,
    int w,
    int h, {
    bool isCard = false,
    double? expectedAspect,
    List<double>? previous,
  }) {
    if (previous != null && previous.length == 8) {
      final ev = QuadEvidence.measure(luma, w, h, previous);
      if (ev != null && ev.confidence >= verifyMin) {
        return LiveStepResult(previous, ev.confidence, verified: true);
      }
    }
    final Quad? q = PerspectiveCrop.detectFromLuma(
      luma,
      w,
      h,
      isLive: true,
      isCard: isCard,
      expectedAspect: expectedAspect,
    );
    final flat = q == null
        ? null
        : [
            for (final p in q) ...[p.x, p.y],
          ];
    return LiveStepResult(
      flat,
      flat == null ? null : QuadEvidence.measure(luma, w, h, flat)?.confidence,
    );
  }
}
