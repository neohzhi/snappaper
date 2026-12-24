import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:snappaper/features/documents/data/db/library_database.dart';
import 'package:snappaper/features/documents/domain/page_edit.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// Reads and writes [ScannedDocument]s in the database. Every change is one
/// transaction, so two writers cannot overwrite each other and a crash leaves
/// either the old document or the new one.
class LibraryStore {
  LibraryStore(this.db, this.root);

  final LibraryDatabase db;

  /// The folder file paths are stored relative to.
  final String root;

  /// Newest first.
  Future<List<ScannedDocument>> loadAll() => db.transaction(() async {
    final docs =
        await (db.select(db.documents)..orderBy([
              (d) => OrderingTerm.desc(d.createdAt),
              (d) => OrderingTerm.desc(d.id),
            ]))
            .get();
    final pages = <String, List<PageRow>>{};
    final all = db.select(db.documentPages)
      ..orderBy([(p) => OrderingTerm.asc(p.position)]);
    for (final page in await all.get()) {
      (pages[page.documentId] ??= []).add(page);
    }
    return [for (final d in docs) _toDomain(d, pages[d.id] ?? const [])];
  });

  Future<ScannedDocument?> find(String id) => db.transaction(() async {
    final row = await (db.select(
      db.documents,
    )..where((d) => d.id.equals(id))).getSingleOrNull();
    if (row == null) return null;
    return _toDomain(row, await _pages(id));
  });

  /// Documents with at least one page still being processed (single transaction).
  Future<List<ScannedDocument>> pending() => db.transaction(() async {
    final rows = await (db.select(
      db.documentPages,
    )..where((p) => p.pending.equals(true))).get();
    final ids = {for (final r in rows) r.documentId}.toList();
    if (ids.isEmpty) return const [];
    final docs = await (db.select(
      db.documents,
    )..where((d) => d.id.isIn(ids))).get();
    final pagesByDoc = <String, List<PageRow>>{};
    final allPages =
        await (db.select(db.documentPages)
              ..where((p) => p.documentId.isIn(ids))
              ..orderBy([(p) => OrderingTerm.asc(p.position)]))
            .get();
    for (final page in allPages) {
      (pagesByDoc[page.documentId] ??= []).add(page);
    }
    return [for (final d in docs) _toDomain(d, pagesByDoc[d.id] ?? const [])];
  });

  /// Adds [doc], or replaces the one with the same id.
  Future<void> save(ScannedDocument doc) => db.transaction(() => _write(doc));

  /// Applies [change] to the saved copy of document [id] and returns the
  /// result; null when there is no such document. Nothing is written when
  /// [change] returns the copy it was given, or throws.
  Future<ScannedDocument?> update(
    String id,
    ScannedDocument Function(ScannedDocument current) change,
  ) => db.transaction(() async {
    final current = await find(id);
    if (current == null) return null;
    final next = change(current);
    if (!identical(next, current)) await _write(next, previous: current);
    return next;
  });

  Future<void> delete(String id) =>
      (db.delete(db.documents)..where((d) => d.id.equals(id))).go();

  /// Removes everything and gives the space back to the system.
  Future<void> clear() async {
    await db.delete(db.documents).go();
    await db.customStatement('VACUUM');
    await db.customStatement('PRAGMA wal_checkpoint(TRUNCATE)');
  }

  Future<List<PageRow>> _pages(String id) =>
      (db.select(db.documentPages)
            ..where((p) => p.documentId.equals(id))
            ..orderBy([(p) => OrderingTerm.asc(p.position)]))
          .get();

  Future<void> _write(ScannedDocument doc, {ScannedDocument? previous}) async {
    await db
        .into(db.documents)
        .insertOnConflictUpdate(
          DocumentsCompanion.insert(
            id: doc.id,
            title: doc.title,
            createdAt: doc.createdAt.microsecondsSinceEpoch,
            updatedAt: doc.updatedAt.microsecondsSinceEpoch,
            filter: doc.filter,
            favorite: doc.favorite,
            pdfPath: Value(_stored(doc.pdfPath)),
            ocrText: Value(doc.ocrText),
          ),
        );
    final rows = _toPages(doc);
    // A rename or a star leaves the pages alone.
    if (previous != null && _same(rows, _toPages(previous))) return;
    await (db.delete(
      db.documentPages,
    )..where((p) => p.documentId.equals(doc.id))).go();
    await db.batch((b) => b.insertAll(db.documentPages, rows));
  }

  static bool _same(List<PageRow> a, List<PageRow> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  List<PageRow> _toPages(ScannedDocument doc) {
    final pending = doc.pendingPages.toSet();
    return [
      for (var i = 0; i < doc.imagePaths.length; i++)
        PageRow(
          documentId: doc.id,
          position: i,
          path: _stored(doc.imagePaths[i])!,
          originalPath: doc.hasOriginals ? _stored(doc.originalPaths[i]) : null,
          source: _encodeSource(doc.sourceOf(i)),
          edit: switch (doc.editOf(i)) {
            final edit? => jsonEncode(edit.toJson()),
            null => null,
          },
          pending: pending.contains(doc.imagePaths[i]),
        ),
    ];
  }

  ScannedDocument _toDomain(DocumentRow row, List<PageRow> pages) {
    final paths = [for (final p in pages) _absolute(p.path)!];
    final originals = [for (final p in pages) ?_absolute(p.originalPath)];
    final sources = [for (final p in pages) _decodeSource(p.source)];
    return ScannedDocument(
      id: row.id,
      title: row.title,
      createdAt: DateTime.fromMicrosecondsSinceEpoch(row.createdAt),
      updatedAt: DateTime.fromMicrosecondsSinceEpoch(row.updatedAt),
      imagePaths: paths,
      originalPaths: originals.length == paths.length ? originals : const [],
      sources: sources.every((s) => s == null) ? const [] : sources,
      pdfPath: _absolute(row.pdfPath),
      filter: row.filter,
      favorite: row.favorite,
      ocrText: row.ocrText,
      edits: {
        for (var i = 0; i < pages.length; i++)
          paths[i]: ?PageEdit.fromJson(_decode(pages[i].edit)),
      },
      pendingPages: [
        for (var i = 0; i < pages.length; i++)
          if (pages[i].pending) paths[i],
      ],
    );
  }

  String? _encodeSource(PageSource? source) => source == null
      ? null
      : jsonEncode(source.copyWith(path: _stored(source.path)).toJson());

  PageSource? _decodeSource(String? json) {
    final source = PageSource.fromJson(_decode(json));
    return source?.copyWith(path: _absolute(source.path));
  }

  /// A damaged value costs that one detail, not the whole library.
  static Object? _decode(String? json) {
    if (json == null) return null;
    try {
      return jsonDecode(json);
    } on FormatException {
      return null;
    }
  }

  String? _stored(String? path) => path != null && path.startsWith('$root/')
      ? path.substring(root.length + 1)
      : path;

  String? _absolute(String? path) =>
      path == null || path.startsWith('/') ? path : '$root/$path';
}
