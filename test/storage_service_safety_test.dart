import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';

class _FakePaths extends PathProviderPlatform with MockPlatformInterfaceMixin {
  _FakePaths(this.root);
  final String root;

  @override
  Future<String?> getApplicationDocumentsPath() async => root;

  @override
  Future<String?> getTemporaryPath() async => root;
}

void main() {
  late Directory root;
  late StorageService storage;

  setUp(() async {
    root = Directory.systemTemp.createTempSync('storage_safety_');
    PathProviderPlatform.instance = _FakePaths(root.path);
    storage = StorageService();
  });

  tearDown(() async {
    await StorageService.closeAll();
    if (root.existsSync()) root.deleteSync(recursive: true);
  });

  Future<String> writeSampleImage(String name) async {
    final im = img.Image(width: 64, height: 64);
    for (var y = 0; y < 64; y++) {
      for (var x = 0; x < 64; x++) {
        im.setPixelRgb(x, y, 240, 240, 240);
      }
    }
    final path = '${root.path}/$name';
    await File(path).writeAsBytes(img.encodeJpg(im, quality: 90));
    return path;
  }

  test(
    'restoreDocument does not destroy live folder when backup is missing',
    () async {
      final src = await writeSampleImage('p1.jpg');
      final doc = await storage.persistNewScan(
        tempImagePaths: [src],
        autoEnhance: false,
        title: 'Original',
      );
      final missingBackup = Directory('${root.path}/does_not_exist');
      await expectLater(
        storage.restoreDocument(doc, missingBackup),
        throwsStateError,
      );
      expect(File(doc.imagePaths.first).existsSync(), isTrue);
    },
  );

  test('restoreDocument atomically swaps backup back in', () async {
    final src = await writeSampleImage('p2.jpg');
    final doc = await storage.persistNewScan(
      tempImagePaths: [src],
      autoEnhance: false,
      title: 'Before',
    );
    final backup = (await storage.backupDocument(doc))!;
    await storage.updateDocumentTitle(doc.id, 'After');
    await storage.restoreDocument(doc, backup);

    final restored = await storage.getDocument(doc.id);
    expect(restored, isNotNull);
    expect(restored!.title, 'Before');
    expect(File(restored.imagePaths.first).existsSync(), isTrue);
    expect(backup.existsSync(), isFalse);
  });

  test('setFilter preserves concurrent title and favorite updates', () async {
    final src = await writeSampleImage('p3.jpg');
    final doc = await storage.persistNewScan(
      tempImagePaths: [src],
      autoEnhance: true,
      title: 'Initial',
    );
    await storage.updateDocumentTitle(doc.id, 'Renamed');
    await storage.setFavorite(doc.id, true);

    final updated = await storage.setFilter(doc, 'bw');
    expect(updated.title, 'Renamed');
    expect(updated.favorite, isTrue);
    expect(updated.filter, 'bw');
  });

  test('pendingDocuments batch loads pending documents accurately', () async {
    final src = await writeSampleImage('p4.jpg');
    final pendingDoc = await storage.createPendingScan(
      rawPaths: [src],
      title: 'Pending',
    );
    await storage.persistNewScan(
      tempImagePaths: [src],
      autoEnhance: false,
      title: 'Done',
    );
    final pending = await storage.pendingDocuments();
    expect(pending.map((d) => d.id), [pendingDoc.id]);
    expect(pending.first.isProcessing, isTrue);
  });
}
