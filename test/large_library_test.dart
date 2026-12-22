import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/id_card/domain/id_card.dart';
import 'package:snappaper/features/scan/domain/live_quad.dart';

class _Paths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _Paths(this.path);

  final String path;

  @override
  Future<String?> getApplicationDocumentsPath() async => path;
}

void main() {
  test('a large library survives the round trip off the UI thread', () async {
    final root = Directory.systemTemp.createTempSync('large_library');
    addTearDown(() => root.deleteSync(recursive: true));
    PathProviderPlatform.instance = _Paths(root.path);
    final docs = [
      for (var i = 0; i < 600; i++)
        ScannedDocument(
          id: '$i',
          title: 'Scan $i',
          createdAt: DateTime(2026),
          updatedAt: DateTime(2026),
          imagePaths: ['/p/$i.jpg'],
          ocrText: 'invoice total ' * 50,
        ),
    ];

    final storage = StorageService();
    await storage.saveDocuments(docs);
    final back = await storage.loadDocuments(strict: true);

    expect(back.length, 600);
    expect(back.last.ocrText, docs.last.ocrText);
  });

  test('the search cache holds only what the latest index uses', () {
    final cache = TextSearchCache();
    TextSearchIndex<String>(['bill', 'rent'], names: (s) => [s], cache: cache);
    final index = TextSearchIndex<String>(
      ['bill', 'tax'],
      names: (s) => [s],
      cache: cache,
    );

    expect(cache.length, 2);
    expect(index.search('bill'), ['bill']);
    expect(index.search('rent'), isEmpty);
  });

  test('only the corners outside the arc turn white', () {
    final card = img.Image(width: 100, height: 60);
    IdCardComposer.whitenCorners(card, 20);

    expect(card.getPixel(0, 0).r, 255);
    expect(card.getPixel(99, 59).r, 255);
    expect(card.getPixel(50, 0).r, 0);
    expect(card.getPixel(20, 20).r, 0);
  });

  test('the ID guide follows the shape of the preview', () {
    double height(double previewAspect) {
      final q = idGuideQuad(1.586, previewAspect: previewAspect);
      return q[2].y - q[0].y;
    }

    expect(height(3 / 4), greaterThan(height(9 / 16)));
  });
}
