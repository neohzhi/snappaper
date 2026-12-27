import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:snappaper/features/documents/data/import/office_reader.dart';

/// Typesets slides and tables as PDF pages, in a background isolate.
///
/// This is a clean text rendering, not a copy of the original layout:
/// slides become one landscape page each (title, then bullet text), and
/// sheets become bordered tables. With the bundled fonts it covers Latin,
/// Cyrillic, Greek, Vietnamese and common Chinese; without them it falls
/// back to the built-in PDF fonts (Latin-1 only).
abstract final class OfficePdfBuilder {
  static const _baseFontAsset = 'assets/fonts/NotoSans-Regular.ttf';
  static const _cjkFontAsset = 'assets/fonts/NotoSansSC-Regular-Subset.ttf';

  /// Columns per table block; wider sheets continue in a second block so
  /// the text stays readable.
  static const columnsPerBlock = 8;
  static const _maxCellChars = 500;

  static Future<Uint8List?> _asset(String name) async {
    try {
      final data = await rootBundle.load(name);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null;
    }
  }

  static Future<void> buildSlides(
    List<SlideText> slides,
    String outputPath, {
    String? title,
    String emptySlideText = '(no text on this slide)',
  }) async {
    final base = await _asset(_baseFontAsset);
    final cjk = base == null ? null : await _asset(_cjkFontAsset);
    final copy = List<SlideText>.of(slides);
    await Isolate.run(
      () => _slides(copy, outputPath, title, base, cjk, emptySlideText),
    );
  }

  static Future<void> buildTables(
    List<TableData> sheets,
    String outputPath, {
    String? title,
    String Function(String name, int part, int total)? partLabel,
  }) async {
    final base = await _asset(_baseFontAsset);
    final cjk = base == null ? null : await _asset(_cjkFontAsset);
    final copy = List<TableData>.of(sheets);
    final headings = <List<String>>[
      for (final sheet in copy)
        () {
          final columns = sheet.rows.fold<int>(
            0,
            (m, r) => r.length > m ? r.length : m,
          );
          final blocks = columnBlocks(columns);
          return [
            for (var b = 0; b < blocks.length; b++)
              blocks.length == 1
                  ? sheet.name
                  : (partLabel != null
                        ? partLabel(sheet.name, b + 1, blocks.length)
                        : '${sheet.name} (part ${b + 1} of ${blocks.length})'),
          ];
        }(),
    ];
    await Isolate.run(
      () => _tables(copy, outputPath, title, base, cjk, headings),
    );
  }

  /// Column blocks of [columnsPerBlock]: (first column, one past the last).
  static List<(int, int)> columnBlocks(int columns) {
    if (columns <= 0) return const [(0, 1)];
    return [
      for (var s = 0; s < columns; s += columnsPerBlock)
        (s, s + columnsPerBlock < columns ? s + columnsPerBlock : columns),
    ];
  }

  static String _clean(String s, {required bool unicode}) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0xFEFF || r == 0x200B || r == 13) continue;
      if (r == 9) {
        b.write(' ');
      } else if (unicode) {
        if (r == 10 || r >= 32) b.writeCharCode(r);
      } else if (r == 0x2022) {
        b.write('*');
      } else if (r == 0x2013 || r == 0x2014) {
        b.write('-');
      } else if (r == 0x2018 || r == 0x2019) {
        b.write("'");
      } else if (r == 0x201C || r == 0x201D) {
        b.write('"');
      } else if (r == 0x2026) {
        b.write('...');
      } else if (r == 10 || (r >= 32 && r < 256)) {
        b.writeCharCode(r);
      } else if (r >= 256) {
        b.write('?');
      }
    }
    return b.toString();
  }

  static pw.Document _document(
    String? title,
    Uint8List? baseBytes,
    Uint8List? cjkBytes,
    void Function(pw.Document doc, pw.TextStyle style, bool unicode) fill,
  ) {
    final doc = pw.Document(title: title, creator: 'Snappaper');
    final baseFont = baseBytes != null
        ? pw.Font.ttf(ByteData.sublistView(baseBytes))
        : null;
    final cjkFont = cjkBytes != null
        ? pw.Font.ttf(ByteData.sublistView(cjkBytes))
        : null;
    final unicode = baseFont != null;
    final style = unicode
        ? pw.TextStyle(font: baseFont, fontFallback: [?cjkFont])
        : const pw.TextStyle();
    fill(doc, style, unicode);
    return doc;
  }

  static Future<void> _slides(
    List<SlideText> slides,
    String outputPath,
    String? title,
    Uint8List? baseBytes,
    Uint8List? cjkBytes,
    String emptySlideText,
  ) async {
    const format = PdfPageFormat(842, 474); // 16:9
    final doc = _document(title, baseBytes, cjkBytes, (doc, style, unicode) {
      String c(String s) => _clean(s, unicode: unicode);
      for (final slide in slides) {
        final slideTitle = slide.title?.trim() ?? '';
        doc.addPage(
          pw.MultiPage(
            pageFormat: format,
            margin: const pw.EdgeInsets.symmetric(horizontal: 48, vertical: 36),
            // A long slide flows onto the next page instead of failing.
            maxPages: 20,
            build: (_) => [
              if (slideTitle.isNotEmpty)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 14),
                  child: pw.Text(
                    c(slideTitle),
                    style: style.copyWith(
                      fontSize: 26,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                ),
              for (final line in slide.lines)
                pw.Padding(
                  padding: pw.EdgeInsets.only(
                    left: 18.0 * line.level,
                    bottom: 6,
                  ),
                  child: pw.Text(
                    c('${line.level == 0 ? '\u2022' : '-'}  ${line.text}'),
                    style: style.copyWith(fontSize: 16, lineSpacing: 2),
                  ),
                ),
              if (slide.isEmpty)
                pw.Text(
                  c(emptySlideText),
                  style: style.copyWith(fontSize: 12, color: PdfColors.grey600),
                ),
            ],
          ),
        );
      }
    });
    await File(outputPath).writeAsBytes(await doc.save(), flush: true);
  }

  static Future<void> _tables(
    List<TableData> sheets,
    String outputPath,
    String? title,
    Uint8List? baseBytes,
    Uint8List? cjkBytes,
    List<List<String>> headings,
  ) async {
    final doc = _document(title, baseBytes, cjkBytes, (doc, style, unicode) {
      String c(String s) {
        final t = s.length > _maxCellChars
            ? '${s.substring(0, _maxCellChars)}...'
            : s;
        return _clean(t, unicode: unicode);
      }

      for (var s = 0; s < sheets.length; s++) {
        final sheet = sheets[s];
        final columns = sheet.rows.fold<int>(
          0,
          (m, r) => r.length > m ? r.length : m,
        );
        final blocks = columnBlocks(columns);
        for (var b = 0; b < blocks.length; b++) {
          final (from, to) = blocks[b];
          final width = to - from;
          final heading = headings[s][b];
          final fontSize = width > 6 ? 8.0 : 10.0;
          doc.addPage(
            pw.MultiPage(
              pageFormat: width > 4
                  ? PdfPageFormat.a4.landscape
                  : PdfPageFormat.a4,
              margin: const pw.EdgeInsets.all(32),
              maxPages: 1000,
              header: (_) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 8),
                child: pw.Text(
                  c(heading),
                  style: style.copyWith(
                    fontSize: 12,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              build: (_) => [
                pw.Table(
                  border: pw.TableBorder.all(
                    width: 0.4,
                    color: PdfColors.grey500,
                  ),
                  columnWidths: {
                    for (var i = 0; i < width; i++)
                      i: const pw.FlexColumnWidth(),
                  },
                  children: [
                    for (var r = 0; r < sheet.rows.length; r++)
                      pw.TableRow(
                        repeat: r == 0,
                        decoration: r == 0
                            ? const pw.BoxDecoration(color: PdfColors.grey200)
                            : null,
                        children: [
                          for (var i = from; i < to; i++)
                            pw.Padding(
                              padding: const pw.EdgeInsets.all(3),
                              child: pw.Text(
                                i < sheet.rows[r].length
                                    ? c(sheet.rows[r][i])
                                    : '',
                                maxLines: 8,
                                style: style.copyWith(
                                  fontSize: fontSize,
                                  fontWeight: r == 0
                                      ? pw.FontWeight.bold
                                      : pw.FontWeight.normal,
                                ),
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          );
        }
      }
    });
    await File(outputPath).writeAsBytes(await doc.save(), flush: true);
  }
}
