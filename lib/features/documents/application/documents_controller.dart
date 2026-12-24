import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/utils/swallow.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The document library: the single source of truth for every screen.
///
/// It follows [StorageService]'s saves, so whoever changes a document (a
/// screen, the import queue) has nothing to refresh afterwards.
final documentsProvider =
    AsyncNotifierProvider<DocumentsController, List<ScannedDocument>>(
      DocumentsController.new,
    );

class DocumentsController extends AsyncNotifier<List<ScannedDocument>> {
  /// Documents hidden while their "Undo" snackbar is showing. They are still
  /// on disk, so every load has to filter them out.
  ///
  /// The set is also saved ([_pendingKey]): if the app is closed or killed
  /// before the Undo notice goes away, the next start finishes the delete
  /// instead of letting the documents come back.
  final Set<String> _pendingDelete = {};

  /// Documents currently coalesced into the active Undo snackbar window.
  final List<ScannedDocument> _undoDocs = [];
  int _undoToken = 0;

  /// Adds [docs] to the active Undo batch and returns the batch token + count.
  ({int token, int count}) stageUndoDelete(List<ScannedDocument> docs) {
    final existingIds = {for (final d in _undoDocs) d.id};
    for (final d in docs) {
      if (existingIds.add(d.id)) _undoDocs.add(d);
    }
    return (token: ++_undoToken, count: _undoDocs.length);
  }

  /// Resolves the active Undo batch if [token] is still the latest one.
  /// Replaced snackbars pass an old token and become no-ops so consecutive
  /// deletions never drop the earlier Undo window.
  Future<void> resolveUndoDelete(int token, {required bool undo}) async {
    if (token != _undoToken || _undoDocs.isEmpty) return;
    final batch = List<ScannedDocument>.of(_undoDocs);
    _undoDocs.clear();
    if (undo) {
      await restore({for (final d in batch) d.id});
    } else {
      await commitDelete(batch);
    }
  }

  static const _pendingKey = 'pending_delete_ids';

  /// Counts the changes seen, so a read that started before one is not used.
  int _revision = 0;

  StorageService get _storage => ref.read(storageServiceProvider);
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Future<List<ScannedDocument>> build() async {
    final storage = ref.watch(storageServiceProvider);
    await _finishInterruptedDeletes();
    // Listening starts after the cleanup, so documents that are about to be
    // deleted never flash up.
    if (ref.mounted) ref.onDispose(storage.addChangeListener(_onChange));
    return _load();
  }

  /// Deletes what an earlier run hid but did not get to delete (the app was
  /// closed during the Undo window). Ids of this run's own pending deletes are
  /// left alone. A delete that fails is kept for the next start.
  Future<void> _finishInterruptedDeletes() async {
    final left = (_prefs.getStringList(_pendingKey) ?? const <String>[])
        .toSet()
        .difference(_pendingDelete);
    if (left.isEmpty) return;
    final failed = <String>{};
    try {
      for (final d in await _storage.loadDocuments()) {
        if (!left.contains(d.id)) continue;
        try {
          await _storage.deleteDocument(d);
        } catch (_) {
          failed.add(d.id);
        }
      }
    } catch (_) {
      failed.addAll(left);
    }
    await _savePending(failed);
  }

  Future<void> _savePending([Set<String> extra = const {}]) async {
    final all = {..._pendingDelete, ...extra};
    try {
      if (all.isEmpty) {
        await _prefs.remove(_pendingKey);
      } else {
        await _prefs.setStringList(_pendingKey, all.toList());
      }
    } catch (_) {
      // Worst case the document is back after a restart; nothing to tell.
    }
  }

  /// Applies one saved change to the list, without reading the library again.
  void _onChange(LibraryChange change) {
    _revision++;
    final current = state.value;
    if (current == null) return; // the running load reads it
    final next = [
      for (final d in current)
        if (d.id != change.id) d,
    ];
    final doc = change.doc;
    if (doc != null && !_pendingDelete.contains(doc.id)) {
      // The same order as the store: newest first, then by id.
      final at = next.indexWhere((d) {
        final byTime = d.createdAt.compareTo(doc.createdAt);
        return byTime < 0 || (byTime == 0 && d.id.compareTo(doc.id) < 0);
      });
      next.insert(at == -1 ? next.length : at, doc);
    }
    state = AsyncData(next);
  }

  List<ScannedDocument> _visible(List<ScannedDocument> docs) => [
    for (final d in docs)
      if (!_pendingDelete.contains(d.id)) d,
  ];

  Future<List<ScannedDocument>> _load() async {
    while (true) {
      final revision = _revision;
      final docs = await _storage.loadDocuments();
      if (revision == _revision) return _visible(docs);
      // Something changed while reading: the list already has it, or (first
      // load) it has to be read again.
      if (state.hasValue) return state.requireValue;
    }
  }

  /// Reads the index again without flashing a spinner: the list on screen
  /// stays until the new one is ready, and stays for good if reading fails.
  /// Saves arrive by themselves; this is for pull-to-refresh and for bringing
  /// back documents that were hidden.
  Future<void> reload() async {
    final next = await AsyncValue.guard(_load);
    if (!ref.mounted) return;
    if (next.hasError && state.hasValue) return;
    state = next;
  }

  /// Shows the spinner and loads again (used by the error screen's Retry).
  Future<void> retry() async {
    state = const AsyncLoading();
    final next = await AsyncValue.guard(_load);
    if (ref.mounted) state = next;
  }

  /// Hides [ids] right away; [commitDelete] or [restore] finishes the job.
  Future<void> hide(Set<String> ids) async {
    _pendingDelete.addAll(ids);
    final current = state.value;
    if (current != null) {
      state = AsyncData([
        for (final d in current)
          if (!ids.contains(d.id)) d,
      ]);
    }
    await _savePending();
  }

  Future<void> restore(Set<String> ids) async {
    _pendingDelete.removeAll(ids);
    await _savePending();
    await reload();
  }

  Future<void> commitDelete(List<ScannedDocument> docs) async {
    final failed = <String>{};
    for (final d in docs) {
      try {
        await _storage.deleteDocument(d);
      } catch (_) {
        // Kept in the saved list: the next start tries again.
        failed.add(d.id);
      }
    }
    _pendingDelete.removeAll(docs.map((d) => d.id));
    await _savePending(failed);
  }

  /// Shows the new star at once and saves it. Returns false, with the old
  /// star back, when it could not be saved.
  Future<bool> toggleFavorite(ScannedDocument doc) async {
    final next = !doc.favorite;
    _showFavorite(doc.id, next);
    var saved = true;
    try {
      await _storage.setFavorite(doc.id, next);
    } catch (e, st) {
      swallow('DocumentsController.toggleFavorite', e, st);
      saved = false;
      if (ref.mounted) _showFavorite(doc.id, !next);
    }
    return saved;
  }

  void _showFavorite(String id, bool favorite) {
    final current = state.value;
    if (current == null) return;
    state = AsyncData([
      for (final d in current)
        if (d.id == id) d.copyWith(favorite: favorite) else d,
    ]);
  }
}

/// One document as it is now; null once it is deleted or hidden. Screens that
/// show a single document watch this instead of keeping their own copy.
final documentProvider = Provider.autoDispose.family<ScannedDocument?, String>((
  ref,
  id,
) {
  final docs = ref.watch(documentsProvider).value;
  if (docs == null) return null;
  for (final d in docs) {
    if (d.id == id) return d;
  }
  return null;
});
