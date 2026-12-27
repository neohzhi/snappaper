import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/application/home_providers.dart';

/// What can be done with the selected documents: share, merge and delete.
class LibrarySelectionActions {
  LibrarySelectionActions({
    required this._host,
    required this._ref,
    required this._open,
    required this._showMessage,
  });

  final State _host;
  final WidgetRef _ref;
  final Future<void> Function(ScannedDocument doc) _open;
  final void Function(String message) _showMessage;

  StorageService get _storageService => _ref.read(storageServiceProvider);
  DocumentsController get _library => _ref.read(documentsProvider.notifier);
  SelectionController get _selection => _ref.read(selectionProvider.notifier);
  LibraryJobController get _job => _ref.read(libraryJobProvider.notifier);
  List<String> get _selectedIds => _ref.read(selectionProvider);
  List<ScannedDocument> get _documents =>
      _ref.read(documentsProvider).value ?? const [];

  void _clearSelection() => _selection.clear();

  void _setStatus(String? message) {
    if (_host.mounted) _job.report(message);
  }

  List<ScannedDocument> selectedDocs() {
    final docs = <ScannedDocument>[];
    for (final id in _selectedIds) {
      for (final d in _documents) {
        if (d.id == id) docs.add(d);
      }
    }
    return docs;
  }

  /// Documents whose pages are still being enhanced cannot be shared or
  /// merged yet; says so and returns true.
  bool _stillEnhancing(List<ScannedDocument> docs) {
    final busy = docs.where((d) => d.isProcessing).toList();
    if (busy.isEmpty) return false;
    _showMessage(
      busy.length == 1
          ? '“${busy.first.title}” is still being enhanced.'
          : '${busy.length} documents are still being enhanced.',
    );
    return true;
  }

  bool _sharing = false;
  bool _merging = false;

  Future<void> share() async {
    if (_sharing) return;
    final docs = selectedDocs();
    if (docs.isEmpty || _stillEnhancing(docs)) return;
    _sharing = true;
    try {
      var needsPdf = false;
      for (final d in docs) {
        final p = d.pdfPath;
        if (p == null || !await File(p).exists()) {
          needsPdf = true;
          break;
        }
      }
      if (needsPdf) {
        if (!_host.mounted) return;
        _showMessage('Preparing PDF…');
      }
      final files = <ShareItem>[];
      try {
        for (final d in docs) {
          final ready = await _storageService.ensurePdf(d);
          final p = ready.pdfPath;
          if (p != null) {
            files.add(
              ShareItem(
                p,
                FileShare.withExtension(d.title, 'pdf'),
                'application/pdf',
              ),
            );
          }
        }
      } catch (e) {
        if (_host.mounted) {
          _showMessage('Could not prepare the PDF (${friendlyError(e)}).');
        }
        return;
      }
      if (!_host.mounted) return;
      if (files.isEmpty) {
        _showMessage('The selected documents have no PDF to share.');
        return;
      }
      try {
        await FileShare.share(files);
      } catch (e) {
        if (_host.mounted) {
          _showMessage('Could not share (${friendlyError(e)}).');
        }
      }
    } finally {
      _sharing = false;
    }
  }

  Future<void> merge() async {
    if (_merging) return;
    final docs = selectedDocs();
    if (docs.length < 2 || _stillEnhancing(docs)) return;
    _merging = true;
    try {
      final choice = await showAdaptiveDialog<String>(
        context: _host.context,
        builder: (ctx) => AlertDialog.adaptive(
          icon: const Icon(Icons.merge_type),
          title: Text('Merge ${docs.length} documents?'),
          content: const Text(
            'Their pages are combined, in the order you selected them, into one '
            'new document and PDF.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, 'keep'),
              child: const Text('Keep originals'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, 'delete'),
              child: const Text('Replace originals'),
            ),
          ],
        ),
      );
      if (choice == null || !_host.mounted) return;

      _job.start();
      _setStatus('Merging documents…');
      try {
        final merged = await _storageService.mergeDocuments(
          docs,
          deleteOriginals: choice == 'delete',
        );
        if (_host.mounted) _clearSelection();
        _setStatus(null);
        if (!_host.mounted) return;
        unawaited(_open(merged));
      } catch (e) {
        _showMessage('Merge failed: ${friendlyError(e)}');
      } finally {
        _setStatus(null);
        if (_host.mounted) _job.finish();
      }
    } finally {
      _merging = false;
    }
  }

  /// Hides [docs] immediately and deletes them for real once the Undo
  /// snackbar goes away without being tapped. Consecutive deletes within the
  /// Undo window coalesce into a single snackbar.
  void deleteWithUndo(List<ScannedDocument> docs) {
    if (docs.isEmpty) return;
    HapticFeedback.mediumImpact();
    final ids = docs.map((d) => d.id).toSet();
    final library = _library;
    library.hide(ids);
    final staged = library.stageUndoDelete(docs);
    _selection.remove(ids);

    AppSnack.show(
      _host.context,
      staged.count == 1
          ? 'Deleted "${docs.first.title}"'
          : 'Deleted ${staged.count} documents',
      duration: const Duration(seconds: 5),
      actionLabel: 'Undo',
      protect: true,
    ).closed.then(
      (reason) => library.resolveUndoDelete(
        staged.token,
        undo: reason == SnackBarClosedReason.action,
      ),
    );
  }
}
