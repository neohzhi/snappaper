import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/finger_core.dart';

/// Result of a finger removal operation.
class FingerRemovalResult {
  const FingerRemovalResult({
    required this.detected,
    required this.fingerCount,
    required this.outPath,
  });

  /// True if at least one intruding finger/thumb was detected and removed.
  final bool detected;

  /// Number of finger regions detected and removed.
  final int fingerCount;

  /// Path to the cleaned image file. When nothing was found no file is written
  /// and this is the input path.
  final String outPath;
}

/// Finds fingers or thumbs that enter a page from its border (holding a sheet,
/// a receipt, a book) and replaces them by clean paper: its colour, its grain
/// and its ruled lines. See [FingerCore] for how.
class FingerRemover {
  /// Cleans [inPath] into [outPath] (JPEG). Runs off the UI thread.
  ///
  /// [detectFrom] is a colour version of the same page (the unfiltered original)
  /// to look for fingers in; the cleaning is still done on [inPath]. This finds
  /// fingers on pages whose look is gray or black and white, where skin has no
  /// colour left. Without it, [inPath] is used for both.
  static Future<FingerRemovalResult> processFile(
    String inPath,
    String outPath, {
    String? detectFrom,
  }) {
    return Isolate.run(() {
      final base = _loadRgb(inPath);
      img.Image? colour;
      if (detectFrom != null &&
          detectFrom != inPath &&
          File(detectFrom).existsSync()) {
        try {
          colour = _loadRgb(detectFrom);
        } catch (_) {
          colour = null; // fall back to the page itself
        }
      }
      final count = removeFingersInPlace(base, detectFrom: colour);
      if (count == 0) {
        return FingerRemovalResult(
          detected: false,
          fingerCount: 0,
          outPath: inPath,
        );
      }
      File(outPath).writeAsBytesSync(img.encodeJpg(base, quality: 92));
      return FingerRemovalResult(
        detected: true,
        fingerCount: count,
        outPath: outPath,
      );
    });
  }

  /// The plain fixed-colour skin test on one RGB pixel (normalised chromaticity,
  /// channel order and a minimum saturation). Detection no longer uses it: it
  /// judges colours against the local paper colour (see [FingerCore]). Kept
  /// because it is a simple, fast check that existing tests exercise.
  static bool isSkinPixel(int r, int g, int b) {
    final total = r + g + b;
    if (total == 0) {
      return false;
    }
    final nr = r / total;
    final ng = g / total;
    return (r > g) &&
        (g > b) &&
        (r - g >= 10) &&
        (g - b >= 6) &&
        (r >= 55) &&
        (nr >= 0.35 && nr <= 0.60) &&
        (ng >= 0.24 && ng <= 0.38);
  }

  /// Detects and removes fingers in [image] (8-bit RGB) in place and returns how
  /// many were removed. [detectFrom], when given, is a colour picture of the
  /// same page used only for detection.
  static int removeFingersInPlace(img.Image image, {img.Image? detectFrom}) {
    final src = detectFrom ?? image;
    final det = FingerCore.detect(_view(src), src.width, src.height);
    if (det == null) return 0;
    FingerCore.inpaint(
      _view(image),
      image.width,
      image.height,
      det,
      sameImage: detectFrom == null,
    );
    return det.count;
  }

  static img.Image _loadRgb(String path) {
    final decoded = img.decodeImage(File(path).readAsBytesSync());
    if (decoded == null) throw const FormatException('Unsupported image');
    var base = img.bakeOrientation(decoded);
    if (base.numChannels != 3 || base.format != img.Format.uint8) {
      base = base.convert(format: img.Format.uint8, numChannels: 3);
    }
    return base;
  }

  /// The pixel bytes of an 8-bit RGB image, as a view (edits show in the image).
  static Uint8List _view(img.Image image) => image.buffer.asUint8List(
    image.data!.toUint8List().offsetInBytes,
    image.width * image.height * 3,
  );
}
