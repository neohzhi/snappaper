import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// How the document library can be ordered.
///
/// Saved by index: only add new values at the END. Menu order is [menuOrder].
enum LibrarySort {
  newest('Newest first'),
  oldest('Oldest first'),
  name('Name (A\u2013Z)'),
  pages('Most pages'),
  nameDescending('Name (Z\u2013A)'),
  fewestPages('Fewest pages');

  const LibrarySort(this.label);

  /// Text shown in the sort menu.
  final String label;

  /// Order of the rows in the sort menu.
  static const List<LibrarySort> menuOrder = [
    newest,
    oldest,
    name,
    nameDescending,
    pages,
    fewestPages,
  ];

  /// Orders two documents. Ties are broken by newest first, so the list never
  /// reshuffles between equal documents.
  int compare(ScannedDocument a, ScannedDocument b) {
    final c = switch (this) {
      LibrarySort.newest => b.createdAt.compareTo(a.createdAt),
      LibrarySort.oldest => a.createdAt.compareTo(b.createdAt),
      LibrarySort.name => a.title.toLowerCase().compareTo(
        b.title.toLowerCase(),
      ),
      LibrarySort.nameDescending => b.title.toLowerCase().compareTo(
        a.title.toLowerCase(),
      ),
      LibrarySort.pages => b.pageCount.compareTo(a.pageCount),
      LibrarySort.fewestPages => a.pageCount.compareTo(b.pageCount),
    };
    return c != 0 ? c : b.createdAt.compareTo(a.createdAt);
  }
}
