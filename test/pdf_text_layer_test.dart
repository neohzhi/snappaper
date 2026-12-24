import 'dart:ui' show Rect;

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/data/export/pdf_text_layer.dart';
import 'package:snappaper/features/documents/data/export/table_export.dart';

TextRun _run(
  String text,
  double left,
  double top, {
  double w = 60,
  double h = 10,
}) => TextRun(text, Rect.fromLTWH(left, top, w, h));

void main() {
  group('visualLines', () {
    test('joins runs on one row, splits rows', () {
      final lines = PdfTextLayer.visualLines([
        _run('Hello', 10, 100),
        _run('world', 80, 101),
        _run('Next', 10, 120),
      ]);
      expect(lines.map((l) => l.text), ['Hello world', 'Next']);
    });

    test('keeps reading order for two columns (no re-sorting by height)', () {
      // Column 1 top to bottom, then column 2: the second column starts
      // higher on the page than where column 1 ended.
      final lines = PdfTextLayer.visualLines([
        _run('L1', 10, 100),
        _run('L2', 10, 120),
        _run('R1', 300, 100),
        _run('R2', 300, 120),
      ]);
      expect(lines.map((l) => l.text), ['L1', 'L2', 'R1', 'R2']);
    });

    test('empty input gives no lines', () {
      expect(PdfTextLayer.visualLines(const []), isEmpty);
    });
  });

  group('paragraphs', () {
    test('a blank gap starts a new paragraph', () {
      final lines = PdfTextLayer.visualLines([
        _run('First line', 10, 100, w: 300),
        _run('continues here', 10, 112, w: 300),
        _run('Second paragraph', 10, 150, w: 300),
      ]);
      expect(PdfTextLayer.paragraphs(lines), [
        'First line continues here',
        'Second paragraph',
      ]);
    });

    test('a sentence end on a short line starts a new paragraph', () {
      final lines = PdfTextLayer.visualLines([
        _run('A full width line of text', 10, 100, w: 400),
        _run('ends here.', 10, 112, w: 80),
        _run('New one', 10, 124, w: 400),
      ]);
      expect(PdfTextLayer.paragraphs(lines), [
        'A full width line of text ends here.',
        'New one',
      ]);
    });

    test('no lines, no paragraphs', () {
      expect(PdfTextLayer.paragraphs(const []), isEmpty);
    });
  });

  test('a page built from runs feeds the table extractor', () {
    final page = PdfTextLayer.pageFromRuns([
      _run('Item', 10, 100, w: 40),
      _run('Qty', 200, 100, w: 30),
      _run('Pens', 10, 115, w: 40),
      _run('4', 200, 115, w: 10),
      _run('Ink', 10, 130, w: 30),
      _run('9', 200, 130, w: 10),
    ]);
    expect(page.text, contains('Pens'));
    final rows = TableExtractor.rows(page.lines);
    expect(rows.length, 3);
    expect(rows.first, containsAll(['Item', 'Qty']));
    expect(rows[1], containsAll(['Pens', '4']));
  });
}
