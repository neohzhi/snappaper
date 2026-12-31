import 'dart:async';
import 'dart:io';

import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction;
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
import 'package:snappaper/l10n/app_localizations.dart';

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
  AppLocalizations get _l10n => AppLocalizations.of(_host.context);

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
          ? _l10n.homeBusySingleDoc(busy.first.title)
          : _l10n.homeBusyMultiDocs(busy.length),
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
        _showMessage(_l10n.homePreparingPdf);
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
                FileShare.withExtension(
                  d.title,
                  'pdf',
                  fallback: _l10n.defaultDocumentFileName,
                ),
                'application/pdf',
              ),
            );
          }
        }
      } catch (e) {
        if (_host.mounted) {
          _showMessage(
            _l10n.homePreparePdfFailed(friendlyErrorFor(e, l10n: _l10n)),
          );
        }
        return;
      }
      if (!_host.mounted) return;
      if (files.isEmpty) {
        _showMessage(_l10n.homeNoPdfToShare);
        return;
      }
      try {
        await FileShare.share(files);
      } catch (e) {
        if (_host.mounted) {
          _showMessage(_l10n.homeShareFailed(friendlyErrorFor(e, l10n: _l10n)));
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
        builder: (ctx) {
          final dl10n = AppLocalizations.of(ctx);
          final theme = Theme.of(ctx);
          final isCupertino =
              theme.platform == TargetPlatform.iOS ||
              theme.platform == TargetPlatform.macOS;
          return AlertDialog.adaptive(
            icon: isCupertino ? null : const Icon(Icons.merge_type),
            title: Text(dl10n.homeMergeDialogTitle(docs.length)),
            content: Text(dl10n.homeMergeDialogBody),
            actions: isCupertino
                ? [
                    CupertinoDialogAction(
                      isDefaultAction: true,
                      onPressed: () => Navigator.pop(ctx, 'keep'),
                      child: Text(dl10n.homeMergeKeepOriginals),
                    ),
                    CupertinoDialogAction(
                      isDestructiveAction: true,
                      onPressed: () => Navigator.pop(ctx, 'delete'),
                      child: Text(dl10n.homeMergeReplaceOriginals),
                    ),
                    CupertinoDialogAction(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(dl10n.commonCancel),
                    ),
                  ]
                : [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(dl10n.commonCancel),
                    ),
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      onPressed: () => Navigator.pop(ctx, 'delete'),
                      child: Text(dl10n.homeMergeReplaceOriginals),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, 'keep'),
                      child: Text(dl10n.homeMergeKeepOriginals),
                    ),
                  ],
          );
        },
      );
      if (choice == null || !_host.mounted) return;

      _job.start();
      _setStatus(_l10n.homeMergingOverlay);
      try {
        final merged = await _storageService.mergeDocuments(
          docs,
          deleteOriginals: false,
        );
        if (_host.mounted) _clearSelection();
        _setStatus(null);
        if (!_host.mounted) return;
        if (choice == 'delete') {
          deleteWithUndo(docs);
        }
        unawaited(_open(merged));
      } catch (e) {
        _showMessage(_l10n.homeMergeFailed(friendlyErrorFor(e, l10n: _l10n)));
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
          ? _l10n.homeDeletedSingleSnack(docs.first.title)
          : _l10n.homeDeletedMultiSnack(staged.count),
      duration: const Duration(seconds: 5),
      actionLabel: _l10n.commonUndo,
      protect: true,
    ).closed.then(
      (reason) => library.resolveUndoDelete(
        staged.token,
        undo: reason == SnackBarClosedReason.action,
      ),
    );
  }
}
