import 'dart:async';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/photo_decode.dart';

/// A photo the phone keeps decoded in full while Dart looks for the page in
/// [preview] (see [NativeCodec.open]). Give it back with [NativeCodec.release].
class NativePhoto {
  const NativePhoto({
    required this.id,
    required this.preview,
    required this.uprightWidth,
    required this.uprightHeight,
  });

  final int id;

  /// A (usually half-size) upright copy to find the page in.
  final DecodedPhoto preview;

  /// The size of the full photo as it looks upright.
  final int uprightWidth, uprightHeight;
}

/// Photo decode and JPEG encode done by the phone itself (Android:
/// `BitmapFactory` and `Bitmap.compress`, see `PhotoCodec.kt`) instead of the
/// pure-Dart `image` package, which is several times slower on a 12 MP photo.
///
/// Both calls return null / false whenever the native side cannot do the job
/// (another platform, an unreadable file, no memory): the caller then uses the
/// Dart codec, so using this can only make an import faster, never fail it.
///
/// Works from worker isolates too: call [prepareIsolate] first, with the
/// token that [RootIsolateToken.instance] gives in the main isolate.
class NativeCodec {
  NativeCodec._();

  static const MethodChannel _channel = MethodChannel('snappaper/codec');

  /// Set (per isolate) once the platform turned out to have no codec.
  static bool _unavailable = false;

  /// Milliseconds of the last successful [decode] in this isolate, by stage
  /// (for the developer timing line).
  static Map<String, int> lastTiming = const {};
  static bool _prepared = false;

  /// Lets the current isolate use platform channels. Cheap after the first call.
  static void prepareIsolate(RootIsolateToken? token) {
    if (_prepared) return;
    _prepared = true;
    if (RootIsolateToken.instance != null) return; // the main isolate
    if (token == null) {
      _unavailable = true;
      return;
    }
    try {
      BackgroundIsolateBinaryMessenger.ensureInitialized(token);
    } catch (_) {
      _unavailable = true;
    }
  }

  /// Decodes [path] to packed RGB with the EXIF orientation already applied
  /// ([DecodedPhoto.orientationApplied]), at 1/2 or 1/4 size for very large
  /// photos exactly as [policy] says when [allowScale] is true.
  /// Null when the native decoder cannot read the file.
  static Future<DecodedPhoto?> decode(
    String path, {
    required bool allowScale,
    DecodePolicy policy = DecodePolicy.accurate,
  }) async {
    if (_unavailable) return null;
    lastTiming = const {};
    final round = Stopwatch()..start();
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('decode', {
        'sentAtMs': DateTime.now().millisecondsSinceEpoch,
        'path': path,
        'allowScale': allowScale,
        'halfFrom': policy.halfFrom,
        'quarterFrom': policy.quarterFrom,
      });
      if (m == null) return null;
      final photo = _photoFrom(m);
      if (photo == null) return null;
      lastTiming = _timingOf(m, round);
      return photo;
    } on MissingPluginException {
      _unavailable = true; // another platform: do not ask again
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Decodes [path] in full on the phone and KEEPS it there; returns a smaller
  /// upright copy ([policy] decides how small) to find the page in, and an id
  /// for [warp] and [release]. Pixels of the full photo never reach Dart, which
  /// saves two 48 MB copies per 16 MP photo. Null when this cannot be done.
  static Future<NativePhoto?> open(
    String path, {
    required bool allowScale,
    DecodePolicy policy = DecodePolicy.preview,
  }) async {
    if (_unavailable) return null;
    lastTiming = const {};
    final round = Stopwatch()..start();
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('open', {
        'sentAtMs': DateTime.now().millisecondsSinceEpoch,
        'path': path,
        'allowScale': allowScale,
        'halfFrom': policy.halfFrom,
        'quarterFrom': policy.quarterFrom,
      });
      if (m == null) return null;
      final id = m['id'] as int;
      final photo = _photoFrom(m);
      final uw = m['uprightWidth'] as int, uh = m['uprightHeight'] as int;
      if (photo == null || uw <= 0 || uh <= 0) {
        unawaited(release(id));
        return null;
      }
      lastTiming = _timingOf(m, round);
      return NativePhoto(
        id: id,
        preview: photo,
        uprightWidth: uw,
        uprightHeight: uh,
      );
    } on MissingPluginException {
      _unavailable = true;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Cuts the page [quad] (flat TL,TR,BR,BL, shares of the upright photo) out
  /// of a photo kept by [open] and flattens it to [width] x [height] px. Null
  /// when the phone could not.
  static Future<img.Image?> warp(
    int id,
    List<double> quad,
    int width,
    int height,
  ) async {
    if (_unavailable) return null;
    final round = Stopwatch()..start();
    try {
      final m = await _channel.invokeMapMethod<String, Object?>('warp', {
        'id': id,
        'quad': quad,
        'width': width,
        'height': height,
      });
      if (m == null) return null;
      final bytes = _writable(m['bytes'] as Uint8List);
      final w = m['width'] as int, h = m['height'] as int;
      if (bytes == null || w != width || h != height) return null;
      if (bytes.length != w * h * 3) return null;
      lastTiming = {
        ...lastTiming,
        'nWarp': (m['warpMs'] as num?)?.toInt() ?? -1,
        'nWPack': (m['packMs'] as num?)?.toInt() ?? -1,
        'nWRound': round.elapsedMilliseconds,
      };
      return img.Image.fromBytes(
        width: w,
        height: h,
        bytes: bytes.buffer,
        bytesOffset: bytes.offsetInBytes,
        numChannels: 3,
        order: img.ChannelOrder.rgb,
      );
    } on MissingPluginException {
      _unavailable = true;
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Frees a photo kept by [open]. Never throws; safe to call twice.
  static Future<void> release(int id) async {
    try {
      await _channel.invokeMethod<bool>('release', {'id': id});
    } catch (_) {}
  }

  /// Writes [image] to [path] as a JPEG. False when the native encoder could
  /// not (the file is then not touched; use the Dart encoder).
  static Future<bool> encodeJpeg(
    img.Image image,
    String path, {
    required int quality,
  }) async {
    if (_unavailable) return false;
    try {
      if (image.format != img.Format.uint8 || image.hasPalette) return false;
      final w = image.width, h = image.height;
      if (w <= 0 || h <= 0) return false;
      final rgb = image.getBytes(order: img.ChannelOrder.rgb);
      if (rgb.length != w * h * 3) return false; // padded rows: not handled
      final ok = await _channel.invokeMethod<bool>('encodeJpeg', {
        'path': path,
        'width': w,
        'height': h,
        'bytes': rgb,
        'quality': quality,
      });
      return ok == true;
    } on MissingPluginException {
      _unavailable = true;
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Packed RGB of an `open` or `decode` answer as a [DecodedPhoto]; null when
  /// the answer does not hold together.
  static DecodedPhoto? _photoFrom(Map<String, Object?> m) {
    final bytes = _writable(m['bytes'] as Uint8List);
    final w = m['width'] as int;
    final h = m['height'] as int;
    final scale = m['scale'] as int;
    if (bytes == null || w <= 0 || h <= 0 || bytes.length != w * h * 3) {
      return null;
    }
    if (scale != 1 && scale != 2 && scale != 4) return null;
    return DecodedPhoto(
      image: img.Image.fromBytes(
        width: w,
        height: h,
        bytes: bytes.buffer,
        bytesOffset: bytes.offsetInBytes,
        numChannels: 3,
        order: img.ChannelOrder.rgb,
      ),
      scale: scale,
      fullWidth: m['fullWidth'] as int,
      fullHeight: m['fullHeight'] as int,
      orientationApplied: true,
    );
  }

  /// The pipeline edits pixels in place (filters), so a buffer must be
  /// writable; a read-only view is copied once. Null for an empty buffer.
  static Uint8List? _writable(Uint8List bytes) {
    try {
      bytes[0] = bytes[0];
      return bytes;
    } on UnsupportedError {
      return Uint8List.fromList(bytes);
    } on RangeError {
      return null;
    }
  }

  static Map<String, int> _timingOf(Map<String, Object?> m, Stopwatch round) =>
      {
        'nQueue': (m['queueMs'] as num?)?.toInt() ?? -1,
        'nDec': (m['decodeMs'] as num?)?.toInt() ?? -1,
        'nPack': (m['packMs'] as num?)?.toInt() ?? -1,
        'nRound': round.elapsedMilliseconds,
      };

  /// For tests: forget what was learned about the platform.
  static void resetForTest() {
    _unavailable = false;
    _prepared = false;
  }
}
