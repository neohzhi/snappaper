import 'package:flutter/foundation.dart';
import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/application/library_view_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The one long job the library screen runs at a time (import, scan, merge).
@immutable
class LibraryJob {
  const LibraryJob({
    this.running = false,
    this.message,
    this.progress,
    this.canCancel = false,
  });

  /// Blocks starting another job.
  final bool running;

  /// Drawn over the library ("Enhancing page 2 of 5…"); null hides it.
  final String? message;

  /// How far the job has got, 0..1; null = no measurable progress.
  final double? progress;

  /// True when the active job can be cancelled from the overlay.
  final bool canCancel;

  @override
  bool operator ==(Object other) =>
      other is LibraryJob &&
      other.running == running &&
      other.message == message &&
      other.progress == progress &&
      other.canCancel == canCancel;

  @override
  int get hashCode => Object.hash(running, message, progress, canCancel);
}

/// Auto-disposed with the library screen, so a job cannot stay "running" after
/// the screen that owns it is gone.
final libraryJobProvider =
    NotifierProvider.autoDispose<LibraryJobController, LibraryJob>(
      LibraryJobController.new,
    );

class LibraryJobController extends Notifier<LibraryJob> {
  VoidCallback? _onCancel;

  @override
  LibraryJob build() => const LibraryJob();

  void start({VoidCallback? onCancel}) {
    _onCancel = onCancel;
    state = LibraryJob(
      running: true,
      message: state.message,
      progress: state.progress,
      canCancel: onCancel != null,
    );
  }

  void report(String? message, {double? progress}) => state = LibraryJob(
    running: state.running,
    message: message,
    progress: message == null ? null : progress,
    canCancel: state.canCancel,
  );

  void cancel() {
    final cb = _onCancel;
    _onCancel = null;
    state = LibraryJob(
      running: state.running,
      message: state.message,
      progress: state.progress,
      canCancel: false,
    );
    cb?.call();
  }

  void finish() {
    _onCancel = null;
    state = const LibraryJob();
  }
}

/// Ids of the selected documents, in the order they were selected (merge uses
/// that order). Empty means "not selecting".
final selectionProvider = NotifierProvider<SelectionController, List<String>>(
  SelectionController.new,
);

class SelectionController extends Notifier<List<String>> {
  @override
  List<String> build() => const [];

  void toggle(String id) => state = state.contains(id)
      ? [
          for (final s in state)
            if (s != id) s,
        ]
      : [...state, id];

  void selectAll(Iterable<String> ids) => state = List.unmodifiable(ids);

  void remove(Set<String> ids) => state = [
    for (final s in state)
      if (!ids.contains(s)) s,
  ];

  void clear() => state = const [];
}

/// Prepared search text, kept while the library changes around it.
final searchCacheProvider = Provider<TextSearchCache>(
  (ref) => TextSearchCache(),
);

typedef _SearchDocEntry = ({
  String id,
  String title,
  String? ocrText,
  DateTime createdAt,
});

@immutable
class _SearchIndexInput {
  const _SearchIndexInput(this.entries);

  final List<_SearchDocEntry> entries;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! _SearchIndexInput || other.entries.length != entries.length) {
      return false;
    }
    for (var i = 0; i < entries.length; i++) {
      if (entries[i] != other.entries[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(entries);
}

/// Search index over document IDs: a document's title is its main text, its
/// extracted (OCR) text only matches when the title does not. Keyed only off
/// fields that affect search matching or tie-break order so toggling
/// `favorite` (or updating non-search fields) never re-indexes OCR text.
@visibleForTesting
final documentSearchIndexProvider = Provider<TextSearchIndex<String>>((ref) {
  final input = ref.watch(
    documentsProvider.select((asyncDocs) {
      final docs = asyncDocs.value ?? const <ScannedDocument>[];
      return _SearchIndexInput([
        for (final d in docs)
          (
            id: d.id,
            title: d.title,
            ocrText: d.hasText ? d.ocrText : null,
            createdAt: d.createdAt,
          ),
      ]);
    }),
  );
  final sorted = [...input.entries]
    // Equal matches then come out newest first.
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final byId = {for (final e in sorted) e.id: e};
  return TextSearchIndex<String>(
    [for (final e in sorted) e.id],
    names: (id) => [byId[id]!.title],
    secondaryNames: (id) {
      final text = byId[id]!.ocrText;
      return text == null ? const [] : [text];
    },
    cache: ref.watch(searchCacheProvider),
  );
});

/// The documents after search, favourites filter and sort. Recomputed only
/// when the library or the view settings change. While searching, the best
/// match comes first; otherwise the chosen sort order applies.
final visibleDocumentsProvider = Provider<List<ScannedDocument>>((ref) {
  final List<ScannedDocument> docs =
      ref.watch(documentsProvider).value ?? const <ScannedDocument>[];
  final view = ref.watch(libraryViewProvider);
  final searching = normalizeSearchText(view.query).isNotEmpty;

  final List<ScannedDocument> found;
  if (searching) {
    final byId = {for (final d in docs) d.id: d};
    final hitIds = ref.watch(documentSearchIndexProvider).search(view.query);
    found = [
      for (final id in hitIds) ?byId[id],
    ];
  } else {
    found = docs;
  }
  final list = [
    for (final d in found)
      if (!view.favoritesOnly || d.favorite) d,
  ];
  if (searching) return list;

  list.sort(view.sort.compare);
  return list;
});
