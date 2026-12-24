import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Returns an unpacked 8-bit 3-channel RGB image (no palette, tight row stride).
///
/// In `package:image`, paletted (indexed) PNGs report `palette.numChannels`
/// (3 or 4) from `Image.numChannels` while storing only 1 byte per pixel in
/// their backing buffer, so slicing `width * height * numChannels` bytes
/// without checking `!hasPalette` throws `RangeError`.
img.Image ensurePackedRgb8(img.Image src) {
  if (!src.hasPalette &&
      src.numChannels == 3 &&
      src.format == img.Format.uint8 &&
      src.data != null &&
      src.data!.rowStride == src.width * 3) {
    return src;
  }
  return src.convert(numChannels: 3, format: img.Format.uint8);
}

/// Returns a tightly packed `width * height * 3` byte view over an RGB8 image
/// produced by [ensurePackedRgb8].
Uint8List packedRgb8View(img.Image rgb) => rgb.buffer.asUint8List(
  rgb.data!.toUint8List().offsetInBytes,
  rgb.width * rgb.height * 3,
);

/// Returns an unpacked 8-bit 4-channel RGBA image (no palette, tight row stride).
img.Image ensurePackedRgba8(img.Image src) {
  if (!src.hasPalette &&
      src.numChannels == 4 &&
      src.format == img.Format.uint8 &&
      src.data != null &&
      src.data!.rowStride == src.width * 4) {
    return src;
  }
  return src.convert(numChannels: 4, format: img.Format.uint8);
}

/// Returns a tightly packed `width * height * 4` byte view over an RGBA8 image
/// produced by [ensurePackedRgba8].
Uint8List packedRgba8View(img.Image rgba) => rgba.buffer.asUint8List(
  rgba.data!.toUint8List().offsetInBytes,
  rgba.width * rgba.height * 4,
);
