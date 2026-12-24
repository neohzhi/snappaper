import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/data/db/library_database.dart';
import 'package:snappaper/features/documents/data/db/library_store.dart';
import 'package:snappaper/features/documents/domain/page_edit.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

ScannedDocument _doc(String id, {String root = '/app'}) => ScannedDocument(
  id: id,
  title: 'Doc $id',
  createdAt: DateTime(2026, 12, 1, 10, 0, 0, 0, int.parse(id)),
  imagePaths: ['$root/scans/$id/p1.jpg', '$root/scans/$id/p2.jpg'],
  originalPaths: ['$root/scans/$id/o1.jpg', '$root/scans/$id/o2.jpg'],
  sources: [
    null,
    PageSource(
      path: '$root/scans/$id/s2.jpg',
      quad: const [0, 0, 1, 0, 1, 1, 0, 1],
    ),
  ],
  edits: {'$root/scans/$id/p2.jpg': const PageEdit(signatures: 1)},
  pendingPages: ['$root/scans/$id/p1.jpg'],
);

void main() {
  late LibraryDatabase db;
  late LibraryStore store;

  setUp(() {
    db = LibraryDatabase(NativeDatabase.memory());
    store = LibraryStore(db, '/app');
  });
  tearDown(() => db.close());

  test('a document comes back as it was saved, newest first', () async {
    await store.save(_doc('1'));
    await store.save(_doc('2'));

    final all = await store.loadAll();
    expect(all.map((d) => d.id), ['2', '1']);
    expect(all.last.toJson(), _doc('1').toJson());
    expect((await store.pending()).length, 2);
  });

  test('files follow the app folder when it moves', () async {
    await store.save(_doc('1'));

    final moved = await LibraryStore(db, '/new').find('1');
    expect(moved!.toJson(), _doc('1', root: '/new').toJson());
  });

  test('a failed change leaves the saved copy alone', () async {
    await store.save(_doc('1'));

    await expectLater(
      store.update('1', (_) => throw StateError('no')),
      throwsStateError,
    );
    expect((await store.find('1'))!.title, 'Doc 1');
    expect(await store.update('missing', (d) => d), isNull);
  });

  test('deleting a document deletes its pages', () async {
    await store.save(_doc('1'));
    await store.delete('1');

    expect(await store.loadAll(), isEmpty);
    expect(await db.select(db.documentPages).get(), isEmpty);
  });

  test('creates index on document_pages.pending', () async {
    await store.loadAll();
    final rows = await db
        .customSelect(
          "SELECT name FROM sqlite_master WHERE type = 'index' AND name = 'idx_document_pages_pending'",
        )
        .get();
    expect(rows.map((r) => r.read<String>('name')), [
      'idx_document_pages_pending',
    ]);
  });
}
