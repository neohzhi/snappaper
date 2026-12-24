import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Rect;

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:pdfrx/pdfrx.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';

/// One piece of text with its place on the page (top-left origin).
class TextRun {
  const TextRun(this.text, this.box);
  final String text;
  final Rect box;
}

/// Reads the text a digital PDF already contains, so Word / Excel / text
/// exports of such files are exact and need no OCR. Scanned PDFs (pictures
/// only) have no text layer: [read] then returns null and the caller falls
/// back to OCR.
abstract final class PdfTextLayer {
  /// Fewer characters than this in the whole file counts as "no text layer"
  /// (a stray page number on a scan must not stop OCR from running).
  static const minChars = 20;

  /// Text of every page as [OcrPage]s, or null when the PDF is missing,
  /// cannot be read, has a different page count than [expectedPages] (the
  /// pages were edited since it was made) or contains no real text.
  static Future<List<OcrPage>?> read(
    String pdfPath, {
    int? expectedPages,
    void Function(int page, int total)? onProgress,
  }) async {
    try {
      if (!File(pdfPath).existsSync()) return null;
      await pdfrxFlutterInitialize();
      final pdf = await PdfDocument.openFile(pdfPath);
      try {
        final total = pdf.pages.length;
        if (total == 0) return null;
        if (expectedPages != null && total != expectedPages) return null;
        final pages = <OcrPage>[];
        var chars = 0;
        for (var i = 0; i < total; i++) {
          onProgress?.call(i + 1, total);
          final page = pdf.pages[i];
          final text = await page.loadStructuredText(ensureLoaded: true);
          final runs = <TextRun>[
            for (final f in text.fragments)
              if (f.text.trim().isNotEmpty)
                TextRun(
                  f.text.trim(),
                  // PDF space has its origin bottom-left; flip to top-left.
                  Rect.fromLTRB(
                    f.bounds.left,
                    page.height - f.bounds.top,
                    f.bounds.right,
                    page.height - f.bounds.bottom,
                  ),
                ),
          ];
          for (final r in runs) {
            chars += r.text.length;
          }
          pages.add(pageFromRuns(runs));
        }
        return chars >= minChars ? pages : null;
      } finally {
        await pdf.dispose();
      }
    } catch (_) {
      // Encrypted, damaged or unsupported: the OCR path reports real errors.
      return null;
    }
  }

  @visibleForTesting
  static OcrPage pageFromRuns(List<TextRun> runs) {
    final lines = visualLines(runs);
    return OcrPage(
      text: [for (final l in lines) l.text].join('\n'),
      paragraphs: paragraphs(lines),
      lines: [for (final r in runs) OcrLine(r.text, r.box)],
    );
  }

  /// Joins runs that sit on the same row into lines, keeping the reading
  /// order the PDF engine decided on (so two-column pages stay in order).
  @visibleForTesting
  static List<TextLine> visualLines(List<TextRun> runs) {
    final rows = <List<TextRun>>[];
    for (final r in runs) {
      if (rows.isNotEmpty) {
        final last = rows.last;
        final anchor = last.last.box;
        final sameRow =
            (r.box.center.dy - anchor.center.dy).abs() <=
                math.max(anchor.height, 1) * 0.5 &&
            r.box.left >= anchor.left;
        if (sameRow) {
          last.add(r);
          continue;
        }
      }
      rows.add([r]);
    }
    return [
      for (final row in rows)
        TextLine(
          row.map((r) => r.text).join(' '),
          row.map((r) => r.box).reduce((a, b) => a.expandToInclude(b)),
        ),
    ];
  }

  /// Groups lines into paragraphs: a new one starts after a visible gap, or
  /// after a sentence end on a short line.
  @visibleForTesting
  static List<String> paragraphs(List<TextLine> lines) {
    if (lines.isEmpty) return const [];
    final heights = [for (final l in lines) l.box.height]..sort();
    final lineH = math.max(heights[heights.length ~/ 2], 1.0);
    final maxWidth = lines.map((l) => l.box.width).reduce(math.max);

    final out = <String>[];
    var current = StringBuffer(lines.first.text);
    for (var i = 1; i < lines.length; i++) {
      final prev = lines[i - 1];
      final cur = lines[i];
      final gap = cur.box.top - prev.box.bottom;
      final endsSentence = RegExp(r'[.!?:。！？]$').hasMatch(prev.text);
      final shortPrev = prev.box.width < maxWidth * 0.7;
      final newParagraph = gap > lineH * 0.6 || (endsSentence && shortPrev);
      if (newParagraph) {
        out.add(current.toString());
        current = StringBuffer(cur.text);
      } else {
        current
          ..write(' ')
          ..write(cur.text);
      }
    }
    out.add(current.toString());
    return out;
  }
}

class TextLine {
  const TextLine(this.text, this.box);
  final String text;
  final Rect box;
}
