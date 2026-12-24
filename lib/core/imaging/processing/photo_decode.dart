import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// A decoded photo and how it was decoded.
class DecodedPhoto {
  const DecodedPhoto({
    required this.image,
    required this.scale,
    required this.fullWidth,
    required this.fullHeight,
    this.orientationApplied = false,
  });

  /// The pixels, [scale] times smaller than the file on each side. EXIF
  /// orientation is not applied yet unless [orientationApplied] says so.
  final img.Image image;

  /// True when the decoder already rotated the picture upright (the phone's
  /// own decoder does); the pipeline then must not bake the orientation again.
  final bool orientationApplied;

  /// 1 = full size; 2 or 4 = decoded at 1/2 or 1/4 size.
  final int scale;

  /// Size of the file's picture (before any scaling, before orientation).
  final int fullWidth, fullHeight;

  double get megapixels => fullWidth * fullHeight / 1e6;
}

/// How a photo may be decoded: from which size it is decoded smaller, and how
/// small a page may get before the pipeline goes back to full size.
///
/// [accurate] keeps the pages at the sizes the app saves (2600 px original,
/// 2000 px page) from any photo up to 50 MP. [preview] is for the smaller copy
/// the phone hands over while it keeps the full photo.
class DecodePolicy {
  const DecodePolicy({
    this.halfFrom = PhotoDecode.halfSizeFrom,
    this.quarterFrom = PhotoDecode.quarterSizeFrom,
    this.minPageAtScale = PhotoDecode.minPageAtScale,
  });

  static const DecodePolicy accurate = DecodePolicy();

  /// For the preview the phone hands over while it keeps the full photo (see
  /// `NativeCodec.open`): the page is cut from the full photo, so the preview
  /// only has to be sharp enough to find the corners in.
  static const DecodePolicy preview = DecodePolicy(
    halfFrom: 3600,
    minPageAtScale: 1100,
  );

  /// Long side (px) from which a photo is decoded at half / quarter size.
  final int halfFrom, quarterFrom;

  /// A page shorter than this (px, long side, at the scale it was decoded) is
  /// redone at full size.
  final int minPageAtScale;

  /// The decode scale for a photo of [w] x [h] px.
  int scaleFor(int w, int h) {
    final long = math.max(w, h);
    if (long >= quarterFrom) return 4;
    if (long >= halfFrom) return 2;
    return 1;
  }

  /// True when [photo] holds a page of [pageLongSide] px (long side, at the
  /// scale it was decoded) too small to keep.
  bool needsFullSize(DecodedPhoto photo, double pageLongSide) =>
      photo.scale > 1 && pageLongSide < minPageAtScale;
}

/// Decodes a photo for the import pipeline.
///
/// Decoding is the biggest step of an import, and a 50 MP photo holds 150 MB
/// of pixels per worker. The `image` package (4.11.1 and later) can decode a
/// JPEG at 1/2, 1/4 or 1/8 size: the inverse DCT then works on fewer
/// coefficients. The entropy decoding still reads every byte, so the decode
/// itself gets only a little faster, but every later step works on a quarter
/// of the pixels and a quarter of the memory.
///
/// It is only used for photos so large that half size still holds the pages
/// the pipeline keeps ([halfSizeFrom] px on the long side and up), and the
/// pipeline decodes again at full size when the page found is small in the
/// frame ([needsFullSize]); a 12 MP photo is always decoded at full size.
class PhotoDecode {
  PhotoDecode._();

  /// Long side (px) from which a JPEG is decoded at half size. At 7000 px the
  /// half-size picture is 3500 px: a page filling two thirds of the frame still
  /// gives the 2600 px original the pipeline keeps.
  static const int halfSizeFrom = 7000;

  /// Long side (px) from which a JPEG is decoded at quarter size (200 MP class).
  static const int quarterSizeFrom = 14000;

  /// A page shorter than this (px, long side, at the scale it was decoded) is
  /// redone at full size: above it the saved original (2600 px at most) and the
  /// page (2000 px at most) lose almost nothing.
  static const int minPageAtScale = 2200;

  /// The decode scale for a JPEG of [w] x [h] px.
  static int scaleFor(
    int w,
    int h, {
    DecodePolicy policy = DecodePolicy.accurate,
  }) => policy.scaleFor(w, h);

  /// Decodes [bytes] (any format the package reads). With [allowScale] false the
  /// photo is always decoded at full size. Null when it cannot be decoded.
  static DecodedPhoto? decode(
    Uint8List bytes, {
    bool allowScale = true,
    DecodePolicy policy = DecodePolicy.accurate,
  }) {
    if (allowScale) {
      // The header holds the size; this does not decode anything.
      final info = img.JpegDecoder().startDecode(bytes);
      if (info != null) {
        final scale = policy.scaleFor(info.width, info.height);
        if (scale > 1) {
          final small = img.JpegDecoder(scale: scale).decode(bytes);
          if (small != null) {
            return DecodedPhoto(
              image: small,
              scale: scale,
              fullWidth: info.width,
              fullHeight: info.height,
            );
          }
          // not decodable at that size (some kinds of JPEG): full size below
        }
      }
    }
    final full = img.decodeImage(bytes);
    if (full == null) return null;
    return DecodedPhoto(
      image: full,
      scale: 1,
      fullWidth: full.width,
      fullHeight: full.height,
    );
  }

  /// Long side, in px of a [w] x [h] picture, of the page whose corners are
  /// [flat] (TL, TR, BR, BL as x, y in 0..1): the longer of the two average
  /// edge lengths, as the warp measures it.
  static double quadLongSide(List<double> flat, int w, int h) {
    double d(int a, int b) {
      final dx = (flat[a] - flat[b]) * w, dy = (flat[a + 1] - flat[b + 1]) * h;
      return math.sqrt(dx * dx + dy * dy);
    }

    final width = (d(0, 2) + d(6, 4)) / 2;
    final height = (d(0, 6) + d(2, 4)) / 2;
    return math.max(width, height);
  }

  /// True when a photo decoded at [photo]'s scale holds a page of [pageLongSide]
  /// px (long side, at that scale) too small to keep, so it must be decoded
  /// again at full size.
  static bool needsFullSize(
    DecodedPhoto photo,
    double pageLongSide, {
    DecodePolicy policy = DecodePolicy.accurate,
  }) => policy.needsFullSize(photo, pageLongSide);
}
