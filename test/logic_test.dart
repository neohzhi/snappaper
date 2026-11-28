import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:snappaper/core/imaging/detection/document_detector.dart';
import 'package:snappaper/core/imaging/processing/finger_remover.dart';
import 'package:snappaper/core/imaging/processing/image_eraser.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';
import 'package:snappaper/features/documents/data/export/docx_builder.dart';
import 'package:snappaper/features/documents/data/export/table_export.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/id_card/domain/id_card.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

void main() {
  group('ScannedDocument', () {
    test('reads library files written by older versions', () {
      final doc = ScannedDocument.fromJson({
        'id': '1',
        'title': 'Old scan',
        'createdAt': '2026-01-02T03:04:05.000',
        'imagePaths': ['a.jpg'],
      });
      expect(doc.favorite, isFalse);
      expect(doc.ocrText, isNull);
      expect(doc.updatedAt, doc.createdAt);
      expect(doc.filter, 'original');
    });

    test('copyWith can clear text and survives a JSON round trip', () {
      final doc = ScannedDocument(
        id: '1',
        title: 'T',
        createdAt: DateTime(2026),
        imagePaths: const ['a.jpg'],
        ocrText: 'hello',
        favorite: true,
      );
      expect(doc.copyWith(ocrText: null).ocrText, isNull);
      expect(doc.copyWith(title: 'New').ocrText, 'hello');
      final back = ScannedDocument.fromJson(doc.toJson());
      expect(back.ocrText, 'hello');
      expect(back.favorite, isTrue);
    });
  });

  group('TableExtractor', () {
    test('turns aligned lines into rows and columns', () {
      OcrLine l(String t, double x, double y) =>
          OcrLine(t, Rect.fromLTWH(x, y, 60, 20));
      final rows = TableExtractor.rows([
        l('Price', 200, 10),
        l('Item', 10, 10),
        l('2.50', 200, 50),
        l('Tea', 10, 50),
      ]);
      expect(rows, [
        ['Item', 'Price'],
        ['Tea', '2.50'],
      ]);
    });
  });

  group('Word and Excel files', () {
    test('docx text survives a write and read round trip', () async {
      final bytes = await DocxBuilder.fromText([
        ['Hello & <World>', 'Second paragraph'],
        ['Page two'],
      ]);
      expect(DocxBuilder.readParagraphs(bytes), [
        'Hello & <World>',
        'Second paragraph',
        'Page two',
      ]);
    });

    test('xlsx output is a zip', () async {
      final bytes = await XlsxBuilder.build([
        const SheetData('Page 1', [
          ['a', '1'],
        ]),
      ]);
      expect(String.fromCharCodes(bytes.take(2)), 'PK');
    });
  });

  group('ID card layout', () {
    test('front sits in the upper half, back in the lower half', () {
      final slots = IdLayout.slots(IdTemplate.all.first); // two sides
      final frontMid = slots[0][1] + slots[0][3] / 2;
      final backMid = slots[1][1] + slots[1][3] / 2;
      expect(frontMid, lessThan(IdLayout.pageH * 0.4));
      expect(backMid, greaterThan(IdLayout.pageH * 0.6));
    });

    test('every template fits on the page without overlapping', () {
      for (final t in IdTemplate.all) {
        final slots = IdLayout.slots(t);
        expect(slots.length, t.sides.length);
        for (final s in slots) {
          expect(s[0], greaterThanOrEqualTo(0));
          expect(s[0] + s[2], lessThanOrEqualTo(IdLayout.pageW));
          expect(s[1] + s[3], lessThanOrEqualTo(IdLayout.pageH));
        }
        if (slots.length == 2) {
          expect(slots[1][1], greaterThan(slots[0][1] + slots[0][3]));
        }
      }
    });
  });

  group('Quad transformation & orientation', () {
    test('transforms sensor quad to display without left-rotation', () {
      // In sensor coordinates (landscape 90 deg rotation):
      // An upright document in the preview has:
      // TL in preview -> (0.2, 0.8) in sensor
      // TR in preview -> (0.2, 0.2) in sensor
      // BR in preview -> (0.8, 0.2) in sensor
      // BL in preview -> (0.8, 0.8) in sensor
      // Hough detector outputs in sensor order starting at min(x+y):
      // which is TR (0.2, 0.2), then BR (0.8, 0.2), BL (0.8, 0.8), TL (0.2, 0.8)
      final sensorQuad = [
        (x: 0.2, y: 0.2), // TR in display
        (x: 0.8, y: 0.2), // BR in display
        (x: 0.8, y: 0.8), // BL in display
        (x: 0.2, y: 0.8), // TL in display
      ];

      // Mapping 90 deg: m(p) = (1 - p.y, p.x)
      // Canonicalized should strictly place TL at index 0
      final display = [for (final p in sensorQuad) (x: 1 - p.y, y: p.x)];

      // Without canonicalization, display[0] would be (0.8, 0.2) which is TR!
      expect(display[0].x, closeTo(0.8, 1e-4));
      expect(display[0].y, closeTo(0.2, 1e-4));

      // With canonicalization (as implemented in camera_scan_screen):
      var area = 0.0;
      for (var i = 0; i < 4; i++) {
        final a = display[i], b = display[(i + 1) % 4];
        area += a.x * b.y - b.x * a.y;
      }
      final pts = area >= 0 ? List.of(display) : display.reversed.toList();
      var start = 0;
      var minScore = double.infinity;
      for (var i = 0; i < 4; i++) {
        final score = pts[i].x + pts[i].y;
        if (score < minScore) {
          minScore = score;
          start = i;
        }
      }
      final canonical = [
        pts[start],
        pts[(start + 1) % 4],
        pts[(start + 2) % 4],
        pts[(start + 3) % 4],
      ];

      // Index 0 must be Top-Left: x ~ 0.2, y ~ 0.2
      expect(canonical[0].x, closeTo(0.2, 1e-4));
      expect(canonical[0].y, closeTo(0.2, 1e-4));
      // Index 1 must be Top-Right: x ~ 0.8, y ~ 0.2
      expect(canonical[1].x, closeTo(0.8, 1e-4));
      expect(canonical[1].y, closeTo(0.2, 1e-4));
      // Index 2 must be Bottom-Right: x ~ 0.8, y ~ 0.8
      expect(canonical[2].x, closeTo(0.8, 1e-4));
      expect(canonical[2].y, closeTo(0.8, 1e-4));
      // Index 3 must be Bottom-Left: x ~ 0.2, y ~ 0.8
      expect(canonical[3].x, closeTo(0.2, 1e-4));
      expect(canonical[3].y, closeTo(0.8, 1e-4));
    });
  });

  group('DocumentDetector & PerspectiveCrop Edge Cases', () {
    test(
      'detects white document on light table with white light reflection',
      () {
        const w = 128, h = 128;
        final lum = Uint8List(w * h);
        // Light background floor/table: 216
        lum.fillRange(0, lum.length, 216);
        // White document: 236 from x=24..104, y=24..104 (80x80)
        for (var y = 24; y < 104; y++) {
          for (var x = 24; x < 104; x++) {
            lum[y * w + x] = 236;
          }
        }
        // Saturated specular glare hotspot (white light reflection) crossing top-right border
        for (var y = 14; y < 34; y++) {
          for (var x = 88; x < 114; x++) {
            lum[y * w + x] = 255;
          }
        }

        final quad = DocumentDetector.detect(lum, w, h);
        expect(quad, isNotNull);
        expect(quad!.length, 8);
        // TL should be near (24/128, 24/128) = (0.1875, 0.1875)
        expect(quad[0], closeTo(24 / 128, 0.08));
        expect(quad[1], closeTo(24 / 128, 0.08));
        // BR should be near (104/128, 104/128) = (0.8125, 0.8125)
        expect(quad[4], closeTo(104 / 128, 0.08));
        expect(quad[5], closeTo(104 / 128, 0.08));
      },
    );

    test(
      'detects non-white / black bank card with exterior background clutter',
      () {
        const w = 128, h = 128;
        final lum = Uint8List(w * h);
        // Desk with texture: 160
        lum.fillRange(0, lum.length, 160);
        // Add wood grain / exterior clutter lines outside the card area
        for (var y = 0; y < h; y += 4) {
          for (var x = 0; x < w; x++) {
            if (x < 24 || x > 104 || y < 40 || y > 88) {
              lum[y * w + x] = (x % 8 == 0) ? 210 : 130;
            }
          }
        }

        // Black bank card: centered, width = 76, height = 48, aspect = 76/48 = 1.583 (ID-1 ratio)
        // x: [26..102], y: [40..88], uniform dark luma = 28 (minimal internal text)
        for (var y = 40; y < 88; y++) {
          for (var x = 26; x < 102; x++) {
            lum[y * w + x] = 28;
          }
        }

        final quad = DocumentDetector.detect(
          lum,
          w,
          h,
          isCard: true,
          expectedAspect: 1.586,
        );
        expect(quad, isNotNull);
        expect(quad!.length, 8);
        // TL near (26/128, 40/128) = (0.203, 0.3125)
        expect(quad[0], closeTo(26 / 128, 0.08));
        expect(quad[1], closeTo(40 / 128, 0.08));
        // BR near (102/128, 88/128) = (0.796, 0.6875)
        expect(quad[4], closeTo(102 / 128, 0.08));
        expect(quad[5], closeTo(88 / 128, 0.08));
      },
    );

    test('lumaOf chroma edge salience boosts white paper contrast on wood/cream table', () {
      final imgRgb = img.Image(width: 10, height: 1);
      // Pixel 0: White paper: R=240, G=240, B=240 (chroma = 0)
      imgRgb.setPixelRgb(0, 0, 240, 240, 240);
      // Pixel 1: Wood/cream desk: R=240, G=225, B=195 (chroma = 240 - 195 = 45)
      imgRgb.setPixelRgb(1, 0, 240, 225, 195);

      final luma = PerspectiveCrop.lumaOf(imgRgb);
      // Paper luma remains bright ~240
      expect(luma[0], closeTo(240, 2));
      // Wood/cream desk luma is suppressed by chroma penalty (~225 - 0.65*45 ~= 196)
      expect(luma[1], lessThan(205));
      // Gradient contrast across boundary is enlarged significantly
      expect(luma[0] - luma[1], greaterThan(35));
    });
  });

  group('FingerRemover & ImageEraser', () {
    test('FingerRemover correctly classifies skin tones vs non-skin document elements', () {
      // Skin tones
      expect(FingerRemover.isSkinPixel(240, 195, 170), isTrue); // Fair skin
      expect(FingerRemover.isSkinPixel(190, 135, 100), isTrue); // Tan skin
      expect(FingerRemover.isSkinPixel(110, 72, 50), isTrue); // Deep brown skin

      // Non-skin
      expect(
        FingerRemover.isSkinPixel(245, 245, 240),
        isFalse,
      ); // White/cream paper
      expect(FingerRemover.isSkinPixel(20, 20, 25), isFalse); // Black ink
      expect(FingerRemover.isSkinPixel(30, 45, 180), isFalse); // Blue ink
      expect(FingerRemover.isSkinPixel(230, 40, 40), isFalse); // Red stamp
      expect(
        FingerRemover.isSkinPixel(245, 245, 60),
        isFalse,
      ); // Yellow highlighter
    });

    test(
      'FingerRemover detects and inpaints intruding thumb along page border',
      () {
        const w = 120, h = 120;
        final page = img.Image(width: w, height: h);
        // Initialize with cream document paper background: RGB(242, 238, 230)
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            page.setPixelRgb(x, y, 242, 238, 230);
          }
        }

        // Add a thumb intruding from the left edge (x=0..18, y=45..75) with skin tone RGB(210, 155, 120)
        for (var y = 45; y < 75; y++) {
          for (var x = 0; x < 18; x++) {
            page.setPixelRgb(x, y, 210, 155, 120);
          }
        }

        // Verify thumb pixel is skin before removal
        final beforePix = page.getPixel(5, 60);
        expect(
          FingerRemover.isSkinPixel(
            beforePix.r.toInt(),
            beforePix.g.toInt(),
            beforePix.b.toInt(),
          ),
          isTrue,
        );

        final removedCount = FingerRemover.removeFingersInPlace(page);
        expect(removedCount, 1);

        // Verify thumb pixel is now inpainted with paper background
        final afterPix = page.getPixel(5, 60);
        expect(
          FingerRemover.isSkinPixel(
            afterPix.r.toInt(),
            afterPix.g.toInt(),
            afterPix.b.toInt(),
          ),
          isFalse,
        );
        expect(afterPix.r, closeTo(242, 10));
        expect(afterPix.g, closeTo(238, 10));
        expect(afterPix.b, closeTo(230, 10));
      },
    );

    test('ImageEraser applies smart paper match and pure whiteout strokes', () {
      const w = 100, h = 100;
      final page = img.Image(width: w, height: h);
      // Cream paper: RGB(240, 236, 228)
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          page.setPixelRgb(x, y, 240, 236, 228);
        }
      }

      // Add an unwanted ink stain at (30, 30)
      page.setPixelRgb(30, 30, 20, 20, 20);

      // Add an unwanted mark at (70, 70)
      page.setPixelRgb(70, 70, 20, 20, 20);

      // 1. Smart paper match stroke covering (30, 30)
      final smartStroke = EraseStroke(
        points: [(x: 0.30, y: 0.30)],
        strokeWidth: 0.08, // radius ~ 4px
        smartPaperMatch: true,
      );

      // 2. Pure whiteout stroke covering (70, 70)
      final whiteoutStroke = EraseStroke(
        points: [(x: 0.70, y: 0.70)],
        strokeWidth: 0.08,
        smartPaperMatch: false,
      );

      ImageEraser.applyStrokesInPlace(page, [smartStroke, whiteoutStroke]);

      // Stain at (30, 30) should match paper background
      final p1 = page.getPixel(30, 30);
      expect(p1.r, closeTo(240, 8));
      expect(p1.g, closeTo(236, 8));
      expect(p1.b, closeTo(228, 8));

      // Mark at (70, 70) should be pure whiteout (255, 255, 255)
      final p2 = page.getPixel(70, 70);
      expect(p2.r, 255);
      expect(p2.g, 255);
      expect(p2.b, 255);
    });
  });
}
