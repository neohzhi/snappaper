import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:io';
import 'dart:isolate';

import 'package:path_provider/path_provider.dart';

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/finger_remover.dart';
import 'package:snappaper/core/imaging/processing/handwriting_remover.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/core/imaging/processing/signature_stamper.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/utils/device_saver.dart';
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
import 'package:snappaper/features/documents/presentation/ocr_screen.dart';
import 'package:snappaper/features/documents/presentation/page_manager_screen.dart';
import 'package:snappaper/features/documents/presentation/page_reorder_screen.dart';
import 'package:snappaper/features/documents/presentation/widgets/sheet_tile.dart';
import 'package:snappaper/features/documents/presentation/widgets/tool_button.dart';
import 'package:snappaper/features/documents/presentation/widgets/zoomable_page.dart';
import 'package:snappaper/features/eraser/presentation/eraser_screen.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/scan/presentation/camera_scan_screen.dart';
import 'package:snappaper/features/signature/presentation/sign_page_screen.dart';
import 'package:archive/archive.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:open_filex/open_filex.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/widgets/edit_review_screen.dart';
import 'package:snappaper/features/documents/application/import_queue.dart';

enum _Menu { addPages, openPdf, removeSignature, deletePage, rename, delete }

enum _AddSource { scan, gallery }

/// What to do with a file once its type is chosen.
enum _Delivery { share, save, gallery }

enum _Export { wordText, wordPictures, excel, text }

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
  // popped, so an operation that finishes late can still refresh the library
  // (`ref` itself must not be used once the screen is disposed).
  late final StorageService _storage;
  late final CaptureService _capture;
  late final ExportService _exporter;
  late final DocumentsController _library;

  late ScannedDocument _doc;

  // Notices float above the thumbnail strip and the toolbar.
  // Keeps the page viewer (and its zoom / scroll state) alive when the screen
  // switches between viewing and editing.
  final GlobalKey _stageKey = GlobalKey();
  // The bars are the Scaffold's own bottomNavigationBar, which already lifts
  // notices above them, so nothing extra is needed here.
  List<GlobalKey> get _bottomBars => const [];
  int _currentPage = 0;
  bool _busy = false;
  String? _busyLabel;

  /// Zoomed pages by file path. Paging locks only while the page on screen is zoomed.
  final Set<String> _zoomedPages = <String>{};
  bool _multiTouch = false;
  bool get _pagingLocked {
    if (_multiTouch) return true;
    final paths = _doc.imagePaths;
    return _currentPage < paths.length &&
        _zoomedPages.contains(paths[_currentPage]);
  }

  void _setZoom(String path, bool zoomed) {
    if (!mounted) return;
    final before = _pagingLocked;
    if (zoomed ? !_zoomedPages.add(path) : !_zoomedPages.remove(path)) {
      return;
    }
    if (before != _pagingLocked) setState(() {});
  }

  void _setMultiTouch(bool multi) {
    if (!mounted || multi == _multiTouch) return;
    setState(() => _multiTouch = multi);
  }

  bool _editing = false;
  int _editTab = 0; // 0 Images, 1 Markup, 2 Page
  late final PageController _pageController;
  final ScrollController _thumbController = ScrollController();

  @override
  void initState() {
    super.initState();
    _storage = ref.read(storageServiceProvider);
    _capture = ref.read(captureServiceProvider);
    _exporter = ref.read(exportServiceProvider);
    _library = ref.read(documentsProvider.notifier);
    _doc = widget.document;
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
        await _export(_Export.wordText);
      case DocumentAction.exportExcel:
        await _export(_Export.excel);
      case DocumentAction.exportText:
        await _export(_Export.text);
      case DocumentAction.exportImages:
        await _shareImages();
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
    _thumbController.dispose();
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
    setState(() {
      _busy = true;
      _busyLabel = label;
    });
    try {
      final updated = await op();
      _library.reload();
      if (!mounted) return true;
      setState(() => _doc = updated);
      return true;
    } catch (e) {
      _snack('$errorPrefix: ${friendlyError(e)}');
      return false;
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _reload({int? page}) async {
    final fresh = await _storage.getDocument(_doc.id);
    _library.reload();
    if (!mounted) return;
    if (fresh == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      _doc = fresh;
      _currentPage = (page ?? _currentPage).clamp(0, fresh.pageCount - 1);
    });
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

  String _safeName(String name) => FileShare.safeBaseName(name);

  static String _extOf(String path) {
    final dot = path.lastIndexOf('.');
    return dot == -1 ? 'jpg' : path.substring(dot + 1).toLowerCase();
  }

  static String _mimeOf(String path) => switch (_extOf(path)) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };

  /// Second step after choosing a file type: hand it to another app, or keep a
  /// copy on this device. Null when dismissed.
  Future<_Delivery?> _askDelivery(String what, {bool gallery = false}) {
    final theme = Theme.of(context);
    return showModalBottomSheet<_Delivery>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    what,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SheetTile(
                icon: Icons.ios_share_rounded,
                title: 'Share',
                onTap: () => Navigator.pop(ctx, _Delivery.share),
              ),
              // Pictures go to the gallery instead of a file on the device.
              if (!gallery)
                SheetTile(
                  icon: Icons.save_alt_rounded,
                  title: 'Save to device',
                  onTap: () => Navigator.pop(ctx, _Delivery.save),
                ),
              // Pictures only: straight into the phone's photo gallery.
              if (gallery)
                SheetTile(
                  icon: Icons.photo_library_outlined,
                  title: 'Save to gallery',
                  onTap: () => Navigator.pop(ctx, _Delivery.gallery),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the system "save as" screen so the user picks where the file goes.
  /// Give the file's [path] when there is one (streamed, never held in
  /// memory), or [bytes] for data built in memory.
  Future<void> _saveToDevice(
    String name,
    String mime, {
    String? path,
    Uint8List? bytes,
  }) async {
    if (DeviceSaver.busy) return;
    try {
      final outcome = await DeviceSaver.save(
        path: path,
        bytes: bytes,
        name: name,
        mime: mime,
      );
      if (outcome == SaveOutcome.saved) _snack('Saved $name');
    } catch (e) {
      _snack(
        'Could not save the file (${friendlyError(e)}). Try Share instead.',
      );
    }
  }

  Future<void> _deliverFile(
    String path,
    String name,
    String mime,
    _Delivery how,
  ) async {
    if (how == _Delivery.share) {
      try {
        await FileShare.share([ShareItem(path, name, mime)], text: _doc.title);
      } catch (e) {
        _snack('Could not share the file (${friendlyError(e)}).');
      }
      return;
    }
    await _saveToDevice(name, mime, path: path);
  }

  Future<void> _sharePdf() async {
    final how = await _askDelivery('PDF');
    if (how == null || !mounted) return;
    await _ensurePdf();
    if (!mounted) return;
    final path = _doc.pdfPath;
    if (path != null && await File(path).exists()) {
      await _deliverFile(
        path,
        '${_safeName(_doc.title)}.pdf',
        'application/pdf',
        how,
      );
    } else {
      await _deliverImages(how);
    }
  }

  Future<void> _shareImages() async {
    if (_doc.imagePaths.isEmpty) return;
    final how = await _askDelivery('Images', gallery: true);
    if (how == null || !mounted) return;
    await _deliverImages(how);
  }

  /// Puts every page into the photo gallery as its own picture (no zip). Each
  /// page is copied to a temporary file with a readable name first, because the
  /// gallery keeps the file's name.
  Future<void> _saveToGallery(List<String> paths) async {
    setState(() {
      _busy = true;
      _busyLabel = 'Saving…';
    });
    Directory? temp;
    try {
      if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
        _snack('Allow photo access to save pages to the gallery.');
        return;
      }
      temp = await Directory.systemTemp.createTemp('gallery_');
      final base = _safeName(_doc.title);
      for (var i = 0; i < paths.length; i++) {
        final name = FileShare.pageName(
          base,
          i,
          paths.length,
          _extOf(paths[i]),
        );
        final copy = await File(paths[i]).copy('${temp.path}/$name');
        await Gal.putImage(copy.path);
      }
      _snack(
        paths.length == 1
            ? 'Saved to gallery'
            : 'Saved ${paths.length} pages to gallery',
      );
    } on GalException catch (e) {
      _snack(
        e.type == GalExceptionType.permissionDenied
            ? 'Allow photo access to save pages to the gallery.'
            : 'Could not save to the gallery: ${e.type.message}',
      );
    } catch (e) {
      _snack('Could not save to the gallery: ${friendlyError(e)}');
    } finally {
      try {
        await temp?.delete(recursive: true);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _deliverImages(_Delivery how) async {
    final paths = _doc.imagePaths;
    if (paths.isEmpty) return;
    if (how == _Delivery.gallery) {
      await _saveToGallery(List<String>.of(paths));
      return;
    }
    if (how == _Delivery.share) {
      try {
        await FileShare.share([
          for (var i = 0; i < paths.length; i++)
            ShareItem(
              paths[i],
              FileShare.pageName(_doc.title, i, paths.length, _extOf(paths[i])),
              _mimeOf(paths[i]),
            ),
        ], text: _doc.title);
      } catch (e) {
        _snack('Could not share the pictures (${friendlyError(e)}).');
      }
      return;
    }
    // The system save screen writes one file per visit, so several pages go
    // into a single zip instead of asking for a location per page.
    final base = _safeName(_doc.title);
    if (paths.length == 1) {
      await _saveToDevice('$base.jpg', 'image/jpeg', path: paths.first);
      return;
    }
    setState(() {
      _busy = true;
      _busyLabel = 'Preparing…';
    });
    Uint8List zip;
    try {
      // Reading and zipping many pages is heavy: keep it off the UI thread.
      final names = List<String>.of(paths);
      zip = await _zipInBackground(names, base);
    } catch (e) {
      _snack('Could not prepare the images: ${friendlyError(e)}');
      return;
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
    if (!mounted) return;
    await _saveToDevice('$base.zip', 'application/zip', bytes: zip);
  }

  /// Converts the document (OCR where needed), then shares or saves the file.
  Future<void> _export(_Export kind) async {
    final how = await _askDelivery(switch (kind) {
      _Export.wordText => 'Word document',
      _Export.wordPictures => 'Word document (pictures)',
      _Export.excel => 'Excel table',
      _Export.text => 'Text file',
    });
    if (how == null || !mounted) return;
    setState(() {
      _busy = true;
      _busyLabel = 'Preparing…';
    });
    try {
      void progress(int page, int total) {
        if (mounted) {
          setState(() => _busyLabel = 'Reading page $page of $total…');
        }
      }

      final ExportResult result = switch (kind) {
        _Export.wordText => await _exporter.toWord(_doc, onProgress: progress),
        _Export.wordPictures => await _exporter.toWord(_doc, asPictures: true),
        _Export.excel => await _exporter.toExcel(_doc, onProgress: progress),
        _Export.text => await _exporter.toText(_doc, onProgress: progress),
      };

      if (result.newOcrText != null) {
        final updated = await _storage.saveOcrText(_doc.id, result.newOcrText!);
        _library.reload();
        if (mounted && updated != null) setState(() => _doc = updated);
      }
      if (!mounted) return;
      await _deliverFile(
        result.file.path,
        result.file.uri.pathSegments.last,
        result.mime,
        how,
      );
    } catch (e) {
      _snack('Export failed: ${friendlyError(e)}');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  void _showShareSheet() {
    final theme = Theme.of(context);
    Widget label(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              label('Share'),
              if (_doc.pageCount > 0)
                SheetTile(
                  icon: Icons.picture_as_pdf_rounded,
                  title: 'PDF',
                  onTap: () {
                    Navigator.pop(ctx);
                    _sharePdf();
                  },
                ),
              SheetTile(
                icon: Icons.image_outlined,
                title: 'Images',
                onTap: () {
                  Navigator.pop(ctx);
                  _shareImages();
                },
              ),
              label('Convert to'),
              SheetTile(
                icon: Icons.description_outlined,
                title: 'Word, editable text (.docx)',
                onTap: () {
                  Navigator.pop(ctx);
                  _export(_Export.wordText);
                },
              ),
              SheetTile(
                icon: Icons.image_search_outlined,
                title: 'Word, page pictures (.docx)',
                onTap: () {
                  Navigator.pop(ctx);
                  _export(_Export.wordPictures);
                },
              ),
              SheetTile(
                icon: Icons.table_chart_outlined,
                title: 'Excel table (.xlsx), beta',
                onTap: () {
                  Navigator.pop(ctx);
                  _export(_Export.excel);
                },
              ),
              SheetTile(
                icon: Icons.text_snippet_outlined,
                title: 'Text file (.txt)',
                onTap: () {
                  Navigator.pop(ctx);
                  _export(_Export.text);
                },
              ),
            ],
          ),
        ),
      ),
    );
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
      if (mounted) setState(() => _busyLabel = 'Applying to page $p of $t…');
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
            await _reload(page: index);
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
    setState(() {
      _busy = true;
      _busyLabel = 'Scanning for fingers on borders…';
    });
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
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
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
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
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
    setState(() {
      _busy = true;
      _busyLabel = 'Removing ink…';
    });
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
      setState(() {
        _busy = false;
        _busyLabel = null;
      });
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
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _openOcr() async {
    final changed = await Navigator.of(
      context,
    ).push<bool>(MaterialPageRoute(builder: (_) => OcrScreen(document: _doc)));
    if (changed == true) await _reload();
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
    if (changed == true) await _reload(page: 0);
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
    if (changed == true) await _reload(page: 0);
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
          if (mounted) setState(() => _busyLabel = 'Filtering page $p of $t…');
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
    final library = _library;
    setState(() {
      _busy = true;
      _busyLabel = 'Deleting page…';
    });
    Directory? backup;
    try {
      // Keep a copy aside so the Undo below can bring the page back.
      backup = await storage.backupDocument(before);
      await storage.deletePages(before, {index});
      await _reload(page: index);
    } catch (e) {
      await storage.discardBackup(backup);
      backup = null;
      _snack('Could not delete page: ${friendlyError(e)}');
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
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
        library.reload();
        if (mounted) await _reload(page: index);
      } else {
        await storage.discardBackup(kept);
      }
    });
  }

  Future<void> _toggleFavorite() async {
    HapticFeedback.selectionClick();
    final before = _doc;
    setState(() => _doc = before.copyWith(favorite: !before.favorite));
    final saved = await _library.toggleFavorite(before);
    if (saved || !mounted) return;
    setState(() => _doc = _doc.copyWith(favorite: before.favorite));
    _snack('Could not update favorites');
  }

  Future<void> _renameDocument() async {
    final newTitle = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(initial: _doc.title),
    );

    if (newTitle != null && newTitle.isNotEmpty && newTitle != _doc.title) {
      try {
        final updated = await _storage.updateDocumentTitle(_doc.id, newTitle);
        _library.reload();
        if (!mounted) return;
        setState(() => _doc = updated ?? _doc.copyWith(title: newTitle));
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

  void _scrollThumbToCurrent() {
    if (!_thumbController.hasClients) return;
    final width = MediaQuery.of(context).size.width;
    const item = 54.0;
    final target = _currentPage * item - width / 2 + item / 2 + 12;
    _thumbController.animateTo(
      target.clamp(0.0, _thumbController.position.maxScrollExtent),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    // A page finished in the background: show it. Only while pages are
    // pending, because then every edit is blocked and nothing local can be
    // overwritten.
    ref.listen(documentsProvider, (_, next) {
      if (!_doc.isProcessing) return;
      final list = next.value;
      if (list == null) return;
      for (final d in list) {
        if (d.id != _doc.id) continue;
        if (d.pendingPages.length != _doc.pendingPages.length && mounted) {
          setState(() => _doc = d);
        }
        return;
      }
    });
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
            if (_doc.imagePaths.length > 1) _buildThumbStrip(scheme),
            _buildToolbar(scheme),
          ],
        ),
      ),
    );
  }

  /// The page viewer. The page number lives in the pager pill at the bottom
  /// left, the same ‹ 1/5 › pill the edit tools use. Viewing draws it here;
  /// editing gets it from the [EditorScaffold] row. The page has room at the
  /// bottom to be scrolled clear of that pill.
  Widget _buildPageStage({bool editing = false}) {
    final showPager = !editing && _doc.imagePaths.length > 1;
    final pagePadding = EdgeInsets.fromLTRB(
      14,
      14,
      14,
      14 + (editing || showPager ? EditorScaffold.pillRowHeight : 0),
    );
    final busyLabel = _busyLabel;
    return KeyedSubtree(
      key: _stageKey,
      child: Stack(
        children: [
          _doc.imagePaths.isEmpty
              ? const Center(child: Text('No images found'))
              : PageView.builder(
                  controller: _pageController,
                  physics: _pagingLocked
                      ? const NeverScrollableScrollPhysics()
                      : const PageScrollPhysics(),
                  itemCount: _doc.imagePaths.length,
                  onPageChanged: (index) {
                    setState(() {
                      _currentPage = index;
                      _multiTouch = false;
                    });
                    _scrollThumbToCurrent();
                  },
                  itemBuilder: (context, index) {
                    // Captured now: the callbacks can fire after this page
                    // is gone, when the index may point at another page.
                    final path = _doc.imagePaths[index];
                    final page = ZoomablePage(
                      key: ValueKey(path),
                      path: path,
                      padding: pagePadding,
                      onZoomChanged: (z) => _setZoom(path, z),
                      onMultiTouchChanged: _setMultiTouch,
                    );
                    if (!_doc.pendingPages.contains(path)) return page;
                    return Stack(
                      fit: StackFit.expand,
                      children: [page, const _EnhancingOverlay()],
                    );
                  },
                ),
          // What the app is busy with (not the page number).
          if (!editing && busyLabel != null)
            Positioned(
              top: 12,
              left: 0,
              right: 0,
              child: IgnorePointer(
                child: Center(child: EditorTag(text: busyLabel)),
              ),
            ),
          if (showPager)
            Positioned(
              left: 16,
              bottom: 12,
              child: EditorPager(
                index: _currentPage,
                count: _doc.imagePaths.length,
                onChanged: (i) => _pageController.animateToPage(
                  i,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeOut,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildThumbStrip(ColorScheme scheme) {
    return Container(
      height: 76,
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: ListView.builder(
        controller: _thumbController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: _doc.imagePaths.length,
        itemBuilder: (context, index) {
          final isSelected = index == _currentPage;
          return GestureDetector(
            onTap: () => _pageController.animateToPage(
              index,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
            ),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 46,
              margin: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                border: Border.all(
                  color: isSelected ? scheme.primary : Colors.transparent,
                  width: 2.5,
                ),
                borderRadius: BorderRadius.circular(8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DocThumbnail(path: _doc.imagePaths[index], cacheWidth: 140),
                  if (_doc.isPending(index))
                    ColoredBox(
                      color: Colors.black.withValues(alpha: 0.3),
                      child: const Center(
                        child: SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Document view: the everyday actions. Everything that changes a page
  /// lives under Edit.
  Widget _buildToolbar(ColorScheme scheme) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
        child: Row(
          children: [
            ToolButton(
              icon: Icons.add_a_photo_outlined,
              label: 'Add',
              onTap: _busy || _working ? null : _addPages,
            ),
            ToolButton(
              icon: Icons.edit_outlined,
              label: 'Edit',
              dot: _doc.editOf(_currentPage) != null,
              onTap: _busy || _working || _doc.imagePaths.isEmpty
                  ? null
                  : () => setState(() {
                      _editing = true;
                      _editTab = 0;
                    }),
            ),
            ToolButton(
              icon: Icons.ios_share,
              label: 'Share',
              highlight: true,
              onTap: _busy || _working ? null : _showShareSheet,
            ),
            ToolButton(
              icon: Icons.description_outlined,
              label: 'To Word',
              onTap: _busy || _working ? null : () => _export(_Export.wordText),
            ),
            ToolButton(
              icon: Icons.draw_outlined,
              label: 'Sign',
              dot: _doc.editOf(_currentPage)?.isSigned ?? false,
              onTap: _busy || _working || _doc.imagePaths.isEmpty
                  ? null
                  : _signPage,
            ),
          ],
        ),
      ),
    );
  }

  /// Edit mode, built from the same [EditorScaffold] as Crop, Filter, Adjust,
  /// Sign and Eraser: page on the stage, pager pill, tools sheet, ✕ Edit ✓.
  Widget _buildEditMode(ColorScheme scheme) {
    final theme = Theme.of(context);
    const tabs = ['Images', 'Markup', 'Page'];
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
            onChanged: (i) => _pageController.animateToPage(
              i,
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeOut,
            ),
          ),
      ],
      sheet: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 16, 0),
          child: Row(
            children: [
              for (var i = 0; i < tabs.length; i++)
                Padding(
                  padding: const EdgeInsets.only(right: 24),
                  child: Semantics(
                    button: true,
                    selected: _editTab == i,
                    child: InkWell(
                      onTap: () => setState(() => _editTab = i),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              tabs[i],
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: _editTab == i
                                    ? scheme.primary
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 4),
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              height: 3,
                              width: 22,
                              decoration: BoxDecoration(
                                color: _editTab == i
                                    ? scheme.primary
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(2),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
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

/// Shown over a page that is still being found, cut and enhanced: the photo
/// underneath is already viewable and zoomable, the pill says what is going on.
class _EnhancingOverlay extends StatelessWidget {
  const _EnhancingOverlay();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return IgnorePointer(
      child: ColoredBox(
        color: Colors.black.withValues(alpha: 0.16),
        child: Center(
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  ),
                  const SizedBox(width: 10),
                  Text(
                    'Enhancing…',
                    style: Theme.of(context).textTheme.labelLarge,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initial});

  final String initial;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

/// Owns its [TextEditingController], so the controller is disposed only after
/// the dialog's closing animation has finished (disposing it right after
/// `showDialog` returns crashes while the field is still on screen).
class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename document'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'Document name',
        ),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}

/// Top level on purpose: a closure made inside a State method could drag the
/// whole State object into the isolate message.
Future<Uint8List> _zipInBackground(List<String> paths, String base) =>
    Isolate.run(() => _zipImages(paths, base));

/// Zips page images (runs in a background isolate).
Uint8List _zipImages(List<String> paths, String base) {
  final archive = Archive();
  for (var i = 0; i < paths.length; i++) {
    archive.addFile(
      ArchiveFile.bytes(
        FileShare.pageName(base, i, paths.length, 'jpg'),
        File(paths[i]).readAsBytesSync(),
      ),
    );
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}
