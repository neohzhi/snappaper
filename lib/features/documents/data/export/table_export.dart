import 'dart:convert';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';

/// Rebuilds a rough table from OCR line positions: lines at the same height
/// become a row, lines with a similar left edge become a column.
/// Works well on invoices, receipts and simple grids; treat it as a start.
class TableExtractor {
  static List<List<String>> rows(List<OcrLine> lines) {
    if (lines.isEmpty) return [];

    final heights = lines.map((l) => l.box.height).toList()..sort();
    final medH = math.max(heights[heights.length ~/ 2], 1.0);

    // 1. Group lines into rows by vertical centre.
    final sorted = [...lines]
      ..sort((a, b) => a.box.center.dy.compareTo(b.box.center.dy));
    final rowLines = <List<OcrLine>>[];
    var rowY = 0.0;
    for (final l in sorted) {
      if (rowLines.isEmpty || (l.box.center.dy - rowY).abs() > medH * 0.6) {
        rowLines.add([l]);
        rowY = l.box.center.dy;
      } else {
        final row = rowLines.last..add(l);
        rowY = (rowY * (row.length - 1) + l.box.center.dy) / row.length;
      }
    }

    // 2. Inside a row, glue lines that nearly touch into one cell.
    final rowCells = <List<OcrLine>>[];
    for (final row in rowLines) {
      row.sort((a, b) => a.box.left.compareTo(b.box.left));
      final cells = <OcrLine>[];
      for (final l in row) {
        if (cells.isNotEmpty &&
            l.box.left - cells.last.box.right < medH * 0.6) {
          final prev = cells.removeLast();
          cells.add(
            OcrLine('${prev.text} ${l.text}', prev.box.expandToInclude(l.box)),
          );
        } else {
          cells.add(l);
        }
      }
      rowCells.add(cells);
    }

    // 3. Find columns by clustering the left edges of all cells.
    final lefts = [
      for (final r in rowCells)
        for (final c in r) c.box.left,
    ]..sort();
    final minX = lefts.first;
    final maxRight = [
      for (final r in rowCells)
        for (final c in r) c.box.right,
    ].reduce(math.max);
    final tol = math.max((maxRight - minX) * 0.06, medH * 1.5);
    final centers = <double>[];
    var clusterSum = lefts.first, clusterCount = 1, last = lefts.first;
    for (var i = 1; i < lefts.length; i++) {
      if (lefts[i] - last > tol) {
        centers.add(clusterSum / clusterCount);
        clusterSum = 0;
        clusterCount = 0;
      }
      clusterSum += lefts[i];
      clusterCount++;
      last = lefts[i];
    }
    centers.add(clusterSum / clusterCount);

    // 4. Drop each cell into its nearest column.
    final table = <List<String>>[];
    for (final r in rowCells) {
      final out = List<String>.filled(centers.length, '');
      for (final c in r) {
        var best = 0;
        for (var i = 1; i < centers.length; i++) {
          if ((centers[i] - c.box.left).abs() <
              (centers[best] - c.box.left).abs()) {
            best = i;
          }
        }
        out[best] = out[best].isEmpty ? c.text : '${out[best]} ${c.text}';
      }
      table.add(out);
    }
    return table;
  }
}

class SheetData {
  const SheetData(this.name, this.rows);
  final String name;
  final List<List<String>> rows;
}

/// Minimal .xlsx writer (inline strings, no shared-strings table).
class XlsxBuilder {
  static Future<Uint8List> build(List<SheetData> sheets) {
    final copy = [for (final s in sheets) SheetData(s.name, s.rows)];
    return Isolate.run(() => _build(copy));
  }

  static final RegExp _number = RegExp(r'^-?(0|[1-9]\d{0,10})(\.\d+)?$');
  static const _header =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';

  static final RegExp _illegalXmlChars = RegExp(
    r'[\x00-\x08\x0B\x0C\x0E-\x1F\uFFFE\uFFFF]',
  );

  static String _esc(String s) => s
      .replaceAll(_illegalXmlChars, '')
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');

  static String _col(int index) {
    var n = index + 1;
    var s = '';
    while (n > 0) {
      final r = (n - 1) % 26;
      s = String.fromCharCode(65 + r) + s;
      n = (n - 1) ~/ 26;
    }
    return s;
  }

  static String _sheetXml(List<List<String>> rows) {
    final maxCols = rows.fold<int>(1, (m, r) => math.max(m, r.length));
    final b = StringBuffer(
      '$_header<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<cols><col min="1" max="$maxCols" width="24" customWidth="1"/></cols><sheetData>',
    );
    for (var r = 0; r < rows.length; r++) {
      b.write('<row r="${r + 1}">');
      for (var c = 0; c < rows[r].length; c++) {
        final v = rows[r][c].trim();
        if (v.isEmpty) continue;
        final ref = '${_col(c)}${r + 1}';
        if (_number.hasMatch(v)) {
          b.write('<c r="$ref"><v>$v</v></c>');
        } else {
          b.write(
            '<c r="$ref" t="inlineStr"><is><t xml:space="preserve">${_esc(v)}</t></is></c>',
          );
        }
      }
      b.write('</row>');
    }
    b.write('</sheetData></worksheet>');
    return b.toString();
  }

  static Uint8List _build(List<SheetData> sheets) {
    final types = StringBuffer(
      '$_header<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
    );
    final workbook = StringBuffer(
      '$_header<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"><sheets>',
    );
    final rels = StringBuffer(
      '$_header<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    );
    final archive = Archive();
    for (var i = 0; i < sheets.length; i++) {
      final n = i + 1;
      types.write(
        '<Override PartName="/xl/worksheets/sheet$n.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
      );
      workbook.write(
        '<sheet name="${_esc(sheets[i].name)}" sheetId="$n" r:id="rId$n"/>',
      );
      rels.write(
        '<Relationship Id="rId$n" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet$n.xml"/>',
      );
      archive.addFile(
        _file('xl/worksheets/sheet$n.xml', _sheetXml(sheets[i].rows)),
      );
    }
    types.write('</Types>');
    workbook.write('</sheets></workbook>');
    rels.write('</Relationships>');

    const rootRels =
        '$_header'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
        '</Relationships>';

    archive
      ..addFile(_file('[Content_Types].xml', types.toString()))
      ..addFile(_file('_rels/.rels', rootRels))
      ..addFile(_file('xl/workbook.xml', workbook.toString()))
      ..addFile(_file('xl/_rels/workbook.xml.rels', rels.toString()));

    return ZipEncoder().encodeBytes(archive);
  }

  static ArchiveFile _file(String name, String content) =>
      ArchiveFile.bytes(name, Uint8List.fromList(utf8.encode(content)));
}
