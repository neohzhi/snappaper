import 'package:flutter/foundation.dart' show listEquals;
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/core/widgets/app_menu.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/features/documents/data/export/export_service.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/documents/presentation/widgets/rename_dialog.dart';
import 'package:snappaper/features/documents/presentation/document_page_editor.dart';
import 'package:snappaper/features/documents/presentation/document_share_flow.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_edit_tabs.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_page_stage.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_thumb_strip.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_toolbar.dart';
import 'package:snappaper/features/documents/presentation/ocr_screen.dart';
import 'package:snappaper/features/documents/presentation/page_manager_screen.dart';
import 'package:snappaper/features/documents/presentation/page_reorder_screen.dart';
import 'package:snappaper/features/documents/presentation/widgets/sheet_tile.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/scan/presentation/camera_scan_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/features/documents/application/import_queue.dart';
import 'package:snappaper/features/home/presentation/widgets/favorite_button.dart';
import 'package:snappaper/l10n/app_localizations.dart';

enum _Menu { addPages, openPdf, removeSignature, deletePage, rename, delete }

enum _AddSource { scan, gallery }

class DocumentDetailScreen extends ConsumerStatefulWidget {
  final ScannedDocument document;

  const DocumentDetailScreen({
    super.key,
    required this.document,
    this.initialAction,
  });

  /// Started once, right after the screen first appears.
  final DocumentAction? initialAction;

  @override
  ConsumerState<DocumentDetailScreen> createState() =>
      _DocumentDetailScreenState();
}

class _DocumentDetailScreenState extends ConsumerState<DocumentDetailScreen> {
  // Resolved in initState and kept: they stay valid after this screen is
  // popped, so an operation that finishes late can still save its result
  // (`ref` itself must not be used once the screen is disposed).
  late final StorageService _storage;
  late final CaptureService _capture;
  late final ExportService _exporter;
  late final DocumentsController _library;

  /// The last version seen, used once the document has left the library.
  late ScannedDocument _lastSeen;

  /// The document as the library has it now; the screen keeps no copy to fall
  /// out of step.
  ScannedDocument get _doc {
    if (mounted) {
      _lastSeen = ref.read(documentProvider(widget.document.id)) ?? _lastSeen;
    }
    return _lastSeen;
  }

  // Keeps the page viewer (and its zoom / scroll state) alive when the screen
  // switches between viewing and editing.
  final GlobalKey _stageKey = GlobalKey();
  int _currentPage = 0;

  /// What the screen is doing; null when idle.
  String? _busyLabel;
  bool get _busy => _busyLabel != null;

  void _setBusy(String? label) {
    if (mounted) setState(() => _busyLabel = label);
  }

  bool _editing = false;
  bool _modalOpen = false;
  int _editTab = 0; // 0 Images, 1 Markup, 2 Page

  /// Guards route/dialog/sheet handlers against double-taps.
  Future<void> _guardModal(Future<void> Function() action) async {
    if (_modalOpen || _busy) return;
    _modalOpen = true;
    try {
      await action();
    } finally {
      _modalOpen = false;
    }
  }

  ({
    ScannedDocument before,
    Directory backup,
    List<String> expectedImagePaths,
    int restoreIndex,
    int count,
    int token,
  })?
  _pendingPageUndo;
  int _pageUndoSeq = 0;
  late final PageController _pageController;
  late final DocumentPageEditor _editor = DocumentPageEditor(
    host: this,
    document: () => _doc,
    page: () => _currentPage,
    storage: _storage,
    run: _run,
    setBusy: _setBusy,
    snack: _snack,
    showPage: _showPage,
  );
  late final DocumentShareFlow _share = DocumentShareFlow(
    host: this,
    document: () => _doc,
    exporter: _exporter,
    storage: _storage,
    ensurePdf: _ensurePdf,
    setBusy: _setBusy,
    snack: _snack,
  );

  @override
  void initState() {
    super.initState();
    _storage = ref.read(storageServiceProvider);
    _capture = ref.read(captureServiceProvider);
    _exporter = ref.read(exportServiceProvider);
    _library = ref.read(documentsProvider.notifier);
    _lastSeen = widget.document;
    _pageController = PageController();
    // Pages still being enhanced (also after a restart): make sure they are
    // queued. Nothing happens for pages that already are.
    if (_doc.isProcessing) {
      ref.read(importQueueProvider.notifier).enqueue(_doc);
    }
    if (widget.initialAction != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _runInitialAction());
    }
  }

  /// Runs the action the screen was opened for (see [DocumentAction]).
  Future<void> _runInitialAction() async {
    final action = widget.initialAction;
    if (!mounted || action == null) return;
    final l10n = AppLocalizations.of(context);
    if (_doc.pageCount < action.minPages) {
      _snack(
        action.minPages > 1
            ? l10n.docNeedsMinPages(action.minPages)
            : l10n.docNoPages,
      );
      return;
    }
    // Renaming stays available while pages are being enhanced.
    if (_working && action != DocumentAction.rename) {
      _snack(l10n.docStillPreparing);
      return;
    }
    if (action.opensEditor) setState(() => _editing = true);
    switch (action) {
      case DocumentAction.exportWord:
        await _share.export(DocumentExport.wordText);
      case DocumentAction.exportExcel:
        await _share.export(DocumentExport.excel);
      case DocumentAction.exportText:
        await _share.export(DocumentExport.text);
      case DocumentAction.exportImages:
        await _share.shareImages();
      case DocumentAction.crop:
        await _editor.crop();
      case DocumentAction.filter:
        await _editor.filter();
      case DocumentAction.adjust:
        await _editor.adjust();
      case DocumentAction.editText:
        await _openOcr();
      case DocumentAction.sign:
        await _editor.sign();
      case DocumentAction.eraser:
        await _editor.erase();
      case DocumentAction.removeFingers:
        await _editor.removeFingers();
      case DocumentAction.removeInk:
        await _editor.removeHandwriting();
      case DocumentAction.reorderPages:
        await _reorderPages();
      case DocumentAction.managePages:
        await _managePages();
      case DocumentAction.rename:
        await _renameDocument();
    }
  }

  /// Some pages are still being enhanced in the background. Everything that
  /// rewrites pages waits until they are done (the storage layer refuses it
  /// too); viewing, renaming and deleting stay available.
  bool get _working => _doc.isProcessing;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _snack(String message) {
    if (!mounted) return;
    AppSnack.show(context, message);
  }

  String _filterLabel(AppLocalizations l10n) => switch (_doc.filter) {
    ImageFilters.auto => l10n.filterNoShadow,
    ImageFilters.bw => l10n.filterBw,
    ImageFilters.gray => l10n.filterGrayscale,
    'custom' => l10n.filterCustom,
    _ => l10n.filterOriginal,
  };

  /// Runs a storage operation that returns the updated document.
  Future<bool> _run(
    Future<ScannedDocument> Function() op,
    String label,
    String errorPrefix,
  ) async {
    _setBusy(label);
    try {
      await op();
      return true;
    } catch (e) {
      if (mounted) {
        final l10n = AppLocalizations.of(context);
        _snack(
          l10n.errorWithReason(errorPrefix, friendlyErrorFor(e, l10n: l10n)),
        );
      }
      return false;
    } finally {
      _setBusy(null);
    }
  }

  /// Shows [page] after pages were moved or removed; leaves the screen if the
  /// document is gone.
  void _showPage(int page) {
    if (!mounted) return;
    final id = widget.document.id;
    final docs = ref.read(documentsProvider).value;
    if (docs != null && !docs.any((d) => d.id == id)) {
      Navigator.pop(context);
      return;
    }
    final last = math.max(0, _doc.pageCount - 1);
    setState(() => _currentPage = page.clamp(0, last));
    if (_pageController.hasClients) _pageController.jumpToPage(_currentPage);
  }

  /// Makes sure the PDF file exists (edits only drop it; it is rebuilt here).
  /// Returns true when the PDF is present on disk after the call.
  Future<bool> _ensurePdf() async {
    final p = _doc.pdfPath;
    if (p != null && await File(p).exists()) return true;
    if (!mounted) return false;
    final l10n = AppLocalizations.of(context);
    final ok = await _run(
      () => _storage.ensurePdf(_doc),
      l10n.homePreparingPdf,
      l10n.docBuildPdfFailed,
    );
    if (!ok) return false;
    final updated = _doc.pdfPath;
    return updated != null && await File(updated).exists();
  }

  Future<void> _openPdf() => _guardModal(() async {
    if (!await _ensurePdf() || !mounted) return;
    final l10n = AppLocalizations.of(context);
    final path = _doc.pdfPath;
    if (path != null && await File(path).exists()) {
      // Viewers show (and re-share) the file's name, so open a copy that
      // carries the document's title rather than the internal document.pdf.
      final named = await FileShare.namedCopy(
        path,
        FileShare.withExtension(
          _doc.title,
          'pdf',
          fallback: l10n.defaultDocumentFileName,
        ),
        key: _doc.id,
      );
      final result = await OpenFilex.open(named);
      if (result.type != ResultType.done) {
        _snack(
          l10n.docOpenPdfFailed(switch (result.type) {
            ResultType.noAppToOpen => l10n.errorNoAppToOpen,
            ResultType.fileNotFound => l10n.errorFileNotFound,
            ResultType.permissionDenied => l10n.errorPermissionDenied,
            ResultType.error || ResultType.done => l10n.errorUnexpected,
          }),
        );
      }
      return;
    }
    _snack(l10n.docNoPdfAvailable);
  });

  Future<void> _openOcr() => _guardModal(() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => OcrScreen(document: _doc)));
  });

  /// Reorder pages: its own screen, straight from the Page tab.
  Future<void> _reorderPages() => _guardModal(() async {
    if (_doc.imagePaths.length < 2) {
      _snack(AppLocalizations.of(context).docReorderMinPages);
      return;
    }
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PageReorderScreen(document: _doc)),
    );
    if (changed == true) _showPage(0);
  });

  /// Manage pages: select several, then split them out or delete them.
  Future<void> _managePages() => _guardModal(() async {
    if (_doc.imagePaths.length < 2) {
      _snack(AppLocalizations.of(context).docManageMinPages);
      return;
    }
    final result = await Navigator.of(context).push<PageManagerResult?>(
      MaterialPageRoute(builder: (_) => PageManagerScreen(document: _doc)),
    );
    if (!mounted) return;
    switch (result) {
      case PageManagerSplit():
        _showPage(0);
      case PageManagerDelete(:final indices):
        await _deletePages(indices, restoreIndex: 0);
      case null:
        break;
    }
  });

  Future<void> _addPages() => _guardModal(() async {
    final l10n = AppLocalizations.of(context);
    final source = await showModalBottomSheet<_AddSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetTile(
                icon: Icons.document_scanner_outlined,
                title: l10n.docScanMorePages,
                onTap: () => Navigator.pop(ctx, _AddSource.scan),
              ),
              SheetTile(
                icon: Icons.photo_library_outlined,
                title: l10n.homeEmptyImportGallery,
                onTap: () => Navigator.pop(ctx, _AddSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source == null || !mounted) return;

    List<String> paths = const [];
    List<PageSource?>? sources;
    try {
      if (source == _AddSource.scan) {
        // Our own camera: live page outline, auto-crop. Each page keeps its
        // untouched photo so it can be re-cropped from the full picture.
        final result = await Navigator.of(context).push<Object?>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => const CameraScanScreen(),
          ),
        );
        if (!mounted || result == null) return;
        if (result is List<ProcessedPage>) {
          paths = [for (final p in result) p.original];
          sources = [
            for (final p in result)
              p.source != null && p.quad != null
                  ? PageSource.fromQuad(p.source!, p.quad!)
                  : null,
          ];
        } else if (result == CameraScanExit.gallery) {
          paths = await _capture.pickFromGallery();
        }
      } else {
        paths = await _capture.pickFromGallery();
      }
    } catch (e) {
      if (mounted) {
        final t = AppLocalizations.of(context);
        _snack(t.docAddPagesFailed(friendlyErrorFor(e, l10n: t)));
      }
      return;
    }
    if (paths.isEmpty || !mounted) return;

    final before = _doc.pageCount;
    final t = AppLocalizations.of(context);
    final ok = await _run(
      () => _storage.appendPages(
        _doc,
        paths,
        tempSources: sources,
        onProgress: (p, total) {
          _setBusy(t.docFilteringPage(p, total));
        },
      ),
      t.docAddingPages,
      t.docAddPagesFailedPrefix,
    );
    if (ok && mounted && _pageController.hasClients) {
      _goToPage(before);
      _snack(t.docAddedPagesCount(_doc.pageCount - before));
    }
  });

  Future<void> _deleteCurrentPage() async {
    if (_busy || _modalOpen) return;
    if (_doc.pageCount < 2) {
      // The only page: removing it removes the document, so say so first.
      await _deleteDocument(onlyPage: true);
      return;
    }
    await _deletePages({_currentPage}, restoreIndex: _currentPage);
  }

  /// Deletes [indices] and offers a 5-second Undo snackbar that restores the
  /// backed-up document folder (coalescing consecutive page deletions).
  Future<void> _deletePages(
    Set<int> indices, {
    required int restoreIndex,
  }) async {
    if (_busy || indices.isEmpty) return;
    if (indices.length >= _doc.pageCount) {
      await _deleteDocument(onlyPage: _doc.pageCount == 1);
      return;
    }
    final before = _doc;
    final storage = _storage;
    final active = _pendingPageUndo;
    final coalescing =
        active != null &&
        active.before.id == before.id &&
        listEquals(active.expectedImagePaths, before.imagePaths);
    final l10n = AppLocalizations.of(context);
    _setBusy(l10n.docDeletingPage);
    Directory? backup;
    List<String>? afterPaths;
    try {
      // Only take a new backup if there is no active coalesced Undo window.
      if (!coalescing) backup = await storage.backupDocument(before);
      await storage.deletePages(before, indices);
      final latest = await storage.getDocument(before.id);
      afterPaths = latest?.imagePaths;
      _showPage(restoreIndex);
    } catch (e) {
      await storage.discardBackup(backup);
      backup = null;
      if (mounted) {
        final t = AppLocalizations.of(context);
        _snack(t.docDeletePageFailed(friendlyErrorFor(e, l10n: t)));
      }
    } finally {
      _setBusy(null);
    }
    if (afterPaths == null) {
      await storage.discardBackup(backup);
      return;
    }
    final kept = coalescing ? active.backup : backup;
    if (kept == null || !mounted) {
      await storage.discardBackup(kept);
      return;
    }
    final token = ++_pageUndoSeq;
    final totalRemoved = coalescing
        ? active.count + indices.length
        : indices.length;
    final pending = (
      before: coalescing ? active.before : before,
      backup: kept,
      expectedImagePaths: afterPaths,
      restoreIndex: coalescing ? active.restoreIndex : restoreIndex,
      count: totalRemoved,
      token: token,
    );
    _pendingPageUndo = pending;
    final snackL10n = AppLocalizations.of(context);
    unawaited(HapticFeedback.mediumImpact());
    unawaited(
      AppSnack.show(
        context,
        pending.count == 1
            ? snackL10n.docPageDeletedSingle(indices.first + 1)
            : snackL10n.docPagesDeletedMulti(pending.count),
        duration: const Duration(seconds: 5),
        actionLabel: snackL10n.commonUndo,
        protect: true,
      ).closed.then((reason) async {
        // Ignore superseded snackbars replaced by a coalesced page delete.
        if (_pendingPageUndo?.token != token) return;
        _pendingPageUndo = null;
        if (reason == SnackBarClosedReason.action) {
          try {
            final latest = await storage.getDocument(pending.before.id);
            if (latest == null ||
                !listEquals(latest.imagePaths, pending.expectedImagePaths)) {
              await storage.discardBackup(pending.backup);
              if (mounted) {
                _snack(AppLocalizations.of(context).docUndoDeleteChanged);
              }
              return;
            }
            final restored = pending.before.copyWith(
              title: latest.title,
              favorite: latest.favorite,
            );
            await storage.restoreDocument(restored, pending.backup);
            if (mounted) _showPage(pending.restoreIndex);
          } catch (e) {
            await storage.discardBackup(pending.backup);
            if (mounted) {
              final t = AppLocalizations.of(context);
              _snack(t.docRestorePageFailed(friendlyErrorFor(e, l10n: t)));
            }
          }
        } else {
          await storage.discardBackup(pending.backup);
        }
      }),
    );
  }

  Future<void> _toggleFavorite() async {
    if (_busy) return;
    unawaited(HapticFeedback.selectionClick());
    final saved = await _library.toggleFavorite(_doc);
    if (!saved && mounted) {
      _snack(AppLocalizations.of(context).homeUpdateFavFailed);
    }
  }

  Future<void> _renameDocument() => _guardModal(() async {
    final newTitle = await showAdaptiveDialog<String>(
      context: context,
      builder: (context) => RenameDialog(initial: _doc.title),
    );

    if (newTitle != null && newTitle.isNotEmpty && newTitle != _doc.title) {
      try {
        await _storage.updateDocumentTitle(_doc.id, newTitle);
      } catch (e) {
        if (mounted) {
          final t = AppLocalizations.of(context);
          _snack(t.docRenameFailed(friendlyErrorFor(e, l10n: t)));
        }
      }
    }
  });

  /// Asks first, then hides the document and offers Undo for a few seconds.
  Future<void> _deleteDocument({bool onlyPage = false}) =>
      _guardModal(() async {
        final l10n = AppLocalizations.of(context);
        final confirm = await showConfirmDeleteDialog(
          context,
          title: onlyPage
              ? l10n.docDeleteOnlyPageTitle
              : l10n.docDeleteDocumentTitle,
          message: onlyPage
              ? l10n.docDeleteOnlyPageMsg
              : l10n.docDeleteDocumentMsg,
          preview: DeletePreview(
            thumbnail: DocThumbnail(
              path: _doc.imagePaths.isNotEmpty ? _doc.imagePaths.first : null,
              cacheWidth: 200,
            ),
            title: _doc.title,
            subtitle: pluralPages(_doc.pageCount, l10n: l10n),
          ),
        );
        if (!confirm || !mounted) return;

        // Hide it at once and delete for real when the Undo notice goes away,
        // coalescing consecutive deletes with the library controller.
        final snackL10n = AppLocalizations.of(context);
        unawaited(HapticFeedback.mediumImpact());
        final doc = _doc;
        final library = _library;
        unawaited(library.hide({doc.id}));
        final staged = library.stageUndoDelete([doc]);
        unawaited(
          AppSnack.show(
            context,
            staged.count == 1
                ? snackL10n.homeDeletedSingleSnack(doc.title)
                : snackL10n.homeDeletedMultiSnack(staged.count),
            duration: const Duration(seconds: 5),
            actionLabel: snackL10n.commonUndo,
            protect: true,
          ).closed.then(
            (reason) => library.resolveUndoDelete(
              staged.token,
              undo: reason == SnackBarClosedReason.action,
            ),
          ),
        );
        Navigator.pop(context);
      });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // Rebuild on any change to this document, then keep the page in range.
    ref.watch(documentProvider(widget.document.id));
    _currentPage = _currentPage.clamp(0, math.max(0, _doc.pageCount - 1));
    ref.listen(importQueueProvider, (_, summary) {
      if (summary != null && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _snack(summary.text);
      }
    });

    if (_editing) return _buildEditMode(scheme, l10n);

    // One tint used for both the Scaffold and the body, so no straight seam
    // shows behind the bars' rounded corners.
    final tint = scheme.surfaceContainerHighest.withValues(alpha: 0.4);
    final stageColor = Color.alphaBlend(
      tint,
      Color.alphaBlend(tint, scheme.surface),
    );

    final subtitleText = _working
        ? l10n.docEnhancingSubtitle(_doc.readyCount, _doc.pageCount)
        : l10n.docMetaSubtitle(
            pluralPages(_doc.pageCount, l10n: l10n),
            _filterLabel(l10n),
            formatDocDate(_doc.createdAt, l10n: l10n, locale: locale),
          );
    final scaler = MediaQuery.textScalerOf(context);
    final titleHeight =
        scaler.scale(theme.textTheme.titleMedium?.fontSize ?? 16) * 1.35;
    final subtitleHeight =
        scaler.scale(theme.textTheme.bodySmall?.fontSize ?? 12) * 1.35;
    final toolbarHeight = math.max(
      kToolbarHeight,
      titleHeight + subtitleHeight + 16,
    );

    return Scaffold(
      backgroundColor: stageColor,
      appBar: AppBar(
        toolbarHeight: toolbarHeight,
        titleSpacing: 0,
        // Square corners (the bottom action bar keeps its rounded top).
        elevation: 3,
        scrolledUnderElevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        title: Semantics(
          button: true,
          enabled: !_busy,
          label: _doc.title,
          value: subtitleText,
          hint: l10n.commonRename,
          excludeSemantics: true,
          onTap: _busy ? null : _renameDocument,
          child: InkWell(
            onTap: _busy ? null : _renameDocument,
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          _doc.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.edit_outlined,
                        size: 16,
                        color: scheme.onSurfaceVariant,
                      ),
                    ],
                  ),
                  Text(
                    subtitleText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          IconButton(
            tooltip: _doc.favorite ? l10n.homeFavRemove : l10n.homeFavAdd,
            onPressed: _busy ? null : _toggleFavorite,
            icon: Icon(
              _doc.favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _doc.favorite ? favoriteStarColor(context) : null,
            ),
          ),
          AppMenuButton<_Menu>(
            tooltip: l10n.commonMoreOptions,
            enabled: !_busy,
            onSelected: (m) {
              switch (m) {
                case _Menu.addPages:
                  _addPages();
                case _Menu.openPdf:
                  _openPdf();
                case _Menu.removeSignature:
                  _editor.removeSignatures(_currentPage);
                case _Menu.deletePage:
                  _deleteCurrentPage();
                case _Menu.rename:
                  _renameDocument();
                case _Menu.delete:
                  _deleteDocument();
              }
            },
            itemBuilder: (_) => [
              if (!_working)
                appMenuItem<_Menu>(
                  value: _Menu.addPages,
                  icon: Icons.add_photo_alternate_outlined,
                  label: l10n.docAddPages,
                ),
              if (_doc.pageCount > 0 && !_working)
                appMenuItem<_Menu>(
                  value: _Menu.openPdf,
                  icon: Icons.open_in_new_rounded,
                  label: l10n.docOpenPdf,
                ),
              if (!_working &&
                  _doc.hasOriginals &&
                  (_doc.editOf(_currentPage)?.isSigned ?? false))
                appMenuItem<_Menu>(
                  value: _Menu.removeSignature,
                  icon: Icons.gesture,
                  label: l10n.docRemoveSignature,
                ),
              appMenuItem<_Menu>(
                value: _Menu.rename,
                icon: Icons.edit_outlined,
                label: l10n.commonRename,
              ),
              appMenuDivider,
              if (_doc.pageCount > 1 && !_working)
                appMenuItem<_Menu>(
                  value: _Menu.deletePage,
                  icon: Icons.layers_clear_outlined,
                  label: l10n.docDeleteThisPage,
                  destructive: true,
                ),
              appMenuItem<_Menu>(
                value: _Menu.delete,
                icon: Icons.delete_outline_rounded,
                label: l10n.docDeleteDocument,
                destructive: true,
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          if (_busy)
            LinearProgressIndicator(
              minHeight: 3,
              value: null,
              semanticsLabel: _busyLabel,
            )
          else if (_working)
            LinearProgressIndicator(
              minHeight: 3,
              value: _doc.readyCount / _doc.pageCount,
              semanticsLabel: l10n.docEnhancingSemantics,
            ),
          Expanded(
            child: Container(color: stageColor, child: _buildPageStage()),
          ),
        ],
      ),
      bottomNavigationBar: Material(
        color: scheme.surface,
        elevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        surfaceTintColor: Colors.transparent,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(AppTheme.radiusXl),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_doc.imagePaths.length > 1)
              DocumentThumbStrip(
                paths: _doc.imagePaths,
                pending: _doc.pendingPages.toSet(),
                currentPage: _currentPage,
                onSelected: _goToPage,
              ),
            DocumentToolbar(
              enabled: !_busy && !_working,
              hasPages: _doc.imagePaths.isNotEmpty,
              edited: _doc.editOf(_currentPage) != null,
              signed: _doc.editOf(_currentPage)?.isSigned ?? false,
              onAdd: _addPages,
              onEdit: () => setState(() {
                _editing = true;
                _editTab = 0;
              }),
              onShare: _share.showSheet,
              onWord: () => _share.export(DocumentExport.wordText),
              onSign: _editor.sign,
            ),
          ],
        ),
      ),
    );
  }

  /// The page viewer. Its key keeps zoom and scroll when the screen switches
  /// between viewing and editing.
  Widget _buildPageStage({bool editing = false}) => DocumentPageStage(
    key: _stageKey,
    controller: _pageController,
    paths: _doc.imagePaths,
    pending: _doc.pendingPages.toSet(),
    currentPage: _currentPage,
    editing: editing,
    busyLabel: _busyLabel,
    onPageChanged: (index) => setState(() => _currentPage = index),
  );

  void _goToPage(int index) {
    if (!_pageController.hasClients) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    }
  }

  /// Edit mode, built from the same [EditorScaffold] as Crop, Filter, Adjust,
  /// Sign and Eraser: page on the stage, pager pill, tools sheet, ✕ Edit ✓.
  Widget _buildEditMode(ColorScheme scheme, AppLocalizations l10n) {
    final hasPages = _doc.imagePaths.isNotEmpty;
    final edit = _doc.editOf(_currentPage);

    final tools = switch (_editTab) {
      0 => [
        EditorToolAction(
          icon: Icons.crop_rounded,
          label: l10n.commonCrop,
          onTap: _busy || !hasPages ? null : _editor.crop,
        ),
        EditorToolAction(
          icon: Icons.filter_b_and_w_outlined,
          label: l10n.commonFilter,
          onTap: _busy || !hasPages ? null : _editor.filter,
        ),
        EditorToolAction(
          icon: Icons.tune_rounded,
          label: l10n.commonAdjust,
          dot: !(edit?.adjust?.isDefault ?? true),
          onTap: _busy || !hasPages ? null : _editor.adjust,
        ),
        EditorToolAction(
          icon: Icons.text_fields_rounded,
          label: l10n.toolEditText,
          dot: _doc.hasText,
          onTap: _busy ? null : _openOcr,
        ),
      ],
      1 => [
        EditorToolAction(
          icon: Icons.draw_outlined,
          label: l10n.toolSign,
          dot: edit?.isSigned ?? false,
          onTap: _busy || !hasPages ? null : _editor.sign,
        ),
        EditorToolAction(
          icon: Icons.cleaning_services_outlined,
          label: l10n.toolEraser,
          onTap: _busy || !hasPages ? null : () => _editor.erase(),
        ),
        EditorToolAction(
          icon: Icons.back_hand_outlined,
          label: l10n.toolRemoveFingers,
          onTap: _busy || !hasPages ? null : _editor.removeFingers,
        ),
        EditorToolAction(
          icon: Icons.edit_off_outlined,
          label: l10n.toolRemoveInk,
          onTap: _busy || !hasPages ? null : _editor.removeHandwriting,
        ),
        if (_doc.hasOriginals && (edit?.isSigned ?? false))
          EditorToolAction(
            icon: Icons.gesture,
            label: l10n.docEditRemoveSign,
            onTap: _busy ? null : () => _editor.removeSignatures(_currentPage),
          ),
      ],
      _ => [
        EditorToolAction(
          icon: Icons.swap_vert_rounded,
          label: l10n.docEditReorder,
          onTap: _busy || _doc.pageCount < 2 ? null : _reorderPages,
          onDisabledTap: _busy ? null : () => _snack(l10n.docReorderHintSnack),
        ),
        EditorToolAction(
          icon: Icons.grid_view_rounded,
          label: l10n.docEditManage,
          onTap: _busy || _doc.pageCount < 2 ? null : _managePages,
          onDisabledTap: _busy ? null : () => _snack(l10n.docManageHintSnack),
        ),
        EditorToolAction(
          icon: Icons.delete_outline,
          label: l10n.docEditDeletePage,
          onTap: _busy || !hasPages ? null : _deleteCurrentPage,
        ),
      ],
    };

    void leave() => setState(() => _editing = false);

    return EditorScaffold(
      title: l10n.commonEdit,
      busy: _busy,
      busyLabel: _busyLabel,
      onClose: leave, // system back
      showClose: false, // each tool applies at once: ✕ would equal ✓
      onConfirm: leave,
      stage: _buildPageStage(editing: true),
      leading: [
        if (_doc.imagePaths.length > 1)
          EditorPager(
            index: _currentPage,
            count: _doc.imagePaths.length,
            onChanged: _goToPage,
          ),
      ],
      sheet: [
        DocumentEditTabs(
          selected: _editTab,
          onSelected: (i) => setState(() => _editTab = i),
        ),
        EditorToolRow(
          // Three equal slots so one or two tools sit on the left.
          children: [
            ...tools, // each tool is already an Expanded slot
            for (var k = tools.length; k < 3; k++) const Spacer(),
          ],
        ),
      ],
    );
  }
}
