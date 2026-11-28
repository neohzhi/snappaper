import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/handwriting_core.dart';

/// Result of a handwriting removal.
class HandwritingRemovalResult {
  const HandwritingRemovalResult({
    required this.detected,
    required this.share,
    required this.outPath,
  });

  /// True if ink was found and removed (a file was written to [outPath]).
  final bool detected;

  /// Share (0..1) of the page that was filled.
  final double share;

  /// Path of the cleaned image. When nothing was found no file is written and
  /// this is the input path.
  final String outPath;
}

/// Removes pen strokes from a page and puts clean paper (and its ruled lines)
/// back. See [HandwritingCore] for how.
class HandwritingRemover {
  /// Cleans [inPath] into [outPath] (JPEG). Runs off the UI thread.
  ///
  /// [coloured] true removes coloured ink only (blue, red, green pens), so
  /// black print stays; false removes everything clearly darker than the paper
  /// (black pen too, and black print with it).
  static Future<HandwritingRemovalResult> processFile(
    String inPath,
    String outPath, {
    required bool coloured,
  }) {
    return Isolate.run(() {
      final base = _loadRgb(inPath);
      final share = cleanInPlace(base, coloured: coloured);
      if (share == 0) {
        return HandwritingRemovalResult(
          detected: false,
          share: 0,
          outPath: inPath,
        );
      }
      File(outPath).writeAsBytesSync(img.encodeJpg(base, quality: 92));
      return HandwritingRemovalResult(
        detected: true,
        share: share,
        outPath: outPath,
      );
    });
  }

  /// Removes the ink from [image] (8-bit RGB) in place; returns the share of
  /// the page that was filled (0 when it was left as it was).
  static double cleanInPlace(img.Image image, {required bool coloured}) {
    return HandwritingCore.clean(
      _view(image),
      image.width,
      image.height,
      coloured: coloured,
    );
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
