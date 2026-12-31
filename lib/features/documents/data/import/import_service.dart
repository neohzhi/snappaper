import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/documents/data/export/docx_builder.dart';
import 'package:snappaper/features/documents/data/import/office_reader.dart';
import 'package:snappaper/features/documents/data/office_pdf_builder.dart';
import 'package:snappaper/features/documents/data/pdf_builder.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/l10n/app_localizations.dart';
import 'package:flutter/services.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/native/native_codec.dart';
import 'package:snappaper/core/perf/import_tuning.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

/// Thrown when the user cancels an in-progress import.
class ImportCancelledException implements Exception {
  const ImportCancelledException();
}

/// Brings outside files into the library as scanned documents, so every tool
/// (filters, OCR, Word/Excel export, split, merge) works on them.
///
///  - PDF  -> pages are rendered to images; the original PDF is kept as is
///  - DOCX / TXT / PPTX / XLSX / CSV -> typeset into a PDF first (text and
///    tables, no original layout), then as a PDF
///  - JPG / PNG -> enhanced and wrapped into a PDF
class ImportService {
  static const supported = [
    'pdf',
    'docx',
    'pptx',
    'xlsx',
    'csv',
    'txt',
    'jpg',
    'jpeg',
    'png',
  ];

  /// Older binary Office formats cannot be read on the device. Named here so
  /// the message can say what to do instead of a vague "not supported".
  static const legacyOffice = {'doc', 'ppt', 'xls'};

  /// Lower-case extension of [name] without the dot, or null when it has none.
  static String? extensionOf(String name) {
    final dot = name.lastIndexOf('.');
    if (dot <= 0 || dot == name.length - 1) return null;
    return name.substring(dot + 1).toLowerCase();
  }

  /// Every page is rendered to an image, so very long PDFs would exhaust
  /// memory and storage. Refuse them clearly instead of importing half.
  static const maxPdfPages = 150;

  ImportService({StorageService? storage, this.localeResolver})
    : _storage = storage ?? StorageService();

  final StorageService _storage;
  final Locale Function()? localeResolver;

  AppLocalizations get _l10n =>
      lookupSafeAppLocalizations(localeResolver?.call());

  void _checkCancelled(bool Function()? isCancelled) {
    if (isCancelled?.call() ?? false) throw const ImportCancelledException();
  }

  Future<ScannedDocument> importFile(
    String path, {
    String? displayName,
    void Function(String status)? onStatus,
    bool Function()? isCancelled,
  }) async {
    _checkCancelled(isCancelled);
    final name = displayName ?? path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final ext = dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
    final title = dot == -1 ? name : name.substring(0, dot);

    // Office and text files are read in full, so check them before opening.
    const readInFull = {'docx', 'pptx', 'xlsx', 'csv', 'txt'};
    if (readInFull.contains(ext)) await _checkSize(path);
    _checkCancelled(isCancelled);

    switch (ext) {
      case 'pdf':
        return _importPdf(path, title, onStatus, isCancelled: isCancelled);
      case 'docx':
      case 'txt':
        return _viaPdf(title, onStatus, (pdf) async {
          final isTxt = ext == 'txt';
          final messages = OfficeMessages.fromL10n(_l10n);
          final paragraphs = await Isolate.run(() async {
            final bytes = await File(path).readAsBytes();
            return isTxt
                ? CsvReader.decode(bytes).split('\n')
                : DocxBuilder.readParagraphs(bytes, messages: messages);
          });
          _checkCancelled(isCancelled);
          await PdfTextBuilder.buildFromText(paragraphs, pdf, title: title);
        }, isCancelled: isCancelled);
      case 'pptx':
        return _viaPdf(title, onStatus, (pdf) async {
          final l10n = _l10n;
          final messages = OfficeMessages.fromL10n(l10n);
          final slides = await PptxReader.read(
            await File(path).readAsBytes(),
            messages: messages,
          );
          _checkCancelled(isCancelled);
          await OfficePdfBuilder.buildSlides(
            slides,
            pdf,
            title: title,
            emptySlideText: l10n.officeEmptySlide,
          );
        }, isCancelled: isCancelled);
      case 'xlsx':
        return _viaPdf(title, onStatus, (pdf) async {
          final l10n = _l10n;
          final messages = OfficeMessages.fromL10n(l10n);
          final sheets = await XlsxReader.read(
            await File(path).readAsBytes(),
            messages: messages,
          );
          _checkCancelled(isCancelled);
          await OfficePdfBuilder.buildTables(
            sheets,
            pdf,
            title: title,
            partLabel: (name, part, total) =>
                l10n.officePartOfTotal(name, part, total),
          );
        }, isCancelled: isCancelled);
      case 'csv':
        return _viaPdf(title, onStatus, (pdf) async {
          final l10n = _l10n;
          final truncated = l10n.officeRowsTruncated(
            OfficeLimits.maxRowsPerSheet,
          );
          final rows = await Isolate.run(() async {
            final text = CsvReader.decode(await File(path).readAsBytes());
            return CsvReader.parse(text, rowsTruncatedMessage: truncated);
          });
          _checkCancelled(isCancelled);
          if (rows.isEmpty) throw StateError(l10n.importFileNoData);
          await OfficePdfBuilder.buildTables(
            [TableData(title, rows)],
            pdf,
            title: title,
            partLabel: (name, part, total) =>
                l10n.officePartOfTotal(name, part, total),
          );
        }, isCancelled: isCancelled);
      case 'jpg':
      case 'jpeg':
      case 'png':
        _checkCancelled(isCancelled);
        return _storage.persistNewScan(
          tempImagePaths: [path],
          autoEnhance: true,
          title: title,
          onProgress: (p, t) => onStatus?.call(_l10n.importEnhancingImage),
        );
      default:
        if (legacyOffice.contains(ext)) {
          throw StateError(_l10n.importOldOfficeUnsupported(ext, '${ext}x'));
        }
        throw StateError(_l10n.importUnsupportedExt(ext));
    }
  }

  /// Refuses empty files and files too big to read into memory.
  Future<void> _checkSize(String path) async {
    final length = await File(path).length();
    if (length == 0) throw StateError(_l10n.importFileEmpty);
    if (length > OfficeLimits.maxFileBytes) {
      throw StateError(_l10n.homeFileTooLarge);
    }
  }

  /// Typesets the file into a temporary PDF with [build], then imports that
  /// PDF like any other (pages become images, the PDF itself is kept).
  Future<ScannedDocument> _viaPdf(
    String title,
    void Function(String status)? onStatus,
    Future<void> Function(String pdfPath) build, {
    bool Function()? isCancelled,
  }) async {
    _checkCancelled(isCancelled);
    onStatus?.call(_l10n.importConvertingPdf);
    final tmp = await getTemporaryDirectory();
    final pdf =
        '${tmp.path}/convert_${DateTime.now().microsecondsSinceEpoch}.pdf';
    try {
      await build(pdf);
      _checkCancelled(isCancelled);
      return await _importPdf(pdf, title, onStatus, isCancelled: isCancelled);
    } finally {
      try {
        await File(pdf).delete();
      } catch (_) {}
    }
  }

  Future<ScannedDocument> _importPdf(
    String path,
    String title,
    void Function(String status)? onStatus, {
    bool Function()? isCancelled,
  }) async {
    _checkCancelled(isCancelled);
    final tmp = await getTemporaryDirectory();
    final work = Directory(
      '${tmp.path}/import_${DateTime.now().microsecondsSinceEpoch}',
    );
    await work.create(recursive: true);
    try {
      await pdfrxFlutterInitialize();
      final pdf = await PdfDocument.openFile(path);
      try {
        final count = pdf.pages.length;
        if (count == 0) throw StateError(_l10n.importPdfNoPages);
        if (count > maxPdfPages) {
          throw StateError(_l10n.importPdfTooManyPages(count, maxPdfPages));
        }
        final pages = <String>[];
        // Pages are read one at a time (the PDF engine is single-threaded)
        // and saved as pictures several at a time.
        final token = RootIsolateToken.instance;
        final native = ImportTuning.nativeCodec;
        final encoding = <Future<void>>{};
        (Object, StackTrace)? failure;
        try {
          for (var i = 1; i <= count && failure == null; i++) {
            _checkCancelled(isCancelled);
            onStatus?.call(_l10n.importReadingPdfPage(i, count));
            final page = pdf.pages[i - 1];
            // ~180 dpi, but never more than 2600 px on the long side.
            final longSide = math.max(page.width, page.height);
            final scale = (2600 / longSide).clamp(0.5, 2.5);
            final rendered = await page.render(
              fullWidth: (page.width * scale).roundToDouble(),
              fullHeight: (page.height * scale).roundToDouble(),
              backgroundColor: 0xFFFFFFFF,
            );
            if (rendered == null) {
              throw StateError(_l10n.importPdfPageFailed(i));
            }
            final path = '${work.path}/page_$i.jpg';
            pages.add(path);
            late final Future<void> job;
            try {
              job =
                  _writeJpeg(
                        TransferableTypedData.fromList([rendered.pixels]),
                        rendered.width,
                        rendered.height,
                        path,
                        token,
                        native,
                      )
                      .catchError((Object e, StackTrace st) {
                        failure ??= (e, st);
                      })
                      .whenComplete(() => encoding.remove(job));
            } finally {
              rendered.dispose();
            }
            encoding.add(job);
            if (encoding.length >= ImportTuning.workers) {
              await Future.any(encoding);
            }
          }
        } finally {
          // Before the work folder is removed.
          await Future.wait(List.of(encoding));
        }
        _checkCancelled(isCancelled);
        if (failure case (final error, final stack)) {
          Error.throwWithStackTrace(error, stack);
        }
        _checkCancelled(isCancelled);
        onStatus?.call(_l10n.commonSaving);
        return await _storage.persistNewScan(
          tempImagePaths: pages,
          tempPdfPath: path,
          title: title,
        );
      } finally {
        await pdf.dispose();
      }
    } finally {
      try {
        await work.delete(recursive: true);
      } catch (_) {}
    }
  }
}

/// BGRA8888 pixels -> a JPEG file, on another isolate, with the phone's own
/// encoder where there is one. Top level so the isolate is sent only what it
/// needs.
Future<void> _writeJpeg(
  TransferableTypedData pixels,
  int width,
  int height,
  String path,
  RootIsolateToken? token,
  bool native,
) => Isolate.run(() async {
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: pixels.materialize(),
    numChannels: 4,
    order: img.ChannelOrder.bgra,
  );
  if (native) {
    NativeCodec.prepareIsolate(token);
    final rgb = image.convert(numChannels: 3);
    if (await NativeCodec.encodeJpeg(rgb, path, quality: 90)) return;
  }
  await File(path).writeAsBytes(img.encodeJpg(image, quality: 90));
});
