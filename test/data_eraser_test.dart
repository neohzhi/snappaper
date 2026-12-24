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

  test('removes files, empties the library and clears every setting', () async {
    for (final name in DataEraser.folders) {
      File('${root.path}/$name/a/b.jpg').createSync(recursive: true);
    }
    File('${root.path}/unrelated.txt').writeAsStringSync('keep');

    SharedPreferences.setMockInitialValues({
      ConsentNotifier.recordKey: '{"version":1}',
      'theme_mode': 'dark',
    });
    final prefs = await SharedPreferences.getInstance();

    var cleared = false;
    final ok = await DataEraser(
      prefs: prefs,
      clearLibrary: () async => cleared = true,
      documentsDirectory: () async => root,
    ).eraseAll();

    expect(ok, isTrue);
    expect(cleared, isTrue);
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

  test('a library that cannot be emptied is reported', () async {
    SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
    final prefs = await SharedPreferences.getInstance();

    final ok = await DataEraser(
      prefs: prefs,
      clearLibrary: () async => throw StateError('locked'),
      documentsDirectory: () async => root,
    ).eraseAll();

    expect(ok, isFalse);
    expect(prefs.getKeys(), isEmpty, reason: 'the other steps still run');
  });

  test(
    'invokes optional temp, widget, import and cache cleanup callbacks',
    () async {
      SharedPreferences.setMockInitialValues({'theme_mode': 'dark'});
      final prefs = await SharedPreferences.getInstance();
      final calls = <String>[];

      final ok = await DataEraser(
        prefs: prefs,
        clearLibrary: () async => calls.add('library'),
        documentsDirectory: () async => root,
        clearTemp: () async => calls.add('temp'),
        clearWidgets: () async => calls.add('widgets'),
        cancelImports: () => calls.add('cancel'),
        clearImageCache: () => calls.add('cache'),
      ).eraseAll();

      expect(ok, isTrue);
      expect(calls, ['cancel', 'temp', 'library', 'widgets', 'cache']);
      expect(prefs.getKeys(), isEmpty);
    },
  );

  test('the folder names match the code that writes them', () {
    final storage = File('lib/features/documents/data/storage_service.dart')
        .readAsStringSync();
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
