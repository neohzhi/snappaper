import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/corner_refiner.dart';
import 'package:snappaper/core/imaging/detection/document_detector.dart';
import 'package:snappaper/core/imaging/detection/image_luma_field.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';
import 'package:snappaper/core/imaging/detection/quad_evidence.dart';
import 'package:snappaper/core/imaging/detection/quad_fusion.dart';
import 'package:snappaper/core/imaging/detection/quad_validity.dart';
import 'package:snappaper/core/imaging/processing/box_resize.dart';
import 'package:snappaper/core/imaging/processing/local_contrast.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/photo_memo.dart';
import 'package:image/image.dart' as img;

/// CamScanner-style "crop to paper":
///  - [detect] finds the real four corners of the paper (works for rotated and
///    perspective-skewed pages, and for pages that already fill the frame).
///  - [apply] cuts the quad out and flattens it into a straight rectangle.
class PerspectiveCrop {
  /// Default quad: the whole image with a small margin.
  static Quad inset([double m = 0.03]) => [
    (x: m, y: m),
    (x: 1 - m, y: m),
    (x: 1 - m, y: 1 - m),
    (x: m, y: 1 - m),
  ];

  /// The whole image.
  static Quad full() => inset(0.0);

  /// True when [q] is a convex four-sided shape of sensible size, i.e. a shape
  /// that can be flattened into a rectangle without producing garbage.
  static bool isUsable(Quad q) {
    if (q.length != 4) return false;
    double cross(int a, int b, int c) =>
        (q[b].x - q[a].x) * (q[c].y - q[b].y) -
        (q[b].y - q[a].y) * (q[c].x - q[b].x);
    final s = [cross(0, 1, 2), cross(1, 2, 3), cross(2, 3, 0), cross(3, 0, 1)];
    // Corners must stay in TL, TR, BR, BL (clockwise) order: this rejects both
    // concave and flipped/twisted shapes.
    if (!s.every((v) => v > 1e-9)) return false;
    var area = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = q[i], b = q[(i + 1) % 4];
      area += a.x * b.y - b.x * a.y;
    }
    if (area.abs() / 2 < 0.02) return false;
    for (var i = 0; i < 4; i++) {
      final a = q[i], b = q[(i + 1) % 4];
      if (math.sqrt(math.pow(a.x - b.x, 2) + math.pow(a.y - b.y, 2)) < 0.02) {
        return false;
      }
    }
    return true;
  }

  /// Cuts [quad] out of [inPath] and writes the flattened JPEG to [outPath].
  /// Runs off the UI thread. Throws [FormatException] for an unusable quad.
  static Future<void> apply(String inPath, String outPath, Quad quad) {
    if (!isUsable(quad)) {
      throw const FormatException('The selected area is not a valid shape.');
    }
    final flat = [
      for (final p in quad) ...[p.x, p.y],
    ];
    return Isolate.run(() => _applySync(inPath, outPath, flat));
  }

  /// True when [q] is (nearly) the whole image: nothing to crop.
  static bool isFull(Quad q) {
    const e = 0.012;
    return q[0].x < e &&
        q[0].y < e &&
        q[1].x > 1 - e &&
        q[1].y < e &&
        q[2].x > 1 - e &&
        q[2].y > 1 - e &&
        q[3].x < e &&
        q[3].y > 1 - e;
  }

  /// Best-effort paper detection on a photo. Always returns a usable quad: the
  /// whole image when nothing convincing is found (which is also the right
  /// answer for a page that was already cropped).
  ///
  /// [isCard] / [expectedAspect] must be set when the picture is an ID or bank
  /// card (width / height, 1.586 for a credit card): card mode looks for a card
  /// lying on a sheet of paper instead of outlining the sheet.
  static Future<Quad> detect(
    String inPath, {
    bool isCard = false,
    double? expectedAspect,
  }) async {
    try {
      final flat = await PageModelRuntime.inIsolate(
        () => _detectFileSync(inPath, isCard, expectedAspect),
      );
      if (flat == null) return full();
      final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
      return isUsable(q) ? q : full();
    } catch (_) {
      return full();
    }
  }

  /// [detect] plus how far the outline can be trusted, for the crop screen's
  /// "check the outline" hint (see `OutlineReview`). [found] is false when
  /// nothing usable was found and [quad] is the whole image. [confidence]
  /// (0..1, as the benchmark's `confidence` column) is measured for documents
  /// only; it is null for cards and when it cannot be measured.
  static Future<({Quad quad, bool found, double? confidence})> detectChecked(
    String inPath, {
    bool isCard = false,
    double? expectedAspect,
  }) async {
    try {
      final r = await PageModelRuntime.inIsolate(
        () => _detectCheckedSync(inPath, isCard, expectedAspect),
      );
      if (r == null) return (quad: full(), found: false, confidence: null);
      final q = [for (var i = 0; i < 8; i += 2) (x: r[i], y: r[i + 1])];
      if (!isUsable(q)) return (quad: full(), found: false, confidence: null);
      return (quad: q, found: true, confidence: r[8].isNaN ? null : r[8]);
    } catch (_) {
      return (quad: full(), found: false, confidence: null);
    }
  }

  /// 8 corner numbers followed by the confidence (NaN when not measured), as a
  /// plain list so it crosses the isolate boundary cheaply.
  static List<double>? _detectCheckedSync(
    String inPath,
    bool isCard,
    double? expectedAspect,
  ) {
    final decoded = img.decodeImage(File(inPath).readAsBytesSync());
    if (decoded == null) return null;
    final upright = img.bakeOrientation(decoded);
    // The photo's RGB bytes are read once and shared with the confidence below
    // (the memo only lives inside this call, in this isolate).
    PhotoMemo.begin(upright);
    try {
      final flat = detectUprightRefined(
        upright,
        isCard: isCard,
        expectedAspect: expectedAspect,
      );
      if (flat == null) return null;
      final conf = isCard ? null : reviewConfidence(upright, flat);
      return [...flat, conf ?? double.nan];
    } finally {
      PhotoMemo.end();
    }
  }

  /// Confidence of [flat] for the review hint, measured the way the benchmark
  /// measures it (one 512 px box-reduced plane, chroma-subtracted brightness),
  /// so the threshold in `OutlineReview` means what the benchmark data says.
  static double? reviewConfidence(img.Image upright, List<double> flat) {
    final rgb = PageModelRuntime.rgbOf(upright);
    final box = BoxResize.toWidths(
      rgb,
      upright.width,
      upright.height,
      3,
      const [512],
    ).first;
    final plane = BoxResize.luma(box, chroma: true);
    return QuadEvidence.measure(plane, box.width, box.height, flat)?.confidence;
  }

  /// Detection on a luminance plane (camera preview frame or a thumbnail).
  /// Returns null when no page is found. When [isLive] is true, avoids heavy
  /// multi-threshold flood-fill fallbacks to ensure instant ~15 fps preview latency.
  static Quad? detectFromLuma(
    Uint8List lum,
    int w,
    int h, {
    bool isLive = false,
    bool isCard = false,
    double? expectedAspect,
    bool expand = true,
    int? maxLines,
  }) {
    final flat = _detectLumaSync(
      lum,
      w,
      h,
      isLive: isLive,
      isCard: isCard,
      expectedAspect: expectedAspect,
      expand: expand,
      maxLines: maxLines,
    );
    if (flat == null) return null;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return isUsable(q) ? q : null;
  }

  static List<double>? _detectFileSync(
    String inPath,
    bool isCard,
    double? expectedAspect,
  ) {
    final decoded = img.decodeImage(File(inPath).readAsBytesSync());
    if (decoded == null) return null;
    return detectUprightRefined(
      img.bakeOrientation(decoded),
      isCard: isCard,
      expectedAspect: expectedAspect,
    );
  }

  /// Detection on an already decoded image (any size, any EXIF orientation).
  static List<double>? detectInImage(
    img.Image decoded, {
    bool isCard = false,
    double? expectedAspect,
  }) => detectUpright(
    img.bakeOrientation(decoded),
    isCard: isCard,
    expectedAspect: expectedAspect,
  );

  /// Whether the capture pipeline combines several detector settings (see
  /// [detectUprightFused]); slower than the single 384 px pass. Set it to false to
  /// go back to the single pass: nothing else depends on it.
  static bool useFusion = true;

  /// [detectUpright] followed by [refineFlat]: the page is found on a small
  /// copy, then its corners are snapped to the real edges at full resolution.
  static List<double>? detectUprightRefined(
    img.Image upright, {
    bool isCard = false,
    double? expectedAspect,
    bool? fused,
    List<double>? liveHint,
    bool? model,
    bool? modelFirst,
  }) {
    if (!isCard &&
        (model ?? PageModelRuntime.enabled) &&
        (modelFirst ?? PerspectiveCrop.modelFirst)) {
      final m = modelOutline(upright);
      if (m != null) return m;
      // No model file, nothing convincing or an implausible shape: the classical pipeline below.
    }
    // The photo is turned into RGB bytes ONCE and shared by the fused detector
    // and the model (first pass and the zoom crop): the same bytes as before,
    // without two more full-photo reads.
    final useModel = !isCard && (model ?? PageModelRuntime.enabled);
    final useFused = fused ?? useFusion;
    final rgb = (useFused || useModel) ? PageModelRuntime.rgbOf(upright) : null;
    final flat = useFused
        ? detectUprightFused(
            upright,
            isCard: isCard,
            expectedAspect: expectedAspect,
            liveHint: liveHint,
            rgb: rgb,
          )
        : detectUpright(
            upright,
            isCard: isCard,
            expectedAspect: expectedAspect,
          );
    final refined = flat == null
        ? null
        : refineFlat(upright, flat, isCard: isCard);
    // Documents only (the gate was measured on documents). The learned page
    // model is run (on a crop around its own first outline, see
    // [PageModelRuntime.detectZoomed]) and wins when the classical outline is
    // doubtful or missing (confidence below [PageModelGate.threshold]), or when
    // it disagrees with a confident one (IoU below
    // [PageModelGate.arbitrationIou]). [model] null = the app switch
    // [PageModelRuntime.enabled]. Without a model file this returns exactly
    // what it did before the model existed.
    if (!useModel) return refined;
    final first = PageModelRuntime.detectFlat(upright, rgb: rgb);
    if (first == null) return refined;
    final conf = refined == null
        ? null
        : confidenceUpright(upright, refined, isCard: false);
    // Easy page: a confident fused outline that the model's first pass agrees
    // with. The zoomed pass could not change the decision, so it is skipped.
    if (refined != null &&
        !PageModelGate.shouldUseModel(conf) &&
        PageModelPost.quadIou(refined, first) >= PageModelGate.zoomSkipIou) {
      return refined;
    }
    final m = PageModelRuntime.zoomFrom(upright, first, rgb: rgb);
    if (!QuadValidity.isPlausibleShape(m, upright.width, upright.height)) {
      return refined;
    }
    final usable = isUsable([
      for (var i = 0; i < 8; i += 2) (x: m[i], y: m[i + 1]),
    ]);
    if (!usable) return refined;
    // The decision uses the model's own outline (as measured); what is
    // RETURNED is that outline, snapped to the real page edges only when
    // [snapModelOutlines] is on (see [finishModelOutline]).
    if (refined == null) return finishModelOutline(upright, m);
    return PageModelGate.modelWins(conf, PageModelPost.quadIou(refined, m))
        ? finishModelOutline(upright, m)
        : refined;
  }

  /// Model first, classical second (documents). The learned model's zoomed
  /// outline ([finishModelOutline]) is THE answer; the
  /// classical pipeline only runs when the model is missing, finds nothing or
  /// returns an implausible shape. It also skips the classical detector, the
  /// slowest step of a photo. Set false to go back to the gate; the benchmark runs
  /// both (`photo-model-first`, `photo-fused-model`).
  static bool modelFirst = true;

  /// The model's outline for [upright] (zoomed; see [finishModelOutline]), or null.
  static List<double>? modelOutline(img.Image upright) {
    final rgb = _lap('dRgb', () => PageModelRuntime.rgbOf(upright));
    final first = _lap(
      'dFirst',
      () => PageModelRuntime.detectFlat(upright, rgb: rgb),
    );
    if (first == null) return null;
    final m = _lap(
      'dZoom',
      () => PageModelRuntime.zoomFrom(upright, first, rgb: rgb),
    );
    if (!QuadValidity.isPlausibleShape(m, upright.width, upright.height)) {
      return null;
    }
    if (!isUsable([for (var i = 0; i < 8; i += 2) (x: m[i], y: m[i + 1])])) {
      return null;
    }
    return _lap('dSnap', () => finishModelOutline(upright, m));
  }

  /// Where [_lap] adds up milliseconds (the scan pipeline's stage map) while one
  /// photo is being measured; null the rest of the time. Safe as a static
  /// because an isolate runs one scan job at a time.
  static Map<String, int>? profile;

  static T _lap<T>(String name, T Function() work) {
    final sink = profile;
    if (sink == null) return work();
    final clock = Stopwatch()..start();
    final result = work();
    sink[name] = (sink[name] ?? 0) + clock.elapsedMilliseconds;
    return result;
  }

  /// The model finds WHICH page and roughly where its edges are (a 256 px
  /// mask: one mask pixel is 0.4 % of the photo, and the hull of a blob is not
  /// a straight edge); the classical [CornerRefiner] finds WHERE the edge is
  /// (full resolution, sub-pixel). This runs the refiner on the model's
  /// outline. Each edge with no usable brightness step (white page on a white
  /// wall, a stack's top sheet) keeps the model's line, so the worst case is the
  /// model outline unchanged; a result that moved the outline's overlap below
  /// [snapMinIou] is dropped.
  ///
  /// This is the measurement primitive (the benchmark's `-snap` detectors call
  /// it directly); the app uses [finishModelOutline], which obeys
  /// [snapModelOutlines].
  static List<double> snapModelOutline(img.Image upright, List<double> model) {
    final r = refineFlat(upright, model);
    if (identical(r, model)) return model;
    return PageModelPost.quadIou(model, r) >= snapMinIou ? r : model;
  }

  /// Smallest overlap (IoU) between the model's outline and its snapped version.
  static const double snapMinIou = 0.9;

  /// Whether the app snaps the model's outline to the photo's edges after the
  /// model ([snapModelOutline]). OFF by default: the model's outline already
  /// has its four sides fitted to the mask boundary (`PageModelRuntime.linesDefault`),
  /// and on 594 labelled photos (benchmark detectors v23) the snap made it worse
  /// more often than better (273 worse, 120 better, 201 same), lost 29 good
  /// outlines while rescuing 10, and raised the mean error from 1.29 % to
  /// 1.37 % of the diagonal. It was no better in any confidence band or error
  /// band, so no acceptance rule was found that keeps only the wins. The
  /// benchmark still measures the snap ("Does snapping help?"): switch this on
  /// only if a newer run says it helps.
  static bool snapModelOutlines = false;

  /// What the app returns for the model's outline [model]: the outline itself,
  /// or its snapped version when [snapModelOutlines] is on.
  static List<double> finishModelOutline(
    img.Image upright,
    List<double> model,
  ) => snapModelOutlines ? snapModelOutline(upright, model) : model;

  /// Finds the outline with several detector settings and keeps the one the
  /// evidence trusts most (see [QuadFusion]); slower than the single 384 px pass.
  ///
  /// Settings: the photo recipe (colour pulled out of the brightness, for
  /// documents) at 384 and 512 px, and the live recipe (plain brightness, fewer
  /// lines) at 640 px. A cascade keeps it fast: the first two (photo 384 and
  /// live 640) run first and, for documents, if they agree and the outline is
  /// trusted (confidence >= [QuadFusion.earlyExitConfidence]) that is the
  /// answer; otherwise the 512 px pass joins and the best of the three is
  /// chosen. The old single pass is first, so it wins ties. Confidence is
  /// measured on the 512 px plane for every candidate so they are comparable.
  ///
  /// For cards two more candidates are found on a colour-saturation plane
  /// (a pale blue card on white paper, or a red-printed card on a black table,
  /// has almost no brightness edge but a strong colour edge), and every card
  /// candidate is trusted if either plane supports it. They come last so the
  /// brightness candidates win ties; cards never stop early, and also pool four
  /// candidates from copies shrunk via the 640 px image. Documents never
  /// use the saturation plane: it finds nothing useful on them and can be badly
  /// wrong.
  ///
  /// [liveHint] is the outline the person saw on the camera preview when they
  /// took the shot (8 numbers, normalised, upright). It is one more candidate
  /// in the final choice: it is only consulted when the cascade does not stop
  /// early, i.e. exactly when the detectors disagree or are unsure, and it must
  /// earn its place by the same evidence and agreement as the others (it comes
  /// last, so it loses ties). When the preview was right and the photo
  /// detection wrong this lets the preview win; when the preview was wrong it
  /// cannot override better supported outlines.
  static List<double>? detectUprightFused(
    img.Image upright, {
    bool isCard = false,
    double? expectedAspect,
    List<double>? liveHint,
    Uint8List? rgb,
  }) => liveHint != null
      ? _detectUprightFused(
          upright,
          isCard: isCard,
          expectedAspect: expectedAspect,
          liveHint: liveHint,
          rgb: rgb,
        )
      : PhotoMemo.value(
          upright,
          'fused|$isCard|$expectedAspect',
          () => _detectUprightFused(
            upright,
            isCard: isCard,
            expectedAspect: expectedAspect,
            rgb: rgb,
          ),
        );

  static List<double>? _detectUprightFused(
    img.Image upright, {
    bool isCard = false,
    double? expectedAspect,
    List<double>? liveHint,
    Uint8List? rgb,
  }) {
    final chroma = !isCard;
    // The photo is read once, with typed lists, and shrunk to the three sizes
    // the settings need (BoxResize): img.copyResize would walk the whole 12 MP
    // photo through pixel objects once per copy and was most of the time.
    final bytes = rgb ?? PageModelRuntime.rgbOf(upright);
    final boxes = BoxResize.toWidths(
      bytes,
      upright.width,
      upright.height,
      3,
      const [384, 512, 640],
    );
    final im384 = boxes[0], im512 = boxes[1], im640 = boxes[2];
    List<double>? run(RgbImage im, Uint8List lum, bool live, {int? lines}) =>
        _detectLumaSync(
          lum,
          im.width,
          im.height,
          isLive: live,
          isCard: isCard,
          expectedAspect: expectedAspect,
          expand: false,
          maxLines: lines,
        );

    // Order = tie-break order: photo 384 (the old single pass), photo 512,
    // live 640, then for cards the saturation passes.
    final quads = <List<double>?>[null, null, null];
    final lum384 = BoxResize.luma(im384, chroma: chroma);
    quads[0] = run(im384, lum384, false);
    quads[2] = run(im640, BoxResize.luma(im640, chroma: false), true);

    final plane = BoxResize.luma(im512, chroma: chroma);
    double? confOn(Uint8List p, List<double>? q) => q == null
        ? null
        : QuadEvidence.measure(p, im512.width, im512.height, q)?.confidence;

    if (!isCard) {
      final first = <List<double>?>[quads[0], quads[2]];
      final early = QuadFusion.earlyChoice(
        first,
        [confOn(plane, quads[0]), confOn(plane, quads[2])],
        upright.width,
        upright.height,
      );
      if (early != null) return first[early];
    }

    quads[1] = run(im512, plane, false);
    Uint8List? contrastPlane;
    var contrastIndex = -1;
    if (!isCard) {
      // Sparse passes: only the strongest few lines. On a busy page (ruled
      // paper, a table, a poster full of print) the usual 28 lines are mostly
      // texture and no outline is built at all or an inner box wins; with 12
      // lines the page edges are the lines left.
      quads.add(run(im384, lum384, false, lines: _sparseLines));
      quads.add(
        run(
          im384,
          BoxResize.luma(im384, chroma: false),
          false,
          lines: _sparseLines,
        ),
      );
      // Low-contrast pass: the 512 px plane with local contrast equalised
      // (CLAHE), sparse lines. Finds white paper against a white wall, where the
      // edge steps are a few grey levels and the other passes find nothing or
      // are not trusted. Its confidence is measured on the enhanced plane (below):
      // on the original the same edges are under the evidence threshold.
      contrastPlane = LocalContrast.clahe(plane, im512.width, im512.height);
      contrastIndex = quads.length;
      quads.add(run(im512, contrastPlane, false, lines: _sparseLines));
    }
    Uint8List? satPlane;
    if (isCard) {
      quads.add(run(im384, BoxResize.saturation(im384), false));
      satPlane = BoxResize.saturation(im512);
      quads.add(run(im512, satPlane, false));
      // The detector is sensitive to how the photo was shrunk: the same card is
      // found whole after one shrinking and only half after another. Cards are
      // an explicit, rarer flow, so also look at copies shrunk via the 640 px
      // picture (photo recipe and saturation at 384 and 512 px).
      final via = BoxResize.toWidths(
        im640.rgb,
        im640.width,
        im640.height,
        3,
        const [384, 512],
      );
      for (final v in via) {
        quads.add(run(v, BoxResize.luma(v, chroma: false), false));
        quads.add(run(v, BoxResize.saturation(v), false));
      }
    }
    if (liveHint != null &&
        _hintUsable(liveHint, upright.width, upright.height)) {
      quads.add(liveHint);
    }
    final colour = satPlane;
    final conf = <double?>[
      for (var k = 0; k < quads.length; k++)
        if (k == contrastIndex)
          confOn(contrastPlane!, quads[k])
        else
          _maxOrNull(
            confOn(plane, quads[k]),
            colour == null || quads[k] == null
                ? null
                : QuadEvidence.measure(
                    colour,
                    im512.width,
                    im512.height,
                    quads[k]!,
                  )?.confidence,
          ),
    ];
    final best = QuadFusion.choose(quads, conf, upright.width, upright.height);
    if (best == null) return null;
    // Cards: an outline that stops at printed art inside the card is well
    // supported, the true one (far side invisible against a dark table) is not;
    // prefer the larger card-shaped candidate that contains it (see
    // QuadFusion.preferLargerCard).
    final i = isCard
        ? QuadFusion.preferLargerCard(
            quads,
            conf,
            upright.width,
            upright.height,
            best,
          )
        : best;
    final winnerConf = conf[i];
    if (!isCard && winnerConf != null && winnerConf < QuadFusion.rescueBelow) {
      // Doubtful winner (for example the outer sheet of two overlapping ones):
      // look at the detector's other distinct candidates and take one that the
      // evidence trusts clearly more.
      final pool = DocumentDetector.detectPool(
        plane,
        im512.width,
        im512.height,
        maxLines: 28,
      );
      final alt = QuadFusion.rescueFromPool([
        for (final q in pool)
          QuadEvidence.measure(plane, im512.width, im512.height, q)?.confidence,
      ], winnerConf);
      if (alt != null) return pool[alt];
    }
    return quads[i];
  }

  static const CornerRefiner _refiner = CornerRefiner();

  /// Line budget of the sparse documents passes in [detectUprightFused].
  static const int _sparseLines = 12;

  /// Snaps [flat] corners (TL, TR, BR, BL normalised, 8 numbers) onto the
  /// real page edges in [upright] at full resolution. Returns the input when
  /// the picture does not support a better answer, so it is always safe to call.
  static List<double> refineFlat(
    img.Image upright,
    List<double> flat, {
    bool isCard = false,
  }) {
    if (flat.length != 8) return flat;
    try {
      final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
      if (!isUsable(q)) return flat;
      // Cards are coloured: their edges live in plain brightness (see lumaOf).
      final r = _refiner.refine(
        ImageLumaField(upright, chromaWeight: isCard ? 0 : 0.65),
        q,
      );
      if (!r.changed || !isUsable(r.quad)) return flat;
      return [
        for (final p in r.quad) ...[p.x, p.y],
      ];
    } catch (_) {
      return flat;
    }
  }

  /// Detection on an image that is already upright.
  static List<double>? detectUpright(
    img.Image upright, {
    bool isCard = false,
    double? expectedAspect,
  }) => PhotoMemo.value(
    upright,
    'plain-384|$isCard|$expectedAspect',
    () =>
        _detectUpright(upright, isCard: isCard, expectedAspect: expectedAspect),
  );

  static List<double>? _detectUpright(
    img.Image upright, {
    bool isCard = false,
    double? expectedAspect,
  }) {
    // 384 px preserves the fine seam and drop-shadow between stacked/overlapping papers
    // while remaining fast (<25 ms).
    final targetW = upright.width >= 384 ? 384 : upright.width;
    final im = img.copyResize(
      upright,
      width: targetW,
      interpolation: img.Interpolation.average,
    );
    return _detectLumaSync(
      lumaOf(im, chroma: !isCard),
      im.width,
      im.height,
      isCard: isCard,
      expectedAspect: expectedAspect,
    );
  }

  /// A live-preview outline worth entering into the final choice: 8 finite
  /// numbers forming a usable, plausible quadrilateral that is not the whole frame.
  static bool _hintUsable(List<double> flat, int w, int h) {
    if (flat.length != 8 || flat.any((v) => !v.isFinite)) return false;
    final q = [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
    return isUsable(q) &&
        !isFull(q) &&
        QuadValidity.isPlausibleShape(flat, w, h);
  }

  static double? _maxOrNull(double? a, double? b) {
    if (a == null) return b;
    if (b == null) return a;
    return math.max(a, b);
  }

  /// Colour-saturation plane (max - min of R,G,B, doubled): bright where the
  /// picture is colourful, dark where it is grey, white or black.
  static Uint8List saturationOf(img.Image im) {
    final out = Uint8List(im.width * im.height);
    var i = 0;
    for (final p in im) {
      final int r = p.r.round(), g = p.g.round(), b = p.b.round();
      var hi = r > g ? r : g;
      if (b > hi) hi = b;
      var lo = r < g ? r : g;
      if (b < lo) lo = b;
      final int v = 2 * (hi - lo);
      out[i++] = v > 255 ? 255 : v;
    }
    return out;
  }

  /// Brightness plane for detection. With [chroma] (documents) colour is
  /// pulled out of the brightness so white paper stands out from tinted
  /// floors; without it (ID and bank cards) plain brightness is used, because
  /// a colourful card would otherwise lose its own edges.
  static Uint8List lumaOf(img.Image im, {bool chroma = true}) {
    final lum = Uint8List(im.width * im.height);
    var i = 0;
    for (final p in im) {
      final r = p.r.toInt(), g = p.g.toInt(), b = p.b.toInt();
      final y = (0.299 * r + 0.587 * g + 0.114 * b).round();
      // CamScanner-style Chroma Edge Salience:
      // White paper has near-zero chroma (r ~= g ~= b).
      // Light floors, wood tables, marble tiles, and desk mats have chromatic tint.
      // Subtracting chroma slightly from non-neutral pixels sharpens the step between
      // white paper and light/wood floors by up to 500% in edge contrast!
      final maxC = math.max(r, math.max(g, b));
      final minC = math.min(r, math.min(g, b));
      final chromaOf = maxC - minC;
      lum[i++] = chroma
          ? (y - 0.65 * chromaOf).round().clamp(0, 255)
          : y.clamp(0, 255);
    }
    return lum;
  }

  // ---- Warp ----

  static void _applySync(String inPath, String outPath, List<double> q) {
    final decoded = img.decodeImage(File(inPath).readAsBytesSync());
    if (decoded == null) throw const FormatException('Unsupported image');
    final out = warpImage(img.bakeOrientation(decoded), q);
    File(outPath).writeAsBytesSync(img.encodeJpg(out, quality: 92));
  }

  /// The size [warpImage] gives the page cut out by [q] (flat TL,TR,BR,BL,
  /// normalised) of an upright photo of [w] x [h] px: the average of opposite
  /// edges, at most 2600 px on the long side. Throws as [warpImage] does when
  /// the area is too small. The photo's size is a parameter because the page
  /// can be cut by the phone from the full photo while Dart only holds a
  /// smaller copy of it.
  static ({int width, int height}) warpSize(List<double> q, int w, int h) {
    final x0 = q[0] * w, y0 = q[1] * h;
    final x1 = q[2] * w, y1 = q[3] * h;
    final x2 = q[4] * w, y2 = q[5] * h;
    final x3 = q[6] * w, y3 = q[7] * h;
    double dist(double ax, double ay, double bx, double by) =>
        math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));
    var outW = ((dist(x0, y0, x1, y1) + dist(x3, y3, x2, y2)) / 2).round();
    var outH = ((dist(x0, y0, x3, y3) + dist(x1, y1, x2, y2)) / 2).round();
    if (outW < 16 || outH < 16) {
      throw const FormatException('The selected area is too small.');
    }
    const maxSide = 2600;
    final k = math.min(1.0, maxSide / math.max(outW, outH));
    return (width: (outW * k).round(), height: (outH * k).round());
  }

  /// Cuts the quad [q] (flat TL,TR,BR,BL normalised) out of an upright [src]
  /// and flattens it. Output is at most 2600 px on the long side.
  static img.Image warpImage(img.Image src, List<double> q) {
    final w = src.width.toDouble();
    final h = src.height.toDouble();

    final x0 = q[0] * w, y0 = q[1] * h;
    final x1 = q[2] * w, y1 = q[3] * h;
    final x2 = q[4] * w, y2 = q[5] * h;
    final x3 = q[6] * w, y3 = q[7] * h;

    double dist(double ax, double ay, double bx, double by) =>
        math.sqrt((ax - bx) * (ax - bx) + (ay - by) * (ay - by));

    // Output size = average of opposite edge lengths, so the result keeps the
    // paper's real aspect ratio and the source resolution.
    var outW = ((dist(x0, y0, x1, y1) + dist(x3, y3, x2, y2)) / 2).round();
    var outH = ((dist(x0, y0, x3, y3) + dist(x1, y1, x2, y2)) / 2).round();
    if (outW < 16 || outH < 16) {
      throw const FormatException('The selected area is too small.');
    }
    const maxSide = 2600;
    final k = math.min(1.0, maxSide / math.max(outW, outH));
    outW = (outW * k).round();
    outH = (outH * k).round();

    // Unit square -> quad projective map (Heckbert).
    final dx1 = x1 - x2, dx2 = x3 - x2, dx3 = x0 - x1 + x2 - x3;
    final dy1 = y1 - y2, dy2 = y3 - y2, dy3 = y0 - y1 + y2 - y3;
    double a, b, c, d, e, f, g, hh;
    if (dx3.abs() < 1e-8 && dy3.abs() < 1e-8) {
      a = x1 - x0;
      b = x2 - x1;
      c = x0;
      d = y1 - y0;
      e = y2 - y1;
      f = y0;
      g = 0;
      hh = 0;
    } else {
      final den = dx1 * dy2 - dx2 * dy1;
      if (den.abs() < 1e-9) throw const FormatException('Degenerate shape.');
      g = (dx3 * dy2 - dx2 * dy3) / den;
      hh = (dx1 * dy3 - dx3 * dy1) / den;
      a = x1 - x0 + g * x1;
      b = x3 - x0 + hh * x3;
      c = x0;
      d = y1 - y0 + g * y1;
      e = y3 - y0 + hh * y3;
      f = y0;
    }

    // Raw-byte bilinear sampling (no per-pixel objects): ~4x faster.
    final rgb = src.numChannels == 3 && src.format == img.Format.uint8
        ? src
        : src.convert(numChannels: 3, format: img.Format.uint8);
    final sw = rgb.width, sh = rgb.height;
    final sp = rgb.buffer.asUint8List(
      rgb.data!.toUint8List().offsetInBytes,
      sw * sh * 3,
    );
    final out = img.Image(width: outW, height: outH, numChannels: 3);
    final op = out.buffer.asUint8List(
      out.data!.toUint8List().offsetInBytes,
      outW * outH * 3,
    );
    final maxX = sw - 1.0, maxY = sh - 1.0;
    final invW = outW > 1 ? 1.0 / (outW - 1) : 0.0;
    final invH = outH > 1 ? 1.0 / (outH - 1) : 0.0;
    var o = 0;
    for (var y = 0; y < outH; y++) {
      final v = y * invH;
      final gv = hh * v + 1.0;
      final av = b * v + c;
      final dv = e * v + f;
      for (var x = 0; x < outW; x++, o += 3) {
        final u = x * invW;
        final wgt = g * u + gv;
        final inv = wgt != 0.0 ? 1.0 / wgt : 1.0;
        final sx = ((a * u + av) * inv).clamp(0.0, maxX);
        final sy = ((d * u + dv) * inv).clamp(0.0, maxY);
        final ix = sx.toInt(), iy = sy.toInt();
        final fx = sx - ix, fy = sy - iy;
        final ix1 = ix + 1 < sw ? ix + 1 : ix;
        final iy1 = iy + 1 < sh ? iy + 1 : iy;
        final p00 = (iy * sw + ix) * 3, p01 = (iy * sw + ix1) * 3;
        final p10 = (iy1 * sw + ix) * 3, p11 = (iy1 * sw + ix1) * 3;
        final w00 = (1 - fx) * (1 - fy), w01 = fx * (1 - fy);
        final w10 = (1 - fx) * fy, w11 = fx * fy;
        op[o] =
            (sp[p00] * w00 +
                    sp[p01] * w01 +
                    sp[p10] * w10 +
                    sp[p11] * w11 +
                    0.5)
                .toInt();
        op[o + 1] =
            (sp[p00 + 1] * w00 +
                    sp[p01 + 1] * w01 +
                    sp[p10 + 1] * w10 +
                    sp[p11 + 1] * w11 +
                    0.5)
                .toInt();
        op[o + 2] =
            (sp[p00 + 2] * w00 +
                    sp[p01 + 2] * w01 +
                    sp[p10 + 2] * w10 +
                    sp[p11 + 2] * w11 +
                    0.5)
                .toInt();
      }
    }
    return out;
  }

  // ---- Auto-detect ----

  /// 1) page clearly brighter/darker than its surroundings -> threshold blob;
  /// 2) otherwise follow the page's straight edges (white paper on a light
  ///    floor, or dark cards on a desk). Returns null for "nothing found"
  ///    (including "page fills the whole picture").
  static List<double>? _detectLumaSync(
    Uint8List lum,
    int w,
    int h, {
    bool isLive = false,
    bool isCard = false,
    double? expectedAspect,
    bool expand = true,
    int? maxLines,
  }) {
    final q = _detectLumaCore(
      lum,
      w,
      h,
      isLive: isLive,
      isCard: isCard,
      expectedAspect: expectedAspect,
      maxLines: maxLines,
    );
    // Drop outlines no hand-held page or card can have (skewed triangles made
    // of stray blob corners): the caller then falls back to the live outline
    // or the default inset, both better than a wild shape.
    if (q == null || !QuadValidity.isPlausibleShape(q, w, h)) return null;
    if (isLive) return q; // keep the preview at full frame rate
    // The fused detector passes expand: false: it already weighs several
    // settings by evidence, and moving a side outward on one of them (a
    // poster's top edge pulled up to the window sill above it) produced
    // outlines that agreed with each other and out-voted the right one.
    if (!expand) return q;
    // A side beyond which the page visibly continues (a printed banner or a
    // frame picked as the border) is moved out to the next real edge.
    final wider = QuadEvidence.expandFlagged(lum, w, h, q);
    if (wider != null &&
        isUsable([
          for (var i = 0; i < 8; i += 2) (x: wider[i], y: wider[i + 1]),
        ])) {
      return wider;
    }
    return q;
  }

  /// How far the outline [flat] (TL, TR, BR, BL normalised, 8 numbers) can be
  /// trusted on [upright], 0..1 (see [QuadEvidence.confidence]); null when it
  /// cannot be measured. Measured on a 512 px copy, like the benchmark data.
  static double? confidenceUpright(
    img.Image upright,
    List<double> flat, {
    bool isCard = false,
  }) {
    final targetW = upright.width >= 512 ? 512 : upright.width;
    final im = img.copyResize(
      upright,
      width: targetW,
      interpolation: img.Interpolation.average,
    );
    return QuadEvidence.measure(
      lumaOf(im, chroma: !isCard),
      im.width,
      im.height,
      flat,
    )?.confidence;
  }

  /// Hough line budget of the live preview in card mode. A card on a lined or
  /// printed sheet needs more than the 18 lines of the document preview (the
  /// sheet's own lines take the budget).
  static const int _cardLiveLines = 28;

  static List<double>? _detectLumaCore(
    Uint8List lum,
    int w,
    int h, {
    bool isLive = false,
    bool isCard = false,
    double? expectedAspect,
    int? maxLines,
  }) {
    // 1. Try robust straight-edge detector first (Hough lines + gradient support),
    // which resists uneven lighting, shadows, white-on-white floors, glare reflections,
    // and non-white/black bank cards.
    final edges = DocumentDetector.detect(
      lum,
      w,
      h,
      maxLines: maxLines ?? (isLive ? (isCard ? _cardLiveLines : 18) : 28),
      isCard: isCard,
      expectedAspect: expectedAspect,
    );
    if (edges != null || isLive) return edges;

    // 2. Fall back to threshold blob detection if edges were not definitive (photos only).
    final total = w * h;
    final hist = List<int>.filled(256, 0);
    for (var i = 0; i < total; i++) {
      hist[lum[i]]++;
    }
    final thr = _otsu(hist) ?? 128;

    List<double>? tryMask(Uint8List mask) {
      _fillHoles(mask, w, h); // text etc. must not count as paper edge
      final comp = _largestComponent(mask, w, h);
      final minBlobFraction = isCard ? 0.035 : 0.05;
      if (comp == null || comp.length < total * minBlobFraction) return null;
      final q = _extremeCorners(comp, w, h);
      if (!isUsable([for (var i = 0; i < 8; i += 2) (x: q[i], y: q[i + 1])])) {
        return null;
      }
      if (comp.length < total * 0.97) {
        // A page on a desk touches at most two frame sides; anything else is a
        // page cut in half by shading. And it must be bounded by a real edge.
        if (_sidesTouched(comp, w, h) > 2) return null;
        if (_boundarySharpness(mask, lum, w, h) < 3.2) return null;
      }
      return q;
    }

    Uint8List maskFor(int t, bool bright) {
      final m = Uint8List(total);
      for (var i = 0; i < total; i++) {
        m[i] = (lum[i] > t) == bright ? 1 : 0;
      }
      return m;
    }

    bool partial(List<double> q) =>
        !isFull([for (var i = 0; i < 8; i += 2) (x: q[i], y: q[i + 1])]);

    if (isCard) {
      // For cards (especially black or dark bank cards), try the dark-object mask first
      final qDark = tryMask(maskFor(thr, false));
      if (qDark != null && partial(qDark)) return qDark;
    }

    // Paper on a light desk: split the bright pixels once more.
    var wb = 0;
    final t2 = _otsu(hist, from: thr + 1);
    for (var i = thr + 1; i < 256; i++) {
      wb += hist[i];
    }
    if (t2 != null && wb > 0) {
      final lo = _countBetween(hist, thr + 1, t2);
      final hi = _countBetween(hist, t2 + 1, 255);
      if (lo > wb * 0.15 && hi > wb * 0.15) {
        final q = tryMask(maskFor(t2, true));
        if (q != null && partial(q)) return q;
      }
    }
    final q1 = tryMask(maskFor(thr, true));
    if (q1 != null && partial(q1)) return q1;
    final q3 = tryMask(maskFor(thr, false));
    if (q3 != null && partial(q3)) return q3;

    return null;
  }

  /// How many of the four frame sides the blob covers by more than 30%.
  static int _sidesTouched(Int32List comp, int w, int h) {
    var l = 0, r = 0, t = 0, b = 0;
    for (final i in comp) {
      final x = i % w, y = i ~/ w;
      if (x == 0) l++;
      if (x == w - 1) r++;
      if (y == 0) t++;
      if (y == h - 1) b++;
    }
    return (l > h * 0.3 ? 1 : 0) +
        (r > h * 0.3 ? 1 : 0) +
        (t > w * 0.3 ? 1 : 0) +
        (b > w * 0.3 ? 1 : 0);
  }

  /// Sets to 1 every 0-region that does not touch the image border.
  static void _fillHoles(Uint8List mask, int w, int h) {
    final total = w * h;
    final outside = Uint8List(total);
    final stack = Int32List(total);
    var sp = 0;
    void seed(int i) {
      if (mask[i] == 0 && outside[i] == 0) {
        outside[i] = 1;
        stack[sp++] = i;
      }
    }

    for (var x = 0; x < w; x++) {
      seed(x);
      seed((h - 1) * w + x);
    }
    for (var y = 0; y < h; y++) {
      seed(y * w);
      seed(y * w + w - 1);
    }
    while (sp > 0) {
      final i = stack[--sp];
      final x = i % w, y = i ~/ w;
      if (x + 1 < w) seed(i + 1);
      if (x > 0) seed(i - 1);
      if (y + 1 < h) seed(i + w);
      if (y > 0) seed(i - w);
    }
    for (var i = 0; i < total; i++) {
      if (mask[i] == 0 && outside[i] == 0) mask[i] = 1;
    }
  }

  static int _countBetween(List<int> hist, int a, int b) {
    var n = 0;
    for (var i = a; i <= b && i < 256; i++) {
      n += hist[i];
    }
    return n;
  }

  /// Otsu threshold over histogram bins >= [from]; null if degenerate.
  static int? _otsu(List<int> hist, {int from = 0}) {
    var total = 0;
    var sumAll = 0.0;
    for (var i = from; i < 256; i++) {
      total += hist[i];
      sumAll += i * hist[i];
    }
    if (total == 0) return null;
    var wB = 0, sumB = 0.0, bestVar = 0.0;
    int? best;
    for (var t = from; t < 256; t++) {
      wB += hist[t];
      if (wB == 0) continue;
      final wF = total - wB;
      if (wF == 0) break;
      sumB += t * hist[t];
      final mB = sumB / wB, mF = (sumAll - sumB) / wF;
      final between = wB * wF * (mB - mF) * (mB - mF);
      if (between > bestVar) {
        bestVar = between;
        best = t;
      }
    }
    return best;
  }

  /// Median luminance step across the mask boundary (per pixel). Large for a
  /// real paper edge, tiny for a lighting gradient. The median (not the mean)
  /// keeps text that happens to touch the boundary from faking an edge.
  static double _boundarySharpness(
    Uint8List mask,
    Uint8List lum,
    int w,
    int h,
  ) {
    final steps = <double>[];
    for (var y = 2; y < h - 2; y++) {
      for (var x = 2; x < w - 2; x++) {
        final i = y * w + x;
        if (mask[i] == 1 &&
            (mask[i - 1] == 0 ||
                mask[i + 1] == 0 ||
                mask[i - w] == 0 ||
                mask[i + w] == 0)) {
          final gx = (lum[i + 2] - lum[i - 2]).abs();
          final gy = (lum[i + 2 * w] - lum[i - 2 * w]).abs();
          steps.add(math.max(gx, gy) / 4.0);
        }
      }
    }
    if (steps.length < 20) return 0.0;
    steps.sort();
    return steps[steps.length ~/ 2];
  }

  static Int32List? _largestComponent(Uint8List mask, int w, int h) {
    final total = w * h;
    final seen = Uint8List(total);
    final stack = Int32List(total);
    Int32List? best;
    final buf = Int32List(total);
    for (var s = 0; s < total; s++) {
      if (mask[s] == 0 || seen[s] == 1) continue;
      var sp = 0, n = 0;
      stack[sp++] = s;
      seen[s] = 1;
      while (sp > 0) {
        final i = stack[--sp];
        buf[n++] = i;
        final x = i % w, y = i ~/ w;
        if (x + 1 < w && mask[i + 1] == 1 && seen[i + 1] == 0) {
          seen[i + 1] = 1;
          stack[sp++] = i + 1;
        }
        if (x > 0 && mask[i - 1] == 1 && seen[i - 1] == 0) {
          seen[i - 1] = 1;
          stack[sp++] = i - 1;
        }
        if (y + 1 < h && mask[i + w] == 1 && seen[i + w] == 0) {
          seen[i + w] = 1;
          stack[sp++] = i + w;
        }
        if (y > 0 && mask[i - w] == 1 && seen[i - w] == 0) {
          seen[i - w] = 1;
          stack[sp++] = i - w;
        }
      }
      if (best == null || n > best.length) {
        best = Int32List.fromList(Int32List.sublistView(buf, 0, n));
      }
    }
    return best;
  }

  /// Extreme points of the blob = the four paper corners (TL, TR, BR, BL).
  /// Discards thin shadow tails and underlying stacked paper protrusions.
  static List<double> _extremeCorners(Int32List comp, int w, int h) {
    // 1. Analyze row widths to detect the true bottom boundary of the page,
    // ignoring shadow tails or underlying stacked sheets that taper out at the bottom.
    final rowCounts = Int32List(h);
    var maxRow = 0;
    for (final i in comp) {
      final y = i ~/ w;
      rowCounts[y]++;
      if (rowCounts[y] > maxRow) maxRow = rowCounts[y];
    }
    var maxYLimit = h - 1;
    final rowThreshold = math.max(6, (maxRow * 0.20).round());
    for (var y = h - 1; y >= 0; y--) {
      if (rowCounts[y] >= rowThreshold) {
        maxYLimit = y;
        break;
      }
    }

    var tl = comp[0], tr = tl, br = tl, bl = tl;
    var sTL = 1 << 30, sBR = -(1 << 30), dTR = -(1 << 30), dBL = 1 << 30;
    for (final i in comp) {
      final x = i % w, y = i ~/ w;
      if (y > maxYLimit + 2) continue; // ignore shadow tails underneath
      if (x + y < sTL) {
        sTL = x + y;
        tl = i;
      }
      if (x + y > sBR) {
        sBR = x + y;
        br = i;
      }
      if (x - y > dTR) {
        dTR = x - y;
        tr = i;
      }
      if (x - y < dBL) {
        dBL = x - y;
        bl = i;
      }
    }
    // Snap values within ~1% of the frame to the frame edge so a page that
    // fills the picture is not needlessly trimmed.
    double snap(double v) => v < 0.012 ? 0.0 : (v > 0.988 ? 1.0 : v);
    double nx(int i) => snap(((i % w) + 0.5) / w);
    double ny(int i) => snap(((i ~/ w) + 0.5) / h);
    return [nx(tl), ny(tl), nx(tr), ny(tr), nx(br), ny(br), nx(bl), ny(bl)];
  }
}
