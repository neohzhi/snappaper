import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:io';
import 'dart:math' as math;

import 'package:path_provider/path_provider.dart';

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/finger_remover.dart';
import 'package:snappaper/core/imaging/processing/handwriting_remover.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/core/imaging/processing/signature_stamper.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/core/widgets/app_menu.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/features/crop/presentation/crop_screen.dart';
import 'package:snappaper/features/adjust/domain/enhance_page.dart';
import 'package:snappaper/features/adjust/presentation/adjust_screen.dart';
import 'package:snappaper/features/adjust/presentation/filter_screen.dart';
import 'package:snappaper/features/documents/data/export/export_service.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/documents/presentation/widgets/rename_dialog.dart';
import 'package:snappaper/features/documents/presentation/document_share_flow.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_edit_tabs.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_page_stage.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_thumb_strip.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_toolbar.dart';
import 'package:snappaper/features/documents/presentation/ocr_screen.dart';
import 'package:snappaper/features/documents/presentation/page_manager_screen.dart';
import 'package:snappaper/features/documents/presentation/page_reorder_screen.dart';
import 'package:snappaper/features/documents/presentation/widgets/sheet_tile.dart';
import 'package:snappaper/features/eraser/presentation/eraser_screen.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/scan/presentation/camera_scan_screen.dart';
import 'package:snappaper/features/signature/presentation/sign_page_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/widgets/edit_review_screen.dart';
import 'package:snappaper/features/documents/application/import_queue.dart';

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

  // Notices float above the thumbnail strip and the toolbar.
  // Keeps the page viewer (and its zoom / scroll state) alive when the screen
  // switches between viewing and editing.
  final GlobalKey _stageKey = GlobalKey();
  // The bars are the Scaffold's own bottomNavigationBar, which already lifts
  // notices above them, so nothing extra is needed here.
  List<GlobalKey> get _bottomBars => const [];
  int _currentPage = 0;

  /// What the screen is doing; null when idle.
  String? _busyLabel;
  bool get _busy => _busyLabel != null;

  void _setBusy(String? label) {
    if (mounted) setState(() => _busyLabel = label);
  }

  bool _editing = false;
  int _editTab = 0; // 0 Images, 1 Markup, 2 Page
  late final PageController _pageController;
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
    if (_doc.pageCount < action.minPages) {
      _snack(
        action.minPages > 1
            ? 'This document needs at least ${action.minPages} pages.'
            : 'This document has no pages.',
      );
      return;
    }
    // Renaming stays available while pages are being enhanced.
    if (_working && action != DocumentAction.rename) {
      _snack('Pages are still being prepared. Try again in a moment.');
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
        await _crop();
      case DocumentAction.filter:
        await _openFilter();
      case DocumentAction.adjust:
        await _openAdjust();
      case DocumentAction.editText:
        await _openOcr();
      case DocumentAction.sign:
        await _signPage();
      case DocumentAction.eraser:
        await _openEraser();
      case DocumentAction.removeFingers:
        await _removeFingers();
      case DocumentAction.removeInk:
        await _removeHandwriting();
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
    AppSnack.show(context, message, above: _bottomBars);
  }

  String get _filterLabel => switch (_doc.filter) {
    ImageFilters.auto => 'No shadow',
    ImageFilters.bw => 'Black & white',
    ImageFilters.gray => 'Grayscale',
    'custom' => 'Custom',
    _ => 'Original',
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
      _snack('$errorPrefix: ${friendlyError(e)}');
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
  Future<void> _ensurePdf() async {
    final p = _doc.pdfPath;
    if (p != null && await File(p).exists()) return;
    if (!mounted) return;
    await _run(
      () => _storage.ensurePdf(_doc),
      'Preparing PDF…',
      'Could not build the PDF',
    );
  }

  Future<void> _openPdf() async {
    await _ensurePdf();
    if (!mounted) return;
    final path = _doc.pdfPath;
    if (path != null && await File(path).exists()) {
      // Viewers show (and re-share) the file's name, so open a copy that
      // carries the document's title rather than the internal document.pdf.
      final named = await FileShare.namedCopy(
        path,
        FileShare.withExtension(_doc.title, 'pdf'),
        key: _doc.id,
      );
      final result = await OpenFilex.open(named);
      if (result.type != ResultType.done) {
        _snack('Could not open PDF: ${result.message}');
      }
      return;
    }
    _snack('No PDF file available for this document.');
  }

  Future<void> _crop() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _currentPage;
    final edit = _doc.editOf(index);
    if (edit != null &&
        (edit.losesOnRebuild || !(edit.adjust?.isDefault ?? true))) {
      final ok = await _confirm(
        'Crop this page?',
        'Cropping rebuilds the page from the original photo, so its '
            '${edit.isSigned
                ? 'signature'
                : edit.retouched
                ? 'erased or cleaned areas'
                : 'filter adjustments'} will be removed.',
        'Crop anyway',
      );
      if (!ok || !mounted) return;
    }
    // Always reopen the crop on the UNTOUCHED photo with the previous frame
    // pre-selected, never on the already-cropped page, so nothing that was cut
    // off is lost. Pages without a kept photo (older scans, Google scanner)
    // fall back to their unfiltered original; cropping them keeps that picture
    // as the source for next time.
    var src = _doc.sourceOf(index);
    if (src != null && !await File(src.path).exists()) src = null;
    if (!mounted) return;
    final source =
        src?.path ??
        (_doc.hasOriginals
            ? _doc.originalPaths[index]
            : _doc.imagePaths[index]);
    final quad = await Navigator.of(context).push<Quad>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            CropScreen(imagePath: source, initialQuad: src?.cropQuad),
      ),
    );
    if (quad == null || !mounted) return;
    await _run(
      () => _storage.cropPage(_doc, index, quad),
      'Cropping…',
      'Could not crop',
    );
  }

  /// The base look page [index] was last rendered with.
  String _lookOf(int index) {
    final f = _doc.filter == 'custom'
        ? (_doc.sourceOf(index)?.pageFilter ?? ImageFilters.original)
        : _doc.filter;
    return switch (f) {
      ImageFilters.original ||
      ImageFilters.auto ||
      ImageFilters.bw ||
      ImageFilters.gray => f,
      // ID card look has no Enhance equivalent: start from Magic colour.
      _ =>
        ImageFilters.isRenderable(f)
            ? ImageFilters.auto
            : ImageFilters.original,
    };
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  /// Look and sliders page [i] has right now. Without a kept original the page
  /// itself is the starting point and already contains earlier adjustments, so
  /// the sliders start neutral.
  PageAdjust _adjustOf(int i) {
    if (!_doc.hasOriginals) return PageAdjust.forLook(ImageFilters.original);
    return _doc.editOf(i)?.adjust ?? PageAdjust.forLook(_lookOf(i));
  }

  List<EnhancePage> _enhancePages() => [
    for (var i = 0; i < _doc.pageCount; i++)
      EnhancePage(
        basePath: _doc.hasOriginals
            ? _doc.originalPaths[i]
            : _doc.imagePaths[i],
        thumbPath: _doc.imagePaths[i],
        current: _adjustOf(i),
        signed: _doc.hasOriginals && (_doc.editOf(i)?.isSigned ?? false),
      ),
  ];

  /// Filter: Original, No shadow, B&W, Grayscale, for all pages or a chosen few.
  Future<void> _openFilter() async {
    if (_doc.imagePaths.isEmpty) return;
    if (!_doc.hasOriginals) {
      _snack(
        'Filters need the original photo, which this document does not have. Use Adjust instead.',
      );
      return;
    }
    final result = await Navigator.of(context).push<FilterResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            FilterScreen(pages: _enhancePages(), initialIndex: _currentPage),
      ),
    );
    if (result == null || !mounted) return;
    await _commitAdjusts({
      for (final i in result.pages) i: _adjustOf(i).withLook(result.look),
    });
  }

  /// Adjust: brightness, contrast, sharpness, shadow / glare / show-through
  /// removal, for all pages or a chosen few. Each page keeps its own filter.
  Future<void> _openAdjust() async {
    if (_doc.imagePaths.isEmpty) return;
    final result = await Navigator.of(context).push<AdjustResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            AdjustScreen(pages: _enhancePages(), initialIndex: _currentPage),
      ),
    );
    if (result == null || !mounted) return;
    await _commitAdjusts({
      for (final i in result.pages) i: result.change.applyTo(_adjustOf(i)),
    });
  }

  /// Renders [wanted] (page index to its new look and sliders) and saves it.
  Future<void> _commitAdjusts(Map<int, PageAdjust> wanted) async {
    final hasOriginal = _doc.hasOriginals;
    final changed = <int, PageAdjust>{
      for (final e in wanted.entries)
        if (e.value != _adjustOf(e.key)) e.key: e.value,
    };
    if (changed.isEmpty) return;

    // Every page given the same plain look is just a document filter: keep it
    // one (it also keeps the document out of the "mixed" state).
    final firstLook = wanted.values.first.look;
    final asDocumentFilter =
        hasOriginal &&
        wanted.length == _doc.pageCount &&
        wanted.values.every((a) => a.isDefault && a.look == firstLook);

    final affected = asDocumentFilter
        ? [for (var i = 0; i < _doc.pageCount; i++) i]
        : changed.keys.toList();
    final signed = hasOriginal
        ? affected.where((i) => _doc.editOf(i)?.losesOnRebuild ?? false).length
        : 0;
    if (signed > 0) {
      final ok = await _confirm(
        'Discard page edits?',
        signed == 1
            ? 'This rebuilds a page from its original, which removes its signature or erased areas.'
            : 'This rebuilds the pages from their originals, which removes the signatures or erased areas on $signed of them.',
        'Apply anyway',
      );
      if (!ok || !mounted) return;
    }

    void progress(int p, int t) {
      _setBusy('Applying to page $p of $t…');
    }

    if (asDocumentFilter) {
      await _run(
        () => _storage.setFilter(_doc, firstLook, onProgress: progress),
        'Applying…',
        'Could not apply the filter',
      );
      return;
    }
    await _run(
      () => _storage.adjustPages(_doc, changed, onProgress: progress),
      'Applying…',
      'Could not apply the changes',
    );
  }

  /// Draw a signature once (kept on the phone), then place it on this page.
  Future<void> _signPage() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _currentPage;
    final placements = await Navigator.of(context)
        .push<List<SignaturePlacement>>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => SignPageScreen(pagePath: _doc.imagePaths[index]),
          ),
        );
    if (placements == null || placements.isEmpty || !mounted) return;
    final ok = await _run(
      () => _storage.signPage(_doc, index, placements),
      'Adding signature…',
      'Could not add the signature',
    );
    if (!ok || !mounted) return;
    AppSnack.show(
      context,
      placements.length == 1
          ? 'Signature added'
          : '${placements.length} signatures added',
      above: _bottomBars,
      actionLabel: _doc.hasOriginals ? 'Remove' : null,
      onAction: () => _removeSignatures(index),
    );
  }

  /// Asks first: removing re-renders the page from its original, which also
  /// drops every signature on it, not only the last one added.
  Future<void> _removeSignatures(int index) async {
    if (!mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: const Icon(Icons.gesture),
        title: const Text('Remove signatures?'),
        content: Text(
          (_doc.editOf(index)?.retouched ?? false)
              ? 'Every signature on page ${index + 1} will be removed. Areas '
                    'you erased or cleaned on this page will also come back.'
              : 'Every signature on page ${index + 1} will be removed. The '
                    'rest of the page stays as it is.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    await _run(
      () => _storage.clearSignatures(_doc, index),
      'Removing signature…',
      'Could not remove the signature',
    );
  }

  /// Applies an edited image to page [index] and offers Undo for a few seconds.
  /// The page as it was (picture, edit record, text) is kept aside in one small
  /// temp file, not as a copy of the whole document.
  Future<bool> _applyPageEdit(
    int index,
    String newPath, {
    required String busy,
    required String error,
    required String done,
  }) async {
    final before = _doc;
    String? backup;
    try {
      final tmp = await getTemporaryDirectory();
      backup =
          '${tmp.path}/undo_page_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(before.imagePaths[index]).copy(backup);
    } catch (_) {
      backup = null; // no Undo, the edit itself still goes ahead
    }
    final ok = await _run(
      () => _storage.updatePageImage(_doc, index, newPath),
      busy,
      error,
    );
    final kept = backup;
    if (!ok || kept == null || !mounted) {
      if (kept != null) {
        try {
          await File(kept).delete();
        } catch (_) {}
      }
      if (ok) _snack(done);
      return ok;
    }
    final applied = _doc.imagePaths[index];
    final storage = _storage;
    HapticFeedback.mediumImpact();
    AppSnack.show(
      context,
      done,
      duration: const Duration(seconds: 6),
      actionLabel: 'Undo',
      protect: true,
      above: _bottomBars,
    ).closed.then((reason) async {
      if (reason == SnackBarClosedReason.action) {
        // Only while the page is still the one this edit produced.
        if (!mounted ||
            index >= _doc.imagePaths.length ||
            _doc.imagePaths[index] != applied) {
          _snack('The page has changed since, so this cannot be undone.');
        } else {
          try {
            await storage.restorePageImage(
              _doc,
              index,
              kept,
              before.editOf(index),
              ocrText: before.ocrText,
            );
            _showPage(index);
            _snack('Edit undone');
          } catch (e) {
            _snack('Could not undo: ${friendlyError(e)}');
          }
        }
      }
      try {
        await File(kept).delete();
      } catch (_) {}
    });
    return true;
  }

  Future<void> _openEraser({bool inkOnly = false}) async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _currentPage;
    final editedPath = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EraserScreen(
          imagePath: _doc.imagePaths[index],
          startInkOnly: inkOnly,
        ),
      ),
    );
    if (editedPath == null || !mounted) return;
    await _applyPageEdit(
      index,
      editedPath,
      busy: 'Applying eraser…',
      error: 'Could not apply eraser',
      done: 'Page erased',
    );
  }

  Future<void> _removeFingers() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _currentPage;
    _setBusy('Scanning for fingers on borders…');
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/finger_clean_$stamp.jpg';
      // Look for fingers in the colour original (skin has no colour left on a
      // gray or black and white page); clean the page as it is shown.
      final res = await FingerRemover.processFile(
        _doc.imagePaths[index],
        dest,
        detectFrom: _doc.hasOriginals ? _doc.originalPaths[index] : null,
      );
      if (!mounted) return;
      if (res.detected) {
        _setBusy(null);
        // Colour alone cannot tell a finger from every skin-coloured thing on a
        // page, so the person checks the result before the page is changed.
        final apply = await showEditReview(
          context,
          title: res.fingerCount == 1
              ? 'Finger removed'
              : '${res.fingerCount} fingers removed',
          beforePath: _doc.imagePaths[index],
          afterPath: dest,
        );
        if (!apply || !mounted) {
          _snack('Kept the page as it was');
          return;
        }
        await _applyPageEdit(
          index,
          dest,
          busy: 'Removing fingers…',
          error: 'Could not remove fingers',
          done: 'Removed ${res.fingerCount} finger(s)',
        );
      } else {
        _snack('No fingers detected on page borders');
      }
    } catch (e) {
      _snack('Could not remove fingers: ${friendlyError(e)}');
    } finally {
      _setBusy(null);
    }
  }

  /// Asks how to remove the writing: brush over it (the Eraser with Pen only
  /// on), colour pen on the whole page, or all dark ink on the whole page.
  /// The whole-page ways show a before / after the person confirms.
  Future<void> _removeHandwriting() async {
    if (_doc.imagePaths.isEmpty) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.brush_rounded),
              title: const Text('Brush over the writing'),
              subtitle: const Text(
                'Pen or pencil under the brush only; print stays.',
              ),
              onTap: () => Navigator.pop(ctx, 'brush'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Coloured pen, automatic'),
              subtitle: const Text(
                'Blue, red, green or purple ink on the whole page.',
              ),
              onTap: () => Navigator.pop(ctx, 'coloured'),
            ),
            ListTile(
              leading: const Icon(Icons.edit_off_outlined),
              title: const Text('All dark ink, automatic'),
              subtitle: const Text(
                'Every dark mark on the page, print included. Notebook pages only.',
              ),
              onTap: () => Navigator.pop(ctx, 'dark'),
            ),
          ],
        ),
      ),
    );
    if (choice == null || !mounted) return;
    if (choice == 'brush') {
      await _openEraser(inkOnly: true);
      return;
    }
    final coloured = choice == 'coloured';
    final index = _currentPage;
    _setBusy('Removing ink…');
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/handwriting_clean_$stamp.jpg';
      final res = await HandwritingRemover.processFile(
        _doc.imagePaths[index],
        dest,
        coloured: coloured,
      );
      if (!mounted) return;
      if (!res.detected) {
        _snack(
          coloured
              ? 'No coloured ink found on this page'
              : 'No dark ink found on this page',
        );
        return;
      }
      _setBusy(null);
      final apply = await showEditReview(
        context,
        title: 'Ink removed',
        beforePath: _doc.imagePaths[index],
        afterPath: dest,
      );
      if (!apply || !mounted) {
        _snack('Kept the page as it was');
        return;
      }
      await _applyPageEdit(
        index,
        dest,
        busy: 'Removing ink…',
        error: 'Could not remove ink',
        done: 'Ink removed',
      );
    } catch (e) {
      _snack('Could not remove ink: ${friendlyError(e)}');
    } finally {
      _setBusy(null);
    }
  }

  Future<void> _openOcr() async {
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => OcrScreen(document: _doc)));
  }

  /// Reorder pages: its own screen, straight from the Page tab.
  Future<void> _reorderPages() async {
    if (_doc.imagePaths.length < 2) {
      _snack('Reordering needs at least 2 pages.');
      return;
    }
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PageReorderScreen(document: _doc)),
    );
    if (changed == true) _showPage(0);
  }

  /// Manage pages: select several, then split them out or delete them.
  Future<void> _managePages() async {
    if (_doc.imagePaths.length < 2) {
      _snack('Managing pages needs at least 2 pages.');
      return;
    }
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => PageManagerScreen(document: _doc)),
    );
    if (changed == true) _showPage(0);
  }

  Future<void> _addPages() async {
    final source = await showModalBottomSheet<_AddSource>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SheetTile(
                icon: Icons.document_scanner_outlined,
                title: 'Scan more pages',
                onTap: () => Navigator.pop(ctx, _AddSource.scan),
              ),
              SheetTile(
                icon: Icons.photo_library_outlined,
                title: 'Import from gallery',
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
      _snack('Could not add pages: ${friendlyError(e)}');
      return;
    }
    if (paths.isEmpty || !mounted) return;

    final before = _doc.pageCount;
    final ok = await _run(
      () => _storage.appendPages(
        _doc,
        paths,
        tempSources: sources,
        onProgress: (p, t) {
          _setBusy('Filtering page $p of $t…');
        },
      ),
      'Adding pages…',
      'Could not add pages',
    );
    if (ok && mounted && _pageController.hasClients) {
      _pageController.animateToPage(
        before,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
      _snack('Added ${_doc.pageCount - before} page(s)');
    }
  }

  Future<void> _deleteCurrentPage() async {
    if (_doc.pageCount < 2) {
      // The only page: removing it removes the document, so say so first.
      await _deleteDocument(onlyPage: true);
      return;
    }
    final index = _currentPage;
    final before = _doc;
    final storage = _storage;
    _setBusy('Deleting page…');
    Directory? backup;
    try {
      // Keep a copy aside so the Undo below can bring the page back.
      backup = await storage.backupDocument(before);
      await storage.deletePages(before, {index});
      _showPage(index);
    } catch (e) {
      await storage.discardBackup(backup);
      backup = null;
      _snack('Could not delete page: ${friendlyError(e)}');
    } finally {
      _setBusy(null);
    }
    final kept = backup;
    if (kept == null || !mounted) {
      await storage.discardBackup(kept);
      return;
    }
    HapticFeedback.mediumImpact();
    AppSnack.show(
      context,
      'Page ${index + 1} deleted',
      duration: const Duration(seconds: 5),
      actionLabel: 'Undo',
      protect: true,
      above: _bottomBars,
    ).closed.then((reason) async {
      if (reason == SnackBarClosedReason.action) {
        await storage.restoreDocument(before, kept);
        _showPage(index);
      } else {
        await storage.discardBackup(kept);
      }
    });
  }

  Future<void> _toggleFavorite() async {
    HapticFeedback.selectionClick();
    final saved = await _library.toggleFavorite(_doc);
    if (!saved && mounted) _snack('Could not update favorites');
  }

  Future<void> _renameDocument() async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => RenameDialog(initial: _doc.title),
    );

    if (newTitle != null && newTitle.isNotEmpty && newTitle != _doc.title) {
      try {
        await _storage.updateDocumentTitle(_doc.id, newTitle);
      } catch (e) {
        _snack('Could not rename: ${friendlyError(e)}');
      }
    }
  }

  /// Asks first, then hides the document and offers Undo for a few seconds.
  Future<void> _deleteDocument({bool onlyPage = false}) async {
    final confirm = await showConfirmDeleteDialog(
      context,
      title: onlyPage ? 'Delete the only page?' : 'Delete document?',
      message: onlyPage
          ? 'This is the only page, so the whole document will be deleted. '
                'You can still undo right after.'
          : 'The document and its PDF will be removed from this device. '
                'You can still undo right after.',
      preview: DeletePreview(
        thumbnail: DocThumbnail(
          path: _doc.imagePaths.isNotEmpty ? _doc.imagePaths.first : null,
          cacheWidth: 200,
        ),
        title: _doc.title,
        subtitle: pluralPages(_doc.pageCount),
      ),
    );
    if (!confirm || !mounted) return;

    // Hide it at once and delete for real when the Undo notice goes away,
    // the same way the library does.
    HapticFeedback.mediumImpact();
    final doc = _doc;
    final library = _library;
    library.hide({doc.id});
    AppSnack.show(
      context,
      'Deleted "${doc.title}"',
      duration: const Duration(seconds: 5),
      actionLabel: 'Undo',
      protect: true,
    ).closed.then((reason) {
      if (reason == SnackBarClosedReason.action) {
        return library.restore({doc.id});
      }
      return library.commitDelete([doc]);
    });
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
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

    if (_editing) return _buildEditMode(scheme);

    // One tint used for both the Scaffold and the body, so no straight seam
    // shows behind the bars' rounded corners.
    final tint = scheme.surfaceContainerHighest.withValues(alpha: 0.4);
    final stageColor = Color.alphaBlend(
      tint,
      Color.alphaBlend(tint, scheme.surface),
    );

    return Scaffold(
      backgroundColor: stageColor,
      appBar: AppBar(
        titleSpacing: 0,
        // Square corners (the bottom action bar keeps its rounded top).
        elevation: 3,
        scrolledUnderElevation: 3,
        shadowColor: Colors.black.withValues(alpha: 0.18),
        title: InkWell(
          onTap: _renameDocument,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _doc.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  _working
                      ? 'Enhancing ${_doc.readyCount} of ${_doc.pageCount} pages'
                      : '${pluralPages(_doc.pageCount)} · $_filterLabel · ${formatDocDate(_doc.createdAt)}',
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
        actions: [
          IconButton(
            tooltip: _doc.favorite
                ? 'Remove from favorites'
                : 'Add to favorites',
            onPressed: _toggleFavorite,
            icon: Icon(
              _doc.favorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: _doc.favorite ? Colors.amber.shade600 : null,
            ),
          ),
          AppMenuButton<_Menu>(
            tooltip: 'More options',
            enabled: !_busy,
            onSelected: (m) {
              switch (m) {
                case _Menu.addPages:
                  _addPages();
                case _Menu.openPdf:
                  _openPdf();
                case _Menu.removeSignature:
                  _removeSignatures(_currentPage);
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
                  label: 'Add pages',
                ),
              if (_doc.pageCount > 0 && !_working)
                appMenuItem<_Menu>(
                  value: _Menu.openPdf,
                  icon: Icons.open_in_new_rounded,
                  label: 'Open PDF',
                ),
              if (!_working &&
                  _doc.hasOriginals &&
                  (_doc.editOf(_currentPage)?.isSigned ?? false))
                appMenuItem<_Menu>(
                  value: _Menu.removeSignature,
                  icon: Icons.gesture,
                  label: 'Remove signature',
                ),
              appMenuItem<_Menu>(
                value: _Menu.rename,
                icon: Icons.edit_outlined,
                label: 'Rename',
              ),
              appMenuDivider,
              if (_doc.pageCount > 1 && !_working)
                appMenuItem<_Menu>(
                  value: _Menu.deletePage,
                  icon: Icons.layers_clear_outlined,
                  label: 'Delete this page',
                  destructive: true,
                ),
              appMenuItem<_Menu>(
                value: _Menu.delete,
                icon: Icons.delete_outline_rounded,
                label: 'Delete document',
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
              semanticsLabel: 'Enhancing pages',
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
              onSign: _signPage,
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

  void _goToPage(int index) => _pageController.animateToPage(
    index,
    duration: const Duration(milliseconds: 250),
    curve: Curves.easeOut,
  );

  /// Edit mode, built from the same [EditorScaffold] as Crop, Filter, Adjust,
  /// Sign and Eraser: page on the stage, pager pill, tools sheet, ✕ Edit ✓.
  Widget _buildEditMode(ColorScheme scheme) {
    final hasPages = _doc.imagePaths.isNotEmpty;
    final edit = _doc.editOf(_currentPage);

    final tools = switch (_editTab) {
      0 => [
        EditorToolAction(
          icon: Icons.crop_rounded,
          label: 'Crop',
          onTap: _busy || !hasPages ? null : _crop,
        ),
        EditorToolAction(
          icon: Icons.auto_fix_high,
          label: 'Filter',
          onTap: _busy || !hasPages ? null : _openFilter,
        ),
        EditorToolAction(
          icon: Icons.tune_rounded,
          label: 'Adjust',
          dot: !(edit?.adjust?.isDefault ?? true),
          onTap: _busy || !hasPages ? null : _openAdjust,
        ),
        EditorToolAction(
          icon: Icons.text_fields_rounded,
          label: 'Edit Text',
          dot: _doc.hasText,
          onTap: _busy ? null : _openOcr,
        ),
      ],
      1 => [
        EditorToolAction(
          icon: Icons.draw_outlined,
          label: 'Sign',
          dot: edit?.isSigned ?? false,
          onTap: _busy || !hasPages ? null : _signPage,
        ),
        EditorToolAction(
          icon: Icons.auto_fix_normal_outlined,
          label: 'Eraser',
          onTap: _busy || !hasPages ? null : () => _openEraser(),
        ),
        EditorToolAction(
          icon: Icons.back_hand_outlined,
          label: 'No Fingers',
          onTap: _busy || !hasPages ? null : _removeFingers,
        ),
        EditorToolAction(
          icon: Icons.edit_off_outlined,
          label: 'Remove Ink',
          onTap: _busy || !hasPages ? null : _removeHandwriting,
        ),
        if (_doc.hasOriginals && (edit?.isSigned ?? false))
          EditorToolAction(
            icon: Icons.gesture,
            label: 'Remove Sign',
            onTap: _busy ? null : () => _removeSignatures(_currentPage),
          ),
      ],
      _ => [
        EditorToolAction(
          icon: Icons.swap_vert_rounded,
          label: 'Reorder',
          onTap: _busy || _doc.pageCount < 2 ? null : _reorderPages,
          onDisabledTap: _busy
              ? null
              : () => _snack('Add a second page to reorder pages.'),
        ),
        EditorToolAction(
          icon: Icons.grid_view_rounded,
          label: 'Manage',
          onTap: _busy || _doc.pageCount < 2 ? null : _managePages,
          onDisabledTap: _busy
              ? null
              : () => _snack('Add a second page to manage pages.'),
        ),
        EditorToolAction(
          icon: Icons.delete_outline,
          label: 'Delete Page',
          onTap: _busy || !hasPages ? null : _deleteCurrentPage,
        ),
        EditorToolAction(
          icon: Icons.drive_file_rename_outline,
          label: 'Rename',
          onTap: _busy ? null : _renameDocument,
        ),
      ],
    };

    void leave() => setState(() => _editing = false);

    return EditorScaffold(
      title: 'Edit',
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
