import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/core/widgets/library_search_field.dart';
import 'package:snappaper/features/home/domain/document_match.dart';
import 'package:snappaper/features/home/presentation/widgets/document_card.dart';
import 'package:snappaper/features/home/presentation/library_importer.dart';
import 'package:snappaper/features/home/presentation/library_selection_actions.dart';
import 'package:snappaper/features/home/presentation/widgets/library_empty_states.dart';

import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/application/tool_pins_controller.dart';
import 'package:snappaper/features/tools/domain/document_choice.dart';
import 'package:snappaper/features/tools/presentation/choose_document_screen.dart';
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
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/documents/presentation/document_detail_screen.dart';
import 'package:snappaper/features/home/domain/library_sort.dart';
import 'package:snappaper/features/home/presentation/widgets/library_skeleton.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/home/presentation/widgets/favorite_button.dart';
import 'package:snappaper/features/home/presentation/widgets/info_badge.dart';
import 'package:snappaper/features/home/presentation/widgets/selection_mark.dart';
import 'package:snappaper/features/settings/presentation/settings_screen.dart';
import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/core/platform/launch_action.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/core/platform/keyboard_focus.dart';
import 'package:snappaper/l10n/app_localizations.dart';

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

  /// Widget/shortcut actions that are still running. A second tap on the same
  /// action (a second file picker, say) is ignored; a different one is not.
  final Set<LaunchActionKind> _launchRunning = <LaunchActionKind>{};

  StreamSubscription<LaunchAction>? _launchSub;
  StreamSubscription<IncomingBatch>? _incomingSub;

  late final LibraryImporter _importer = LibraryImporter(
    host: this,
    ref: ref,
    open: _open,
    showMessage: _showMessage,
    returnToLibrary: _returnToLibrary,
  );
  late final LibrarySelectionActions _actions = LibrarySelectionActions(
    host: this,
    ref: ref,
    open: _open,
    showMessage: _showMessage,
  );

  // `build()` watches every provider below, so the screen rebuilds when any of
  // them changes. These getters are read-only snapshots for the helper methods
  // that build() calls and for event handlers.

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

  bool get _isScanning => ref.read(libraryJobProvider).running;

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
      if (mounted) unawaited(_attachIncomingFiles());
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

  /// Files opened with, or shared to, this app. Listens first, then asks for
  /// the ones that arrived before the app was ready.
  Future<void> _attachIncomingFiles() async {
    final service = ref.read(incomingFilesServiceProvider);
    _incomingSub = service.batches.listen(
      (b) => unawaited(_importer.handleIncoming(b)),
    );
    for (final batch in await service.attach()) {
      if (!mounted) return;
      unawaited(_importer.handleIncoming(batch));
    }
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
    if (action.kind == LaunchActionKind.scan && _importer.cameraOpen) return;
    if (!await _returnToLibrary() || !mounted) return;
    switch (action.kind) {
      case LaunchActionKind.scan:
        return _runOnce(action.kind, _importer.scan);
      case LaunchActionKind.importFile:
        return _runOnce(action.kind, _importer.file);
      case LaunchActionKind.gallery:
        return _runOnce(action.kind, _importer.fromGallery);
      case LaunchActionKind.idCard:
        return _runOnce(action.kind, _importer.idCards);
      case LaunchActionKind.search:
        return _openSearchFromWidget();
      case LaunchActionKind.favorites:
        if (_selecting) _clearSelection();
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

  /// Waits for the library to finish loading on cold starts, leaves selection
  /// mode, ensures the search field is mounted, then focuses it with the
  /// keyboard.
  Future<void> _openSearchFromWidget() async {
    if (_selecting) _clearSelection();
    final docs = await ref.read(documentsProvider.future);
    if (!mounted) return;
    if (docs.isEmpty) {
      _showMessage(AppLocalizations.of(context).homeNoDocsToSearch);
      return;
    }
    await WidgetsBinding.instance.endOfFrame;
    if (!mounted) return;
    unawaited(focusWithKeyboard(_searchFocus, isActive: () => mounted));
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
      _showMessage(AppLocalizations.of(context).homeDocUnavailable);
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
    _incomingSub?.cancel();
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
          await _importer.scan();
        case ToolId.idCard:
          await _importer.idCards();
        case ToolId.imagesToPdf:
          await _importer.fromGallery();
        case ToolId.importFile:
          await _importer.file();
        case ToolId.wordToPdf:
          await _importer.file(extensions: const ['docx']);
        case ToolId.powerpointToPdf:
          await _importer.file(extensions: const ['pptx']);
        case ToolId.excelToPdf:
          await _importer.file(extensions: const ['xlsx', 'csv']);
        case ToolId.textToPdf:
          await _importer.file(extensions: const ['txt']);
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
          await _importer.file(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportWord,
          );
        case ToolId.pdfToExcel:
          await _importer.file(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportExcel,
          );
        case ToolId.pdfToText:
          await _importer.file(
            extensions: const ['pdf'],
            thenAction: DocumentAction.exportText,
          );
        case ToolId.pdfToImages:
          await _importer.file(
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
    final choice = await ChooseDocumentScreen.open(
      context,
      title: tool.localizedLabel(AppLocalizations.of(context)),
      minPages: action.minPages,
    );
    if (!mounted) return;
    if (choice is LibraryDocument) {
      await _open(choice.document, action: action);
    } else if (choice is DeviceFile) {
      // Imported like any file, then opened with the tool started.
      await _importer.file(thenAction: action);
    }
  }

  /// "Search documents": the field only exists once there is something to
  /// search, and not while documents are being selected.
  Future<void> _focusSearchTool() async {
    if (_documents.isEmpty) {
      _showMessage(AppLocalizations.of(context).homeNoDocsToSearch);
      return;
    }
    if (_selecting) _selection.clear();
    await focusWithKeyboard(_searchFocus, isActive: () => mounted);
  }

  /// "Merge documents": pick them in a sheet, then the same confirmation and
  /// merge as the selection-mode button.
  Future<void> _mergeFromTools() async {
    final l10n = AppLocalizations.of(context);
    if (_documents.length < 2) {
      _showMessage(l10n.homeNeedTwoToMerge);
      return;
    }
    final choice = await ChooseDocumentScreen.open(
      context,
      title: l10n.homeMergeDocuments,
      mode: ChooseMode.merge,
    );
    if (!mounted || choice is! MergeDocuments || choice.ids.length < 2) return;
    _selection.selectAll(choice.ids);
    await _actions.merge();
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

  String _matchCacheQuery = '';
  List<ScannedDocument>? _matchCacheDocs;
  final Map<String, DocumentMatch> _matchCache = {};
  int _favCountCache = 0;

  void _syncCaches(List<ScannedDocument> docs, String query) {
    if (!identical(_matchCacheDocs, docs)) {
      _matchCacheDocs = docs;
      _favCountCache = docs.where((d) => d.favorite).length;
      _matchCache.clear();
      _matchCacheQuery = query;
    } else if (_matchCacheQuery != query) {
      _matchCache.clear();
      _matchCacheQuery = query;
    }
  }

  /// Why [doc] is in the results: the title ranges to emphasise, or, when the
  /// title does not match, an excerpt of its scanned text.
  DocumentMatch _matchInfo(ScannedDocument doc) {
    final normalized = normalizeSearchText(_query);
    if (normalized.isEmpty) return const DocumentMatch();
    final key = '${doc.id}|${doc.updatedAt.millisecondsSinceEpoch}';
    return _matchCache.putIfAbsent(key, () => matchDocument(doc, _query));
  }

  Future<void> _open(ScannedDocument doc, {DocumentAction? action}) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            DocumentDetailScreen(document: doc, initialAction: action),
      ),
    );
  }

  /// "6 pages", or "Enhancing 2/6" while the pages are still being finished.
  String _pagesLabel(ScannedDocument d, AppLocalizations l10n) =>
      pagesLabelFor(d, l10n: l10n);

  Widget _buildToolsStrip() {
    return ToolsGrid(
      tools: AppTools.toolsFor(ref.watch(toolPinsProvider)),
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

  Future<void> _toggleFavorite(ScannedDocument doc) async {
    unawaited(HapticFeedback.selectionClick());
    final saved = await _library.toggleFavorite(doc);
    if (!saved && mounted) {
      _showMessage(AppLocalizations.of(context).homeUpdateFavFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Keep Home Screen widgets in step with the library only after consent.
    ref.watch(widgetSyncProvider);
    ref.listen(importQueueProvider, (_, summary) {
      // Only on this screen; the document screen shows it when it is open.
      if (summary != null && (ModalRoute.of(context)?.isCurrent ?? false)) {
        _showMessage(summary.text);
      }
    });
    // Rebuild when the library, the view settings, the selection or the
    // filtered list change.
    final docsValue = ref.watch(documentsProvider).value ?? const [];
    ref.watch(libraryViewProvider);
    ref.watch(selectionProvider);
    ref.watch(libraryJobProvider.select((j) => j.running));
    final visible = ref.watch(visibleDocumentsProvider);
    _syncCaches(docsValue, _query);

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
              ExcludeFocus(
                excluding: _isScanning,
                child: RefreshIndicator(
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
                          child: LibraryEmptyState(
                            busy: _isScanning,
                            onScan: _importer.scan,
                            onImport: _importer.fromGallery,
                          ),
                        )
                      else if (visible.isEmpty)
                        SliverFillRemaining(
                          hasScrollBody: false,
                          child: LibraryNoResults(
                            query: _query,
                            favoritesOnly: _favoritesOnly,
                            onSearchAll: () => ref
                                .read(libraryViewProvider.notifier)
                                .setFavoritesOnly(false),
                            onClearSearch: () => _clearSearch(keepFocus: false),
                          ),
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
                                      (MediaQuery.textScalerOf(context)
                                                      .scale(1) -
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
                        SliverToBoxAdapter(
                          child: SizedBox(height: _alignSpacer),
                        ),
                    ],
                  ),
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
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsetsDirectional.all(32),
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
              l10n.homeLoadError,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _library.retry,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(l10n.commonTryAgain),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFabs() {
    final l10n = AppLocalizations.of(context);
    return FloatingActionButton.extended(
      heroTag: 'scan',
      onPressed: _isScanning ? null : _importer.scan,
      icon: _isScanning
          ? const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2.5),
            )
          : const Icon(Icons.document_scanner_outlined),
      label: Text(_isScanning ? l10n.commonWorking : l10n.commonScan),
    );
  }

  Widget _buildStatusOverlay() {
    return Consumer(
      builder: (context, ref, _) {
        final message = ref.watch(libraryJobProvider.select((j) => j.message));
        final progress = ref.watch(
          libraryJobProvider.select((j) => j.progress),
        );
        if (message == null) return const SizedBox.shrink();
        final theme = Theme.of(context);
        return BlockSemantics(
          child: AbsorbPointer(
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
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message,
                            style: theme.textTheme.titleSmall,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  bool _confirmingDelete = false;

  Future<void> _confirmDeleteSelected() async {
    if (_isScanning || _confirmingDelete) return;
    final docs = _actions.selectedDocs();
    if (docs.isEmpty) return;
    _confirmingDelete = true;
    try {
      final l10n = AppLocalizations.of(context);
      final single = docs.length == 1 ? docs.first : null;
      final ok = await showConfirmDeleteDialog(
        context,
        title: l10n.homeDeleteDocTitle(docs.length),
        message: l10n.homeDeleteDocMessage(docs.length),
        preview: single == null
            ? null
            : DeletePreview(
                thumbnail: DocThumbnail(
                  path: single.imagePaths.isNotEmpty
                      ? single.imagePaths.first
                      : null,
                  cacheWidth: 200,
                ),
                title: single.title,
                subtitle: pluralPages(single.pageCount, l10n: l10n),
              ),
      );
      if (ok && mounted) _actions.deleteWithUndo(docs);
    } finally {
      _confirmingDelete = false;
    }
  }

  Widget _buildAppBar() {
    final l10n = AppLocalizations.of(context);
    if (_selecting) {
      return SliverAppBar(
        pinned: true,
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.homeCancelSelection,
          onPressed: _clearSelection,
        ),
        title: Text(
          l10n.commonSelectedCount(_selectedIds.length),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.select_all),
            tooltip: l10n.commonSelectAll,
            onPressed: _selectAll,
          ),
          IconButton(
            icon: const Icon(Icons.ios_share),
            tooltip: l10n.homeSharePdfs,
            onPressed: _isScanning ? null : _actions.share,
          ),
          IconButton(
            icon: const Icon(Icons.merge_type),
            tooltip: l10n.homeMergeTooltip,
            onPressed: _selectedIds.length >= 2 && !_isScanning
                ? _actions.merge
                : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.commonDelete,
            onPressed: _isScanning ? null : _confirmDeleteSelected,
          ),
        ],
      );
    }
    return SliverAppBar(
      pinned: true,
      title: Text(
        l10n.homeDocumentsTitle,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
      actions: [
        IconButton(
          icon: Icon(_grid ? Icons.view_list_rounded : Icons.grid_view_rounded),
          tooltip: _grid ? l10n.homeListView : l10n.homeGridView,
          onPressed: ref.read(libraryViewProvider.notifier).toggleGrid,
        ),
        AppMenuButton<LibrarySort>(
          icon: Icons.sort_rounded,
          tooltip: l10n.homeSortTooltip,
          initialValue: _sort,
          onSelected: ref.read(libraryViewProvider.notifier).setSort,
          itemBuilder: (_) => [
            appMenuHeader<LibrarySort>(l10n.homeSortByHeader),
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
                label: s.localizedLabel(l10n),
                selected: s == _sort,
              ),
          ],
        ),
        // The scan and gallery buttons live on the floating buttons; this opens
        // the settings.
        IconButton(
          icon: const Icon(Icons.settings_outlined),
          tooltip: l10n.settingsTitle,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchArea() {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final favCount = _favCountCache;
    final searching = normalizeSearchText(_query).isNotEmpty;
    final found = ref.read(visibleDocumentsProvider).length;

    return Padding(
      key: _searchKey,
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 4),
      child: Column(
        children: [
          LibrarySearchField(
            controller: _searchController,
            focusNode: _searchFocus,
            onChanged: _onSearchChanged,
            onSubmitted: (value) {
              _applySearchNow(value);
              _searchFocus.unfocus();
            },
            onClear: _clearSearch,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      FilterChip(
                        label: Text(l10n.homeFilterAll(_documents.length)),
                        selected: !_favoritesOnly,
                        onSelected: (_) => ref
                            .read(libraryViewProvider.notifier)
                            .setFavoritesOnly(false),
                        showCheckmark: false,
                      ),
                      FilterChip(
                        avatar: const Icon(Icons.star_rounded, size: 18),
                        label: Text(l10n.homeFilterFavorites(favCount)),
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
                Flexible(
                  child: Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Text(
                      l10n.resultCount(found),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.labelMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  ShapeBorder _cardShape(bool selected) => documentCardShape(context, selected);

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
    DocumentMatch match,
    ThemeData theme, {
    int maxLines = 1,
  }) => DocumentSubtitle(doc: doc, match: match, maxLines: maxLines);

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
                  PositionedDirectional(
                    start: 8,
                    end: 8,
                    bottom: 8,
                    child: Align(
                      alignment: AlignmentDirectional.bottomStart,
                      child: InfoBadge(
                        label: _pagesLabel(doc, AppLocalizations.of(context)),
                      ),
                    ),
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

    final card = DocumentListCard(
      doc: doc,
      match: match,
      selected: selected,
      onTap: () => _onTap(doc),
      onLongPress: () => _toggleSelect(doc.id),
      trailing: _selecting
          ? SelectionMark(selected: selected, onSurface: true)
          : FavoriteButton(
              favorite: doc.favorite,
              onPressed: () => _toggleFavorite(doc),
              onSurface: true,
            ),
    );

    if (_selecting) return card;
    return Dismissible(
      key: ValueKey('dismiss_${doc.id}'),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: AlignmentDirectional.centerEnd,
        padding: const EdgeInsetsDirectional.only(end: 24),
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
      confirmDismiss: (_) {
        final l10n = AppLocalizations.of(context);
        return showConfirmDeleteDialog(
          context,
          title: l10n.homeDeleteDocTitle(1),
          message: l10n.homeDeleteDocMessage(1),
          preview: DeletePreview(
            thumbnail: DocThumbnail(
              path: doc.imagePaths.isNotEmpty ? doc.imagePaths.first : null,
              cacheWidth: 200,
            ),
            title: doc.title,
            subtitle: pluralPages(doc.pageCount, l10n: l10n),
          ),
        );
      },
      onDismissed: (_) => _actions.deleteWithUndo([doc]),
      child: card,
    );
  }
}
