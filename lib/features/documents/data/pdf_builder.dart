import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

/// Builds a PDF from page images (runs in a background isolate).
///
/// Each PDF page is sized to its image: A4 when the scan is roughly A4,
/// otherwise a page with the scan's own aspect ratio (receipts, ID cards,
/// landscape slides) so there are no big white bars around them.
class PdfBuilder {
  static Future<void> buildFromImages(
    List<String> imagePaths,
    String outputPath, {
    String? title,
  }) {
    final paths = List<String>.of(imagePaths);
    return Isolate.run(() => _build(paths, outputPath, title));
  }

  static Future<void> _build(
    List<String> imagePaths,
    String outputPath,
    String? title,
  ) async {
    final doc = pw.Document(
      title: title,
      creator: 'Snappaper',
      producer: 'Snappaper',
    );
    for (final path in imagePaths) {
      final bytes = await File(path).readAsBytes();
      final image = pw.MemoryImage(bytes);
      doc.addPage(
        pw.Page(
          pageFormat: _pageFormatFor(bytes),
          margin: pw.EdgeInsets.zero,
          build: (_) =>
              pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
        ),
      );
    }
    await _writeAtomically(outputPath, await doc.save());
  }

  /// Writes to a side file, then renames it over [outputPath], so a build killed halfway
  /// never leaves a truncated PDF behind.
  static Future<void> _writeAtomically(
    String outputPath,
    Uint8List data,
  ) async {
    final tmp = File(
      '$outputPath.${DateTime.now().microsecondsSinceEpoch}.tmp',
    );
    try {
      await tmp.writeAsBytes(data, flush: true);
      if (await tmp.length() != data.length) {
        throw FileSystemException('PDF was not written completely', tmp.path);
      }
      await tmp.rename(outputPath);
    } catch (_) {
      try {
        if (await tmp.exists()) await tmp.delete();
      } catch (_) {}
      rethrow;
    }
  }

  static PdfPageFormat _pageFormatFor(Uint8List bytes) {
    try {
      final info = img.findDecoderForData(bytes)?.startDecode(bytes);
      if (info == null || info.width <= 0 || info.height <= 0) {
        return PdfPageFormat.a4;
      }
      final w = info.width.toDouble();
      final h = info.height.toDouble();
      final landscape = w > h;
      final ratio = math.max(w, h) / math.min(w, h);
      final a4Ratio = PdfPageFormat.a4.height / PdfPageFormat.a4.width;
      if ((ratio - a4Ratio).abs() / a4Ratio < 0.12) {
        return landscape ? PdfPageFormat.a4.landscape : PdfPageFormat.a4;
      }
      const longSide = 842.0;
      final shortSide = longSide / ratio;
      return landscape
          ? PdfPageFormat(longSide, shortSide)
          : PdfPageFormat(shortSide, longSide);
    } catch (_) {
      return PdfPageFormat.a4;
    }
  }
}

/// Typesets plain paragraphs (from a .docx or .txt) into an A4 PDF.
///
/// With the bundled fonts (see assets/fonts) it covers Latin, Cyrillic, Greek,
/// Vietnamese and common Chinese. If the fonts are not in the app bundle it
/// falls back to the built-in PDF fonts, which only cover Latin-1 (other
/// characters become '?').
extension PdfTextBuilder on PdfBuilder {
  static const _baseFontAsset = 'assets/fonts/NotoSans-Regular.ttf';
  static const _cjkFontAsset = 'assets/fonts/NotoSansSC-Regular-Subset.ttf';

  static Future<Uint8List?> _loadAsset(String name) async {
    try {
      final data = await rootBundle.load(name);
      return data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    } catch (_) {
      return null; // font not bundled: use the Latin-1 fallback
    }
  }

  static Future<void> buildFromText(
    List<String> paragraphs,
    String outputPath, {
    String? title,
  }) async {
    final copy = List<String>.of(paragraphs);
    // Assets can only be read on the main isolate; hand the bytes over.
    final base = await _loadAsset(_baseFontAsset);
    final cjk = base == null ? null : await _loadAsset(_cjkFontAsset);
    return _buildInBackground(copy, outputPath, title, base, cjk);
  }

  static Future<void> _buildInBackground(
    List<String> paragraphs,
    String outputPath,
    String? title,
    Uint8List? base,
    Uint8List? cjk,
  ) => Isolate.run(() => _buildText(paragraphs, outputPath, title, base, cjk));

  /// Keeps every character a Unicode font can draw; drops only the ones that
  /// would break the layout.
  static String _unicode(String s) {
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0xFEFF || r == 0x200B || r == 13) continue;
      if (r == 9) {
        b.write('    ');
      } else if (r == 0xA0) {
        b.write(' ');
      } else if (r == 10 || r >= 32) {
        b.writeCharCode(r);
      }
    }
    return b.toString();
  }

  static String _latin1(String s) {
    const map = {
      '—': '-',
      '–': '-',
      '‘': "'",
      '’': "'",
      '“': '"',
      '”': '"',
      '•': '*',
      '…': '...',
      '\u00A0': ' ',
      '\t': '    ',
    };
    final b = StringBuffer();
    for (final r in s.runes) {
      if (r == 0xFEFF) continue; // byte-order mark / zero-width no-break space
      final ch = String.fromCharCode(r);
      final mapped = map[ch];
      if (mapped != null) {
        b.write(mapped);
      } else if (r == 10 || (r >= 32 && r < 256)) {
        b.write(ch);
      } else if (r >= 256) {
        b.write('?');
      }
    }
    return b.toString();
  }

  static Future<void> _buildText(
    List<String> paragraphs,
    String outputPath,
    String? title,
    Uint8List? baseBytes,
    Uint8List? cjkBytes,
  ) async {
    final doc = pw.Document(title: title, creator: 'Snappaper');
    final baseFont = baseBytes != null
        ? pw.Font.ttf(ByteData.sublistView(baseBytes))
        : null;
    final cjkFont = cjkBytes != null
        ? pw.Font.ttf(ByteData.sublistView(cjkBytes))
        : null;
    final unicode = baseFont != null;
    final style = unicode
        ? pw.TextStyle(
            font: baseFont,
            fontFallback: [?cjkFont],
            fontSize: 11,
            lineSpacing: 3,
          )
        : const pw.TextStyle(fontSize: 11, lineSpacing: 3);
    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(48),
        // The package stops at 20 pages by default; a long Word file or text
        // file would fail with "too many pages".
        maxPages: 1000,
        build: (_) => [
          for (final p in paragraphs)
            if (p.trim().isEmpty)
              pw.SizedBox(height: 8)
            else
              pw.Paragraph(
                text: unicode ? _unicode(p) : _latin1(p),
                style: style,
                margin: const pw.EdgeInsets.only(bottom: 6),
              ),
          if (paragraphs.isEmpty) pw.SizedBox(height: 8),
        ],
      ),
    );
    await File(outputPath).writeAsBytes(await doc.save(), flush: true);
  }
}
