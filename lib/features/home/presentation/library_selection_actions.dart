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

  Future<void> share() async {
    final docs = selectedDocs();
    if (_stillEnhancing(docs)) return;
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
      if (_host.mounted) _showMessage('Could not share (${friendlyError(e)}).');
    }
  }

  Future<void> merge() async {
    final docs = selectedDocs();
    if (docs.length < 2 || _stillEnhancing(docs)) return;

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
      _open(merged);
    } catch (e) {
      _showMessage('Merge failed: $e');
    } finally {
      _setStatus(null);
      if (_host.mounted) _job.finish();
    }
  }

  /// Hides [docs] immediately and deletes them for real once the Undo
  /// snackbar goes away without being tapped.
  void deleteWithUndo(List<ScannedDocument> docs) {
    if (docs.isEmpty) return;
    HapticFeedback.mediumImpact();
    final ids = docs.map((d) => d.id).toSet();
    _library.hide(ids);
    _selection.remove(ids);

    // Grab what the closed-callback needs now: the screen could be gone by
    // the time the snackbar finishes.
    final library = _library;
    AppSnack.show(
      _host.context,
      docs.length == 1
          ? 'Deleted "${docs.first.title}"'
          : 'Deleted ${docs.length} documents',
      duration: const Duration(seconds: 5),
      actionLabel: 'Undo',
      protect: true,
    ).closed.then((reason) {
      if (reason == SnackBarClosedReason.action) {
        return library.restore(ids);
      }
      return library.commitDelete(docs);
    });
  }
}
