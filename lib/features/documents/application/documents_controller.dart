import 'package:snappaper/core/providers/service_providers.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The document library: single source of truth for the home screen.
///
/// Any screen that changes a document calls [reload] afterwards; there is no
/// callback to thread through the navigation stack any more.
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

  static const _pendingKey = 'pending_delete_ids';

  StorageService get _storage => ref.read(storageServiceProvider);
  SharedPreferences get _prefs => ref.read(sharedPreferencesProvider);

  @override
  Future<List<ScannedDocument>> build() async {
    await _finishInterruptedDeletes();
    return _load();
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

  Future<List<ScannedDocument>> _load() async {
    final docs = await _storage.loadDocuments();
    return [
      for (final d in docs)
        if (!_pendingDelete.contains(d.id)) d,
    ];
  }

  /// Re-reads the index without flashing a spinner: the list on screen stays
  /// until the new one is ready, and stays for good if reading fails.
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

  /// The user tapped Undo.
  Future<void> restore(Set<String> ids) async {
    _pendingDelete.removeAll(ids);
    await _savePending();
    await reload();
  }

  /// The Undo window closed: delete for real.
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

  Future<void> toggleFavorite(ScannedDocument doc) async {
    final next = !doc.favorite;
    final current = state.value;
    if (current != null) {
      state = AsyncData([
        for (final d in current)
          if (d.id == doc.id) d.copyWith(favorite: next) else d,
      ]);
    }
    await _storage.setFavorite(doc.id, next);
  }
}
