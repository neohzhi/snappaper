import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/core/utils/app_settings.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/l10n/app_localizations.dart';

import 'dart:async';

import 'package:camera/camera.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/auto_capture.dart';
import 'package:snappaper/core/imaging/detection/frame_luma.dart';
import 'package:snappaper/core/imaging/detection/live_detector.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/detection/quad_tracker.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/features/crop/presentation/crop_screen.dart';
import 'package:snappaper/features/scan/presentation/widgets/outline_painter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/features/scan/domain/camera_hint.dart';
import 'package:snappaper/features/scan/domain/detection_size_tuner.dart';
import 'package:snappaper/features/scan/domain/live_quad.dart';
import 'package:snappaper/features/scan/presentation/widgets/camera_controls.dart';
import 'package:snappaper/features/scan/presentation/widgets/camera_error_view.dart';
import 'package:snappaper/features/scan/presentation/widgets/shot_review_sheet.dart';
import 'package:snappaper/features/scan/data/camera_problem.dart';
import 'package:snappaper/features/scan/data/camera_speed_guard.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';
import 'package:path_provider/path_provider.dart';

/// What the camera is used for.
enum ScanMode { document, idCard }

/// Other ways out of the camera screen (the caller handles them).
enum CameraScanExit { gallery }

/// Live camera with a page outline.
///
/// While the camera is open, preview frames are analysed (in the background)
/// and the page found is drawn over the picture. Every shot is cropped to that
/// page, flattened and given the "magic colour" filter automatically, in the
/// background, so you can keep shooting. Tap a thumbnail to review or re-crop.
///
/// Pops with a `List<ProcessedPage>`, a [CameraScanExit], or null (cancelled).
class CameraScanScreen extends ConsumerStatefulWidget {
  const CameraScanScreen({
    super.key,
    this.mode = ScanMode.document,
    this.pageLimit = 100,
    this.sideLabels = const [],
    this.guideAspect = 1.586,
    this.allowGallery = true,
  });

  final ScanMode mode;

  /// Finishes automatically after this many shots (2 for an ID card).
  final int pageLimit;

  /// ID cards: titles for each shot, e.g. ['Front', 'Back'].
  final List<String> sideLabels;

  /// ID cards: width / height of the card frame (credit card = 1.586).
  final double guideAspect;
  final bool allowGallery;

  @override
  ConsumerState<CameraScanScreen> createState() => _CameraScanScreenState();
}

class _CameraScanScreenState extends ConsumerState<CameraScanScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  /// Preview/stream/photo share one resolution in the `camera` plugin. The
  /// default is HD (4K): a page filling the frame already reaches the 2600 px
  /// the app saves, with a quarter of the frame data of the camera maximum.
  /// 1080p and the maximum are one tap away in the camera menu, and a phone
  /// that cannot keep up is stepped down by [_guard] (see [_stepDownQuality]).
  CameraQuality get _quality =>
      ref.read(cameraSettingsProvider).effectiveQuality;

  ResolutionPreset get _preset => switch (_quality) {
    CameraQuality.standard => ResolutionPreset.veryHigh,
    CameraQuality.hd => ResolutionPreset.ultraHigh,
    CameraQuality.max => ResolutionPreset.max,
  };

  /// Watches frame arrival and detection time at HD or maximum and says when
  /// the phone cannot keep up (see [CameraSpeedGuard]).
  final CameraSpeedGuard _guard = CameraSpeedGuard();
  bool _steppingDown = false;

  /// False at 1080p (nothing slower to step down to) and when the person
  /// turned "Auto-adjust quality" off in Settings.
  bool _watchSpeed = false;

  CameraController? _controller;
  CameraProblem? _cameraProblem;
  Object? _openError;
  bool _noCamera = false;

  /// True when [_cameraProblem] is a turned-off permission the person can fix in Settings.
  bool _canOpenSettings = false;
  bool _initializing = true;
  FlashMode _flash = FlashMode.off;
  bool _capturing = false;
  bool _finishing = false;
  late final CapturedShots _shots = CapturedShots(_processShot);

  // Live detection state (all in portrait-preview coordinates, 0..1).
  /// The tracked outline (smoothed, held through short detection gaps).
  Quad? _live;

  /// What is drawn: glides towards [_live] every frame, so the outline moves
  /// smoothly between detections instead of stepping at detection rate.
  final ValueNotifier<Quad?> _shown = ValueNotifier<Quad?>(null);
  // ID cards get slightly lower "unsure" limits than pages (0.45 / 0.55): a card
  // with an invisible side scores low even when its outline is right.
  late final QuadTracker _tracker = QuadTracker(
    unsureBelow: _isId ? 0.40 : 0.45,
    unsureRecoverAt: _isId ? 0.50 : 0.55,
  );
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  bool _detectBusy = false;
  bool _lifecycleActive = true;
  int _initToken = 0;
  DateTime _lastDetect = DateTime.fromMillisecondsSinceEpoch(0);
  int _misses = 0;
  int _stable = 0;
  final LiveDocumentDetector _detector = LiveDocumentDetector();

  /// True while the outline on screen is one the detector is unsure about
  /// (low contrast, or part of it follows printed content): auto-capture waits
  /// and the hint tells the user to tap the shutter.
  bool _lowConfidence = false;
  bool _noticedUnavailable = false;

  // Auto-capture: fires the shutter once the page has been held steady.
  // The default comes from Settings; the "Auto" pill changes it for good.
  late bool _autoOn = ref.read(cameraSettingsProvider).autoCapture;
  late final AutoCapture _auto = AutoCapture(
    // An ID card fills much less of the frame than a page.
    minArea: _isId ? 0.06 : 0.20,
    minConfidence: _isId ? 0.40 : 0.45,
  );

  /// 0..1 of the hold completed: drives the ring around the shutter without
  /// rebuilding the screen on every frame.
  final ValueNotifier<double> _autoProgress = ValueNotifier<double>(0);
  bool _autoHolding = false;
  ModalRoute<dynamic>? _route;

  bool get _isId => widget.mode == ScanMode.idCard;
  String get _filter => _isId ? ImageFilters.original : ImageFilters.auto;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _ticker.start();
    // The thumbnail, the Done button and the back guard follow the shots.
    _shots.addListener(_onShotsChanged);
    _initCamera();
  }

  void _onShotsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    _shown.dispose();
    _autoProgress.dispose();
    _shots.dispose();
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _detector.dispose();
    final c = _controller;
    _controller = null;
    c?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _lifecycleActive = false;
      _initToken++; // invalidate any in-flight _initCamera()
      final c = _controller;
      if (c != null) {
        _controller = null;
        unawaited(c.dispose());
        if (mounted) setState(() {});
      }
    } else if (state == AppLifecycleState.resumed) {
      _lifecycleActive = true;
      if (_controller == null && !_initializing && !_finishing) {
        _initCamera();
      }
    }
  }

  Future<void> _initCamera() async {
    final token = ++_initToken;
    setState(() {
      _initializing = true;
      _cameraProblem = null;
      _openError = null;
      _noCamera = false;
      _canOpenSettings = false;
      _tracker.reset();
      _lastRaw = null; // never verify an outline from before the reset
      _verifiedRun = 0;
      _live = null;
      _stable = 0;
      _auto.reset();
      _autoProgress.value = 0;
      _autoHolding = false;
      _guard.reset();
      _watchSpeed =
          ref.read(cameraSettingsProvider).autoQuality &&
          _quality.slower != null;
    });
    CameraController? created;
    try {
      final cameras = await availableCameras();
      if (!mounted || !_lifecycleActive || token != _initToken) return;
      if (cameras.isEmpty) {
        if (mounted && token == _initToken) {
          setState(() {
            _initializing = false;
            _noCamera = true;
          });
        }
        return;
      }
      final back = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final c = CameraController(
        back,
        _preset,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );
      created = c;
      await c.initialize();
      if (!mounted || !_lifecycleActive || token != _initToken) {
        await c.dispose();
        created = null;
        return;
      }
      await c.lockCaptureOrientation(DeviceOrientation.portraitUp);
      try {
        await c.setFlashMode(_flash);
        await c.setFocusMode(FocusMode.auto);
      } catch (_) {}
      if (!mounted || !_lifecycleActive || token != _initToken) {
        await c.dispose();
        created = null;
        return;
      }
      final previous = _controller;
      _controller = c;
      created = null;
      if (previous != null) unawaited(previous.dispose());
      await c.startImageStream(_onFrame);
      if (mounted && token == _initToken) setState(() => _initializing = false);
    } on CameraException catch (e) {
      if (created != null) await created.dispose();
      if (mounted && token == _initToken) {
        final problem = CameraProblem.from(e);
        setState(() {
          _initializing = false;
          _cameraProblem = problem;
          _canOpenSettings = problem.canOpenSettings;
        });
      }
    } catch (e) {
      if (created != null) await created.dispose();
      if (mounted && token == _initToken) {
        setState(() {
          _initializing = false;
          _openError = e;
        });
      }
    }
  }

  Future<void> _stopStream() async {
    final c = _controller;
    if (c != null && c.value.isInitialized && c.value.isStreamingImages) {
      try {
        await c.stopImageStream();
      } catch (_) {}
    }
  }

  Future<void> _startStream() async {
    final c = _controller;
    if (c != null &&
        c.value.isInitialized &&
        !c.value.isStreamingImages &&
        mounted) {
      // A stream that was paused (crop editor, capture) must not resume with
      // an outline that is seconds old.
      _tracker.reset();
      _lastRaw = null; // never verify an outline from before the reset
      _verifiedRun = 0;
      _live = null;
      _stable = 0;
      _guard.reset(); // the first frames after a pause are never representative
      try {
        await c.startImageStream(_onFrame);
      } catch (_) {}
    }
  }

  Future<void> _cycleFlash() async {
    final c = _controller;
    if (c == null) return;
    final next = switch (_flash) {
      FlashMode.off => FlashMode.auto,
      FlashMode.auto => FlashMode.torch,
      _ => FlashMode.off,
    };
    try {
      await c.setFlashMode(next);
      if (mounted) setState(() => _flash = next);
    } catch (_) {}
  }

  /// The person picked a quality in the camera menu.
  Future<void> _setQuality(CameraQuality q) async {
    if (_capturing || _finishing || _steppingDown || _initializing) return;
    final before = _quality;
    ref.read(cameraSettingsProvider.notifier).setQuality(q);
    if (_quality == before) return; // same resolution: keep the camera running
    await _restartCamera();
  }

  /// The phone could not keep up at the current quality: run one level lower,
  /// remember it (see [CameraSettings.speedCap]) and say so.
  Future<void> _stepDownQuality() async {
    final next = _quality.slower;
    if (next == null || _steppingDown || _capturing || _finishing) return;
    _steppingDown = true;
    try {
      ref.read(cameraSettingsProvider.notifier).capQuality(next);
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        _snack(
          next == CameraQuality.standard
              ? l10n.cameraSteppedDown1080
              : l10n.cameraSteppedDown4k,
        );
      }
      await _restartCamera();
    } finally {
      _steppingDown = false;
    }
  }

  Future<void> _restartCamera() async {
    _initToken++;
    final c = _controller;
    _controller = null;
    await c?.dispose();
    if (mounted && _lifecycleActive) await _initCamera();
  }

  Future<void> _tapToFocus(TapUpDetails d, Size box) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final p = Offset(
      d.localPosition.dx / box.width,
      d.localPosition.dy / box.height,
    );
    try {
      await c.setFocusPoint(p);
      await c.setExposurePoint(p);
    } catch (_) {}
  }

  void _onFrame(CameraImage image) {
    // Every frame the camera hands over counts, also those dropped below.
    if (_watchSpeed && !_capturing && !_finishing) {
      _guard.frame(DateTime.now());
      if (_guard.tripped && !_steppingDown) {
        unawaited(_stepDownQuality());
        return;
      }
    }
    if (_detectBusy || _capturing || _finishing) return;
    final now = DateTime.now();
    // Throttle: at most one detection every 60 ms (about 15 per second).
    if (now.difference(_lastDetect).inMilliseconds < 60) return;
    _lastDetect = now;
    _detectBusy = true;

    try {
      if (image.planes.isEmpty || image.width < 8 || image.height < 8) {
        _detectBusy = false;
        return;
      }
      final sensor = _controller?.description.sensorOrientation ?? 90;
      // Frames normally arrive in sensor orientation (landscape) while the
      // screen is portrait; some devices already deliver upright frames.
      final rotation = image.width > image.height ? sensor : 0;
      final plane = image.planes.first;
      // The detection plane (averaged 640 px thumbnail) and the sharpness plane
      // (256 px) are built in the worker isolate (see FrameLuma): the UI
      // isolate only copies the raw Y plane.
      final dims = FrameLuma.dims(image.width, image.height, _size.longSide);

      // The work happens in a dedicated worker isolate (see
      // LiveDocumentDetector): nothing from this State is captured.
      final startedAt = DateTime.now();
      // While the phone is held steady the page does not move: re-checking the
      // previous outline on the new frame is ~30x cheaper than finding it again
      // (see LiveStep), so frames come faster and the tracker/auto-capture see
      // more of them. Every few frames a full detection re-fits the outline.
      final previous =
          (_verifyLive &&
              _verifiedRun < _maxVerifiedRun &&
              _lastRaw != null &&
              _lastRawW == dims.width &&
              _lastRawH == dims.height)
          ? _lastRaw
          : null;
      _detector
          .detectFrame(
            plane.bytes,
            image.width,
            image.height,
            plane.bytesPerRow,
            plane.bytesPerPixel ?? 1,
            target: _size.longSide,
            isCard: _isId,
            expectedAspect: _isId ? widget.guideAspect : null,
            previous: previous,
            model: _liveModelRequest(image, rotation),
          )
          .then((q) {
            if (!mounted) return;
            final sharpness = _detector.lastSharpness ?? _lastSharpness;
            _lastSharpness = sharpness;
            final verified = _detector.lastVerified;
            _verifiedRun = verified ? _verifiedRun + 1 : 0;
            _lastRaw = q == null
                ? null
                : [
                    for (final p in q) ...[p.x, p.y],
                  ];
            _lastRawW = dims.width;
            _lastRawH = dims.height;
            // A verified frame is cheap by design: it says nothing about how fast the
            // phone runs the full detection, so it must not steer the size choice.
            final tookMs = DateTime.now().difference(startedAt).inMilliseconds;
            if (_watchSpeed) _guard.detection(tookMs, verified: verified);
            if (!verified) _size.add(tookMs);
            _onDetected(
              q == null ? null : toDisplayQuad(q, rotation),
              sharpness,
            );
          })
          .catchError((Object _) {
            if (mounted) _onDetected(null, _lastSharpness);
          })
          .whenComplete(() {
            _detectBusy = false;
          });
    } catch (e) {
      // Never leave the busy flag set: that would silently stop detection.
      _detectBusy = false;
      debugPrint('[CameraScan] frame skipped: $e');
    }
  }

  /// What the live worker needs to run the page model on [image] (documents
  /// only, when the model file exists and the developer option is on), else
  /// null: the classical live detector alone. Android frames are YUV 4:2:0 (U
  /// and V are the 2nd and 3rd planes); a BGRA frame carries its colours in the
  /// first plane; anything else gives the model a grey picture.
  LiveModelRequest? _liveModelRequest(CameraImage image, int rotation) {
    final path = PageModelRuntime.modelPath;
    if (_isId || !PageModelRuntime.liveEnabled || path == null) return null;
    final planes = image.planes;
    if (planes.length >= 3) {
      return LiveModelRequest(
        modelPath: path,
        threads: PageModelRuntime.threads,
        rotation: rotation,
        u: planes[1].bytes,
        v: planes[2].bytes,
        uvRowStride: planes[1].bytesPerRow,
        uvPixelStride: planes[1].bytesPerPixel ?? 1,
      );
    }
    if (planes.length == 2) {
      // iOS kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange (NV12): plane 1
      // holds interleaved CbCr bytes, passed via `u` with `v == null`.
      return LiveModelRequest(
        modelPath: path,
        threads: PageModelRuntime.threads,
        rotation: rotation,
        u: planes[1].bytes,
        v: null,
        uvRowStride: planes[1].bytesPerRow,
        uvPixelStride: 2,
      );
    }
    return LiveModelRequest(
      modelPath: path,
      threads: PageModelRuntime.threads,
      rotation: rotation,
      u: null,
      v: null,
      uvRowStride: 0,
      uvPixelStride: 1,
    );
  }

  /// Sharpness of the last analysed frame (used if a frame yields none).
  double _lastSharpness = 100.0;

  /// Re-check the previous outline instead of detecting again (see [_onFrame]).
  static const bool _verifyLive = true;

  /// Consecutive verified frames allowed before a full detection is forced.
  static const int _maxVerifiedRun = 3;

  List<double>? _lastRaw; // last raw outline (detector plane coordinates)
  int _lastRawW = 0, _lastRawH = 0;
  int _verifiedRun = 0;

  /// Picks the size of the frame handed to the live detector.
  final DetectionSizeTuner _size = DetectionSizeTuner();

  void _onDetected(Quad? q, double sharpness) {
    final hadLive = _live != null;
    final oldStable = _stable;
    final wasLowConfidence = _lowConfidence;

    // All the smoothing, outlier rejection and hold-through-gaps lives in the
    // tracker; this method only mirrors its result into the screen state.
    _tracker.update(
      q,
      DateTime.now(),
      sharpness: sharpness,
      confidence: _detector.lastConfidence ?? 1.0,
    );
    _live = _tracker.quad;
    _stable = _tracker.stable;
    _misses = q == null ? _misses + 1 : 0;
    _lowConfidence = _tracker.quad != null && _tracker.unsure;
    final wasHolding = _autoHolding;
    _runAutoCapture();

    final newlyUnavailable = _detector.unavailable && !_noticedUnavailable;
    if (newlyUnavailable) _noticedUnavailable = true;

    // The outline itself is drawn through [_shown] and needs no rebuild. Only
    // rebuild when something the widgets read changes: found/lost, the locked
    // state, or the "no edges found" hint after ~3 s without a page.
    final changed =
        hadLive != (_live != null) ||
        oldStable != _stable ||
        wasHolding != _autoHolding ||
        wasLowConfidence != _lowConfidence ||
        _misses == 15 ||
        newlyUnavailable;
    if (changed && mounted) setState(() {});
  }

  /// Feeds the tracked outline to [_auto] and takes the picture when it says
  /// the page has been held steady long enough.
  void _runAutoCapture() {
    // Not while something is on top of the camera (review sheet, dialog, crop
    // editor), while a shot is being taken, or when the user switched it off.
    final covered = _route != null && !_route!.isCurrent;
    if (!_autoOn ||
        _capturing ||
        _finishing ||
        covered ||
        _controller == null) {
      if (_autoProgress.value != 0) _autoProgress.value = 0;
      _autoHolding = false;
      return;
    }
    final fire = _auto.update(
      quad: _tracker.quad,
      holding: _tracker.holding,
      stable: _tracker.stable,
      now: DateTime.now(),
      // The tracker's smoothed, hysteresis-protected view, so the countdown and
      // the "edges unclear" hint cannot disagree or flicker frame to frame.
      confidence: _tracker.unsure ? 0.0 : _tracker.confidence,
    );
    _autoProgress.value = _auto.progress;
    _autoHolding = _auto.progress > 0;
    if (fire) {
      HapticFeedback.selectionClick();
      unawaited(_capture());
    }
  }

  Future<void> _toggleAuto() async {
    final on = !_autoOn;
    unawaited(HapticFeedback.selectionClick());
    setState(() {
      _autoOn = on;
      _auto.reset();
      _autoProgress.value = 0;
      _autoHolding = false;
    });
    ref.read(cameraSettingsProvider.notifier).setAutoCapture(on);
  }

  /// Glides the drawn outline towards the tracked one (about 70 ms time
  /// constant: smooth, but never visibly behind the phone).
  void _onTick(Duration elapsed) {
    final dt = ((elapsed - _lastTick).inMicroseconds / 1e6).clamp(0.0, 0.1);
    _lastTick = elapsed;
    final target = _live;
    final cur = _shown.value;
    if (target == null) {
      if (cur != null) _shown.value = null;
      return;
    }
    if (cur == null) {
      _shown.value = target;
      return;
    }
    if (identical(cur, target)) return;
    _shown.value = glideQuad(cur, target, dt);
  }

  Future<void> _capture() async {
    final c = _controller;
    if (c == null || !c.value.isInitialized || _capturing || _finishing) return;
    // Every shot, tapped or automatic, disarms auto-capture until the page
    // leaves or changes, so one page is never captured twice.
    _auto.captured(DateTime.now(), quad: _tracker.quad);
    _autoProgress.value = 0;
    _autoHolding = false;
    setState(() => _capturing = true);
    try {
      final candidateQuad =
          _live ??
          (_isId
              ? idGuideQuad(
                  widget.guideAspect,
                  previewAspect: 1 / c.value.aspectRatio,
                )
              : null);
      // Only a quad the detector actually found on the preview is evidence for
      // the final detection; the ID guide frame is just a fallback.
      final quadIsLive = _live != null;
      await _stopStream();
      final file = await c.takePicture();
      unawaited(HapticFeedback.mediumImpact());
      final shot = _shots.add(file.path);
      shot.job = _process(shot, quad: candidateQuad, quadIsLive: quadIsLive);
      _tracker.reset();
      _lastRaw = null; // never verify an outline from before the reset
      _verifiedRun = 0;
      _live = null;
      _stable = 0;
      if (_shots.length >= widget.pageLimit) {
        if (_isId) {
          // Let the final ID side finish detection so manual crop can run if
          // the card was not found automatically.
          await shot.job;
        }
        _capturing = false;
        if (mounted) await _finish();
        return;
      }
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        _snack(l10n.cameraCaptureFailed(friendlyErrorFor(e, l10n: l10n)));
      }
    } finally {
      if (mounted) {
        setState(() => _capturing = false);
        if (!_finishing && _lifecycleActive) unawaited(_startStream());
      }
    }
  }

  /// Crops, flattens and filters one photo.
  Future<ShotResult> _processShot(
    String raw, {
    Quad? quad,
    required bool manual,
    required bool quadIsLive,
  }) async {
    final tmp = await getTemporaryDirectory();
    final id = DateTime.now().microsecondsSinceEpoch;
    final orig = '${tmp.path}/scan_${id}_o.jpg';
    final page = '${tmp.path}/scan_${id}_p.jpg';
    final r = await ScanPipeline.process(
      rawPath: raw,
      originalOut: orig,
      pageOut: page,
      quad: quad,
      quadIsLive: quadIsLive && !manual,
      // A frame the user placed by hand must not be replaced by detection.
      autoDetect: !manual,
      filter: _filter,
      isCard: _isId,
      expectedAspect: _isId ? widget.guideAspect : null,
    );
    return (
      page: ProcessedPage(
        original: orig,
        page: ImageFilters.isRenderable(_filter) ? page : orig,
        // Keep the full photo and the cut, so the crop can be redone later.
        source: raw,
        quad: r.quad,
      ),
      quad: r.quad,
      detected: r.detected,
    );
  }

  Future<void> _process(
    Shot s, {
    Quad? quad,
    bool manual = false,
    bool quadIsLive = false,
  }) async {
    await _shots.process(s, quad: quad, manual: manual, quadIsLive: quadIsLive);
    // ID cards are only two shots: if the card wasn't found, let the user
    // place the corners right away.
    if (_isId && !s.detected && mounted && !_finishing) {
      await _adjust(s, fromJob: true);
    }
  }

  /// Opens the crop editor on the raw photo and re-processes it. [fromJob] is
  /// true when called from inside the shot's own processing job (it must not
  /// wait for itself).
  Future<void> _adjust(Shot s, {bool fromJob = false}) async {
    await _stopStream();
    if (!mounted) return;
    final q = await Navigator.of(context).push<Quad>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CropScreen(
          imagePath: s.raw,
          initialQuad: s.quad,
          isCard: _isId,
          expectedAspect: _isId ? widget.guideAspect : null,
        ),
      ),
    );
    if (q != null && mounted) {
      if (fromJob) {
        await _process(s, quad: q, manual: true);
      } else {
        await s.job; // let a running job finish first
        final job = _process(s, quad: q, manual: true);
        s.job = job;
        await job;
      }
    }
    unawaited(_startStream());
  }

  Future<void> _finish() async {
    if (_shots.isEmpty || _finishing) return;
    setState(() => _finishing = true);
    await _stopStream();
    final pages = await _shots.finish();
    if (mounted) Navigator.of(context).pop(pages);
  }

  /// Lets notices float above the shutter row.
  final GlobalKey _bottomBarKey = GlobalKey();

  void _snack(String m) {
    if (!mounted) return;
    AppSnack.show(context, m, above: [_bottomBarKey]);
  }

  void _exit(Object? result) {
    if (!mounted) return;
    Navigator.of(context).pop(result);
  }

  String _hint(AppLocalizations l10n) => cameraHint(
    isId: _isId,
    sideLabels: widget.sideLabels,
    shotCount: _shots.length,
    found: _live != null,
    autoOn: _autoOn,
    lowConfidence: _lowConfidence,
    autoHolding: _autoHolding,
    detectorUnavailable: _detector.unavailable,
    misses: _misses,
    l10n: l10n,
  );

  Future<bool> _confirmDiscard() async {
    if (_shots.isEmpty) return true;
    final l10n = AppLocalizations.of(context);
    final discard = await showAdaptiveDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog.adaptive(
        title: Text(l10n.cameraDiscardTitle),
        content: Text(l10n.cameraDiscardMessage(_shots.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cameraKeepScanning),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.commonDiscard),
          ),
        ],
      ),
    );
    return discard == true;
  }

  Future<void> _switchToGallery() async {
    if (_capturing || _finishing) return;
    if (await _confirmDiscard() && mounted) _exit(CameraScanExit.gallery);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _shots.isEmpty && !_capturing && !_finishing,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !mounted || _capturing || _finishing) return;
        if (await _confirmDiscard() && mounted) _exit(null);
      },
      child: Scaffold(backgroundColor: Colors.black, body: _body()),
    );
  }

  Widget _body() {
    final l10n = AppLocalizations.of(context);
    final String? error = _noCamera
        ? l10n.cameraNoCameraFound
        : _cameraProblem != null
        ? _cameraProblem!.localizedMessage(l10n)
        : _openError != null
        ? l10n.cameraProblemOpenFailed(
            friendlyErrorFor(_openError!, l10n: l10n),
          )
        : null;
    if (error != null) {
      return CameraErrorView(
        message: error,
        canOpenSettings: _canOpenSettings,
        allowGallery: widget.allowGallery,
        onOpenSettings: _openSettings,
        onRetry: _initCamera,
        onGallery: _switchToGallery,
        onClose: () => _exit(null),
      );
    }
    final c = _controller;
    if (_initializing || c == null || !c.value.isInitialized) {
      return const Center(child: CircularProgressIndicator());
    }
    final scheme = Theme.of(context).colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: AspectRatio(
            aspectRatio: 1 / c.value.aspectRatio,
            child: LayoutBuilder(
              builder: (context, box) {
                final size = Size(box.maxWidth, box.maxHeight);
                return GestureDetector(
                  onTapUp: (d) => _tapToFocus(d, size),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      CameraPreview(c),
                      CustomPaint(
                        painter: OutlinePainter(
                          live: _shown,
                          stable: _stable >= 2,
                          unsure: _lowConfidence,
                          color: scheme.primary,
                          idGuide: _isId,
                          guideAspect: widget.guideAspect,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
        SafeArea(
          child: Column(
            children: [
              CameraTopBar(
                autoOn: _autoOn,
                flash: _flash,
                quality: _quality,
                allowGallery: widget.allowGallery,
                onClose: () => Navigator.maybePop(context),
                onToggleAuto: _toggleAuto,
                onFlash: _cycleFlash,
                onQuality: _setQuality,
                onGallery: _switchToGallery,
              ),
              const SizedBox(height: 8),
              CameraStatusChip(
                text: _hint(l10n),
                found: _live != null && _stable >= 3,
              ),
              const Spacer(),
              KeyedSubtree(
                key: _bottomBarKey,
                child: CameraBottomBar(
                  shots: _shots.items,
                  autoProgress: _autoProgress,
                  capturing: _capturing,
                  finishing: _finishing,
                  onReview: _showReview,
                  onCapture: _capture,
                  onDone: _finish,
                ),
              ),
            ],
          ),
        ),
        if (_finishing) const FinishingOverlay(),
      ],
    );
  }

  Future<void> _showReview() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => ShotReviewSheet(
      shots: _shots,
      onCrop: (shot) {
        Navigator.pop(ctx);
        _adjust(shot);
      },
    ),
  );

  /// Sends the person to this app's page in Settings. Coming back resumes the
  /// app, and [didChangeAppLifecycleState] opens the camera again by itself.
  Future<void> _openSettings() async {
    final opened = await AppSettings.open();
    if (opened || !mounted) return;
    AppSnack.show(
      context,
      AppLocalizations.of(context).cameraOpenSettingsFailed(kAppName),
    );
  }
}
