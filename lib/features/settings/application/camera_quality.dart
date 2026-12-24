/// How sharp the camera runs. The `camera` plugin gives the preview, the live
/// frame stream and the photo one resolution, so this one choice sets all
/// three.
///
/// * [standard]: 1080p. Smallest frames, the safest live outline.
/// * [hd]: 4K (about 8 MP). A page filling the frame reaches the 2600 px the
///   app saves, at 4x the frame data of 1080p. The default.
/// * [max]: the camera's maximum (12 to 50 MP). Only helps small or distant
///   pages, at 6x to 24x the frame data of 1080p.
enum CameraQuality {
  standard,
  hd,
  max;

  /// The next slower level, or null when this is already the slowest.
  CameraQuality? get slower => switch (this) {
    CameraQuality.max => CameraQuality.hd,
    CameraQuality.hd => CameraQuality.standard,
    CameraQuality.standard => null,
  };

  /// The slower of two levels (used to apply a speed cap to a choice).
  static CameraQuality slowerOf(CameraQuality a, CameraQuality? b) =>
      b == null || a.index <= b.index ? a : b;

  /// Reads a stored name; null for anything unknown.
  static CameraQuality? parse(String? name) {
    for (final q in values) {
      if (q.name == name) return q;
    }
    return null;
  }

  /// The level to start with.
  ///
  /// [stored] is the new setting. [legacyHd] is the old on/off "HD quality"
  /// switch, which only ever meant 1080p (off) or the camera maximum (on); it
  /// is written only when the person touched the switch, so no value at all
  /// means they never chose and get the default.
  static CameraQuality initial({String? stored, bool? legacyHd}) {
    final now = parse(stored);
    if (now != null) return now;
    if (legacyHd == null) return CameraQuality.hd;
    return legacyHd ? CameraQuality.max : CameraQuality.standard;
  }
}
