import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/finger_remover.dart';
import 'package:snappaper/core/imaging/processing/handwriting_remover.dart';
import 'package:snappaper/core/imaging/processing/image_bytes.dart';
import 'package:snappaper/core/imaging/processing/image_eraser.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';
import 'package:snappaper/core/imaging/processing/signature_stamper.dart';

img.Image _makePalettedRgb(int w, int h) {
  final palette = img.PaletteUint8(4, 3)
    ..setRgb(0, 240, 240, 235)
    ..setRgb(1, 20, 30, 40)
    ..setRgb(2, 200, 120, 100)
    ..setRgb(3, 255, 255, 255);
  final im = img.Image(width: w, height: h, numChannels: 1, palette: palette);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      im.setPixelIndex(x, y, (x + y) % 4);
    }
  }
  return im;
}

img.Image _makePalettedRgba(int w, int h) {
  final palette = img.PaletteUint8(2, 4)
    ..setRgba(0, 0, 0, 0, 0)
    ..setRgba(1, 20, 20, 120, 255);
  final im = img.Image(width: w, height: h, numChannels: 1, palette: palette);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      im.setPixelIndex(x, y, (x + y) % 2);
    }
  }
  return im;
}

void main() {
  late Directory tmp;

  setUp(() {
    tmp = Directory.systemTemp.createTempSync('paletted_test_');
    addTearDown(() => tmp.deleteSync(recursive: true));
  });

  test('ensurePackedRgb8 and ensurePackedRgba8 unpack indexed images', () {
    final rgbPal = _makePalettedRgb(16, 12);
    expect(rgbPal.hasPalette, isTrue);
    expect(rgbPal.numChannels, 3);
    final rgb = ensurePackedRgb8(rgbPal);
    expect(rgb.hasPalette, isFalse);
    expect(packedRgb8View(rgb).length, 16 * 12 * 3);

    final rgbaPal = _makePalettedRgba(16, 12);
    expect(rgbaPal.hasPalette, isTrue);
    expect(rgbaPal.numChannels, 4);
    final rgba = ensurePackedRgba8(rgbaPal);
    expect(rgba.hasPalette, isFalse);
    expect(packedRgba8View(rgba).length, 16 * 12 * 4);
  });

  test(
    'imaging pipeline modules handle 8-bit paletted PNGs without RangeError',
    () async {
      final pagePath = '${tmp.path}/page_pal.png';
      final sigPath = '${tmp.path}/sig_pal.png';
      final outPath = '${tmp.path}/out.jpg';

      final pagePng = img.encodePng(_makePalettedRgb(64, 48));
      final sigPng = img.encodePng(_makePalettedRgba(24, 12));
      File(pagePath).writeAsBytesSync(pagePng);
      File(sigPath).writeAsBytesSync(sigPng);

      final decoded = img.decodePng(pagePng)!;
      expect(decoded.hasPalette, isTrue);

      // PerspectiveCrop
      final warped = PerspectiveCrop.warpImage(decoded, [
        for (final p in PerspectiveCrop.full()) ...[p.x, p.y],
      ]);
      expect(warped.width, greaterThan(0));

      // ImageFilters
      final filtered = ImageFilters.fitAndFilter(decoded, ImageFilters.auto);
      expect(filtered.hasPalette, isFalse);

      // PageAdjuster
      final adjusted = PageAdjuster.render(decoded, const PageAdjust());
      expect(adjusted.hasPalette, isFalse);

      // PageModelRuntime.rgbOf (extra site found during gatekeeping)
      final modelRgb = PageModelRuntime.rgbOf(decoded);
      expect(modelRgb.length, decoded.width * decoded.height * 3);

      // ImageEraser
      await ImageEraser.eraseFile(pagePath, outPath, const [
        EraseStroke(points: [(x: 0.5, y: 0.5)], strokeWidth: 0.1),
      ]);
      expect(File(outPath).existsSync(), isTrue);

      // SignatureStamper (paletted page + paletted RGBA signature)
      await SignatureStamper.stampFile(pagePath, outPath, [
        SignaturePlacement(
          signaturePath: sigPath,
          cx: 0.5,
          cy: 0.5,
          width: 0.3,
        ),
      ]);
      expect(File(outPath).existsSync(), isTrue);

      // FingerRemover & HandwritingRemover
      final fingerRes = await FingerRemover.processFile(pagePath, outPath);
      expect(File(fingerRes.outPath).existsSync(), isTrue);
      final handRes = await HandwritingRemover.processFile(
        pagePath,
        outPath,
        coloured: true,
      );
      expect(File(handRes.outPath).existsSync(), isTrue);
    },
  );

  test('in-place helpers reject paletted images with StateError', () {
    final pal = _makePalettedRgb(16, 16);
    expect(
      () => ImageFilters.filterInPlace(pal, ImageFilters.auto),
      throwsStateError,
    );
    expect(
      () => ImageEraser.applyStrokesInPlace(pal, const [
        EraseStroke(points: [(x: 0.5, y: 0.5)], strokeWidth: 0.1),
      ]),
      throwsStateError,
    );
  });
}
