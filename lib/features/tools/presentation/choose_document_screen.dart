import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/utils/text_search.dart';
import 'package:snappaper/core/widgets/library_search_field.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/application/library_view_controller.dart';
import 'package:snappaper/features/home/domain/document_match.dart';
import 'package:snappaper/features/home/domain/library_sort.dart';
import 'package:snappaper/features/home/presentation/widgets/document_card.dart';
import 'package:snappaper/features/home/presentation/widgets/info_badge.dart';
import 'package:snappaper/features/home/presentation/widgets/selection_mark.dart';
import 'package:snappaper/features/tools/domain/document_choice.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// One document (an edit tool) or several (merge).
enum ChooseMode { single, merge }

/// A full page, laid out like the library, for choosing what a tool works
/// on: search, the same document rows, and a button to pick a file from the
/// device instead. Pops a [DocumentChoice], or null when backed out of.
class ChooseDocumentScreen extends ConsumerWidget {
  const ChooseDocumentScreen({
    super.key,
    required this.title,
    this.minPages = 1,
    this.mode = ChooseMode.single,
  });

  final String title;

  /// Documents with fewer pages are not offered (reordering needs two).
  final int minPages;
  final ChooseMode mode;

  static Future<DocumentChoice?> open(
    BuildContext context, {
    required String title,
    int minPages = 1,
    ChooseMode mode = ChooseMode.single,
  }) => Navigator.of(context).push<DocumentChoice>(
    MaterialPageRoute(
      builder: (_) =>
          ChooseDocumentScreen(title: title, minPages: minPages, mode: mode),
    ),
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final docs = ref.watch(documentsProvider);
    final sort = ref.watch(libraryViewProvider.select((v) => v.sort));
    return ChooseDocumentView(
      title: title,
      minPages: minPages,
      mode: mode,
      sort: sort,
      loading: docs.isLoading && !docs.hasValue,
      documents: docs.value ?? const <ScannedDocument>[],
    );
  }
}

/// The page itself, with the documents handed in (no providers), so it can be
/// tested on its own.
class ChooseDocumentView extends StatefulWidget {
  const ChooseDocumentView({
    super.key,
    required this.title,
    required this.documents,
    this.minPages = 1,
    this.mode = ChooseMode.single,
    this.sort = LibrarySort.newest,
    this.loading = false,
  });

  final String title;
  final List<ScannedDocument> documents;
  final int minPages;
  final ChooseMode mode;
  final LibrarySort sort;
  final bool loading;

  @override
  State<ChooseDocumentView> createState() => _ChooseDocumentViewState();
}

class _ChooseDocumentViewState extends State<ChooseDocumentView> {
  final _controller = TextEditingController();
  final _focus = FocusNode();
  String _query = '';

  /// Ids ticked for a merge, in tap order (that order is the page order).
  final List<String> _picked = [];

  // Rebuilt only when the library changes, so typing stays cheap.
  List<ScannedDocument>? _indexedFrom;
  List<ScannedDocument> _eligible = const [];
  List<ScannedDocument> _sortedEligible = const [];
  LibrarySort? _sortedBy;
  TextSearchIndex<ScannedDocument>? _index;

  @override
  void dispose() {
    _controller.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _syncIndex() {
    if (!identical(_indexedFrom, widget.documents)) {
      _indexedFrom = widget.documents;
      _eligible = [
        for (final d in widget.documents)
          if (d.pageCount >= widget.minPages) d,
      ];
      _sortedBy = null;
      final byNewest = [..._eligible]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _index = TextSearchIndex<ScannedDocument>(
        byNewest,
        names: (d) => [d.title],
        secondaryNames: (d) => d.hasText ? [d.ocrText!] : const [],
      );
      // A document deleted meanwhile can no longer be merged.
      _picked.removeWhere((id) => !_eligible.any((d) => d.id == id));
    }
    if (_sortedBy != widget.sort) {
      _sortedBy = widget.sort;
      _sortedEligible = [..._eligible]..sort(widget.sort.compare);
    }
  }

  void _onChanged(String value) => setState(() => _query = value);

  void _clear() {
    _controller.clear();
    setState(() => _query = '');
  }

  void _tap(ScannedDocument doc) {
    if (widget.mode == ChooseMode.single) {
      Navigator.of(context).pop(LibraryDocument(doc));
      return;
    }
    setState(() {
      if (!_picked.remove(doc.id)) _picked.add(doc.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    _syncIndex();
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final merge = widget.mode == ChooseMode.merge;
    final searching = normalizeSearchText(_query).isNotEmpty;
    final shown = searching ? _index!.search(_query) : _sortedEligible;
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    Widget body;
    if (widget.loading) {
      body = const Center(child: CircularProgressIndicator());
    } else if (shown.isEmpty) {
      final message = widget.documents.isEmpty
          ? l10n.chooseDocEmpty
          : _eligible.isEmpty
          ? l10n.chooseDocEmptyMinPages(widget.minPages)
          : l10n.chooseDocNoMatch;
      body = _EmptyState(message: message);
    } else {
      body = ListView.builder(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16),
        itemCount: shown.length,
        itemBuilder: (context, i) {
          final doc = shown[i];
          final order = _picked.indexOf(doc.id);
          final selected = order >= 0;
          return DocumentListCard(
            key: ValueKey('choose-${doc.id}'),
            doc: doc,
            match: matchDocument(doc, _query),
            selected: selected,
            onTap: () => _tap(doc),
            trailing: merge
                ? Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (selected)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 6),
                          child: Semantics(
                            label: l10n.chooseDocMergePosition(order + 1),
                            excludeSemantics: true,
                            child: InfoBadge(label: '${order + 1}'),
                          ),
                        ),
                      SelectionMark(selected: selected, onSurface: true),
                    ],
                  )
                : ExcludeSemantics(
                    child: Icon(
                      Icons.chevron_right_rounded,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
          );
        },
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            if (_eligible.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8),
                child: LibrarySearchField(
                  controller: _controller,
                  focusNode: _focus,
                  onChanged: _onChanged,
                  onSubmitted: (_) => _focus.unfocus(),
                  onClear: _clear,
                ),
              ),
            if (searching && shown.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(24, 0, 24, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      l10n.resultCount(shown.length),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(child: body),
          ],
        ),
      ),
      // The way to pick something that is not in the library stays in the
      // thumb's reach; it steps aside while the keyboard is open.
      bottomNavigationBar: keyboardOpen
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 12),
                child: merge
                    ? FilledButton.icon(
                        key: const ValueKey('choose-merge'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        icon: const Icon(Icons.merge_type),
                        label: Text(
                          _picked.length >= 2
                              ? l10n.chooseDocMergeAction(_picked.length)
                              : l10n.chooseDocPickTwoOrMore,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: _picked.length >= 2
                            ? () =>
                                  Navigator.of(context)
                                      .pop(MergeDocuments(List.of(_picked)))
                            : null,
                      )
                    : FilledButton.tonalIcon(
                        key: const ValueKey('choose-device'),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(52),
                        ),
                        icon: const Icon(Icons.folder_open_rounded),
                        label: Text(
                          l10n.chooseDocFromDevice,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () =>
                            Navigator.of(context).pop(const DeviceFile()),
                      ),
              ),
            ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.message});
  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(
                child: Icon(
                  Icons.folder_off_outlined,
                  size: 48,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: theme.textTheme.titleMedium,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
