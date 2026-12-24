import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Results shared between several detectors running on the SAME decoded photo
/// (the benchmark runs eleven of them on each photo; most start with the same
/// expensive steps: reading 12 MP as RGB bytes, the fused detector, the model's
/// first and zoomed pass, the 640 px live plane).
///
/// Off unless a caller wraps its work in [begin] / [end]: the normal scan
/// pipeline never keeps anything. Per isolate (statics), and keyed by the
/// photo object itself, so a result can never be used for another photo.
class PhotoMemo {
  PhotoMemo._();

  static img.Image? _photo;
  static Uint8List? _rgb;
  static final Map<String, Object?> _values = {};

  static void begin(img.Image photo) {
    _photo = photo;
    _rgb = null;
    _values.clear();
  }

  /// Drops everything (call in a `finally`).
  static void end() {
    _photo = null;
    _rgb = null;
    _values.clear();
  }

  /// [make]'s result, computed once per photo while [begin] is active for it.
  static T value<T>(img.Image photo, String key, T Function() make) {
    if (!identical(_photo, photo)) return make();
    if (_values.containsKey(key)) return _values[key] as T;
    final v = make();
    _values[key] = v;
    return v;
  }

  /// The photo's RGB bytes, read once while [begin] is active for it.
  static Uint8List rgb(img.Image photo, Uint8List Function() make) {
    if (!identical(_photo, photo)) return make();
    return _rgb ??= make();
  }
}
