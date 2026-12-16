import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:snappaper/features/documents/data/export/docx_builder.dart';
import 'package:snappaper/features/documents/data/import/office_reader.dart';
import 'package:snappaper/features/documents/data/office_pdf_builder.dart';
import 'package:snappaper/features/documents/data/pdf_builder.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';
import 'package:pdfrx/pdfrx.dart';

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

  ImportService({StorageService? storage})
    : _storage = storage ?? StorageService();

  final StorageService _storage;

  Future<ScannedDocument> importFile(
    String path, {
    String? displayName,
    void Function(String status)? onStatus,
  }) async {
    final name = displayName ?? path.split(Platform.pathSeparator).last;
    final dot = name.lastIndexOf('.');
    final ext = dot == -1 ? '' : name.substring(dot + 1).toLowerCase();
    final title = dot == -1 ? name : name.substring(0, dot);

    // Office and text files are read in full, so check them before opening.
    const readInFull = {'docx', 'pptx', 'xlsx', 'csv', 'txt'};
    if (readInFull.contains(ext)) await _checkSize(path);

    switch (ext) {
      case 'pdf':
        return _importPdf(path, title, onStatus);
      case 'docx':
      case 'txt':
        return _viaPdf(title, onStatus, (pdf) async {
          final paragraphs = ext == 'txt'
              ? CsvReader.decode(await File(path).readAsBytes()).split('\n')
              : DocxBuilder.readParagraphs(await File(path).readAsBytes());
          await PdfTextBuilder.buildFromText(paragraphs, pdf, title: title);
        });
      case 'pptx':
        return _viaPdf(title, onStatus, (pdf) async {
          final slides = await PptxReader.read(await File(path).readAsBytes());
          await OfficePdfBuilder.buildSlides(slides, pdf, title: title);
        });
      case 'xlsx':
        return _viaPdf(title, onStatus, (pdf) async {
          final sheets = await XlsxReader.read(await File(path).readAsBytes());
          await OfficePdfBuilder.buildTables(sheets, pdf, title: title);
        });
      case 'csv':
        return _viaPdf(title, onStatus, (pdf) async {
          final text = CsvReader.decode(await File(path).readAsBytes());
          final rows = CsvReader.parse(text);
          if (rows.isEmpty) throw StateError('This file has no data.');
          await OfficePdfBuilder.buildTables(
            [TableData(title, rows)],
            pdf,
            title: title,
          );
        });
      case 'jpg':
      case 'jpeg':
      case 'png':
        return _storage.persistNewScan(
          tempImagePaths: [path],
          buildPdfIfMissing: true,
          autoEnhance: true,
          title: title,
          onProgress: (p, t) => onStatus?.call('Enhancing image…'),
        );
      default:
        if (legacyOffice.contains(ext)) {
          throw StateError(
            'Old .$ext files cannot be opened here. Open it in its app and '
            'save it as .${ext}x first.',
          );
        }
        throw StateError('.$ext files are not supported yet.');
    }
  }

  /// Refuses empty files and files too big to read into memory.
  Future<void> _checkSize(String path) async {
    final length = await File(path).length();
    if (length == 0) throw StateError('This file is empty.');
    if (length > OfficeLimits.maxFileBytes) {
      throw StateError('This file is larger than 100 MB.');
    }
  }

  /// Typesets the file into a temporary PDF with [build], then imports that
  /// PDF like any other (pages become images, the PDF itself is kept).
  Future<ScannedDocument> _viaPdf(
    String title,
    void Function(String status)? onStatus,
    Future<void> Function(String pdfPath) build,
  ) async {
    onStatus?.call('Converting to PDF…');
    final tmp = await getTemporaryDirectory();
    final pdf =
        '${tmp.path}/convert_${DateTime.now().microsecondsSinceEpoch}.pdf';
    try {
      await build(pdf);
      return await _importPdf(pdf, title, onStatus);
    } finally {
      try {
        await File(pdf).delete();
      } catch (_) {}
    }
  }

  Future<ScannedDocument> _importPdf(
    String path,
    String title,
    void Function(String status)? onStatus,
  ) async {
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
        if (count == 0) throw StateError('This PDF has no pages.');
        if (count > maxPdfPages) {
          throw StateError(
            'This PDF has $count pages; the limit is $maxPdfPages. '
            'Split it into smaller files first.',
          );
        }
        final pages = <String>[];
        for (var i = 1; i <= count; i++) {
          onStatus?.call('Reading page $i of $count…');
          final page = pdf.pages[i - 1];
          // ~180 dpi, but never more than 2600 px on the long side.
          final longSide = page.width > page.height ? page.width : page.height;
          final scale = (2600 / longSide).clamp(0.5, 2.5);
          final rendered = await page.render(
            fullWidth: (page.width * scale).roundToDouble(),
            fullHeight: (page.height * scale).roundToDouble(),
            backgroundColor: 0xFFFFFFFF,
          );
          if (rendered == null) {
            throw StateError('Could not read page $i of the PDF.');
          }
          try {
            // pdfrx returns raw BGRA pixels: encode them off the UI isolate.
            final pixels = TransferableTypedData.fromList([rendered.pixels]);
            final pw = rendered.width, ph = rendered.height;
            final jpg = await Isolate.run(() => _encodeJpeg(pixels, pw, ph));
            final file = File('${work.path}/page_$i.jpg');
            await file.writeAsBytes(jpg);
            pages.add(file.path);
          } finally {
            rendered.dispose();
          }
        }
        onStatus?.call('Saving…');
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

/// BGRA8888 pixels -> JPEG (quality 90). Top level so the isolate closure only
/// captures plain numbers and bytes.
Uint8List _encodeJpeg(TransferableTypedData pixels, int width, int height) {
  final bytes = pixels.materialize().asUint8List();
  final image = img.Image.fromBytes(
    width: width,
    height: height,
    bytes: bytes.buffer,
    numChannels: 4,
    order: img.ChannelOrder.bgra,
  );
  return img.encodeJpg(image, quality: 90);
}
