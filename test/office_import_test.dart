import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' show Locale;

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/documents/data/export/docx_builder.dart';
import 'package:snappaper/features/documents/data/import/office_reader.dart';
import 'package:snappaper/features/documents/data/office_pdf_builder.dart';

Uint8List _zip(Map<String, String> parts) {
  final archive = Archive();
  parts.forEach((name, xml) {
    final bytes = utf8.encode(xml);
    archive.addFile(ArchiveFile.bytes(name, Uint8List.fromList(bytes)));
  });
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

const _a = 'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main"';
const _p =
    'xmlns:p="http://schemas.openxmlformats.org/presentationml/2006/main"';
const _r =
    'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships"';

String _shape(String? ph, List<(int, String)> paras) =>
    '<p:sp><p:nvSpPr><p:cNvPr id="1" name="x"/><p:cNvSpPr/><p:nvPr>'
    '${ph == null ? '' : '<p:ph type="$ph"/>'}</p:nvPr></p:nvSpPr><p:txBody>'
    '${paras.map((e) => '<a:p><a:pPr lvl="${e.$1}"/><a:r><a:t>${e.$2}</a:t></a:r></a:p>').join()}'
    '</p:txBody></p:sp>';

String _slideXml(String body) =>
    '<p:sld $_a $_p><p:cSld><p:spTree>$body</p:spTree></p:cSld></p:sld>';

Uint8List _pptx() => _zip({
  // Display order: slide2.xml first, then slide1.xml.
  'ppt/presentation.xml':
      '<p:presentation $_p $_r><p:sldIdLst>'
      '<p:sldId id="256" r:id="rId2"/><p:sldId id="257" r:id="rId1"/>'
      '</p:sldIdLst></p:presentation>',
  'ppt/_rels/presentation.xml.rels':
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Target="slides/slide1.xml"/>'
      '<Relationship Id="rId2" Target="slides/slide2.xml"/></Relationships>',
  'ppt/slides/slide1.xml': _slideXml(
    '${_shape('title', [(0, 'Intro &amp; goals')])}${_shape(null, [(0, 'First point'), (1, 'Sub point')])}${_shape('sldNum', [(0, '7')])}<p:graphicFrame><a:tbl><a:tr><a:tc><a:txBody><a:p><a:r><a:t>A</a:t></a:r></a:p></a:txBody></a:tc><a:tc><a:txBody><a:p><a:r><a:t>B</a:t></a:r></a:p></a:txBody></a:tc></a:tr></a:tbl></p:graphicFrame>',
  ),
  'ppt/slides/slide2.xml': _slideXml(_shape('title', [(0, 'Second')])),
});

const _ns = 'xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main"';

Uint8List _xlsx() => _zip({
  'xl/workbook.xml':
      '<workbook $_ns $_r><sheets>'
      '<sheet name="Data" sheetId="1" r:id="rId1"/>'
      '<sheet name="Secret" sheetId="2" state="hidden" r:id="rId2"/>'
      '</sheets></workbook>',
  'xl/_rels/workbook.xml.rels':
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Target="worksheets/sheet1.xml"/>'
      '<Relationship Id="rId2" Target="/xl/worksheets/sheet2.xml"/></Relationships>',
  'xl/sharedStrings.xml':
      '<sst $_ns><si><t>Name</t></si>'
      '<si><r><t>Rich </t></r><r><t>text</t></r><rPh><t>ignored</t></rPh></si></sst>',
  'xl/styles.xml':
      '<styleSheet $_ns><cellXfs><xf numFmtId="0"/><xf numFmtId="14"/></cellXfs></styleSheet>',
  'xl/worksheets/sheet1.xml':
      '<worksheet $_ns><sheetData>'
      '<row r="1"><c r="A1" t="s"><v>0</v></c><c r="C1" t="inlineStr"><is><t>Qty</t></is></c></row>'
      '<row r="3"><c r="A3" t="s"><v>1</v></c><c r="B3" s="1"><v>45000</v></c>'
      '<c r="C3"><v>0.30000000000000004</v></c><c r="D3" t="b"><v>1</v></c></row>'
      '</sheetData></worksheet>',
  'xl/worksheets/sheet2.xml':
      '<worksheet $_ns><sheetData><row r="1"><c r="A1" t="inlineStr"><is><t>hidden</t></is></c></row></sheetData></worksheet>',
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PptxReader', () {
    test(
      'keeps display order, titles, bullets, tables; skips slide numbers',
      () {
        final slides = PptxReader.parse(_pptx());
        expect(slides.length, 2);
        expect(slides[0].title, 'Second');
        expect(slides[1].title, 'Intro & goals');
        final lines = slides[1].lines;
        expect(lines.map((l) => l.text), ['First point', 'Sub point', 'A | B']);
        expect(lines[1].level, 1);
        expect(lines.any((l) => l.text == '7'), isFalse);
      },
    );

    test('a deck with no text says so', () {
      final empty = _zip({'ppt/slides/slide1.xml': _slideXml('')});
      expect(
        () => PptxReader.parse(empty),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            contains('No text'),
          ),
        ),
      );
    });

    test('DocxBuilder uses localized Word messages instead of PowerPoint', () {
      final badBytes = Uint8List.fromList([0x01, 0x02, 0x03, 0x04]);
      final msL10n = lookupSafeAppLocalizations(const Locale('ms'));
      final messages = OfficeMessages.fromL10n(msL10n);
      expect(
        () => DocxBuilder.readParagraphs(badBytes, messages: messages),
        throwsA(
          isA<StateError>().having(
            (e) => e.message,
            'message',
            allOf(
              equals(msL10n.officeInvalidFile('Word')),
              isNot(contains('PowerPoint')),
            ),
          ),
        ),
      );
    });
  });

  group('XlsxReader', () {
    test('reads sparse cells, shared/rich text, dates, numbers, booleans', () {
      final sheets = XlsxReader.parse(_xlsx());
      expect(sheets.length, 1, reason: 'hidden sheet must be skipped');
      expect(sheets.single.name, 'Data');
      final rows = sheets.single.rows;
      expect(rows[0], ['Name', '', 'Qty']);
      expect(rows[1], isEmpty, reason: 'one blank row marks the gap');
      expect(rows[2], ['Rich text', '2023-03-15', '0.3', 'TRUE']);
    });

    test('column letters', () {
      expect(XlsxReader.columnIndex('A1'), 0);
      expect(XlsxReader.columnIndex('Z9'), 25);
      expect(XlsxReader.columnIndex('AA1'), 26);
      expect(XlsxReader.columnIndex('12'), -1);
    });

    test('numbers and dates are tidied', () {
      expect(XlsxReader.formatNumber(3), '3');
      expect(XlsxReader.formatNumber(0.1 + 0.2), '0.3');
      expect(XlsxReader.serialToDate(45000.5), '2023-03-15 12:00');
      expect(XlsxReader.serialToDate(45000.9999), '2023-03-16');
      expect(XlsxReader.serialToDate(0.9999), '00:00');
      expect(XlsxReader.serialToDate(0.75), '18:00');
      expect(XlsxReader.serialToDate(-4), isNull);
      expect(XlsxReader.serialToDate(1e9), isNull);
      expect(XlsxReader.serialToDate(1, date1904: true), '1904-01-02');
    });

    test('date format detection', () {
      expect(XlsxReader.isDateFormat(14, null), isTrue);
      expect(XlsxReader.isDateFormat(164, 'dd/mm/yyyy'), isTrue);
      expect(XlsxReader.isDateFormat(165, '"Total" 0.00'), isFalse);
      expect(XlsxReader.isDateFormat(0, null), isFalse);
    });
  });

  group('package guards', () {
    test('password-protected / old Office files get a clear message', () {
      final ole = Uint8List.fromList([0xD0, 0xCF, 0x11, 0xE0, 0, 0, 0, 0]);
      for (final parse in [PptxReader.parse, XlsxReader.parse]) {
        expect(
          () => parse(ole),
          throwsA(
            isA<StateError>().having(
              (e) => e.message,
              'message',
              contains('password-protected'),
            ),
          ),
        );
      }
    });

    test('empty, non-zip and damaged files are refused', () {
      expect(() => XlsxReader.parse(Uint8List(0)), throwsStateError);
      expect(
        () => XlsxReader.parse(Uint8List.fromList(utf8.encode('hello world'))),
        throwsStateError,
      );
      final damaged = Uint8List.fromList([0x50, 0x4B, 3, 4, 1, 2, 3, 4, 5]);
      expect(() => PptxReader.parse(damaged), throwsStateError);
    });
  });

  group('CsvReader', () {
    test('quotes, embedded commas/newlines, doubled quotes, CRLF', () {
      final rows = CsvReader.parse(
        'a,b\r\n"x, y","say ""hi"""\r\n"l1\nl2",z\n',
      );
      expect(rows, [
        ['a', 'b'],
        ['x, y', 'say "hi"'],
        ['l1\nl2', 'z'],
      ]);
    });

    test('detects semicolon and tab separators', () {
      expect(CsvReader.parse('a;b;c\n1;2;3'), [
        ['a', 'b', 'c'],
        ['1', '2', '3'],
      ]);
      expect(CsvReader.parse('a\tb\n1\t2').first, ['a', 'b']);
    });

    test('unterminated quote and blank lines do not crash', () {
      expect(CsvReader.parse('a,"b\nc'), [
        ['a', 'b\nc'],
      ]);
      expect(CsvReader.parse('\n\n'), isEmpty);
      expect(CsvReader.parse(''), isEmpty);
    });

    test('decode strips the BOM and falls back to Latin-1', () {
      expect(
        CsvReader.decode(Uint8List.fromList([0xEF, 0xBB, 0xBF, 0x61])),
        'a',
      );
      expect(
        CsvReader.decode(Uint8List.fromList([0x63, 0x61, 0x66, 0xE9])),
        'café',
      );
    });
  });

  group('OfficePdfBuilder', () {
    late Directory dir;
    setUp(() => dir = Directory.systemTemp.createTempSync('office_pdf_'));
    tearDown(() => dir.deleteSync(recursive: true));

    int pages(String path) {
      final text = latin1.decode(File(path).readAsBytesSync());
      expect(text.startsWith('%PDF-'), isTrue);
      return RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(text).length;
    }

    test('one page per short slide, including an empty one', () async {
      final out = '${dir.path}/s.pdf';
      await OfficePdfBuilder.buildSlides(const [
        SlideText(
          title: 'A',
          lines: [SlideLine('x'), SlideLine('y', level: 2)],
        ),
        SlideText(),
        SlideText(title: 'C'),
      ], out);
      expect(pages(out), 3);
    });

    test('wide sheets continue in column blocks; long ones flow', () {
      expect(OfficePdfBuilder.columnBlocks(0), [(0, 1)]);
      expect(OfficePdfBuilder.columnBlocks(8), [(0, 8)]);
      expect(OfficePdfBuilder.columnBlocks(9), [(0, 8), (8, 9)]);
      expect(OfficePdfBuilder.columnBlocks(20).length, 3);
    });

    test(
      'a 12-column, 800-row table builds (past the 20-page default)',
      () async {
        final rows = [
          for (var r = 0; r < 800; r++)
            [for (var c = 0; c < 12; c++) 'r$r c$c'],
        ];
        final out = '${dir.path}/t.pdf';
        await OfficePdfBuilder.buildTables([TableData('Big', rows)], out);
        expect(pages(out), greaterThan(20));
      },
    );

    test('huge and odd cells do not break layout', () async {
      final out = '${dir.path}/c.pdf';
      await OfficePdfBuilder.buildTables([
        TableData('Odd', [
          ['x' * 5000, 'tab\there', '日本語 ✓ \u200B'],
          const [],
          ['only one'],
        ]),
      ], out);
      expect(pages(out), greaterThanOrEqualTo(1));
    });
  });
}
