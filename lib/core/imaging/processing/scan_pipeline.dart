import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart' show RootIsolateToken;
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/native/native_codec.dart';
import 'package:snappaper/core/perf/import_tuning.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/page_model_setup.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';
import 'package:snappaper/core/imaging/processing/photo_decode.dart';
import 'package:snappaper/core/imaging/processing/worker_pool.dart';
import 'package:image/image.dart' as img;

/// A finished page: the cropped, unfiltered original and the enhanced page
/// (the same path when no filter was applied).
class ProcessedPage {
  const ProcessedPage({
    required this.original,
    required this.page,
    this.source,
    this.quad,
  });
  final String original;
  final String page;

  /// The uncropped photo the page was cut from, and the cut made on it. Kept
  /// with the document so the crop can be redone from the full picture.
  final String? source;
  final Quad? quad;
}

class PipelineResult {
  const PipelineResult({
    required this.quad,
    required this.detected,
    this.stageMillis = const {},
  });

  final Quad quad;

  /// True when a page outline was found automatically (or supplied).
  final bool detected;

  /// Milliseconds per stage inside the worker (decode, detect, warp, encodeOriginal,
  /// filter, encodePage), to see where the time goes on a real phone.
  final Map<String, int> stageMillis;
}

/// One-pass "photo -> finished page": decode once, find the page, crop and
/// flatten it, save the cropped original, then enhance and save the page. One
/// isolate avoids repeated decode/encode round trips (decoding a 12 MP photo is
/// the most expensive step).
class ScanPipeline {
  static const int maxOriginalSide = 2600;

  /// [rawPath]: the photo (any orientation). [originalOut]: cropped, unfiltered
  /// JPEG. [pageOut]: filtered JPEG (skipped when [filter] is not renderable,
  /// e.g. 'original'). If [quad] is null and [autoDetect] is true the page is
  /// found automatically; otherwise the whole image is kept.
  static Future<PipelineResult> process({
    required String rawPath,
    required String originalOut,
    required String pageOut,
    Quad? quad,
    bool autoDetect = true,
    String filter = ImageFilters.auto,
    bool isCard = false,
    double? expectedAspect,
    bool quadIsLive = false,
  }) async {
    final flatIn = quad == null
        ? null
        : [
            for (final p in quad) ...[p.x, p.y],
          ];
    // Read here, in the main isolate: statics are not shared with workers.
    final useNative = ImportTuning.nativeCodec;
    const policy = DecodePolicy.accurate;
    final token = RootIsolateToken.instance;
    final useNativeWarp = useNative && ImportTuning.nativeWarp;
    final out = await _inWorker(
      () => _job(
        rawPath,
        originalOut,
        pageOut,
        flatIn,
        autoDetect,
        filter,
        isCard,
        expectedAspect,
        quadIsLive,
        useNative,
        useNativeWarp,
        token,
        policy,
      ),
    );
    return PipelineResult(
      quad: [
        for (var i = 0; i < 8; i += 2) (x: out.quad[i], y: out.quad[i + 1]),
      ],
      detected: out.detected,
      stageMillis: out.stages,
    );
  }

  // Long-lived isolates (see [WorkerPool]): the page model is loaded once per
  // worker instead of once per photo, and the workers can start while the photo
  // picker is still open ([prewarm]). If they cannot start, every photo falls
  // back to a fresh isolate.

  static WorkerPool? _pool;

  /// Starts the worker isolates (and loads the page model in them) ahead of the
  /// first photo, for example while the gallery picker is open. Never throws.
  static Future<void> prewarm() async {
    try {
      await PageModelSetup.ensureReady();
      // The worker count is a developer option: a pool of another size is
      // replaced (its jobs in flight finish first, then its workers stop).
      final want = ImportTuning.workers < 1 ? 1 : ImportTuning.workers;
      final old = _pool;
      if (old != null && old.size != want) {
        _pool = null;
        unawaited(old.close());
      }
      final pool = _pool ??= WorkerPool(size: want);
      final path = PageModelRuntime.modelPath;
      final on = PageModelRuntime.enabled;
      final threads = PageModelRuntime.threads;
      await pool.start(
        () {
          PageModelRuntime.modelPath = path;
          PageModelRuntime.enabled = on;
          PageModelRuntime.threads = threads;
          if (on) PageModelRuntime.warmUp();
        },
        onStop: PageModelRuntime.close,
        generation: '$path|$on|$threads',
      );
    } catch (_) {
      // no workers: [_inWorker] falls back to one isolate per photo
    }
  }

  static Future<R> _inWorker<R>(FutureOr<R> Function() job) async {
    await prewarm();
    final pool = _pool;
    if (pool != null && pool.isRunning) {
      try {
        return await pool.run(job);
      } on WorkerJobError catch (e) {
        // The photo itself could not be processed (as opposed to the pool
        // failing).
        throw FormatException(e.message);
      } catch (_) {
        // the pool failed (not the photo): use a plain isolate
      }
    }
    return PageModelRuntime.inIsolate(job);
  }

  /// A flattened card is the card's real shape: turn it landscape and give it
  /// exactly the card's aspect, so the crop looks the same in every preview and
  /// in the PDF. Only small errors are corrected; anything far off is left alone
  /// (the user fixes it with the crop editor).
  static img.Image _fitCardShape(img.Image im, double aspect) {
    var out = im;
    if (out.height > out.width) out = img.copyRotate(out, angle: 90);
    final have = out.width / out.height;
    if ((have / aspect - 1).abs() > 0.15 || (have / aspect - 1).abs() < 0.004) {
      return out;
    }
    return img.copyResize(
      out,
      width: out.width,
      height: (out.width / aspect).round(),
      interpolation: img.Interpolation.cubic,
    );
  }

  /// Looks for the page in [src] (an upright picture, whole photo or a smaller
  /// copy of it): the quad (flat TL,TR,BR,BL, normalised) and whether it was
  /// really found rather than a fallback. Parts of the time go into [stages].
  static ({List<double>? flat, bool detected}) _findPage(
    img.Image src, {
    required List<double>? flatIn,
    required bool autoDetect,
    required bool isCard,
    required double? expectedAspect,
    required bool quadIsLive,
    required Map<String, int> stages,
  }) {
    List<double>? flat = flatIn;
    // A quad that came from the live preview (or the caller, with auto-detection
    // off) counts as found; the ID guide frame is only a fallback and does not
    // (so the "card not found, adjust" prompt does not fire for it).
    var detected = flatIn != null && (quadIsLive || !autoDetect);
    if (autoDetect) {
      // Find the page on a small copy, then snap its corners to the real
      // edges at full resolution.
      // The live outline (flatIn, only when it really was a live detection,
      // not the ID guide frame) is also offered to the detector as a
      // candidate, so the photo detection does not silently override what the
      // person saw when it is the less supported of the two.
      // Its parts (dRgb, dFirst, dZoom, dSnap) are timed into [stages] too.
      PerspectiveCrop.profile = stages;
      PageModelRuntime.profile = stages;
      final List<double>? highResFlat;
      try {
        highResFlat = PerspectiveCrop.detectUprightRefined(
          src,
          isCard: isCard,
          expectedAspect: expectedAspect,
          liveHint: quadIsLive ? flatIn : null,
        );
      } finally {
        PerspectiveCrop.profile = null;
        PageModelRuntime.profile = null;
      }
      if (highResFlat != null) {
        flat = highResFlat;
        detected = true;
      } else if (flat != null) {
        // Photo detection found nothing and we fall back to the quad from the
        // live preview, which is coarse: snap it to the edges as well.
        flat = PerspectiveCrop.refineFlat(src, flat, isCard: isCard);
      } else {
        detected = false;
      }
    }
    return (flat: flat, detected: detected);
  }

  /// Writes the cut-out page: the original (unfiltered) and, when the filter
  /// can be rendered, the filtered page. [clock] is the stage clock of the job.
  static Future<void> _save(
    img.Image cropped,
    String filter,
    String originalOut,
    String pageOut,
    bool useNative,
    Map<String, int> stages,
    Stopwatch clock,
  ) async {
    void lap(String name) {
      stages[name] = clock.elapsedMilliseconds;
      clock.reset();
    }

    // The original is written by the phone's encoder while this isolate renders
    // the filter: two cores instead of one. The filter works on its own copy
    // when it would otherwise change the very pixels being written (a page that
    // is not shrunk is filtered in place), so the original can never come out
    // filtered, whichever encoder ends up writing it. 'encodeOriginal' is then
    // only the time left to wait after the filter; 'overlap' = 1 marks it.
    final original = _writeJpeg(cropped, originalOut, 92, useNative);
    img.Image? page;
    try {
      if (ImageFilters.isRenderable(filter)) {
        final inPlace =
            cropped.width <= ImageFilters.maxSide &&
            cropped.height <= ImageFilters.maxSide;
        page = ImageFilters.fitAndFilter(
          inPlace ? cropped.clone() : cropped,
          filter,
        );
        lap('filter');
        stages['overlap'] = 1;
      }
    } finally {
      await original;
    }
    lap('encodeOriginal');
    if (page != null) {
      await _writeJpeg(page, pageOut, 90, useNative);
      lap('encodePage');
    }
  }

  /// The phone's own decoder first (see [NativeCodec]), the Dart one when that
  /// cannot read the photo or is switched off.
  static Future<DecodedPhoto?> _decode(
    String path, {
    required bool allowScale,
    required bool useNative,
    required DecodePolicy policy,
    RootIsolateToken? token,
  }) async {
    if (useNative) {
      NativeCodec.prepareIsolate(token);
      final native = await NativeCodec.decode(
        path,
        allowScale: allowScale,
        policy: policy,
      );
      if (native != null) return native;
    }
    return PhotoDecode.decode(
      File(path).readAsBytesSync(),
      allowScale: allowScale,
      policy: policy,
    );
  }

  /// Writes [image] as a JPEG: natively when possible, otherwise with Dart.
  static Future<void> _writeJpeg(
    img.Image image,
    String path,
    int quality,
    bool useNative,
  ) async {
    if (useNative &&
        await NativeCodec.encodeJpeg(image, path, quality: quality)) {
      return;
    }
    File(path).writeAsBytesSync(img.encodeJpg(image, quality: quality));
  }

  /// One photo: through [_runNative] (the phone keeps the full photo and cuts
  /// the page out of it) when that is switched on and possible, otherwise
  /// through [_run].
  static Future<({List<double> quad, bool detected, Map<String, int> stages})>
  _job(
    String rawPath,
    String originalOut,
    String pageOut,
    List<double>? flatIn,
    bool autoDetect,
    String filter,
    bool isCard,
    double? expectedAspect,
    bool quadIsLive,
    bool useNative,
    bool useNativeWarp,
    RootIsolateToken? token,
    DecodePolicy policy,
  ) async {
    if (useNativeWarp) {
      try {
        return await _runNative(
          rawPath,
          originalOut,
          pageOut,
          flatIn,
          autoDetect,
          filter,
          isCard,
          expectedAspect,
          quadIsLive,
          token,
        );
      } on _NativeUnavailable {
        // Fall through: the same photo, the Dart way.
      }
    }
    return _run(
      rawPath,
      originalOut,
      pageOut,
      flatIn,
      autoDetect,
      filter,
      isCard,
      expectedAspect,
      quadIsLive,
      useNative,
      token,
      policy,
    );
  }

  /// The page cut out by the phone: it decodes the full photo and keeps it,
  /// Dart looks for the page in a half-size copy, and the phone then flattens
  /// the page from the full photo (so the saved page is as sharp as ever).
  /// Throws [_NativeUnavailable] when the phone cannot do it.
  static Future<({List<double> quad, bool detected, Map<String, int> stages})>
  _runNative(
    String rawPath,
    String originalOut,
    String pageOut,
    List<double>? flatIn,
    bool autoDetect,
    String filter,
    bool isCard,
    double? expectedAspect,
    bool quadIsLive,
    RootIsolateToken? token, {
    bool forceFull = false,
  }) async {
    final clock = Stopwatch()..start();
    final stages = <String, int>{};
    void lap(String name) {
      stages[name] = clock.elapsedMilliseconds;
      clock.reset();
    }

    NativeCodec.prepareIsolate(token);
    final opened = await NativeCodec.open(
      rawPath,
      allowScale: !forceFull,
      policy: DecodePolicy.preview,
    );
    if (opened == null) throw const _NativeUnavailable();
    try {
      final photo = opened.preview;
      final src = photo.image;
      lap('decode');
      stages['srcMP'] = photo.megapixels.round();
      stages['decScale'] = photo.scale;
      stages['native'] = 2; // 2: decoded and cut by the phone
      NativeCodec.lastTiming.forEach((k, v) => stages[k] = v);

      final found = _findPage(
        src,
        flatIn: flatIn,
        autoDetect: autoDetect,
        isCard: isCard,
        expectedAspect: expectedAspect,
        quadIsLive: quadIsLive,
        stages: stages,
      );
      final flat = found.flat;
      final quad = flat == null
          ? PerspectiveCrop.full()
          : [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
      lap('detect');
      final usable =
          flat != null &&
          PerspectiveCrop.isUsable(quad) &&
          !PerspectiveCrop.isFull(quad);

      // The corners are found in the half-size copy: if the page is small in
      // it, they would be coarse, so look again in a full-size copy (rare).
      if (photo.scale > 1) {
        final pageLong = usable
            ? PhotoDecode.quadLongSide(flat, src.width, src.height)
            : math.max(src.width, src.height).toDouble();
        if (DecodePolicy.preview.needsFullSize(photo, pageLong)) {
          await NativeCodec.release(opened.id);
          final again = await _runNative(
            rawPath,
            originalOut,
            pageOut,
            flatIn,
            autoDetect,
            filter,
            isCard,
            expectedAspect,
            quadIsLive,
            token,
            forceFull: true,
          );
          again.stages['redoFull'] = 1;
          return again;
        }
      }

      // Sizes come from the FULL photo, as when Dart held all of it.
      final size = usable
          ? PerspectiveCrop.warpSize(
              flat,
              opened.uprightWidth,
              opened.uprightHeight,
            )
          : _wholePhotoSize(opened.uprightWidth, opened.uprightHeight);
      var cropped = await NativeCodec.warp(
        opened.id,
        usable ? flat : const [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0],
        size.width,
        size.height,
      );
      if (cropped == null) throw const _NativeUnavailable();
      if (isCard && expectedAspect != null && usable) {
        cropped = _fitCardShape(cropped, expectedAspect);
      }
      lap('warp');

      await _save(cropped, filter, originalOut, pageOut, true, stages, clock);
      return (
        quad: [
          for (final p in quad) ...[p.x, p.y],
        ],
        detected: found.detected,
        stages: stages,
      );
    } finally {
      await NativeCodec.release(opened.id);
    }
  }

  /// The size a photo with no page found is kept at: whole, at most
  /// [maxOriginalSide] px on the long side.
  static ({int width, int height}) _wholePhotoSize(int w, int h) {
    final long = math.max(w, h);
    if (long <= maxOriginalSide) return (width: w, height: h);
    final k = maxOriginalSide / long;
    return (width: (w * k).round(), height: (h * k).round());
  }

  static Future<({List<double> quad, bool detected, Map<String, int> stages})>
  _run(
    String rawPath,
    String originalOut,
    String pageOut,
    List<double>? flatIn,
    bool autoDetect,
    String filter,
    bool isCard,
    double? expectedAspect,
    bool quadIsLive,
    bool useNative,
    RootIsolateToken? token,
    DecodePolicy policy, {
    bool forceFull = false,
  }) async {
    final clock = Stopwatch()..start();
    final stages = <String, int>{};
    void lap(String name) {
      stages[name] = clock.elapsedMilliseconds;
      clock.reset();
    }

    // Photos of 7000 px and up are decoded at half size (see [PhotoDecode]);
    // [forceFull] is the redo for a page too small in the frame for that.
    final photo = await _decode(
      rawPath,
      allowScale: !forceFull,
      useNative: useNative,
      policy: policy,
      token: token,
    );
    if (photo == null) throw const FormatException('Unsupported image');
    final decoded = photo.image;
    lap('decode');
    // Not milliseconds: the size of the photo and how it was decoded, shown
    // beside the timings in the import summary.
    stages['srcMP'] = photo.megapixels.round();
    stages['decScale'] = photo.scale;
    stages['native'] = photo.orientationApplied ? 1 : 0;
    if (photo.orientationApplied) {
      // Where the native decode spent its time: waiting for its turn on the
      // phone's side, decoding, packing, and the round trip as Dart saw it.
      NativeCodec.lastTiming.forEach((k, v) => stages[k] = v);
    }
    // The phone's decoder hands over an upright picture already.
    final src = photo.orientationApplied
        ? decoded
        : img.bakeOrientation(decoded);
    lap('orient');

    final found = _findPage(
      src,
      flatIn: flatIn,
      autoDetect: autoDetect,
      isCard: isCard,
      expectedAspect: expectedAspect,
      quadIsLive: quadIsLive,
      stages: stages,
    );
    final flat = found.flat;
    final detected = found.detected;
    lap('detect');
    final quad = flat == null
        ? PerspectiveCrop.full()
        : [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];

    // A big photo decoded at half size: if the page is small in the frame the
    // half-size picture would cost the page its sharpness, so start again at
    // full size (rare; the common page fills most of the frame).
    if (photo.scale > 1) {
      final pageLong =
          (flat != null &&
              PerspectiveCrop.isUsable(quad) &&
              !PerspectiveCrop.isFull(quad))
          ? PhotoDecode.quadLongSide(flat, src.width, src.height)
          : math.max(src.width, src.height).toDouble();
      if (policy.needsFullSize(photo, pageLong)) {
        final again = await _run(
          rawPath,
          originalOut,
          pageOut,
          flatIn,
          autoDetect,
          filter,
          isCard,
          expectedAspect,
          quadIsLive,
          useNative,
          token,
          policy,
          forceFull: true,
        );
        again.stages['redoFull'] = 1;
        return again;
      }
    }

    img.Image cropped;
    var warped = false;
    if (flat != null &&
        PerspectiveCrop.isUsable(quad) &&
        !PerspectiveCrop.isFull(quad)) {
      cropped = PerspectiveCrop.warpImage(src, flat);
      warped = true;
    } else {
      cropped = src;
      final longSide = src.width > src.height ? src.width : src.height;
      if (longSide > maxOriginalSide) {
        cropped = src.width >= src.height
            ? img.copyResize(
                src,
                width: maxOriginalSide,
                interpolation: img.Interpolation.average,
              )
            : img.copyResize(
                src,
                height: maxOriginalSide,
                interpolation: img.Interpolation.average,
              );
      }
    }

    if (isCard && expectedAspect != null && warped) {
      cropped = _fitCardShape(cropped, expectedAspect);
    }
    lap('warp');

    await _save(
      cropped,
      filter,
      originalOut,
      pageOut,
      useNative,
      stages,
      clock,
    );
    return (
      quad: [
        for (final p in quad) ...[p.x, p.y],
      ],
      detected: detected,
      stages: stages,
    );
  }
}

/// The phone could not decode or cut the photo; the Dart way is used instead.
class _NativeUnavailable implements Exception {
  const _NativeUnavailable();
}
