import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/utils/swallow.dart';

/// Writes and reads minimal .docx files (a docx is a zip of XML parts), with
/// no native dependencies, so it works fully offline.
class DocxBuilder {
  static const _ns =
      'xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships" '
      'xmlns:wp="http://schemas.openxmlformats.org/drawingml/2006/wordprocessingDrawing" '
      'xmlns:a="http://schemas.openxmlformats.org/drawingml/2006/main" '
      'xmlns:pic="http://schemas.openxmlformats.org/drawingml/2006/picture"';

  // A4 page, ~1.76 cm margins. Picture bounds in EMU (1 px = 9525 EMU).
  static const _maxW = 6200000.0;
  static const _maxH = 9300000.0;

  /// Editable text: one list of paragraphs per scanned page.
  static Future<Uint8List> fromText(List<List<String>> pages) {
    final copy = [for (final p in pages) List<String>.of(p)];
    return Isolate.run(() => _text(copy));
  }

  /// Each page as a picture, so the Word file looks exactly like the scan.
  static Future<Uint8List> fromImages(List<String> imagePaths) {
    final copy = List<String>.of(imagePaths);
    return Isolate.run(() => _images(copy));
  }

  /// Text of every paragraph in a .docx (formatting, tables and pictures are
  /// flattened to plain paragraphs).
  static List<String> readParagraphs(Uint8List bytes) {
    final archive = ZipDecoder().decodeBytes(bytes);
    final file = archive.findFile('word/document.xml');
    if (file == null) {
      throw const FormatException('This is not a valid .docx file.');
    }
    final xml = utf8.decode(file.content as List<int>, allowMalformed: true);
    final token = RegExp(
      r'<w:t(?:\s[^>]*)?>([\s\S]*?)</w:t>|<w:tab\s*/>|<w:br\s*/>',
    );
    final out = <String>[];
    for (final chunk in xml.split('</w:p>')) {
      final buf = StringBuffer();
      for (final m in token.allMatches(chunk)) {
        final text = m.group(1);
        if (text != null) {
          buf.write(_unescape(text));
        } else if (m.group(0)!.startsWith('<w:tab')) {
          buf.write('\t');
        } else {
          buf.write('\n');
        }
      }
      out.add(buf.toString());
    }
    while (out.isNotEmpty && out.last.trim().isEmpty) {
      out.removeLast();
    }
    return out;
  }

  // ---- Internals ----

  static String _esc(String s) => s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  static String _unescape(String s) => s
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>')
      .replaceAll('&quot;', '"')
      .replaceAll('&apos;', "'")
      .replaceAll('&amp;', '&');

  static Uint8List _text(List<List<String>> pages) {
    final body = StringBuffer();
    for (var p = 0; p < pages.length; p++) {
      final paragraphs = pages[p];
      if (paragraphs.isEmpty) {
        if (p > 0) body.write('<w:p><w:pPr><w:pageBreakBefore/></w:pPr></w:p>');
        continue;
      }
      for (var i = 0; i < paragraphs.length; i++) {
        final breakBefore = (p > 0 && i == 0)
            ? '<w:pPr><w:pageBreakBefore/></w:pPr>'
            : '';
        body.write(
          '<w:p>$breakBefore<w:r><w:t xml:space="preserve">'
          '${_esc(paragraphs[i])}</w:t></w:r></w:p>',
        );
      }
    }
    return _pack(body.toString(), const []);
  }

  static Uint8List _images(List<String> paths) {
    final body = StringBuffer();
    final media = <_Media>[];
    for (var i = 0; i < paths.length; i++) {
      final bytes = File(paths[i]).readAsBytesSync();
      var w = 1240, h = 1754;
      try {
        final info = img.findDecoderForData(bytes)?.startDecode(bytes);
        if (info != null && info.width > 0 && info.height > 0) {
          w = info.width;
          h = info.height;
        }
      } catch (e, st) {
        swallow('DocxBuilder.imageDimensions', e, st);
      }
      final ratio = w / h;
      final double cx, cy;
      if (ratio > _maxW / _maxH) {
        cx = _maxW;
        cy = _maxW / ratio;
      } else {
        cy = _maxH;
        cx = _maxH * ratio;
      }
      final isPng = paths[i].toLowerCase().endsWith('.png');
      final name = 'image${i + 1}.${isPng ? 'png' : 'jpg'}';
      media.add(_Media(name, bytes));
      final rid = 'rId${i + 1}';
      final pageBreak = i > 0 ? '<w:pageBreakBefore/>' : '';
      body.write(
        '<w:p><w:pPr>$pageBreak<w:spacing w:before="0" w:after="0"/></w:pPr>'
        '<w:r><w:drawing><wp:inline distT="0" distB="0" distL="0" distR="0">'
        '<wp:extent cx="${cx.round()}" cy="${cy.round()}"/>'
        '<wp:docPr id="${i + 1}" name="Page ${i + 1}"/>'
        '<a:graphic><a:graphicData uri="http://schemas.openxmlformats.org/drawingml/2006/picture">'
        '<pic:pic><pic:nvPicPr><pic:cNvPr id="${i + 1}" name="$name"/><pic:cNvPicPr/></pic:nvPicPr>'
        '<pic:blipFill><a:blip r:embed="$rid"/><a:stretch><a:fillRect/></a:stretch></pic:blipFill>'
        '<pic:spPr><a:xfrm><a:off x="0" y="0"/><a:ext cx="${cx.round()}" cy="${cy.round()}"/></a:xfrm>'
        '<a:prstGeom prst="rect"><a:avLst/></a:prstGeom></pic:spPr></pic:pic>'
        '</a:graphicData></a:graphic></wp:inline></w:drawing></w:r></w:p>',
      );
    }
    return _pack(body.toString(), media);
  }

  static Uint8List _pack(String bodyXml, List<_Media> media) {
    const header = '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>';
    final document =
        '$header<w:document $_ns><w:body>$bodyXml'
        '<w:sectPr><w:pgSz w:w="11906" w:h="16838"/>'
        '<w:pgMar w:top="1000" w:right="1000" w:bottom="1000" w:left="1000" '
        'w:header="708" w:footer="708" w:gutter="0"/></w:sectPr>'
        '</w:body></w:document>';

    const contentTypes =
        '$header'
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
        '<Default Extension="xml" ContentType="application/xml"/>'
        '<Default Extension="jpg" ContentType="image/jpeg"/>'
        '<Default Extension="png" ContentType="image/png"/>'
        '<Override PartName="/word/document.xml" ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>'
        '</Types>';

    const rootRels =
        '$header'
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
        '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="word/document.xml"/>'
        '</Relationships>';

    final docRels = StringBuffer(
      '$header<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
    );
    for (var i = 0; i < media.length; i++) {
      docRels.write(
        '<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/image" Target="media/${media[i].name}"/>',
      );
    }
    docRels.write('</Relationships>');

    final archive = Archive()
      ..addFile(_file('[Content_Types].xml', utf8.encode(contentTypes)))
      ..addFile(_file('_rels/.rels', utf8.encode(rootRels)))
      ..addFile(_file('word/document.xml', utf8.encode(document)))
      ..addFile(
        _file('word/_rels/document.xml.rels', utf8.encode(docRels.toString())),
      );
    for (final m in media) {
      archive.addFile(_file('word/media/${m.name}', m.bytes));
    }
    return ZipEncoder().encodeBytes(archive);
  }

  static ArchiveFile _file(String name, List<int> bytes) =>
      ArchiveFile.bytes(name, Uint8List.fromList(bytes));
}

class _Media {
  const _Media(this.name, this.bytes);
  final String name;
  final Uint8List bytes;
}
