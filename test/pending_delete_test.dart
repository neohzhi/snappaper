import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// Only the calls the controller makes; everything else is unused here.
class _FakeStorage implements StorageService {
  _FakeStorage(this.docs);
  final List<ScannedDocument> docs;
  void Function(LibraryChange)? listener;

  /// What a save by a screen or the import queue looks like to the library.
  void save(ScannedDocument doc) {
    docs.add(doc);
    listener?.call((id: doc.id, doc: doc));
  }

  @override
  void Function() addChangeListener(void Function(LibraryChange) l) {
    listener = l;
    return () => listener = null;
  }

  @override
  Future<List<ScannedDocument>> loadDocuments() async => List.of(docs);

  @override
  Future<void> deleteDocument(ScannedDocument doc) async =>
      docs.removeWhere((d) => d.id == doc.id);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

ScannedDocument _doc(String id) => ScannedDocument(
  id: id,
  title: id,
  createdAt: DateTime(2026, 11, 25),
  imagePaths: const [],
);

Future<ProviderContainer> _start(
  SharedPreferences prefs,
  _FakeStorage storage,
) async {
  final c = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      storageServiceProvider.overrideWithValue(storage),
    ],
  );
  addTearDown(c.dispose);
  await c.read(documentsProvider.future);
  return c;
}

void main() {
  test(
    'a delete cut short by closing the app is finished at the next start',
    () async {
      SharedPreferences.setMockInitialValues({
        'pending_delete_ids': ['a'],
      });
      final prefs = await SharedPreferences.getInstance();
      final storage = _FakeStorage([_doc('a'), _doc('b')]);

      final c = await _start(prefs, storage);

      expect(c.read(documentsProvider).value!.map((d) => d.id), ['b']);
      expect(storage.docs.map((d) => d.id), ['b']);
      expect(prefs.getStringList('pending_delete_ids'), isNull);
    },
  );

  test('hide saves the id; Undo and the final delete clear it', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = _FakeStorage([_doc('a'), _doc('b')]);
    final c = await _start(prefs, storage);
    final lib = c.read(documentsProvider.notifier);

    await lib.hide({'a'});
    expect(prefs.getStringList('pending_delete_ids'), ['a']);

    await lib.restore({'a'});
    expect(prefs.getStringList('pending_delete_ids'), isNull);
    expect(c.read(documentsProvider).value!.map((d) => d.id), ['a', 'b']);

    await lib.hide({'a'});
    await lib.commitDelete([_doc('a')]);
    expect(prefs.getStringList('pending_delete_ids'), isNull);
    expect(storage.docs.map((d) => d.id), ['b']);
  });

  test('a save shows in the library and in documentProvider at once', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final storage = _FakeStorage([_doc('a'), _doc('b')]);
    final c = await _start(prefs, storage);
    await c.read(documentsProvider.notifier).hide({'a'});

    storage.save(_doc('c'));

    // The hidden document stays hidden.
    // Both were made at the same moment, so the higher id comes first.
    expect(c.read(documentsProvider).value!.map((d) => d.id), ['c', 'b']);
    expect(c.read(documentProvider('c'))?.title, 'c');
    expect(c.read(documentProvider('a')), isNull);
  });
}
