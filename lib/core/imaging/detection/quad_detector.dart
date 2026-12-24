import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/live_plan.dart';
import 'package:snappaper/core/imaging/processing/photo_memo.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

/// Width / height of a credit-card sized ID (ID-1), the app's card frame.
const double cardAspect = 1.586;

/// One way of finding the page corners in an upright photo.
///
/// Every detector takes the same input (an upright [img.Image]) and returns
/// corners in the same form (normalised, TL, TR, BR, BL), so the benchmark can
/// run any of them on the same photo and score them against the same
/// hand-corrected corners. A new candidate only needs to implement this
/// interface and be added to [QuadDetectors.all].
abstract class QuadDetector {
  const QuadDetector();

  /// Stable key (stored in results, used to rebuild the detector in a worker).
  String get id;

  /// Short name for the UI.
  String get label;

  /// Corners of the page in [upright], or null when none is found. [isCard]
  /// switches on the ID/bank-card mode (card-shaped prior, plain brightness)
  /// that the app uses when scanning cards.
  /// Must be synchronous and free of captured state: it runs in an isolate.
  Quad? detect(img.Image upright, {bool isCard = false});
}

/// What the app does today on a captured photo: 384 px wide, chroma-weighted
/// luma, full multi-threshold search.
class PhotoQuadDetector extends QuadDetector {
  const PhotoQuadDetector();

  @override
  String get id => 'photo-384';

  @override
  String get label => 'Photo (384 px)';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final flat = PerspectiveCrop.detectUpright(
      upright,
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
    );
    if (flat == null) return null;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// [PhotoQuadDetector] followed by corner refinement on the full-resolution
/// photo (what the capture pipeline does).
class RefinedPhotoQuadDetector extends QuadDetector {
  const RefinedPhotoQuadDetector();

  @override
  String get id => 'photo-384-refined';

  @override
  String get label => 'Photo (384 px) + refined corners';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final flat = PerspectiveCrop.detectUprightRefined(
      upright,
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
      fused: false,
      model: false, // a classical baseline: the app's model switch must not leak in
    );
    if (flat == null) return null;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// Five detector settings combined by confidence and agreement, followed by the
/// same corner refinement (what the capture pipeline does while
/// `PerspectiveCrop.useFusion` is true). Compare its accuracy and milliseconds
/// with [RefinedPhotoQuadDetector], the single-pass baseline.
class FusedPhotoQuadDetector extends QuadDetector {
  const FusedPhotoQuadDetector();

  @override
  String get id => 'photo-fused-refined';

  @override
  String get label => 'Photo, 5 settings combined + refined corners';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final flat = PerspectiveCrop.detectUprightRefined(
      upright,
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
      fused: true,
      model: false, // a classical baseline: the app's model switch must not leak in
    );
    if (flat == null) return null;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// [FusedPhotoQuadDetector] with the learned page model as the last word (see
/// [PageModelGate]): the model runs on a crop around its own outline
/// and wins when the fused outline is doubtful or missing (confidence below
/// [PageModelGate.threshold]) or disagrees with it (IoU below
/// [PageModelGate.arbitrationIou]). Without a model file
/// (assets/models/page.tflite) it returns exactly the fused result.
class FusedModelQuadDetector extends QuadDetector {
  const FusedModelQuadDetector();

  @override
  String get id => 'photo-fused-model';

  @override
  String get label => 'Old gate: fused + page model (arbitrated)';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final flat = PerspectiveCrop.detectUprightRefined(
      upright,
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
      fused: true,
      model: true,
      modelFirst:
          false, // the model gate, kept to compare with photo-model-first
    );
    if (flat == null) return null;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// The page model alone, one pass on the whole photo. Documents only (null for
/// cards and without a model file). Kept in the benchmark so any rule that
/// combines the model with the fused outline can be tried offline from one
/// export.
class PageModelQuadDetector extends QuadDetector {
  const PageModelQuadDetector({
    this.zoom = false,
    this.snap = false,
    this.lines = false,
  });

  /// Run the second pass on a crop around the first outline.
  final bool zoom;

  /// Zoom pass: fit the four sides to the mask boundary ([PageModelPost.maskToFlatLines])
  /// instead of taking the hull's corners.
  final bool lines;

  /// Snap the outline to the real page edges ([PerspectiveCrop.snapModelOutline]).
  final bool snap;

  @override
  String get id =>
      '${zoom ? (lines ? 'photo-model-lines' : 'photo-model-zoom') : 'photo-model-raw'}${snap ? '-snap' : ''}';

  @override
  String get label =>
      '${zoom ? (lines ? 'Page model alone, zoomed, edges fitted' : 'Page model alone, zoomed, hull corners') : 'Page model alone, one pass'}${snap ? ', snapped to edges' : ''}';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    if (isCard) return null;
    var flat = zoom
        ? PageModelRuntime.detectZoomed(upright, lines: lines)
        : PageModelRuntime.detectFlat(upright);
    if (flat == null) return null;
    if (snap) flat = PerspectiveCrop.snapModelOutline(upright, flat);
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// The luma plane of [upright] scaled to [longSide] px, as the live preview
/// builds it; shared between the live detectors while a [PhotoMemo] is active.
({Uint8List lum, int w, int h}) livePlane(
  img.Image upright,
  int longSide,
  bool average,
) => PhotoMemo.value(upright, 'live-plane|$longSide|$average', () {
  final long = upright.width >= upright.height ? upright.width : upright.height;
  final k = long > longSide ? longSide / long : 1.0;
  final w = (upright.width * k).round().clamp(8, upright.width);
  final h = (upright.height * k).round().clamp(8, upright.height);
  final small = img.copyResize(
    upright,
    width: w,
    height: h,
    interpolation: average
        ? img.Interpolation.average
        : img.Interpolation.nearest,
  );
  final lum = Uint8List(w * h);
  var i = 0;
  for (final p in small) {
    lum[i++] = (0.299 * p.r + 0.587 * p.g + 0.114 * p.b).round().clamp(0, 255);
  }
  return (lum: lum, w: w, h: h);
});

/// The live camera path, reproduced on a still: the photo is reduced to a
/// [longSide] px luma plane and given to the same fast detector the preview
/// uses. [average] chooses box averaging (the preview's current method) over
/// nearest-neighbour subsampling (its earlier one), so the two can be compared
/// on the same photos.
class LiveQuadDetector extends QuadDetector {
  const LiveQuadDetector({required this.longSide, required this.average});

  final int longSide;
  final bool average;

  @override
  String get id => 'live-$longSide-${average ? 'avg' : 'nn'}';

  @override
  String get label =>
      'Live ($longSide px, ${average ? 'averaged' : 'nearest'})';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final plane = livePlane(upright, longSide, average);
    final lum = plane.lum, w = plane.w, h = plane.h;
    return PerspectiveCrop.detectFromLuma(
      lum,
      w,
      h,
      isLive: true,
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
    );
  }
}

/// The shipped document pipeline: the learned model first (zoomed, edges fitted;
/// snapped to the photo's edges only when [PerspectiveCrop.snapModelOutlines] is
/// on), the classical pipeline only as a fallback ([PerspectiveCrop.modelFirst]).
class ModelFirstQuadDetector extends QuadDetector {
  const ModelFirstQuadDetector();

  @override
  String get id => 'photo-model-first';

  @override
  String get label => 'Shipped: model first, classical fallback';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final flat = PerspectiveCrop.detectUprightRefined(
      upright,
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
      model: true,
      modelFirst: true,
    );
    if (flat == null) return null;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// What the live preview converges to when the page is held steady: the live
/// plan ([LivePlan]: three recipes, one per frame, best candidate kept) run
/// on three identical 640 px luma frames of the photo. Documents and cards.
/// Compare it with `photo-fused-model` to see how far the preview is from the
/// final result.
class LivePlanQuadDetector extends QuadDetector {
  const LivePlanQuadDetector();

  @override
  String get id => 'live-plan-640';

  @override
  String get label => 'Live plan (640 px, 3 frames)';

  @override
  Quad? detect(img.Image upright, {bool isCard = false}) {
    final plane = livePlane(upright, 640, true);
    final lum = plane.lum, w = plane.w, h = plane.h;
    final plan = LivePlan(
      isCard: isCard,
      expectedAspect: isCard ? cardAspect : null,
    );
    List<double>? flat;
    for (var f = 0; f < LivePlan.recipes; f++) {
      flat = plan.step(lum, w, h).flat;
    }
    if (flat == null || flat.length != 8) return null;
    final q = [for (var j = 0; j < 8; j += 2) (x: flat[j], y: flat[j + 1])];
    return PerspectiveCrop.isUsable(q) ? q : null;
  }
}

/// All detectors the benchmark runs, in display order.
class QuadDetectors {
  const QuadDetectors._();

  /// Bump whenever any detector's behaviour changes: saved benchmark results
  /// are only reused when this matches, so a stale result can never be shown
  /// for new code.
  static const String version = 'v1';

  static const List<QuadDetector> all = [
    PhotoQuadDetector(),
    RefinedPhotoQuadDetector(),
    FusedPhotoQuadDetector(),
    FusedModelQuadDetector(),
    ModelFirstQuadDetector(), // shipped
    PageModelQuadDetector(),
    PageModelQuadDetector(zoom: true),
    PageModelQuadDetector(zoom: true, snap: true),
    PageModelQuadDetector(zoom: true, lines: true),
    PageModelQuadDetector(zoom: true, lines: true, snap: true),
    LiveQuadDetector(longSide: 256, average: false), // older live preview
    LiveQuadDetector(
      longSide: 640,
      average: true,
    ), // single-recipe live preview
    LivePlanQuadDetector(), // live preview as shipped
  ];
}
