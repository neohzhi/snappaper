import 'package:drift/drift.dart';

part 'library_database.g.dart';

/// One row per document. Page files live in [DocumentPages].
@DataClassName('DocumentRow')
class Documents extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  IntColumn get createdAt => integer()();
  IntColumn get updatedAt => integer()();
  TextColumn get filter => text()();
  BoolColumn get favorite => boolean()();
  TextColumn get pdfPath => text().nullable()();
  TextColumn get ocrText => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// The pages of a document, in [position] order. Paths are relative to the
/// app's documents folder, which can move between installs and updates.
@DataClassName('PageRow')
@TableIndex(name: 'idx_document_pages_pending', columns: {#pending})
class DocumentPages extends Table {
  TextColumn get documentId =>
      text().references(Documents, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get path => text()();
  TextColumn get originalPath => text().nullable()();

  /// JSON of the uncropped photo and the cut made on it.
  TextColumn get source => text().nullable()();

  /// JSON of what was done to the page beyond its filter.
  TextColumn get edit => text().nullable()();
  BoolColumn get pending => boolean()();

  @override
  Set<Column> get primaryKey => {documentId, position};
}

@DriftDatabase(tables: [Documents, DocumentPages])
class LibraryDatabase extends _$LibraryDatabase {
  LibraryDatabase(super.executor);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
      // Deleted text is overwritten, not left in free pages.
      await customStatement('PRAGMA secure_delete = ON');
    },
  );
}
