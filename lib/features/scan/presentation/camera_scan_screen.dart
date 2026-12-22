import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/utils/app_settings.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_snack.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:camera/camera.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/auto_capture.dart';
import 'package:snappaper/core/imaging/detection/frame_luma.dart';
import 'package:snappaper/core/imaging/detection/live_detector.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/detection/quad_tracker.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/widgets/app_menu.dart';
import 'package:snappaper/features/crop/presentation/crop_screen.dart';
import 'package:snappaper/features/scan/presentation/widgets/outline_painter.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// One captured photo and its (background) processing state.
class _Shot {
  _Shot(this.raw);
  final String raw;
  bool processing = true;
  bool detected = false;
  Quad? quad;
  ProcessedPage? result;
  Future<void>? job;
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
  String? _error;

  /// True when [_error] is a turned-off permission the person can fix in Settings.
  bool _canOpenSettings = false;
  bool _initializing = true;
  FlashMode _flash = FlashMode.off;
  bool _capturing = false;
  bool _finishing = false;
  final List<_Shot> _shots = [];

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
    _initCamera();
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
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    _detector.dispose();
    final c = _controller;
    _controller = null;
    c?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final c = _controller;
    if (state == AppLifecycleState.inactive) {
      if (c != null) {
        _controller = null;
        c.dispose();
        if (mounted) setState(() {});
      }
    } else if (state == AppLifecycleState.resumed && _controller == null) {
      if (!_initializing && !_finishing) _initCamera();
    }
  }

  Future<void> _initCamera() async {
    setState(() {
      _initializing = true;
      _error = null;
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
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) {
        throw CameraException(
          'noCamera',
          'No camera was found on this device.',
        );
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
      await c.initialize();
      await c.lockCaptureOrientation(DeviceOrientation.portraitUp);
      try {
        await c.setFlashMode(_flash);
        await c.setFocusMode(FocusMode.auto);
      } catch (_) {}
      if (!mounted) {
        await c.dispose();
        return;
      }
      _controller = c;
      await c.startImageStream(_onFrame);
      if (mounted) setState(() => _initializing = false);
    } on CameraException catch (e) {
      if (mounted) {
        final problem = CameraProblem.from(e);
        setState(() {
          _initializing = false;
          _error = problem.message;
          _canOpenSettings = problem.canOpenSettings;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _initializing = false;
          _error = 'Could not open the camera: $e';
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
      _snack(
        next == CameraQuality.standard
            ? 'Switched to 1080p so the outline stays smooth. '
                  'Change it in the camera menu.'
            : 'Switched to HD (4K) so the outline stays smooth. '
                  'Change it in the camera menu.',
      );
      await _restartCamera();
    } finally {
      _steppingDown = false;
    }
  }

  Future<void> _restartCamera() async {
    final c = _controller;
    _controller = null;
    await c?.dispose();
    if (mounted) await _initCamera();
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
      final dims = FrameLuma.dims(image.width, image.height, _detectLongSide);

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
            target: _detectLongSide,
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
            if (!verified) _tuneDetectSize(tookMs);
            _onDetected(q == null ? null : _toDisplay(q, rotation), sharpness);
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
    final three = planes.length >= 3;
    return LiveModelRequest(
      modelPath: path,
      threads: PageModelRuntime.threads,
      rotation: rotation,
      u: three ? planes[1].bytes : null,
      v: three ? planes[2].bytes : null,
      uvRowStride: three ? planes[1].bytesPerRow : 0,
      uvPixelStride: three ? (planes[1].bytesPerPixel ?? 1) : 1,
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

  /// Long side (px) of the luma plane given to the live detector. Edges and
  /// corners found at 256 px were coarse; 640 px keeps a ~1 px error small.
  /// If a phone cannot keep up (see [_tuneDetectSize]) it steps down to 480,
  /// then 384, and stays there for the session.
  int _detectLongSide = 640;

  /// Smoothed round-trip time of one live detection, in milliseconds.
  double _detectMs = 0;

  int _detectSamples = 0;

  /// Round trip (ms) above which the live size steps down. Steady frames are
  /// mostly cheap verified frames (see [_verifyLive]), so a slow full detection is
  /// affordable; only step down on clearly slower phones.
  static const int _stepDownMs = 350;

  void _tuneDetectSize(int ms) {
    // The first frames include starting the worker isolate: not representative.
    if (++_detectSamples <= 4) return;
    _detectMs = _detectMs == 0 ? ms.toDouble() : _detectMs * 0.8 + ms * 0.2;
    if (_detectMs > _stepDownMs && _detectLongSide > 400) {
      _detectLongSide = _detectLongSide > 500 ? 480 : 384;
      _detectMs = 0; // judge the new size on its own timings
    }
  }

  /// Frame coordinates -> upright (portrait) preview coordinates.
  /// Re-orders vertices so index 0 is always the Top-Left corner of the upright page,
  /// preventing captured images from being rotated left.
  Quad _toDisplay(Quad q, int rotation) {
    ({double x, double y}) m(({double x, double y}) p) => switch (rotation) {
      90 => (x: 1 - p.y, y: p.x),
      180 => (x: 1 - p.x, y: 1 - p.y),
      270 => (x: p.y, y: 1 - p.x),
      _ => p,
    };
    final transformed = [for (final p in q) m(p)];
    return _canonicalizeQuad(transformed);
  }

  /// Re-indexes a 4-point polygon into clockwise order starting at the top-left
  /// corner (min x + y).
  static Quad _canonicalizeQuad(Quad q) {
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
    return [
      pts[start],
      pts[(start + 1) % 4],
      pts[(start + 2) % 4],
      pts[(start + 3) % 4],
    ];
  }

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
    HapticFeedback.selectionClick();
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
    var worst = 0.0;
    for (var i = 0; i < 4; i++) {
      final dx = target[i].x - cur[i].x, dy = target[i].y - cur[i].y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > worst) worst = d;
    }
    if (worst < 0.0004) {
      _shown.value = target; // arrived: stop repainting until it moves again
      return;
    }
    final k = 1 - math.exp(-dt / 0.07);
    _shown.value = [
      for (var i = 0; i < 4; i++)
        (
          x: cur[i].x + (target[i].x - cur[i].x) * k,
          y: cur[i].y + (target[i].y - cur[i].y) * k,
        ),
    ];
  }

  Quad _idGuideQuad() {
    const normW = 0.88;
    // Normalized guide box based on standard portrait camera preview aspect ratio (9:16)
    final normH = (normW / widget.guideAspect * 0.5625).clamp(0.20, 0.70);
    final left = (1.0 - normW) / 2;
    final right = left + normW;
    final top = (1.0 - normH) / 2;
    final bottom = top + normH;
    return [
      (x: left, y: top),
      (x: right, y: top),
      (x: right, y: bottom),
      (x: left, y: bottom),
    ];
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
      final candidateQuad = _live ?? (_isId ? _idGuideQuad() : null);
      // Only a quad the detector actually found on the preview is evidence for
      // the final detection; the ID guide frame is just a fallback.
      final quadIsLive = _live != null;
      await _stopStream();
      final file = await c.takePicture();
      HapticFeedback.mediumImpact();
      final shot = _Shot(file.path);
      _shots.add(shot);
      shot.job = _process(shot, quad: candidateQuad, quadIsLive: quadIsLive);
      _tracker.reset();
      _lastRaw = null; // never verify an outline from before the reset
      _verifiedRun = 0;
      _live = null;
      _stable = 0;
      if (_shots.length >= widget.pageLimit) {
        _capturing = false;
        await _finish();
        return;
      }
    } catch (e) {
      _snack('Could not take the photo: ${friendlyError(e)}');
    } finally {
      if (mounted) {
        setState(() => _capturing = false);
        unawaited(_startStream());
      }
    }
  }

  Future<void> _process(
    _Shot s, {
    Quad? quad,
    bool manual = false,
    bool quadIsLive = false,
  }) async {
    if (mounted) setState(() => s.processing = true);
    try {
      final tmp = await getTemporaryDirectory();
      final id = DateTime.now().microsecondsSinceEpoch;
      final orig = '${tmp.path}/scan_${id}_o.jpg';
      final page = '${tmp.path}/scan_${id}_p.jpg';
      final r = await ScanPipeline.process(
        rawPath: s.raw,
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
      s.quad = r.quad;
      s.detected = r.detected;
      s.result = ProcessedPage(
        original: orig,
        page: ImageFilters.isRenderable(_filter) ? page : orig,
        // Keep the full photo and the cut, so the crop can be redone later.
        source: s.raw,
        quad: r.quad,
      );
    } catch (e) {
      // Keep the raw photo rather than losing the shot.
      s.result = ProcessedPage(original: s.raw, page: s.raw);
      s.detected = false;
    } finally {
      if (mounted) setState(() => s.processing = false);
    }
    // ID cards are only two shots: if the card wasn't found, let the user
    // place the corners right away.
    if (_isId && !s.detected && mounted && !_finishing) {
      await _adjust(s, fromJob: true);
    }
  }

  /// Opens the crop editor on the raw photo and re-processes it. [fromJob] is
  /// true when called from inside the shot's own processing job (it must not
  /// wait for itself).
  Future<void> _adjust(_Shot s, {bool fromJob = false}) async {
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

  void _delete(_Shot s) {
    setState(() => _shots.remove(s));
  }

  Future<void> _finish() async {
    if (_shots.isEmpty || _finishing) return;
    setState(() => _finishing = true);
    await _stopStream();
    for (final s in List<_Shot>.of(_shots)) {
      await s.job;
    }
    final pages = [
      for (final s in _shots)
        if (s.result != null) s.result!,
    ];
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

  String get _hint {
    if (_isId && widget.sideLabels.isNotEmpty) {
      final i = _shots.length.clamp(0, widget.sideLabels.length - 1);
      final side = widget.sideLabels[i];
      if (_live == null) return '$side: place the card inside the frame';
      if (_autoOn && _lowConfidence) {
        return '$side: edges unclear, tap to capture';
      }
      if (_autoOn) {
        return _autoHolding
            ? '$side: hold steady…'
            : '$side: card detected, hold steady to auto-capture';
      }
      return '$side: card detected, tap to capture';
    }
    if (_detector.unavailable) {
      return 'Auto-detect is off: frame the page and tap the shutter';
    }
    if (_live == null) {
      return _misses >= 15
          ? 'No page edges found: try a plain, contrasting background'
          : 'Looking for the page…';
    }
    if (_autoOn && _lowConfidence) return 'Edges unclear: tap to capture';
    if (_autoOn) {
      return _autoHolding
          ? 'Hold steady…'
          : 'Page found: hold steady to auto-capture';
    }
    return 'Page found: tap to capture';
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _shots.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !mounted) return;
        final discard = await showAdaptiveDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog.adaptive(
            title: const Text('Discard captured pages?'),
            content: Text(
              _shots.length == 1
                  ? 'The page you captured will be lost.'
                  : 'The ${_shots.length} pages you captured will be lost.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Keep scanning'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Discard'),
              ),
            ],
          ),
        );
        if (discard == true) _exit(null);
      },
      child: Scaffold(backgroundColor: Colors.black, body: _body()),
    );
  }

  Widget _body() {
    if (_error != null) return _errorView();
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
              _topBar(),
              const SizedBox(height: 8),
              _statusChip(),
              const Spacer(),
              KeyedSubtree(key: _bottomBarKey, child: _bottomBar()),
            ],
          ),
        ),
        if (_finishing)
          Container(
            color: Colors.black54,
            alignment: Alignment.center,
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircularProgressIndicator(),
                SizedBox(height: 12),
                Text(
                  'Finishing your pages…',
                  style: TextStyle(color: Colors.white),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _statusChip() {
    final found = _live != null && _stable >= 3;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: found ? Colors.green.withValues(alpha: 0.85) : Colors.black54,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(_hint, style: const TextStyle(color: Colors.white)),
    );
  }

  /// "Auto" pill in the top bar: auto-capture on/off.
  Widget _autoSwitch() {
    final scheme = Theme.of(context).colorScheme;
    final on = _autoOn;
    return Semantics(
      button: true,
      toggled: on,
      label: 'Auto-capture',
      child: Tooltip(
        message: on ? 'Auto-capture on' : 'Auto-capture off',
        child: SizedBox(
          height: 48,
          child: Center(
            child: Material(
              color: on ? scheme.primary : Colors.black54,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: _toggleAuto,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        on ? Icons.motion_photos_auto : Icons.motion_photos_off,
                        size: 18,
                        color: on ? scheme.onPrimary : Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Auto',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: on ? scheme.onPrimary : Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _topBar() {
    final flashIcon = switch (_flash) {
      FlashMode.off => Icons.flash_off,
      FlashMode.auto => Icons.flash_auto,
      _ => Icons.flashlight_on,
    };
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            color: Colors.white,
            icon: const Icon(Icons.close),
            tooltip: 'Close',
            onPressed: () => Navigator.maybePop(context),
          ),
          const Spacer(),
          _autoSwitch(),
          IconButton(
            color: Colors.white,
            icon: Icon(flashIcon),
            tooltip: 'Flash',
            onPressed: _cycleFlash,
          ),
          AppMenuButton<String>(
            dark: true,
            iconColor: Colors.white,
            tooltip: 'Camera options',
            onSelected: (v) {
              switch (v) {
                case 'q_standard':
                  _setQuality(CameraQuality.standard);
                case 'q_hd':
                  _setQuality(CameraQuality.hd);
                case 'q_max':
                  _setQuality(CameraQuality.max);
                case 'gallery':
                  _exit(CameraScanExit.gallery);
              }
            },
            itemBuilder: (_) => [
              appMenuHeader<String>('Camera quality'),
              appMenuItem<String>(
                value: 'q_standard',
                icon: Icons.speed_outlined,
                label: 'Fast (1080p)',
                selected: _quality == CameraQuality.standard,
              ),
              appMenuItem<String>(
                value: 'q_hd',
                icon: Icons.hd_outlined,
                label: 'HD (4K)',
                selected: _quality == CameraQuality.hd,
              ),
              appMenuItem<String>(
                value: 'q_max',
                icon: Icons.high_quality_outlined,
                label: 'Maximum',
                subtitle: 'Sharpest, slower outline',
                selected: _quality == CameraQuality.max,
              ),
              if (widget.allowGallery) ...[
                appMenuDivider,
                appMenuItem<String>(
                  value: 'gallery',
                  icon: Icons.photo_library_outlined,
                  label: 'Import from gallery',
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _bottomBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Align(alignment: Alignment.centerLeft, child: _thumb()),
          ),
          _ShutterButton(
            progress: _autoProgress,
            capturing: _capturing,
            ringColor: Theme.of(context).colorScheme.primary,
            onTap: _capturing ? null : _capture,
          ),
          Expanded(
            child: Align(
              alignment: Alignment.centerRight,
              child: _shots.isEmpty
                  ? const SizedBox(width: 56)
                  : FilledButton.icon(
                      onPressed: _finishing ? null : _finish,
                      icon: const Icon(Icons.check),
                      label: const Text('Done'),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb() {
    if (_shots.isEmpty) return const SizedBox(width: 56, height: 56);
    final last = _shots.last;
    final path = last.result?.page ?? last.raw;
    final count = _shots.length;
    return Semantics(
      button: true,
      label: 'Review $count captured ${count == 1 ? 'page' : 'pages'}',
      excludeSemantics: true,
      child: GestureDetector(
        onTap: _showReview,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2),
                color: Colors.black,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: 160,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image, color: Colors.white54),
              ),
            ),
            if (last.processing)
              const Positioned.fill(
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ),
            Positioned(
              right: -6,
              top: -6,
              child: CircleAvatar(
                radius: 11,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  '${_shots.length}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showReview() async {
    (_Shot, int)? lastDeleted;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final maxH = MediaQuery.of(ctx).size.height * 0.72;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: 280,
                maxHeight: maxH < 320 ? 320 : maxH,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (lastDeleted != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                      child: Material(
                        color: Theme.of(ctx)
                            .colorScheme
                            .surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              const Expanded(child: Text('Page removed')),
                              TextButton(
                                onPressed: () {
                                  final (shot, idx) = lastDeleted!;
                                  setState(() {
                                    _shots.insert(
                                      idx.clamp(0, _shots.length),
                                      shot,
                                    );
                                  });
                                  setSheet(() => lastDeleted = null);
                                },
                                child: const Text('Undo'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: _shots.isEmpty
                        ? const Center(child: Text('No pages yet'))
                        : ListView.separated(
                            padding: const EdgeInsets.all(16),
                            scrollDirection: Axis.horizontal,
                            itemCount: _shots.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 12),
                            itemBuilder: (ctx, i) {
                              final s = _shots[i];
                              final path = s.result?.page ?? s.raw;
                              return SizedBox(
                                width: 196,
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(10),
                                        child: Stack(
                                          fit: StackFit.expand,
                                          children: [
                                            Image.file(
                                              File(path),
                                              fit: BoxFit.contain,
                                              cacheWidth: 600,
                                            ),
                                            if (s.processing)
                                              const Center(
                                                child:
                                                    CircularProgressIndicator(),
                                              ),
                                            if (!s.processing && !s.detected)
                                              Positioned(
                                                left: 6,
                                                top: 6,
                                                child: Chip(
                                                  visualDensity:
                                                      VisualDensity.compact,
                                                  label: const Text(
                                                    'Not cropped',
                                                  ),
                                                  avatar: const Icon(
                                                    Icons.crop,
                                                    size: 16,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text('Page ${i + 1}'),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        TextButton.icon(
                                          onPressed: s.processing
                                              ? null
                                              : () async {
                                                  Navigator.pop(ctx);
                                                  await _adjust(s);
                                                },
                                          icon: const Icon(Icons.crop),
                                          label: const Text('Crop'),
                                        ),
                                        IconButton(
                                          tooltip: 'Delete page ${i + 1}',
                                          onPressed: () {
                                            final idx = _shots.indexOf(s);
                                            _delete(s);
                                            setSheet(
                                              () => lastDeleted = (s, idx),
                                            );
                                          },
                                          icon: const Icon(
                                            Icons.delete_outline,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Sends the person to this app's page in Settings. Coming back resumes the
  /// app, and [didChangeAppLifecycleState] opens the camera again by itself.
  Future<void> _openSettings() async {
    final opened = await AppSettings.open();
    if (opened || !mounted) return;
    AppSnack.show(
      context,
      'Could not open Settings. Open it yourself and allow the camera for Snappaper.',
    );
  }

  Widget _errorView() {
    return Theme(
      data: AppTheme.dark(),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.no_photography_outlined,
                  color: Colors.white70,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
                const SizedBox(height: 20),
                if (_canOpenSettings) ...[
                  FilledButton(
                    onPressed: _openSettings,
                    child: const Text('Open Settings'),
                  ),
                  TextButton(
                    onPressed: _initCamera,
                    child: const Text('Try again'),
                  ),
                ] else
                  FilledButton(
                    onPressed: _initCamera,
                    child: const Text('Try again'),
                  ),
                if (widget.allowGallery)
                  TextButton(
                    onPressed: () => _exit(CameraScanExit.gallery),
                    child: const Text('Import from gallery'),
                  ),
                TextButton(
                  onPressed: () => _exit(null),
                  child: const Text('Close'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// The round shutter button. While auto-capture is holding a steady page, a
/// ring fills around it and the inner disc shrinks a little, so the person
/// sees the shot coming and can still tap at any time.
class _ShutterButton extends StatelessWidget {
  const _ShutterButton({
    required this.progress,
    required this.capturing,
    required this.ringColor,
    required this.onTap,
  });

  final ValueListenable<double> progress;
  final bool capturing;
  final Color ringColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Take photo',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 76,
          child: ValueListenableBuilder<double>(
            valueListenable: progress,
            builder: (context, p, _) => CustomPaint(
              painter: _ShutterRingPainter(progress: p, color: ringColor),
              child: Padding(
                padding: EdgeInsets.all(9 + 4 * p),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: capturing ? Colors.white54 : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShutterRingPainter extends CustomPainter {
  const _ShutterRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 1);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white,
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ShutterRingPainter old) =>
      old.progress != progress || old.color != color;
}
