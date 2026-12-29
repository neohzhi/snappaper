import 'dart:io';
import 'dart:ui' show Locale;

import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/features/documents/data/export/docx_builder.dart';
import 'package:snappaper/features/documents/data/export/pdf_text_layer.dart';
import 'package:snappaper/features/documents/data/export/table_export.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:snappaper/l10n/app_localizations.dart';
import 'package:path_provider/path_provider.dart';

class ExportResult {
  const ExportResult(this.file, this.mime, {this.newOcrText});
  final File file;
  final String mime;

  /// Set when OCR ran during the export and the document had no text yet, so
  /// the caller can save it (search then finds the document by its content).
  final String? newOcrText;
}

typedef OcrProgress = void Function(int page, int total);

/// Converts a scanned document into Word, Excel or plain-text files.
/// Everything runs on the device; nothing is uploaded.
class ExportService {
  static const _docxMime =
      'application/vnd.openxmlformats-officedocument.wordprocessingml.document';
  static const _xlsxMime =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

  ExportService({OcrService? ocr, this.localeResolver})
    : _ocr = ocr ?? OcrService();

  final OcrService _ocr;
  final Locale Function()? localeResolver;

  AppLocalizations get _l10n =>
      lookupSafeAppLocalizations(localeResolver?.call());

  Future<File> _target(ScannedDocument doc, String ext) async {
    final base = await getTemporaryDirectory();
    final dir = Directory('${base.path}/exports');
    await dir.create(recursive: true);
    final name = FileShare.safeBaseName(doc.title, fallback: _l10n.commonScan);
    return File('${dir.path}/$name.$ext');
  }

  /// The text of every page: read straight from the PDF when it is a digital
  /// PDF that still matches the pages (exact, instant), otherwise recognised
  /// from the page pictures.
  Future<List<OcrPage>> _pages(
    ScannedDocument doc, {
    OcrProgress? onProgress,
  }) async {
    final pdf = doc.pdfPath;
    if (pdf != null) {
      final fromPdf = await PdfTextLayer.read(
        pdf,
        expectedPages: doc.imagePaths.length,
        onProgress: onProgress,
      );
      if (fromPdf != null) return fromPdf;
    }
    return _ocr.recognizeStructured(doc.imagePaths, onProgress: onProgress);
  }

  String? _newText(ScannedDocument doc, List<OcrPage> pages) => doc.hasText
      ? null
      : OcrService.joinPages(
          pages,
          pageHeader: (n) => _l10n.ocrJoinPageHeader(n),
        );

  /// Word. With [asPictures] each page is embedded as an image (looks like the
  /// scan); otherwise the text is recognised and written as editable
  /// paragraphs.
  Future<ExportResult> toWord(
    ScannedDocument doc, {
    bool asPictures = false,
    OcrProgress? onProgress,
  }) async {
    final file = await _target(doc, 'docx');
    if (asPictures) {
      await DocxBuilder.writeImagesToFile(doc.imagePaths, file.path);
      return ExportResult(file, _docxMime);
    }
    final pages = await _pages(doc, onProgress: onProgress);
    if (pages.every((p) => p.paragraphs.isEmpty)) {
      throw StateError(_l10n.exportNoTextWord);
    }
    final bytes = await DocxBuilder.fromText([
      for (final p in pages) p.paragraphs,
    ]);
    await file.writeAsBytes(bytes, flush: true);
    return ExportResult(file, _docxMime, newOcrText: _newText(doc, pages));
  }

  /// Excel: one sheet per page that contains text.
  Future<ExportResult> toExcel(
    ScannedDocument doc, {
    OcrProgress? onProgress,
  }) async {
    final pages = await _pages(doc, onProgress: onProgress);
    final sheets = <SheetData>[];
    for (var i = 0; i < pages.length; i++) {
      final rows = TableExtractor.rows(pages[i].lines);
      if (rows.isNotEmpty) {
        sheets.add(SheetData(_l10n.exportExcelSheetName(i + 1), rows));
      }
    }
    if (sheets.isEmpty) {
      throw StateError(_l10n.exportNoTextExcel);
    }
    final file = await _target(doc, 'xlsx');
    await file.writeAsBytes(await XlsxBuilder.build(sheets), flush: true);
    return ExportResult(file, _xlsxMime, newOcrText: _newText(doc, pages));
  }

  /// Plain text (.txt). Reuses text already extracted, otherwise runs OCR.
  Future<ExportResult> toText(
    ScannedDocument doc, {
    OcrProgress? onProgress,
  }) async {
    String text;
    String? fresh;
    if (doc.hasText) {
      text = doc.ocrText!;
    } else {
      final pages = await _pages(doc, onProgress: onProgress);
      text = OcrService.joinPages(
        pages,
        pageHeader: (n) => _l10n.ocrJoinPageHeader(n),
      );
      fresh = text;
    }
    if (text.trim().isEmpty) throw StateError(_l10n.exportNoTextPlain);
    final file = await _target(doc, 'txt');
    await file.writeAsString(text, flush: true);
    return ExportResult(file, 'text/plain', newOcrText: fresh);
  }
}
