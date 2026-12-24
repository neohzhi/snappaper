/// The long side (px) of the frame given to the live detector. Edges and
/// corners found at 256 px were coarse; 640 px keeps a ~1 px error small. A
/// phone that cannot keep up steps down to 480, then 384, and stays there for
/// the session.
class DetectionSizeTuner {
  /// Round trip (ms) above which the size steps down. Steady frames are mostly
  /// cheap verified frames, so a slow full detection is affordable; only step
  /// down on clearly slower phones.
  static const int stepDownMs = 350;

  int get longSide => _longSide;
  int _longSide = 640;

  /// Smoothed round-trip time of one live detection, in milliseconds.
  double _average = 0;
  int _samples = 0;

  /// Records how long one full detection took.
  void add(int ms) {
    // The first frames include starting the worker isolate: not representative.
    if (++_samples <= 4) return;
    _average = _average == 0 ? ms.toDouble() : _average * 0.8 + ms * 0.2;
    if (_average > stepDownMs && _longSide > 400) {
      _longSide = _longSide > 500 ? 480 : 384;
      _average = 0; // judge the new size on its own timings
    }
  }
}
