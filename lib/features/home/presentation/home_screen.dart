import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/core/widgets/app_snack.dart';

import 'dart:io';

import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/document_picker_sheet.dart';
import 'package:snappaper/features/tools/presentation/merge_picker_sheet.dart';
import 'package:snappaper/features/tools/presentation/more_tools_screen.dart';
import 'package:snappaper/features/tools/presentation/tools_grid.dart';
import 'package:snappaper/core/utils/temp_cleaner.dart';

import 'dart:async';
import 'dart:math' as math;

import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/core/widgets/highlighted_text.dart';
import 'package:snappaper/core/widgets/app_menu.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/application/import_queue.dart';
import 'package:snappaper/features/home/application/home_providers.dart';
import 'package:snappaper/features/home/application/library_view_controller.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/documents/presentation/document_detail_screen.dart';
import 'package:snappaper/features/home/domain/library_sort.dart';
import 'package:snappaper/features/home/presentation/widgets/library_skeleton.dart';
import 'package:snappaper/features/home/presentation/widgets/favorite_button.dart';
import 'package:snappaper/features/home/presentation/widgets/info_badge.dart';
import 'package:snappaper/features/home/presentation/widgets/selection_mark.dart';
import 'package:snappaper/features/home/presentation/widgets/sheet_shape.dart';
import 'package:snappaper/features/settings/presentation/settings_screen.dart';
import 'package:snappaper/features/id_card/presentation/id_card_screen.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/scan/presentation/camera_scan_screen.dart';
import 'package:snappaper/core/platform/launch_action.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/platform/keyboard_focus.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/utils/friendly_error.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  final TextEditingController _searchController = TextEditingController();

  /// Owned here so the search field can be let go of on purpose. Flutter keeps
  /// a focused field focused (and brings the keyboard back after a page or a
  /// dialog closes) until something unfocuses it.
  final FocusNode _searchFocus = FocusNode();

  final ScrollController _scroll = ScrollController();

  /// Marks the search area so it can be scrolled up under the app bar.
  final GlobalKey _searchKey = GlobalKey();

  /// Waits for the keyboard to finish opening before the search is aligned.
  Timer? _alignTimer;

  /// Blank room added under the list so a short library can still be scrolled
  /// far enough to move the tools grid out of view. Kept (not removed) when
  /// the field loses focus: removing it would move the list under a finger
  /// that is just tapping a document.
  double _alignSpacer = 0;

  /// Tools that are running (a second tap on the same tool is ignored).
  final Set<ToolId> _toolsRunning = <ToolId>{};

  /// The More tools screen is open (a second tap must not open another).
  bool _moreOpen = false;

  /// Waits a moment after the last keystroke before filtering the library.
  Timer? _searchDebounce;

  /// A scan / import / merge is running (disables the buttons). Purely local
  /// to this screen, so it stays plain widget state.
  bool _isScanning = false;

  /// The camera screen is open (started from the Scan button, a widget or a
  /// launcher shortcut). A second tap on a widget must not open a second one.
  bool _cameraOpen = false;

  /// Widget/shortcut actions that are still running. A second tap on the same
  /// action (a second file picker, say) is ignored; a different one is not.
  final Set<LaunchActionKind> _launchRunning = <LaunchActionKind>{};

  StreamSubscription<LaunchAction>? _launchSub;

  // `build()` watches every provider below, so the screen rebuilds when any of
  // them changes. These getters are read-only snapshots for the helper methods
  // that build() calls and for event handlers.

  StorageService get _storageService => ref.read(storageServiceProvider);
  CaptureService get _captureService => ref.read(captureServiceProvider);
  ImportService get _importService => ref.read(importServiceProvider);
  DocumentsController get _library => ref.read(documentsProvider.notifier);
  SelectionController get _selection => ref.read(selectionProvider.notifier);

  List<ScannedDocument> get _documents =>
      ref.read(documentsProvider).value ?? const [];
  bool get _isLoading {
    final docs = ref.read(documentsProvider);
    return docs.isLoading && !docs.hasValue;
  }

  LibraryViewState get _view => ref.read(libraryViewProvider);
  bool get _grid => _view.grid;
  LibrarySort get _sort => _view.sort;
  bool get _favoritesOnly => _view.favoritesOnly;
  String get _query => _view.query;

  List<String> get _selectedIds => ref.read(selectionProvider);
  bool get _selecting => _selectedIds.isNotEmpty;

  void _setStatus(String? message, {double? progress}) {
    if (!mounted) return;
    ref.read(busyMessageProvider.notifier).show(message);
    ref
        .read(busyProgressProvider.notifier)
        .set(message == null ? null : progress);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _searchFocus.addListener(_onSearchFocusChanged);
    TempCleaner.run();
    // Finish pages left over from an import that was cut short.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(ref.read(importQueueProvider.notifier).resume());
    });
    // Widget and launcher-shortcut taps.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(_attachLaunchActions());
    });
  }

  /// Listens first, then asks for the action that started the app, so a tap
  /// that arrives in between is not lost.
  Future<void> _attachLaunchActions() async {
    final service = ref.read(launchActionServiceProvider);
    _launchSub = service.actions.listen((a) => unawaited(_handleLaunch(a)));
    final initial = await service.attach();
    if (initial != null && mounted) unawaited(_handleLaunch(initial));
  }

  /// A widget or shortcut means "start this from the library". Screens above
  /// home are closed first with the normal Back behaviour, one at a time, so a
  /// screen that asks "discard changes?" can still ask (and then the action is
  /// dropped rather than forced). The camera and pickers are then opened from
  /// home, so scanning from a document page does not stack a second document
  /// under the new one.
  Future<void> _handleLaunch(LaunchAction action) async {
    if (!mounted) return;
    debugPrint('[widgets] handling $action');
    // Already scanning: leave the open camera alone.
    if (action.kind == LaunchActionKind.scan && _cameraOpen) return;
    if (!await _returnToLibrary() || !mounted) return;
    switch (action.kind) {
      case LaunchActionKind.scan:
        return _runOnce(action.kind, _startScan);
      case LaunchActionKind.importFile:
        return _runOnce(action.kind, _importFile);
      case LaunchActionKind.gallery:
        return _runOnce(action.kind, _importFromGallery);
      case LaunchActionKind.idCard:
        return _runOnce(action.kind, _openIdCards);
      case LaunchActionKind.search:
        // Focus alone is not enough: the keyboard has to be asked for again
        // once the window is ready (see focusWithKeyboard).
        unawaited(focusWithKeyboard(_searchFocus, isActive: () => mounted));
      case LaunchActionKind.favorites:
        ref.read(libraryViewProvider.notifier).setFavoritesOnly(true);
      case LaunchActionKind.openDocument:
        return _openFromWidget(action.documentId);
      case LaunchActionKind.library:
        break; // home is already showing
    }
  }

  /// Pops every screen above home through the normal Back path. False when a
  /// screen stayed (for example it is asking about unsaved changes).
  Future<bool> _returnToLibrary() async {
    final nav = Navigator.of(context);
    for (var i = 0; i < 12 && nav.canPop(); i++) {
      if (!await nav.maybePop()) return false;
      if (!mounted) return false;
    }
    return !nav.canPop();
  }

  Future<void> _runOnce(
    LaunchActionKind kind,
    Future<void> Function() run,
  ) async {
    if (!_launchRunning.add(kind)) return;
    try {
      await run();
    } finally {
      _launchRunning.remove(kind);
    }
  }

  /// Looks the document up in the library list (so a document in its Undo
  /// window, or deleted since the widget was drawn, is not opened).
  Future<void> _openFromWidget(String? id) async {
    if (id == null) return;
    final docs = await ref.read(documentsProvider.future);
    if (!mounted) return;
    ScannedDocument? doc;
    for (final d in docs) {
      if (d.id == id) {
        doc = d;
        break;
      }
    }
    if (doc == null) {
      _showMessage('That document is no longer available.');
      return;
    }
    await _open(doc);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchFocus.removeListener(_onSearchFocusChanged);
    _alignTimer?.cancel();
    _scroll.dispose();
    _launchSub?.cancel();
    _searchDebounce?.cancel();
    _searchController.dispose();
    _searchFocus.dispose();
    super.dispose();
  }

  // -- Search: move to the top ------------------------------------------------

  void _onSearchFocusChanged() {
    if (_searchFocus.hasFocus) _scheduleAlign();
  }

  /// The keyboard opening changes the visible height (and with it how far the
  /// list can scroll), so the search is aligned again while it keeps focus.
  @override
  void didChangeMetrics() {
    if (_searchFocus.hasFocus) _scheduleAlign();
  }

  void _scheduleAlign() {
    _alignTimer?.cancel();
    _alignTimer = Timer(const Duration(milliseconds: 120), () {
      if (mounted && _searchFocus.hasFocus) _alignSearch();
    });
  }

  /// Scrolls so the search field sits just under the app bar and the tools
  /// grid is out of view. Does nothing when the search is not on screen
  /// (empty library, selection mode) or the list is not attached yet.
  void _alignSearch() {
    final box = _searchKey.currentContext?.findRenderObject();
    if (box is! RenderBox ||
        !box.attached ||
        !box.hasSize ||
        !_scroll.hasClients) {
      return;
    }
    final viewport = RenderAbstractViewport.maybeOf(box);
    if (viewport == null) return;
    final pinnedBar = MediaQuery.paddingOf(context).top + kToolbarHeight;
    final target = math.max(
      0.0,
      viewport.getOffsetToReveal(box, 0.0).offset - pinnedBar,
    );
    final position = _scroll.position;

    // A short list cannot scroll as far as the target: add room for it.
    final baseMax = position.maxScrollExtent - _alignSpacer;
    final needed = (target - baseMax)
        .clamp(0.0, position.viewportDimension)
        .toDouble();
    if ((needed - _alignSpacer).abs() > 0.5) {
      setState(() => _alignSpacer = needed);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _searchFocus.hasFocus) _scrollTo(target);
      });
    } else {
      _scrollTo(target);
    }
  }

  void _scrollTo(double target) {
    if (!_scroll.hasClients) return;
    final position = _scroll.position;
    final to = target.clamp(0.0, position.maxScrollExtent).toDouble();
    if ((position.pixels - to).abs() < 1) return;
    // Reduce-motion / "remove animations" setting: move at once.
    if (MediaQuery.disableAnimationsOf(context)) {
      _scroll.jumpTo(to);
    } else {
      _scroll.animateTo(
        to,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  // -- Tools --------------------------------------------------------------

  /// Runs a tool picked on the grid or on the More tools screen.
  Future<void> _runTool(ToolId id) async {
    if (!mounted || _isScanning || !_toolsRunning.add(id)) return;
    try {
      switch (id) {
        case ToolId.scan:
          await _startScan();
        case ToolId.idCard:
          await _openIdCards();
        case ToolId.imagesToPdf:
          await _importFromGallery();
        case ToolId.importFile:
          await _importFile();
        case ToolId.wordToPdf:
          await _importFile(extensions: const ['docx']);
        case ToolId.powerpointToPdf:
          await _importFile(extensions: const ['pptx']);
        case ToolId.excelToPdf:
          await _importFile(extensions: const ['xlsx', 'csv']);
        case ToolId.textToPdf:
          await _importFile(extensions: const ['txt']);
        case ToolId.sign:
        case ToolId.eraser:
        case ToolId.removeInk:
        case ToolId.removeFingers:
        case ToolId.crop:
        case ToolId.filter:
        case ToolId.adjust:
        case ToolId.editText:
        case ToolId.reorderPages:
        case ToolId.managePages:
        case ToolId.rename:
          await _editTool(id);
        case ToolId.searchDocuments:
          await _focusSearchTool();
        case ToolId.mergeDocuments:
          await _mergeFromTools();
        case ToolId.pdfToWord:
          await _importFile(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportWord,
          );
        case ToolId.pdfToExcel:
          await _importFile(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportExcel,
          );
        case ToolId.pdfToText:
          await _importFile(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportText,
          );
        case ToolId.pdfToImages:
          await _importFile(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportImages,
          );
      }
    } finally {
      _toolsRunning.remove(id);
    }
  }

  /// A tool that works on one document: ask which, then open it on its first
  /// page with the tool started. Documents that cannot use the tool (too few
  /// pages) are not offered.
  Future<void> _editTool(ToolId id) async {
    final tool = AppTools.byId(id);
    final action = tool.documentAction;
    if (action == null) return;
    if (_documents.isEmpty) {
      _showMessage('There are no documents yet. Scan or import one first.');
      return;
    }
    final eligible = [
      for (final d in _documents)
        if (d.pageCount >= action.minPages) d,
    ];
    if (eligible.isEmpty) {
      _showMessage('No document has ${action.minPages} or more pages yet.');
      return;
    }
    final doc = await DocumentPickerSheet.show(
      context,
      eligible,
      title: tool.label,
    );
    if (doc == null || !mounted) return;
    await _open(doc, action: action);
  }

  /// "Search documents": the field only exists once there is something to
  /// search, and not while documents are being selected.
  Future<void> _focusSearchTool() async {
    if (_documents.isEmpty) {
      _showMessage('There are no documents to search yet.');
      return;
    }
    if (_selecting) _selection.clear();
    await focusWithKeyboard(_searchFocus, isActive: () => mounted);
  }

  /// "Merge documents": pick them in a sheet, then the same confirmation and
  /// merge as the selection-mode button.
  Future<void> _mergeFromTools() async {
    if (_documents.length < 2) {
      _showMessage('You need at least two documents to merge.');
      return;
    }
    final picked = await MergePickerSheet.show(context, _documents);
    if (picked == null || picked.length < 2 || !mounted) return;
    _selection.selectAll(picked);
    await _mergeSelected();
  }

  Future<void> _openMoreTools() async {
    if (_moreOpen) return;
    _moreOpen = true;
    final ToolId? picked;
    try {
      picked = await MoreToolsScreen.open(context);
    } finally {
      _moreOpen = false;
    }
    if (picked == null || !mounted) return;
    await _runTool(picked);
  }

  void _showMessage(String message) {
    if (!mounted) return;
    AppSnack.show(context, message);
  }

  void _onSearchChanged(String text) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 150), () {
      if (mounted) ref.read(libraryViewProvider.notifier).setQuery(text);
    });
  }

  /// Applies the typed text at once (search key, clear button).
  void _applySearchNow(String text) {
    _searchDebounce?.cancel();
    ref.read(libraryViewProvider.notifier).setQuery(text);
  }

  void _clearSearch({bool keepFocus = true}) {
    _searchController.clear();
    _applySearchNow('');
    if (keepFocus) _searchFocus.requestFocus();
  }

  /// Why [doc] is in the results: the title ranges to emphasise, or, when the
  /// title does not match, an excerpt of its scanned text.
  _MatchInfo _matchInfo(ScannedDocument doc) {
    final q = _query;
    if (normalizeSearchText(q).isEmpty) return const _MatchInfo();
    final title = searchHighlightRanges(doc.title, q);
    if (title.isNotEmpty) return _MatchInfo(title: title);
    final text = doc.ocrText;
    final snippet = text == null ? null : searchSnippet(text, q);
    return _MatchInfo(inText: true, snippet: snippet);
  }

  Future<void> _open(ScannedDocument doc, {DocumentAction? action}) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            DocumentDetailScreen(document: doc, initialAction: action),
      ),
    );
    if (mounted) _library.reload();
  }

  /// Our own camera with a live page outline. Every shot is
  /// auto-cropped to the page and given the magic colour filter.
  Future<void> _startScan() async {
    if (_isScanning || _cameraOpen) return;
    unawaited(
      ScanPipeline.prewarm(),
    ); // workers + page model ready by the first shot
    _cameraOpen = true;
    final Object? result;
    try {
      result = await Navigator.of(context).push<Object?>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const CameraScanScreen(),
        ),
      );
    } finally {
      _cameraOpen = false;
    }
    if (!mounted || result == null) return;
    if (result is List<ProcessedPage>) {
      setState(() => _isScanning = true);
      try {
        await _saveProcessed(result);
      } catch (e) {
        _showMessage('Could not save the scan: $e');
      } finally {
        if (mounted) setState(() => _isScanning = false);
      }
    } else if (result == CameraScanExit.gallery) {
      await _importFromGallery();
    }
  }

  /// Saves pages that were already cropped and enhanced, and opens them.
  Future<void> _saveProcessed(List<ProcessedPage> pages) async {
    if (pages.isEmpty) return;
    _setStatus('Saving…');
    try {
      final doc = await _storageService.persistProcessedScan(pages: pages);
      HapticFeedback.mediumImpact();
      await _library.reload();
      if (!mounted) return;
      _setStatus(null);
      _open(doc); // not awaited: unlock the Scan button right away
    } finally {
      _setStatus(null);
    }
  }

  Future<void> _importFromGallery() async {
    if (_isScanning) return;
    setState(() => _isScanning = true);
    try {
      final paths = await _captureService.pickFromGallery();
      if (paths.isEmpty) return;
      await _processAndSave(paths);
    } catch (e) {
      _showMessage('Import failed: ${friendlyError(e)}');
    } finally {
      if (mounted) setState(() => _isScanning = false);
    }
  }

  /// "6 pages", or "Enhancing 2/6" while the pages are still being finished.
  String _pagesLabel(ScannedDocument d) => d.isProcessing
      ? 'Enhancing ${d.readyCount}/${d.pageCount}'
      : pluralPages(d.pageCount);

  /// Creates the document at once from the untouched photos and opens it. The
  /// pages are found, cut flat and enhanced in the background
  /// ([ImportQueue]) and replace the photos one by one as they finish, so
  /// nothing waits for the whole batch.
  Future<void> _processAndSave(List<String> rawPaths) async {
    final total = rawPaths.length;
    _setStatus('Opening $total ${total == 1 ? 'photo' : 'photos'}…');
    try {
      final doc = await _storageService.createPendingScan(rawPaths: rawPaths);
      HapticFeedback.mediumImpact();
      ref.read(importQueueProvider.notifier).enqueue(doc);
      await _library.reload();
      if (!mounted) return;
      _setStatus(null);
      _open(doc); // not awaited: unlock the buttons right away
    } finally {
      _setStatus(null);
    }
  }

  Future<void> _openIdCards() async {
    if (_isScanning) return;
    final doc = await Navigator.of(context).push<ScannedDocument>(
      MaterialPageRoute(builder: (_) => const IdCardScreen()),
    );
    if (doc == null) return;
    await _library.reload();
    if (mounted) _open(doc);
  }

  /// Pick a PDF / Word / text / image file and turn it into a document, so
  /// it can be filtered, read with OCR, and converted like any scan.
  ///
  /// [extensions] narrows what the picker offers (Word to PDF, Text to PDF);
  /// a file that still gets through with another type is refused.
  Future<void> _importFile({
    List<String>? extensions,
    DocumentAction? thenAction,
  }) async {
    if (_isScanning) return;
    final allowed = extensions ?? ImportService.supported;
    PlatformFile? file;
    try {
      file = await FilePicker.pickFile(
        type: FileType.custom,
        allowedExtensions: allowed,
      );
    } catch (e) {
      _showMessage('Could not open the file picker: ${friendlyError(e)}');
      return;
    }
    if (file == null || !mounted) return;
    final ext = ImportService.extensionOf(file.name);
    if (ext == null || !allowed.contains(ext)) {
      _showMessage(
        extensions == null
            ? 'That file type is not supported.'
            : 'Please choose a .${allowed.join(' or .')} file.',
      );
      return;
    }

    // Normally a real file path. If the picker only gave a content URI, copy
    // the bytes into a temp file so the import code can read it.
    var path = file.path;
    if (path == null) {
      try {
        final tmp = await getTemporaryDirectory();
        final copy = File(
          '${tmp.path}/convert_${DateTime.now().microsecondsSinceEpoch}_${file.name}',
        );
        await copy.writeAsBytes(await file.readAsBytes());
        path = copy.path;
      } catch (e) {
        _showMessage('Could not read that file: ${friendlyError(e)}');
        return;
      }
    }

    // Not every picker version reports a size, so measure the file itself.
    try {
      if (await File(path).length() == 0) {
        _showMessage('“${file.name}” is empty.');
        return;
      }
    } catch (e) {
      _showMessage('Could not read that file: ${friendlyError(e)}');
      return;
    }
    if (!mounted) return;

    setState(() => _isScanning = true);
    _setStatus('Importing ${file.name}…');
    try {
      final doc = await _importService.importFile(
        path,
        displayName: file.name,
        onStatus: _setStatus,
      );
      HapticFeedback.mediumImpact();
      await _library.reload();
      _setStatus(null);
      if (mounted) _open(doc, action: thenAction);
    } catch (e) {
      _showMessage('Import failed: ${friendlyError(e)}');
    } finally {
      _setStatus(null);
      if (mounted) setState(() => _isScanning = false);
    }
  }

  Widget _buildToolsStrip() {
    return ToolsGrid(
      tools: AppTools.gridTools,
      enabled: !_isScanning,
      onTool: _runTool,
      onMore: _openMoreTools,
    );
  }

  void _toggleSelect(String id) {
    HapticFeedback.selectionClick();
    _selection.toggle(id);
  }

  void _clearSelection() => _selection.clear();

  void _selectAll() =>
      _selection.selectAll(ref.read(visibleDocumentsProvider).map((d) => d.id));

  List<ScannedDocument> _selectedDocs() {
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

  Future<void> _shareSelected() async {
    final docs = _selectedDocs();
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
      if (!mounted) return;
      _showMessage('Preparing PDF…');
    }
    final files = <ShareItem>[];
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
    if (!mounted) return;
    _library.reload();
    if (files.isEmpty) {
      _showMessage('The selected documents have no PDF to share.');
      return;
    }
    try {
      await FileShare.share(files);
    } catch (e) {
      if (mounted) _showMessage('Could not share (${friendlyError(e)}).');
    }
  }

  Future<void> _mergeSelected() async {
    final docs = _selectedDocs();
    if (docs.length < 2 || _stillEnhancing(docs)) return;

    final choice = await showAdaptiveDialog<String>(
      context: context,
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
    if (choice == null || !mounted) return;

    setState(() => _isScanning = true);
    _setStatus('Merging documents…');
    try {
      final merged = await _storageService.mergeDocuments(
        docs,
        deleteOriginals: choice == 'delete',
      );
      if (mounted) _clearSelection();
      await _library.reload();
      _setStatus(null);
      if (!mounted) return;
      _open(merged);
    } catch (e) {
      _showMessage('Merge failed: $e');
    } finally {
      _setStatus(null);
      if (mounted) setState(() => _isScanning = false);
    }
  }

  /// Hides [docs] immediately and deletes them for real once the Undo
  /// snackbar goes away without being tapped.
  void _deleteWithUndo(List<ScannedDocument> docs) {
    if (docs.isEmpty) return;
    HapticFeedback.mediumImpact();
    final ids = docs.map((d) => d.id).toSet();
    _library.hide(ids);
    _selection.remove(ids);

    // Grab what the closed-callback needs now: the screen could be gone by
    // the time the snackbar finishes.
    final library = _library;
    AppSnack.show(
      context,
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

  Future<void> _toggleFavorite(ScannedDocument doc) async {
    HapticFeedback.selectionClick();
    await _library.toggleFavorite(doc);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(importQueueProvider, (_, summary) {
      // Only on this screen; the document screen shows it when it is open.
      if (summary != null && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _showMessage(summary.text);
      }
    });
    // Rebuild when the library, the view settings, the selection or the
    // filtered list change.
    ref.watch(documentsProvider);
    ref.watch(libraryViewProvider);
    ref.watch(selectionProvider);
    final visible = ref.watch(visibleDocumentsProvider);

    return FocusBackScope(
      focusNode: _searchFocus,
      child: PopScope(
        canPop: !_selecting,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) _clearSelection();
        },
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              RefreshIndicator(
                onRefresh: _library.reload,
                child: CustomScrollView(
                  controller: _scroll,
                  physics: const AlwaysScrollableScrollPhysics(),
                  // Scrolling the list also hides the keyboard.
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  slivers: [
                    _buildAppBar(),
                    if (!_selecting)
                      SliverToBoxAdapter(child: _buildToolsStrip()),
                    if (!_selecting && _documents.isNotEmpty)
                      SliverToBoxAdapter(child: _buildSearchArea()),
                    if (_isLoading)
                      SliverToBoxAdapter(child: LibrarySkeleton(grid: _grid))
                    else if (ref.read(documentsProvider).hasError &&
                        !ref.read(documentsProvider).hasValue)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildLoadError(),
                      )
                    else if (_documents.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildEmptyState(),
                      )
                    else if (visible.isEmpty)
                      SliverFillRemaining(
                        hasScrollBody: false,
                        child: _buildNoResults(),
                      )
                    else if (_grid)
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        sliver: SliverGrid(
                          gridDelegate:
                              SliverGridDelegateWithMaxCrossAxisExtent(
                                maxCrossAxisExtent: 220,
                                mainAxisSpacing: 12,
                                crossAxisSpacing: 12,
                                mainAxisExtent:
                                    240 +
                                    (MediaQuery.textScalerOf(context).scale(1) -
                                                1)
                                            .clamp(0.0, 1.5) *
                                        72,
                              ),
                          delegate: SliverChildBuilderDelegate(
                            (context, i) => _gridCard(visible[i]),
                            childCount: visible.length,
                          ),
                        ),
                      )
                    else
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                        sliver: SliverList.separated(
                          itemCount: visible.length,
                          separatorBuilder: (_, _) =>
                              const SizedBox(height: 10),
                          itemBuilder: (context, i) => _listCard(visible[i]),
                        ),
                      ),
                    // Room for the floating buttons (when shown) plus whatever the
                    // system draws at the bottom: gesture bar or 3-button bar.
                    if (!_isLoading && visible.isNotEmpty)
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height:
                              (_showFabs ? 96 : 24) +
                              MediaQuery.viewPaddingOf(context).bottom,
                        ),
                      ),
                    if (_alignSpacer > 0)
                      SliverToBoxAdapter(child: SizedBox(height: _alignSpacer)),
                  ],
                ),
              ),
              _buildStatusOverlay(),
            ],
          ),
          floatingActionButton: _showFabs ? _buildFabs() : null,
        ),
      ),
    );
  }

  /// The empty screen has its own "Start scanning" / import buttons, so the
  /// floating ones would only cover them.
  bool get _showFabs => !_selecting && (_isLoading || _documents.isNotEmpty);

  Widget _buildLoadError() {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: 48,
              color: theme.colorScheme.error,
            ),
            const SizedBox(height: 16),
            Text(
              'Could not load your documents',
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _library.retry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Try again'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFabs() {
    return FloatingActionButton.extended(
      heroTag: 'scan',
      onPressed: _isScanning ? null : _startScan,
      icon: _isScanning
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : const Icon(Icons.document_scanner_outlined),
      label: Text(_isScanning ? 'Working…' : 'Scan'),
    );
  }

  Widget _buildStatusOverlay() {
    return Consumer(
      builder: (context, ref, _) {
        final message = ref.watch(busyMessageProvider);
        final progress = ref.watch(busyProgressProvider);
        if (message == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return AbsorbPointer(
          child: ColoredBox(
            color: Colors.black45,
            child: Center(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 24,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (progress == null)
                        const SizedBox(
                          width: 36,
                          height: 36,
                          child: CircularProgressIndicator(strokeWidth: 3),
                        )
                      else
                        SizedBox(
                          width: 220,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(4),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 6,
                            ),
                          ),
                        ),
                      const SizedBox(height: 16),
                      Text(
                        message,
                        style: theme.textTheme.titleSmall,
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAppBar() {
    if (_selecting) {
      return SliverAppBar(
        pinned: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Cancel selection',
          onPressed: _clearSelection,
        ),
        title: Text('${_selectedIds.length} selected'),
        actions: [
          IconButton(
            icon: const Icon(Icons.select_all),
            tooltip: 'Select all',
            onPressed: _selectAll,
          ),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: 'Share PDFs',
            onPressed: _shareSelected,
          ),
          IconButton(
            icon: const Icon(Icons.merge_type),
            tooltip: 'Merge into one document',
            onPressed: _selectedIds.length >= 2 && !_isScanning
                ? _mergeSelected
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Delete',
            onPressed: _isScanning
                ? null
                : () => _deleteWithUndo(_selectedDocs()),
          ),
        ],
      );
    }
    return SliverAppBar(
      pinned: true,
      title: const Text('Documents'),
      actions: [
        IconButton(
          icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
          tooltip: _grid ? 'List view' : 'Grid view',
          onPressed: ref.read(libraryViewProvider.notifier).toggleGrid,
        ),
        AppMenuButton<LibrarySort>(
          icon: Icons.sort_rounded,
          tooltip: 'Sort',
          initialValue: _sort,
          onSelected: ref.read(libraryViewProvider.notifier).setSort,
          itemBuilder: (_) => [
            appMenuHeader<LibrarySort>('Sort by'),
            for (final s in LibrarySort.menuOrder)
              appMenuItem<LibrarySort>(
                value: s,
                icon: switch (s) {
                  LibrarySort.newest => Icons.schedule_rounded,
                  LibrarySort.oldest => Icons.history_rounded,
                  LibrarySort.name => Icons.sort_by_alpha_rounded,
                  LibrarySort.nameDescending => Icons.sort_by_alpha_rounded,
                  LibrarySort.pages => Icons.layers_outlined,
                  LibrarySort.fewestPages => Icons.layers_outlined,
                },
                label: s.label,
                selected: s == _sort,
              ),
          ],
        ),
        // The scan and gallery buttons live on the floating buttons; this opens
        // the settings.
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: 'Settings',
          onPressed: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const SettingsScreen())),
        ),
      ],
    );
  }

  Widget _buildSearchArea() {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final favCount = _documents.where((d) => d.favorite).length;
    final searching = normalizeSearchText(_query).isNotEmpty;
    final found = ref.read(visibleDocumentsProvider).length;

    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(28),
      borderSide: BorderSide(color: color, width: width),
    );

    return Padding(
      key: _searchKey,
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Column(
        children: [
          // Rebuilds on typing and on focus changes only (not the screen).
          ListenableBuilder(
            listenable: Listenable.merge([_searchController, _searchFocus]),
            builder: (context, _) {
              final focused = _searchFocus.hasFocus;
              final hasText = _searchController.text.isNotEmpty;
              return TextField(
                controller: _searchController,
                focusNode: _searchFocus,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                // Titles are names and codes, so no auto-correct or
                // auto-capitalise getting in the way of what was typed.
                autocorrect: false,
                enableSuggestions: false,
                textCapitalization: TextCapitalization.none,
                onSubmitted: (value) {
                  _applySearchNow(value);
                  _searchFocus.unfocus();
                },
                // Tapping anything else (a card, a chip, a button, empty
                // space) lets the field go and hides the keyboard. Because
                // focus is already gone, it is not given back when a page or
                // dialog opened by that tap closes again.
                onTapOutside: (_) => _searchFocus.unfocus(),
                style: text.bodyLarge,
                decoration: InputDecoration(
                  hintText: 'Search titles and scanned text',
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    color: focused ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  suffixIcon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 150),
                    transitionBuilder: (child, anim) =>
                        FadeTransition(opacity: anim, child: child),
                    child: hasText
                        ? IconButton(
                            key: const ValueKey('clear'),
                            icon: const Icon(Icons.close_rounded),
                            tooltip: 'Clear search',
                            onPressed: _clearSearch,
                          )
                        : const SizedBox.shrink(key: ValueKey('empty')),
                  ),
                  filled: true,
                  fillColor: focused
                      ? scheme.surfaceContainerHighest
                      : scheme.surfaceContainerHigh,
                  contentPadding: const EdgeInsets.symmetric(vertical: 0),
                  border: border(Colors.transparent, 0),
                  enabledBorder: border(Colors.transparent, 0),
                  focusedBorder: border(scheme.primary, 1.5),
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: Text('All (${_documents.length})'),
                        selected: !_favoritesOnly,
                        onSelected: (_) => ref
                            .read(libraryViewProvider.notifier)
                            .setFavoritesOnly(false),
                        showCheckmark: false,
                      ),
                      FilterChip(
                        avatar: const Icon(Icons.star_rounded, size: 18),
                        label: Text('Favorites ($favCount)'),
                        selected: _favoritesOnly,
                        onSelected: (_) => ref
                            .read(libraryViewProvider.notifier)
                            .setFavoritesOnly(true),
                        showCheckmark: false,
                      ),
                    ],
                  ),
                ),
              ),
              if (searching)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    '$found ${found == 1 ? 'result' : 'results'}',
                    style: text.labelMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  ShapeBorder _cardShape(bool selected) {
    final scheme = Theme.of(context).colorScheme;
    return RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(
        color: selected
            ? scheme.primary
            : scheme.outlineVariant.withValues(alpha: 0.5),
        width: selected ? 2.5 : 1,
      ),
    );
  }

  void _onTap(ScannedDocument doc) {
    if (_selecting) {
      _toggleSelect(doc.id);
    } else {
      _open(doc);
    }
  }

  /// Under the title: the date, or, when the match is inside the scanned
  /// text, an excerpt with the match emphasised.
  Widget _subtitle(
    ScannedDocument doc,
    _MatchInfo match,
    ThemeData theme, {
    int maxLines = 1,
  }) {
    final muted = theme.textTheme.bodySmall?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    if (!match.inText) {
      return Text(formatDocDate(doc.createdAt), maxLines: 1, style: muted);
    }
    final snippet = match.snippet;
    if (snippet == null) {
      return Text(
        'Found in scanned text',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: muted?.copyWith(color: theme.colorScheme.primary),
      );
    }
    return HighlightedText(
      snippet.text,
      ranges: snippet.ranges,
      maxLines: maxLines,
      style: muted,
    );
  }

  Widget _gridCard(ScannedDocument doc) {
    final theme = Theme.of(context);
    final selected = _selectedIds.contains(doc.id);
    final match = _matchInfo(doc);

    return Card(
      shape: _cardShape(selected),
      child: InkWell(
        onTap: () => _onTap(doc),
        onLongPress: () => _toggleSelect(doc.id),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  DocThumbnail(
                    path: doc.imagePaths.isNotEmpty
                        ? doc.imagePaths.first
                        : null,
                    cacheWidth: 420,
                  ),
                  Positioned(
                    left: 8,
                    bottom: 8,
                    child: InfoBadge(label: _pagesLabel(doc)),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: _selecting
                        ? Padding(
                            padding: const EdgeInsets.all(4),
                            child: SelectionMark(selected: selected),
                          )
                        : FavoriteButton(
                            favorite: doc.favorite,
                            onPressed: () => _toggleFavorite(doc),
                          ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  HighlightedText(
                    doc.title,
                    ranges: match.title,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  _subtitle(doc, match, theme),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _listCard(ScannedDocument doc) {
    final theme = Theme.of(context);
    final selected = _selectedIds.contains(doc.id);
    final match = _matchInfo(doc);

    final card = Card(
      shape: _cardShape(selected),
      child: InkWell(
        onTap: () => _onTap(doc),
        onLongPress: () => _toggleSelect(doc.id),
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 62,
                  height: 82,
                  child: DocThumbnail(
                    path: doc.imagePaths.isNotEmpty
                        ? doc.imagePaths.first
                        : null,
                    cacheWidth: 200,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    HighlightedText(
                      doc.title,
                      ranges: match.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    _subtitle(doc, match, theme, maxLines: 2),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        InfoBadge(label: _pagesLabel(doc), tonal: true),
                        if (doc.hasText)
                          const InfoBadge(label: 'Text', tonal: true),
                      ],
                    ),
                  ],
                ),
              ),
              _selecting
                  ? SelectionMark(selected: selected)
                  : FavoriteButton(
                      favorite: doc.favorite,
                      onPressed: () => _toggleFavorite(doc),
                      onSurface: true,
                    ),
            ],
          ),
        ),
      ),
    );

    if (_selecting) return card;
    return Dismissible(
      key: ValueKey('dismiss_${doc.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Icon(
          Icons.delete_outline,
          color: theme.colorScheme.onErrorContainer,
        ),
      ),
      // Asks first, so a stray swipe never removes a document. Cancel slides
      // the card back. Undo still follows for a few seconds.
      confirmDismiss: (_) => showConfirmDeleteDialog(
        context,
        title: 'Delete document?',
        message:
            'It will be removed from this device. '
            'You can still undo right after.',
        preview: DeletePreview(
          thumbnail: DocThumbnail(
            path: doc.imagePaths.isNotEmpty ? doc.imagePaths.first : null,
            cacheWidth: 200,
          ),
          title: doc.title,
          subtitle: pluralPages(doc.pageCount),
        ),
      ),
      onDismissed: (_) => _deleteWithUndo([doc]),
      child: card,
    );
  }

  Widget _buildEmptyState() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Padding(
      padding: EdgeInsets.fromLTRB(
        32,
        0,
        32,
        MediaQuery.viewPaddingOf(context).bottom + 16,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 150,
            height: 130,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.rotate(
                  angle: -0.18,
                  child: SheetShape(color: scheme.secondaryContainer),
                ),
                Transform.rotate(
                  angle: 0.14,
                  child: SheetShape(color: scheme.tertiaryContainer),
                ),
                SheetShape(
                  color: scheme.primaryContainer,
                  child: Icon(
                    Icons.document_scanner_rounded,
                    size: 44,
                    color: scheme.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Scan your first document',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w800,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Everything stays on your phone.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 20),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isScanning ? null : _startScan,
            icon: const Icon(Icons.document_scanner_outlined),
            label: const Text('Start scanning'),
          ),
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: _isScanning ? null : _importFromGallery,
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Import from gallery'),
          ),
        ],
      ),
    );
  }

  Widget _buildNoResults() {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final query = _query.trim();
    final searching = normalizeSearchText(query).isNotEmpty;
    final noFavorites = _favoritesOnly && !searching;

    final title = noFavorites
        ? 'No favorites yet'
        : searching
        ? 'No results for \u201c$query\u201d'
        : 'No matches';
    final body = noFavorites
        ? 'Tap the star on a document to pin it here.'
        : _favoritesOnly
        ? 'Only your favorites were searched.'
        : 'Check the spelling or try fewer words. Search also looks '
              'inside text you have extracted.';

    return Padding(
      padding: EdgeInsets.fromLTRB(
        32,
        32,
        32,
        32 + MediaQuery.viewPaddingOf(context).bottom,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            noFavorites ? Icons.star_border_rounded : Icons.search_off_rounded,
            size: 56,
            color: scheme.onSurfaceVariant,
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            body,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (searching) ...[
            const SizedBox(height: 20),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                if (_favoritesOnly)
                  FilledButton.tonal(
                    onPressed: () => ref
                        .read(libraryViewProvider.notifier)
                        .setFavoritesOnly(false),
                    child: const Text('Search all documents'),
                  ),
                OutlinedButton(
                  onPressed: () => _clearSearch(keepFocus: false),
                  child: const Text('Clear search'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Why a document is in the search results.
class _MatchInfo {
  const _MatchInfo({this.title = const [], this.inText = false, this.snippet});

  /// Parts of the title to emphasise.
  final List<TextMatchRange> title;

  /// The title does not match; the scanned text does.
  final bool inText;

  /// An excerpt of the scanned text around the match, when one can be shown.
  final ({String text, List<TextMatchRange> ranges})? snippet;
}
