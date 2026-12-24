import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' show Rect;

import 'package:archive/archive.dart';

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
        ['Hello & <World> "Quote" \'Apos\'\x00\x0B\x0C', 'Second paragraph'],
        ['Page two'],
      ]);
      expect(DocxBuilder.readParagraphs(bytes), [
        'Hello & <World> "Quote" \'Apos\'',
        'Second paragraph',
        'Page two',
      ]);
    });

    test('docx reader decodes numeric entities and attributed breaks', () {
      const xml =
          '<?xml version="1.0" encoding="UTF-8"?>'
          '<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">'
          '<w:body><w:p><w:r><w:t>It&#39;s &#x2019;ok&#x2019;</w:t>'
          '<w:br w:type="page"/><w:t>Next</w:t></w:r></w:p></w:body></w:document>';
      final archive = Archive()
        ..addFile(ArchiveFile.bytes('word/document.xml', utf8.encode(xml)));
      final bytes = Uint8List.fromList(ZipEncoder().encodeBytes(archive));
      expect(DocxBuilder.readParagraphs(bytes), ["It's \u2019ok\u2019\nNext"]);
    });

    test(
      'xlsx output strips illegal XML control chars and escapes quotes',
      () async {
        final bytes = await XlsxBuilder.build([
          const SheetData('A "Quoted" Sheet', [
            ['a\x00\x0C\x0Bb', '1'],
          ]),
        ]);
        expect(String.fromCharCodes(bytes.take(2)), 'PK');
        final archive = ZipDecoder().decodeBytes(bytes);
        final wb = utf8.decode(archive.findFile('xl/workbook.xml')!.content);
        expect(wb, contains('A &quot;Quoted&quot; Sheet'));
        final sheet = utf8.decode(
          archive.findFile('xl/worksheets/sheet1.xml')!.content,
        );
        expect(sheet, contains('ab'));
        expect(sheet.contains('\x00'), isFalse);
        expect(sheet.contains('\x0C'), isFalse);
      },
    );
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
        expect(quad[0], closeTo(24 / 128, 0.08));
        expect(quad[1], closeTo(24 / 128, 0.08));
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
        expect(quad[0], closeTo(26 / 128, 0.08));
        expect(quad[1], closeTo(40 / 128, 0.08));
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
      expect(luma[0], closeTo(240, 2));
      // Wood/cream desk luma is suppressed by chroma penalty (~225 - 0.65*45 ~= 196)
      expect(luma[1], lessThan(205));
      expect(luma[0] - luma[1], greaterThan(35));
    });
  });

  group('FingerRemover & ImageEraser', () {
    test(
      'FingerRemover detects and inpaints intruding thumb along page border',
      () {
        const w = 400, h = 560;
        final page = img.Image(width: w, height: h);
        final rng = math.Random(7);
        for (var y = 0; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final n = rng.nextInt(5) - 2;
            page.setPixelRgb(x, y, 236 + n, 236 + n, 231 + n);
          }
        }

        // Add a shaded capsule thumb intruding from the bottom edge.
        const cx = 200.0, half = 34.0;
        for (var y = h - 190; y < h; y++) {
          for (var x = 0; x < w; x++) {
            final dx = (x - cx).abs();
            final tip = y < h - 190 + half
                ? math.sqrt(
                    math.max(0, half * half - math.pow(h - 190 + half - y, 2)),
                  )
                : half;
            if (dx > tip) continue;
            final shade = 1 - 0.28 * (dx / half);
            page.setPixelRgb(
              x,
              y,
              (222 * shade).round(),
              (160 * shade).round(),
              (132 * shade).round(),
            );
          }
        }

        final removedCount = FingerRemover.removeFingersInPlace(page);
        expect(removedCount, 1);

        final afterPix = page.getPixel(200, h - 100);
        expect(afterPix.r, greaterThan(215));
        expect(afterPix.g, greaterThan(215));
        expect(afterPix.b, greaterThan(210));
      },
    );

    test('ImageEraser applies smart paper match and pure whiteout strokes', () {
      const w = 100, h = 100;
      final page = img.Image(width: w, height: h);
      for (var y = 0; y < h; y++) {
        for (var x = 0; x < w; x++) {
          page.setPixelRgb(x, y, 240, 236, 228);
        }
      }

      page.setPixelRgb(30, 30, 20, 20, 20);

      page.setPixelRgb(70, 70, 20, 20, 20);

      final smartStroke = EraseStroke(
        points: [(x: 0.30, y: 0.30)],
        strokeWidth: 0.08, // radius ~ 4px
        smartPaperMatch: true,
      );

      final whiteoutStroke = EraseStroke(
        points: [(x: 0.70, y: 0.70)],
        strokeWidth: 0.08,
        smartPaperMatch: false,
      );

      ImageEraser.applyStrokesInPlace(page, [smartStroke, whiteoutStroke]);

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
