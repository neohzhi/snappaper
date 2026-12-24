import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/features/documents/data/pdf_builder.dart';

void main() {
  late Directory dir;

  setUp(() => dir = Directory.systemTemp.createTempSync('pdf_builder_test_'));
  tearDown(() => dir.deleteSync(recursive: true));

  String jpeg(String name, int w, int h, int grey) {
    final image = img.Image(width: w, height: h);
    img.fill(image, color: img.ColorRgb8(grey, grey, grey));
    final path = '${dir.path}/$name.jpg';
    File(path).writeAsBytesSync(img.encodeJpg(image, quality: 80));
    return path;
  }

  test('every image becomes its own page and the file is complete', () async {
    final pages = [
      jpeg('a', 600, 800, 250),
      jpeg('b', 600, 800, 120),
      jpeg('c', 800, 600, 40),
    ];
    final out = '${dir.path}/document.pdf';

    await PdfBuilder.buildFromImages(pages, out, title: 'Test');

    final bytes = File(out).readAsBytesSync();
    final text = latin1.decode(bytes);
    expect(text.startsWith('%PDF-'), isTrue);
    expect(text.trimRight().endsWith('%%EOF'), isTrue);
    final pageObjects = RegExp(r'/Type\s*/Page(?![a-zA-Z])').allMatches(text);
    expect(pageObjects.length, 3);
  });

  test('leaves no temporary file behind and replaces an older PDF', () async {
    final out = '${dir.path}/document.pdf';
    File(out).writeAsBytesSync(List<int>.filled(500000, 0x41)); // stale, long

    await PdfBuilder.buildFromImages([jpeg('a', 300, 400, 200)], out);

    final bytes = File(out).readAsBytesSync();
    expect(bytes.length, lessThan(500000));
    expect(latin1.decode(bytes).trimRight().endsWith('%%EOF'), isTrue);
    final leftovers = dir
        .listSync()
        .where((e) => e.path.endsWith('.tmp'))
        .toList();
    expect(leftovers, isEmpty);
  });
}
