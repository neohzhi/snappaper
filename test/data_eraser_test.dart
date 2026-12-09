import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/settings/application/data_eraser.dart';

void main() {
  late Directory root;

  setUp(() {
    root = Directory.systemTemp.createTempSync('eraser_test');
    addTearDown(() => root.deleteSync(recursive: true));
  });

  test('removes documents, signatures, the index and every setting', () async {
    for (final name in DataEraser.folders) {
      File('${root.path}/$name/a/b.jpg').createSync(recursive: true);
    }
    File('${root.path}/${DataEraser.indexPrefix}').writeAsStringSync('[]');
    File('${root.path}/${DataEraser.indexPrefix}.corrupt-1')
        .writeAsStringSync('x');
    File('${root.path}/${DataEraser.indexPrefix}.skipped.json')
        .writeAsStringSync('[]');
    File('${root.path}/unrelated.txt').writeAsStringSync('keep');

    SharedPreferences.setMockInitialValues({
      ConsentNotifier.recordKey: '{"version":1}',
      'theme_mode': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();

    final ok = await DataEraser(
      prefs: prefs,
      documentsDirectory: () async => root,
    ).eraseAll();

    expect(ok, isTrue);
    for (final name in DataEraser.folders) {
      expect(
        Directory('${root.path}/$name').existsSync(),
        isFalse,
        reason: name,
      );
    }
    final left = root.listSync().map((e) => e.uri.pathSegments.last).toList();
    expect(left, ['unrelated.txt']);
    expect(prefs.getKeys(), isEmpty, reason: 'consent is cleared too');
  });

  test('the folder and file names match the code that writes them', () {
    final storage = File('lib/features/documents/data/storage_service.dart')
        .readAsStringSync();
    expect(storage, contains("'${DataEraser.indexPrefix}'"));
    expect(storage, contains('/scans/'));
    expect(
      File('lib/features/signature/data/signature_store.dart')
          .readAsStringSync(),
      contains('/signatures'),
    );
    expect(
      File('lib/features/benchmark/data/benchmark_store.dart')
          .readAsStringSync(),
      contains('/detector_benchmark'),
    );
  });
}
