import 'dart:convert';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:snappaper/l10n/app_localizations.dart';
import 'package:xml/xml.dart';

/// Sendable localized strings for Office/CSV parsing inside background isolates.
class OfficeMessages {
  const OfficeMessages({
    this.fileTooLarge = 'This file is too large to convert on the device.',
    this.partDamaged = 'Part of this file is damaged or too large to read.',
    this.powerPointEmpty = 'This PowerPoint file is empty or damaged.',
    this.excelEmpty = 'This Excel file is empty or damaged.',
    this.wordEmpty = 'This Word file is empty or damaged.',
    this.powerPointPassword =
        'This PowerPoint file is password-protected or in an old format. '
        'Remove the password, or save it in the newer format, then try again.',
    this.excelPassword =
        'This Excel file is password-protected or in an old format. '
        'Remove the password, or save it in the newer format, then try again.',
    this.wordPassword =
        'This Word file is password-protected or in an old format. '
        'Remove the password, or save it in the newer format, then try again.',
    this.powerPointInvalid = 'This is not a valid PowerPoint file.',
    this.excelInvalid = 'This is not a valid Excel file.',
    this.wordInvalid = 'This is not a valid Word file.',
    this.powerPointDamaged =
        'This PowerPoint file is damaged and cannot be read.',
    this.excelDamaged = 'This Excel file is damaged and cannot be read.',
    this.wordDamaged = 'This Word file is damaged and cannot be read.',
    this.noSlides = 'No slides were found in this presentation.',
    this.tooManySlidesTemplate =
        'This presentation has {count} slides; the limit is {max}.',
    this.noSlideText =
        'No text was found on these slides. They may contain only pictures.',
    this.noWorkbookData = 'No data was found in this workbook.',
    this.defaultSheetTemplate = 'Sheet {number}',
    this.rowsTruncated =
        '… rows after ${OfficeLimits.maxRowsPerSheet} are not shown',
  });

  factory OfficeMessages.fromL10n(AppLocalizations l10n) => OfficeMessages(
    fileTooLarge: l10n.officeFileTooLarge,
    partDamaged: l10n.officePartDamaged,
    powerPointEmpty: l10n.officePackageEmpty('PowerPoint'),
    excelEmpty: l10n.officePackageEmpty('Excel'),
    wordEmpty: l10n.officePackageEmpty('Word'),
    powerPointPassword: l10n.officePasswordProtected('PowerPoint'),
    excelPassword: l10n.officePasswordProtected('Excel'),
    wordPassword: l10n.officePasswordProtected('Word'),
    powerPointInvalid: l10n.officeInvalidFile('PowerPoint'),
    excelInvalid: l10n.officeInvalidFile('Excel'),
    wordInvalid: l10n.officeInvalidFile('Word'),
    powerPointDamaged: l10n.officeDamagedFile('PowerPoint'),
    excelDamaged: l10n.officeDamagedFile('Excel'),
    wordDamaged: l10n.officeDamagedFile('Word'),
    noSlides: l10n.officeNoSlides,
    tooManySlidesTemplate: l10n.officeTooManySlides(999991, 999992),
    noSlideText: l10n.officeNoSlideText,
    noWorkbookData: l10n.officeNoWorkbookData,
    defaultSheetTemplate: l10n.officeDefaultSheetName(999993),
    rowsTruncated: l10n.officeRowsTruncated(OfficeLimits.maxRowsPerSheet),
  );

  final String fileTooLarge;
  final String partDamaged;
  final String powerPointEmpty;
  final String excelEmpty;
  final String wordEmpty;
  final String powerPointPassword;
  final String excelPassword;
  final String wordPassword;
  final String powerPointInvalid;
  final String excelInvalid;
  final String wordInvalid;
  final String powerPointDamaged;
  final String excelDamaged;
  final String wordDamaged;
  final String noSlides;
  final String tooManySlidesTemplate;
  final String noSlideText;
  final String noWorkbookData;
  final String defaultSheetTemplate;
  final String rowsTruncated;

  String tooManySlides(int count, int max) => tooManySlidesTemplate
      .replaceAll('999991', '$count')
      .replaceAll('999992', '$max')
      .replaceAll('{count}', '$count')
      .replaceAll('{max}', '$max');

  String defaultSheetName(int number) => defaultSheetTemplate
      .replaceAll('999993', '$number')
      .replaceAll('{number}', '$number');
}

/// Safety limits for files opened on the device.
abstract final class OfficeLimits {
  /// Largest file accepted before anything is read (bytes).
  static const maxFileBytes = 100 * 1024 * 1024;

  /// Largest single XML part once unzipped. Guards against "zip bombs".
  static const maxPartBytes = 60 * 1024 * 1024;

  /// Cumulative decompressed XML budget across all parts of one package.
  static const maxTotalBytes = 100 * 1024 * 1024;

  static const maxSlides = 150;
  static const maxRowsPerSheet = 3000;
  static const maxColumns = 60;
}

class _ByteBudget {
  _ByteBudget(this.messages);
  final OfficeMessages messages;
  int _used = 0;

  void add(int bytes) {
    if (bytes < 0 || bytes > OfficeLimits.maxPartBytes) {
      throw StateError(messages.fileTooLarge);
    }
    _used += bytes;
    if (_used > OfficeLimits.maxTotalBytes) {
      throw StateError(messages.fileTooLarge);
    }
  }
}

/// Reads an archive entry safely, guarding against Zip64 negative sizes,
/// oversized stored entries, cumulative decompression bloat, and cached RAM.
Uint8List readOfficePartBytes(
  Archive archive,
  String name, {
  int? maxBytes,
  OfficeMessages messages = const OfficeMessages(),
}) {
  final file = archive.findFile(name);
  if (file == null) {
    throw FormatException('Missing required part: $name');
  }
  return _readEntryBytes(
    file,
    limit: maxBytes ?? OfficeLimits.maxPartBytes,
    messages: messages,
  );
}

Uint8List _readEntryBytes(
  ArchiveFile file, {
  required int limit,
  _ByteBudget? budget,
  OfficeMessages messages = const OfficeMessages(),
}) {
  // Zip64 stores 64-bit unsigned sizes into signed Dart int: values >= 2^63
  // become negative and bypass both file.size > limit and archive's outputLimit.
  if (file.size < 0 || file.size > limit) {
    throw StateError(messages.fileTooLarge);
  }
  try {
    final out = OutputMemoryStream();
    file.writeContent(out, freeMemory: true);
    final bytes = out.getBytes();
    if (bytes.length > limit) {
      throw StateError(messages.fileTooLarge);
    }
    budget?.add(bytes.length);
    file.clear();
    return bytes;
  } on StateError {
    rethrow;
  } catch (_) {
    throw StateError(messages.partDamaged);
  }
}

/// One line on a slide; [level] is the bullet depth (0 = top).
class SlideLine {
  const SlideLine(this.text, {this.level = 0});
  final String text;
  final int level;
}

class SlideText {
  const SlideText({this.title, this.lines = const []});
  final String? title;
  final List<SlideLine> lines;
  bool get isEmpty => (title == null || title!.trim().isEmpty) && lines.isEmpty;
}

/// A sheet of plain cell text (also used for CSV files).
class TableData {
  const TableData(this.name, this.rows);
  final String name;
  final List<List<String>> rows;
}

// -- Shared helpers ---------------------------------------------------------

/// Opens an Office Open XML file (a zip). Gives plain messages for the
/// cases people actually hit: password-protected, old binary format, not an
/// Office file, damaged.
Archive openOfficePackage(
  Uint8List bytes, {
  required String kind,
  OfficeMessages messages = const OfficeMessages(),
}) {
  if (bytes.length < 4) {
    throw StateError(switch (kind) {
      'Excel' => messages.excelEmpty,
      'Word' => messages.wordEmpty,
      _ => messages.powerPointEmpty,
    });
  }
  final ole =
      bytes[0] == 0xD0 &&
      bytes[1] == 0xCF &&
      bytes[2] == 0x11 &&
      bytes[3] == 0xE0;
  if (ole) {
    throw StateError(switch (kind) {
      'Excel' => messages.excelPassword,
      'Word' => messages.wordPassword,
      _ => messages.powerPointPassword,
    });
  }
  if (bytes[0] != 0x50 || bytes[1] != 0x4B) {
    throw StateError(switch (kind) {
      'Excel' => messages.excelInvalid,
      'Word' => messages.wordInvalid,
      _ => messages.powerPointInvalid,
    });
  }
  try {
    return ZipDecoder().decodeBytes(bytes);
  } catch (_) {
    throw StateError(switch (kind) {
      'Excel' => messages.excelDamaged,
      'Word' => messages.wordDamaged,
      _ => messages.powerPointDamaged,
    });
  }
}

final Expando<_ByteBudget> _budgets = Expando<_ByteBudget>('officeBudget');

XmlDocument? _part(
  Archive archive,
  String name, {
  OfficeMessages messages = const OfficeMessages(),
}) {
  final file = archive.findFile(name);
  if (file == null) return null;
  final budget = _budgets[archive] ??= _ByteBudget(messages);
  final bytes = _readEntryBytes(
    file,
    limit: OfficeLimits.maxPartBytes,
    budget: budget,
    messages: messages,
  );
  try {
    return XmlDocument.parse(utf8.decode(bytes, allowMalformed: true));
  } on XmlException {
    throw StateError(messages.partDamaged);
  }
}

/// id -> target for a relationships (.rels) file; empty when it is missing.
Map<String, String> _relationships(
  Archive archive,
  String relsPath, {
  OfficeMessages messages = const OfficeMessages(),
}) {
  final doc = _part(archive, relsPath, messages: messages);
  if (doc == null) return const {};
  final map = <String, String>{};
  for (final e in doc.rootElement.childElements) {
    if (e.name.local != 'Relationship') continue;
    final id = e.getAttribute('Id');
    final target = e.getAttribute('Target');
    if (id != null && target != null) map[id] = target;
  }
  return map;
}

/// Turns a relationship target into a path inside the zip.
String _resolve(String baseDir, String target) {
  if (target.startsWith('/')) return target.substring(1);
  final parts = baseDir.split('/').where((p) => p.isNotEmpty).toList();
  for (final seg in target.split('/')) {
    if (seg == '..') {
      if (parts.isNotEmpty) parts.removeLast();
    } else if (seg.isNotEmpty && seg != '.') {
      parts.add(seg);
    }
  }
  return parts.join('/');
}

Iterable<XmlElement> _byLocal(XmlElement e, String local) =>
    e.descendantElements.where((x) => x.name.local == local);

Iterable<XmlElement> _childrenByLocal(XmlElement e, String local) =>
    e.childElements.where((x) => x.name.local == local);

// -- PowerPoint ---------------------------------------------------------

/// Reads the text of a .pptx: titles, bullet text (with depth) and table
/// rows, in the order the slides are shown. Pictures, charts and animations
/// are not reproduced.
abstract final class PptxReader {
  static const _skipPlaceholders = {'sldNum', 'ftr', 'dt', 'hdr'};

  /// Parsing can take a moment on a big deck, so it runs off the UI isolate.
  static Future<List<SlideText>> read(
    Uint8List bytes, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final transferable = TransferableTypedData.fromList([bytes]);
    return Isolate.run(
      () => parse(transferable.materialize().asUint8List(), messages: messages),
    );
  }

  static List<SlideText> parse(
    Uint8List bytes, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final archive = openOfficePackage(
      bytes,
      kind: 'PowerPoint',
      messages: messages,
    );
    final paths = _slidePaths(archive, messages: messages);
    if (paths.isEmpty) {
      throw StateError(messages.noSlides);
    }
    if (paths.length > OfficeLimits.maxSlides) {
      throw StateError(
        messages.tooManySlides(paths.length, OfficeLimits.maxSlides),
      );
    }
    final slides = <SlideText>[];
    for (final path in paths) {
      final doc = _part(archive, path, messages: messages);
      slides.add(doc == null ? const SlideText() : slide(doc));
    }
    if (slides.every((s) => s.isEmpty)) {
      throw StateError(messages.noSlideText);
    }
    return slides;
  }

  /// Slide files in display order: the order in presentation.xml, not the
  /// file numbers (reordered slides keep their old file names).
  static List<String> _slidePaths(
    Archive archive, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final pres = _part(archive, 'ppt/presentation.xml', messages: messages);
    final rels = _relationships(
      archive,
      'ppt/_rels/presentation.xml.rels',
      messages: messages,
    );
    final ordered = <String>[];
    if (pres != null) {
      for (final id in _byLocal(pres.rootElement, 'sldId')) {
        for (final a in id.attributes) {
          final target = rels[a.value];
          if (target != null) {
            ordered.add(_resolve('ppt', target));
            break;
          }
        }
      }
    }
    final existing = ordered.where((p) => archive.findFile(p) != null).toList();
    if (existing.isNotEmpty) return existing;

    // No usable order: fall back to the numbers in the file names.
    final re = RegExp(r'^ppt/slides/slide(\d+)\.xml$');
    final found = <(int, String)>[];
    for (final f in archive.files) {
      final m = re.firstMatch(f.name);
      if (m != null) found.add((int.parse(m.group(1)!), f.name));
    }
    found.sort((a, b) => a.$1.compareTo(b.$1));
    return [for (final f in found) f.$2];
  }

  static SlideText slide(XmlDocument doc) {
    String? title;
    final lines = <SlideLine>[];
    for (final e in doc.rootElement.descendantElements) {
      final n = e.name.local;
      if (n != 'sp' && n != 'graphicFrame') continue;
      // Slides with "alternate content" repeat each shape in a fallback copy.
      if (e.ancestorElements.any((a) => a.name.local == 'Fallback')) continue;

      if (n == 'graphicFrame') {
        for (final tr in _byLocal(e, 'tr')) {
          final cells = [
            for (final tc in _childrenByLocal(tr, 'tc')) _paragraphsText(tc),
          ];
          if (cells.any((c) => c.isNotEmpty)) {
            lines.add(SlideLine(cells.join(' | ')));
          }
        }
        continue;
      }

      final phType = _byLocal(e, 'ph').firstOrNull?.getAttribute('type');
      if (_skipPlaceholders.contains(phType)) continue;
      final paragraphs = <SlideLine>[];
      for (final p in _byLocal(e, 'p')) {
        final text = _runText(p).trim();
        if (text.isEmpty) continue;
        final lvl = int.tryParse(
          _childrenByLocal(p, 'pPr').firstOrNull?.getAttribute('lvl') ?? '',
        );
        paragraphs.add(SlideLine(text, level: (lvl ?? 0).clamp(0, 5).toInt()));
      }
      if (paragraphs.isEmpty) continue;
      if ((phType == 'title' || phType == 'ctrTitle') && title == null) {
        title = paragraphs.map((l) => l.text).join(' ');
      } else {
        lines.addAll(paragraphs);
      }
    }
    return SlideText(title: title, lines: lines);
  }

  static String _paragraphsText(XmlElement cell) =>
      [for (final p in _byLocal(cell, 'p')) _runText(p).trim()]
          .where((t) => t.isNotEmpty)
          .join(' ');

  static String _runText(XmlElement p) {
    final b = StringBuffer();
    for (final e in p.descendantElements) {
      switch (e.name.local) {
        case 't':
          b.write(e.innerText);
        case 'br':
        case 'tab':
          b.write(' ');
      }
    }
    return b.toString();
  }
}

// -- Excel --------------------------------------------------------------

/// Reads the visible sheets of an .xlsx as plain text cells. Formulas show
/// their last saved result; dates are written as yyyy-MM-dd. Number formats
/// (currency, percent), colours and merged cells are not reproduced.
abstract final class XlsxReader {
  static Future<List<TableData>> read(
    Uint8List bytes, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final transferable = TransferableTypedData.fromList([bytes]);
    return Isolate.run(
      () => parse(transferable.materialize().asUint8List(), messages: messages),
    );
  }

  static List<TableData> parse(
    Uint8List bytes, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final archive = openOfficePackage(bytes, kind: 'Excel', messages: messages);
    final wb = _part(archive, 'xl/workbook.xml', messages: messages);
    if (wb == null) {
      throw StateError(messages.excelInvalid);
    }
    final rels = _relationships(
      archive,
      'xl/_rels/workbook.xml.rels',
      messages: messages,
    );
    final date1904 = _byLocal(wb.rootElement, 'workbookPr').any(
      (e) =>
          e.getAttribute('date1904') == '1' ||
          e.getAttribute('date1904') == 'true',
    );
    final shared = _sharedStrings(archive, messages: messages);
    final dateStyles = _dateStyles(archive, messages: messages);

    final out = <TableData>[];
    var index = 0;
    for (final s in _byLocal(wb.rootElement, 'sheet')) {
      index++;
      final state = s.getAttribute('state');
      if (state == 'hidden' || state == 'veryHidden') continue;
      String? target;
      for (final a in s.attributes) {
        final t = rels[a.value];
        if (t != null) {
          target = t;
          break;
        }
      }
      if (target == null) continue;
      final doc = _part(archive, _resolve('xl', target), messages: messages);
      if (doc == null) continue;
      final name = (s.getAttribute('name') ?? '').trim();
      final rows = _sheetRows(
        doc,
        shared,
        dateStyles,
        date1904,
        messages: messages,
      );
      if (rows.isEmpty) continue;
      out.add(
        TableData(name.isEmpty ? messages.defaultSheetName(index) : name, rows),
      );
    }
    if (out.isEmpty) {
      throw StateError(messages.noWorkbookData);
    }
    return out;
  }

  static List<String> _sharedStrings(
    Archive archive, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final doc = _part(archive, 'xl/sharedStrings.xml', messages: messages);
    if (doc == null) return const [];
    return [
      for (final si in _childrenByLocal(doc.rootElement, 'si')) _siText(si),
    ];
  }

  /// Text of a string item, skipping phonetic (furigana) runs.
  static String _siText(XmlElement si) {
    final b = StringBuffer();
    for (final c in si.childElements) {
      switch (c.name.local) {
        case 't':
          b.write(c.innerText);
        case 'r':
          for (final t in _childrenByLocal(c, 't')) {
            b.write(t.innerText);
          }
      }
    }
    return b.toString();
  }

  /// For each cell style number: does it show a date or time?
  static List<bool> _dateStyles(
    Archive archive, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final doc = _part(archive, 'xl/styles.xml', messages: messages);
    if (doc == null) return const [];
    final custom = <int, String>{};
    for (final f in _byLocal(doc.rootElement, 'numFmt')) {
      final id = int.tryParse(f.getAttribute('numFmtId') ?? '');
      final code = f.getAttribute('formatCode');
      if (id != null && code != null) custom[id] = code;
    }
    final xfs = _byLocal(doc.rootElement, 'cellXfs').firstOrNull;
    if (xfs == null) return const [];
    return [
      for (final xf in _childrenByLocal(xfs, 'xf'))
        isDateFormat(
          int.tryParse(xf.getAttribute('numFmtId') ?? '') ?? 0,
          custom[int.tryParse(xf.getAttribute('numFmtId') ?? '') ?? 0],
        ),
    ];
  }

  static bool isDateFormat(int id, String? code) {
    if ((id >= 14 && id <= 22) || (id >= 45 && id <= 47)) return true;
    if (code == null) return false;
    final stripped = code
        .replaceAll(RegExp(r'"[^"]*"'), '')
        .replaceAll(RegExp(r'\[[^\]]*\]'), '')
        .replaceAll(RegExp(r'\\.'), '')
        .replaceAll(RegExp(r'[_*].'), '');
    return RegExp(r'[ymdhs]', caseSensitive: false).hasMatch(stripped);
  }

  static List<List<String>> _sheetRows(
    XmlDocument doc,
    List<String> shared,
    List<bool> dateStyles,
    bool date1904, {
    OfficeMessages messages = const OfficeMessages(),
  }) {
    final data = _byLocal(doc.rootElement, 'sheetData').firstOrNull;
    if (data == null) return const [];
    final byRow = <int, List<String>>{};
    var nextRow = 0;
    var truncated = false;
    for (final row in _childrenByLocal(data, 'row')) {
      final r = int.tryParse(row.getAttribute('r') ?? '');
      final rowIndex = (r != null && r > 0) ? r - 1 : nextRow;
      nextRow = rowIndex + 1;
      if (rowIndex >= OfficeLimits.maxRowsPerSheet) {
        truncated = true;
        break;
      }
      final cells = <String>[];
      var nextCol = 0;
      for (final c in _childrenByLocal(row, 'c')) {
        var col = columnIndex(c.getAttribute('r') ?? '');
        if (col < 0) col = nextCol;
        nextCol = col + 1;
        if (col >= OfficeLimits.maxColumns) continue;
        final value = _cell(c, shared, dateStyles, date1904);
        if (value.isEmpty) continue;
        while (cells.length <= col) {
          cells.add('');
        }
        cells[col] = value;
      }
      if (cells.any((v) => v.isNotEmpty)) byRow[rowIndex] = cells;
    }
    if (byRow.isEmpty) return const [];
    final keys = byRow.keys.toList()..sort();
    final rows = <List<String>>[];
    var previous = keys.first;
    for (final k in keys) {
      if (k - previous > 1) rows.add(const []); // keep one blank row
      rows.add(byRow[k]!);
      previous = k;
    }
    if (truncated) {
      rows.add([messages.rowsTruncated]);
    }
    return rows;
  }

  /// "B3" -> 1, "AA1" -> 26. -1 when there are no letters.
  static int columnIndex(String ref) {
    var n = 0;
    for (final c in ref.codeUnits) {
      if (c >= 65 && c <= 90) {
        n = n * 26 + (c - 64);
      } else if (c >= 97 && c <= 122) {
        n = n * 26 + (c - 96);
      } else {
        break;
      }
    }
    return n - 1;
  }

  static String _cell(
    XmlElement c,
    List<String> shared,
    List<bool> dateStyles,
    bool date1904,
  ) {
    final type = c.getAttribute('t');
    final v = _childrenByLocal(c, 'v').firstOrNull?.innerText;
    switch (type) {
      case 's':
        final i = int.tryParse(v ?? '');
        return (i != null && i >= 0 && i < shared.length) ? shared[i] : '';
      case 'inlineStr':
        final is_ = _childrenByLocal(c, 'is').firstOrNull;
        return is_ != null ? _siText(is_) : (v ?? '');
      case 'str':
      case 'e':
      case 'd':
        return v ?? '';
      case 'b':
        return v == '1' ? 'TRUE' : 'FALSE';
      default:
        if (v == null || v.trim().isEmpty) return '';
        final d = double.tryParse(v);
        if (d == null) return v;
        final style = int.tryParse(c.getAttribute('s') ?? '');
        final isDate = style != null && style >= 0 && style < dateStyles.length
            ? dateStyles[style]
            : false;
        return (isDate ? serialToDate(d, date1904: date1904) : null) ??
            formatNumber(d);
    }
  }

  /// 3.0 -> "3", 0.30000000000000004 -> "0.3".
  static String formatNumber(double d) {
    if (d.isNaN || d.isInfinite) return d.toString();
    if (d == d.truncateToDouble() && d.abs() < 1e15) {
      return d.toInt().toString();
    }
    return double.parse(d.toStringAsPrecision(12)).toString();
  }

  /// Excel day number -> "yyyy-MM-dd" (plus " HH:mm" when it has a time).
  /// Null when the number is not a plausible date.
  static String? serialToDate(double serial, {bool date1904 = false}) {
    if (serial.isNaN || serial < 0 || serial > 2958465) return null;
    var days = serial.floor();
    var minutes = ((serial - days) * 24 * 60).round();
    // Carry rounded midnight (e.g., 23:59:51 -> 1440 min) into the next day
    // for date+time values while leaving time-only values (days == 0) as 00:00.
    if (days > 0 && minutes >= 1440) {
      days += minutes ~/ 1440;
      minutes %= 1440;
    }
    String two(int n) => n.toString().padLeft(2, '0');
    final time = '${two(minutes ~/ 60 % 24)}:${two(minutes % 60)}';
    if (days == 0) return time; // time of day only
    final base = date1904 ? DateTime.utc(1904) : DateTime.utc(1899, 12, 30);
    final date = base.add(Duration(days: days));
    final text =
        '${date.year.toString().padLeft(4, '0')}-'
        '${two(date.month)}-${two(date.day)}';
    return minutes == 0 ? text : '$text $time';
  }
}

// -- CSV ------------------------------------------------------------------

abstract final class CsvReader {
  /// Decodes bytes as UTF-8 and falls back to Latin-1 (common for files
  /// saved by older spreadsheet programs).
  static String decode(Uint8List bytes) {
    String text;
    try {
      text = utf8.decode(bytes);
    } on FormatException {
      text = latin1.decode(bytes);
    }
    return text.startsWith('\uFEFF') ? text.substring(1) : text;
  }

  static List<List<String>> parse(String text, {String? rowsTruncatedMessage}) {
    final delimiter = _delimiter(text);
    final rows = <List<String>>[];
    var row = <String>[];
    final field = StringBuffer();
    var inQuotes = false;
    var fieldStarted = false;

    void endField() {
      row.add(field.toString());
      field.clear();
      fieldStarted = false;
    }

    void endRow() {
      endField();
      if (row.any((c) => c.isNotEmpty)) rows.add(row);
      row = <String>[];
    }

    final n = text.length;
    for (var i = 0; i < n; i++) {
      final ch = text[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < n && text[i + 1] == '"') {
            field.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          field.write(ch);
        }
      } else if (ch == '"' && !fieldStarted) {
        inQuotes = true;
        fieldStarted = true;
      } else if (ch == delimiter) {
        endField();
      } else if (ch == '\n' || ch == '\r') {
        if (ch == '\r' && i + 1 < n && text[i + 1] == '\n') i++;
        endRow();
      } else {
        field.write(ch);
        fieldStarted = true;
      }
      if (rows.length > OfficeLimits.maxRowsPerSheet + 1) break;
    }
    if (field.isNotEmpty || row.isNotEmpty) endRow();

    var truncated = false;
    if (rows.length > OfficeLimits.maxRowsPerSheet) {
      rows.removeRange(OfficeLimits.maxRowsPerSheet, rows.length);
      truncated = true;
    }
    final trimmed = [
      for (final r in rows) r.take(OfficeLimits.maxColumns).toList(),
    ];
    if (truncated) {
      trimmed.add([
        rowsTruncatedMessage ??
            '… rows after ${OfficeLimits.maxRowsPerSheet} are not shown',
      ]);
    }
    return trimmed;
  }

  /// The separator used most on the first filled line (outside quotes).
  static String _delimiter(String text) {
    const candidates = [',', ';', '\t', '|'];
    final counts = {for (final c in candidates) c: 0};
    var inQuotes = false;
    var seenContent = false;
    for (var i = 0; i < text.length; i++) {
      final ch = text[i];
      if (ch == '"') {
        inQuotes = !inQuotes;
        seenContent = true;
      } else if (!inQuotes && (ch == '\n' || ch == '\r')) {
        if (seenContent) break;
      } else if (!inQuotes && counts.containsKey(ch)) {
        counts[ch] = counts[ch]! + 1;
        seenContent = true;
      } else if (ch.trim().isNotEmpty) {
        seenContent = true;
      }
    }
    var best = ',';
    var bestCount = 0;
    for (final c in candidates) {
      if (counts[c]! > bestCount) {
        best = c;
        bestCount = counts[c]!;
      }
    }
    return best;
  }
}
