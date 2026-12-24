/// Notices when the camera runs too slowly at its current resolution, so the
/// camera screen can drop to the next lower one (see `CameraQuality`).
///
/// Pure Dart, fed with timestamps, so it is unit tested without a phone.
///
/// Two signals, both ignored while the camera is warming up:
///  * Frame arrival rate: how often the camera plugin hands over a frame at all.
///    Big frames are expensive to copy out of the plugin before any throttle
///    can drop them, so a slow arrival rate is the honest sign of "too much
///    data". It must stay low for two windows in a row, so one hiccup (a
///    focus hunt, a dark room) does not trip it.
///  * Detection round trip: a full (not verified) detection that stays slow.
class CameraSpeedGuard {
  CameraSpeedGuard({
    this.warmUp = const Duration(milliseconds: 1500),
    this.window = const Duration(seconds: 2),
    this.minFps = 8,
    this.slowDetectMs = 300,
    this.detectSamples = 8,
  });

  /// Frames and detections in this time after a (re)start are ignored: the
  /// camera and the worker isolate are still starting.
  final Duration warmUp;

  /// Length of one arrival-rate window.
  final Duration window;

  /// Frames per second below which a window counts as slow.
  final double minFps;

  /// Smoothed full-detection time (ms) above which the phone is too slow.
  final int slowDetectMs;

  /// Full detections to see before their time is judged.
  final int detectSamples;

  DateTime? _start;
  DateTime? _windowStart;
  int _frames = 0;
  int _slowWindows = 0;
  int _samples = 0;
  double _detectMs = 0;
  bool _tripped = false;

  /// True once the camera has been too slow. Stays true until [reset].
  bool get tripped => _tripped;

  /// Forget everything: call when the camera (re)starts or the stream resumes.
  void reset() {
    _start = null;
    _windowStart = null;
    _frames = 0;
    _slowWindows = 0;
    _samples = 0;
    _detectMs = 0;
    _tripped = false;
  }

  /// A frame arrived from the camera (every frame, before any throttling).
  void frame(DateTime now) {
    if (_tripped) return;
    final start = _start ??= now;
    if (now.difference(start) < warmUp) return;
    final ws = _windowStart;
    if (ws == null) {
      _windowStart = now;
      _frames = 0;
      return;
    }
    _frames++;
    final elapsed = now.difference(ws);
    if (elapsed < window) return;
    final fps = _frames * 1000 / elapsed.inMilliseconds;
    _slowWindows = fps < minFps ? _slowWindows + 1 : 0;
    if (_slowWindows >= 2) _tripped = true;
    _windowStart = now;
    _frames = 0;
  }

  /// A detection finished after [ms]. Verified frames (the previous outline
  /// re-checked) are cheap by design and say nothing about the phone.
  void detection(int ms, {required bool verified}) {
    if (_tripped || verified || _start == null) return;
    // The first detections include starting the worker isolate.
    if (++_samples <= 4) return;
    _detectMs = _detectMs == 0 ? ms.toDouble() : _detectMs * 0.8 + ms * 0.2;
    if (_samples - 4 >= detectSamples && _detectMs > slowDetectMs) {
      _tripped = true;
    }
  }
}
