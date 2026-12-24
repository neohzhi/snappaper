import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

class _FakePaths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _FakePaths(this.root);
  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => root;
}

const _quad = [
  (x: 0.1, y: 0.1),
  (x: 0.9, y: 0.1),
  (x: 0.9, y: 0.9),
  (x: 0.1, y: 0.9),
];

void main() {
  late Directory root;
  late StorageService storage;

  File touch(String name, [String content = 'x']) =>
      File('${root.path}/$name')..writeAsStringSync(content);

  setUp(() {
    root = Directory.systemTemp.createTempSync('pending_pages_');
    PathProviderPlatform.instance = _FakePaths(root.path);
    storage = StorageService();
  });

  tearDown(() async {
    await StorageService.closeAll();
    root.deleteSync(recursive: true);
  });

  Future<ScannedDocument> create(int n) => storage.createPendingScan(
    rawPaths: [for (var i = 0; i < n; i++) touch('raw$i.jpg').path],
  );

  test(
    'a pending scan is a complete document made of the untouched photos',
    () async {
      final doc = await create(3);
      expect(doc.pageCount, 3);
      expect(doc.pendingPages, doc.imagePaths);
      expect(doc.originalPaths, doc.imagePaths);
      expect(doc.imagePaths.every((p) => File(p).existsSync()), isTrue);

      final saved = await storage.getDocument(doc.id);
      expect(saved!.pendingPages, doc.pendingPages); // survives a restart
      expect((await storage.pendingDocuments()).map((d) => d.id), [doc.id]);
    },
  );

  test(
    'a finished page replaces its photo and keeps it as the source',
    () async {
      final doc = await create(2);
      final photo = doc.imagePaths[1];

      final ok = await storage.completePendingPage(
        docId: doc.id,
        pending: photo,
        processed: ProcessedPage(
          original: touch('o.jpg').path,
          page: touch('p.jpg').path,
          source: photo,
          quad: _quad,
        ),
      );
      expect(ok, isTrue);

      final d = (await storage.getDocument(doc.id))!;
      expect(d.pendingPages, [doc.imagePaths[0]]); // page 1 still waiting
      expect(d.imagePaths[0], doc.imagePaths[0]);
      expect(d.imagePaths[1], isNot(photo));
      expect(d.originalPaths[1], isNot(photo));
      expect(File(d.imagePaths[1]).existsSync(), isTrue);
      expect(d.sourceOf(1)!.path, photo);
      expect(File(photo).existsSync(), isTrue); // the photo is kept
      expect(d.readyCount, 1);
    },
  );

  test('a page that failed keeps its photo and is no longer pending', () async {
    final doc = await create(1);
    final ok = await storage.completePendingPage(
      docId: doc.id,
      pending: doc.imagePaths[0],
      processed: null,
    );
    expect(ok, isTrue);
    final d = (await storage.getDocument(doc.id))!;
    expect(d.isProcessing, isFalse);
    expect(d.imagePaths, doc.imagePaths);
  });

  test('a result for a page or document that is gone is discarded', () async {
    final doc = await create(1);
    final before = Directory('${root.path}/scans/${doc.id}').listSync().length;

    final unknownPage = await storage.completePendingPage(
      docId: doc.id,
      pending: '${root.path}/nope.jpg',
      processed: ProcessedPage(
        original: touch('o2.jpg').path,
        page: touch('p2.jpg').path,
      ),
    );
    expect(unknownPage, isFalse);
    expect(Directory('${root.path}/scans/${doc.id}').listSync().length, before);

    await storage.deleteDocument(doc);
    final gone = await storage.completePendingPage(
      docId: doc.id,
      pending: doc.imagePaths[0],
      processed: null,
    );
    expect(gone, isFalse);
  });

  test('edits that rewrite pages wait until every page is done', () async {
    final doc = await create(2);
    await expectLater(storage.ensurePdf(doc), throwsStateError);
    await expectLater(storage.replacePages(doc, [1, 0]), throwsStateError);
    await expectLater(storage.mergeDocuments([doc]), throwsStateError);
    // Nothing was touched.
    final d = (await storage.getDocument(doc.id))!;
    expect(d.imagePaths, doc.imagePaths);
    expect(d.pendingPages, doc.pendingPages);
  });
}
