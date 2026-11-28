import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/application/library_view_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Busy message drawn over the library ("Enhancing page 2 of 5…"); null hides
/// the overlay.
final busyMessageProvider = NotifierProvider<BusyMessageController, String?>(
  BusyMessageController.new,
);

class BusyMessageController extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String? message) => state = message;
  void clear() => state = null;
}

/// How far a long job (a gallery import of many photos) has got, 0..1, drawn as
/// a bar under the busy message; null = no measurable progress (spinner only).
final busyProgressProvider = NotifierProvider<BusyProgressController, double?>(
  BusyProgressController.new,
);

class BusyProgressController extends Notifier<double?> {
  @override
  double? build() => null;

  void set(double? value) => state = value;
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

/// Search index over the library: a document's title is its main text, its
/// extracted (OCR) text only matches when the title does not. Rebuilt only
/// when the library changes, so typing stays cheap.
final _documentSearchIndexProvider = Provider<TextSearchIndex<ScannedDocument>>(
  (ref) {
    final docs =
        <ScannedDocument>[
            ...(ref.watch(documentsProvider).value ??
                const <ScannedDocument>[]),
          ]
          // Equal matches then come out newest first.
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return TextSearchIndex<ScannedDocument>(
      docs,
      names: (d) => [d.title],
      secondaryNames: (d) => d.hasText ? [d.ocrText!] : const [],
    );
  },
);

/// The documents after search, favourites filter and sort. Recomputed only
/// when the library or the view settings change. While searching, the best
/// match comes first; otherwise the chosen sort order applies.
final visibleDocumentsProvider = Provider<List<ScannedDocument>>((ref) {
  final List<ScannedDocument> docs =
      ref.watch(documentsProvider).value ?? const <ScannedDocument>[];
  final view = ref.watch(libraryViewProvider);
  final searching = normalizeSearchText(view.query).isNotEmpty;

  final found = searching
      ? ref.watch(_documentSearchIndexProvider).search(view.query)
      : docs;
  final list = [
    for (final d in found)
      if (!view.favoritesOnly || d.favorite) d,
  ];
  if (searching) return list;

  list.sort(view.sort.compare);
  return list;
});
