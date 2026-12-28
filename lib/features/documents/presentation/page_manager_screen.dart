import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Grid of a document's pages. Select pages, then split them into a new
/// document or delete them. Pops `true` when the document was changed.
class PageManagerScreen extends ConsumerStatefulWidget {
  final ScannedDocument document;

  const PageManagerScreen({super.key, required this.document});

  @override
  ConsumerState<PageManagerScreen> createState() => _PageManagerScreenState();
}

class _PageManagerScreenState extends ConsumerState<PageManagerScreen> {
  late final StorageService _storage = ref.read(storageServiceProvider);
  final Set<int> _selected = {};
  bool _busy = false;
  bool _deleting = false;

  int get _total => widget.document.imagePaths.length;
  bool get _canAct =>
      !_busy && _selected.isNotEmpty && _selected.length < _total;

  void _toggle(int i) {
    HapticFeedback.selectionClick();
    setState(() {
      if (!_selected.add(i)) _selected.remove(i);
    });
  }

  Future<void> _run(Future<void> Function() action, String errorPrefix) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      setState(() => _busy = false);
      AppSnack.show(
        context,
        l10n.errorWithReason(errorPrefix, friendlyErrorFor(e, l10n: l10n)),
      );
    }
  }

  Future<void> _split() => _run(
    () => _storage.splitPages(widget.document, Set.of(_selected)),
    AppLocalizations.of(context).pageManagerSplitFailed,
  );

  Future<void> _delete() async {
    if (_busy || _deleting) return;
    _deleting = true;
    try {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) {
          final l10n = AppLocalizations.of(ctx);
          return AlertDialog(
            icon: const Icon(Icons.delete_outline),
            title: Text(l10n.pageManagerDeleteTitle(_selected.length)),
            content: Text(l10n.pageManagerCannotUndo),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(ctx).colorScheme.error,
                ),
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(l10n.commonDelete),
              ),
            ],
          );
        },
      );
      if (ok != true || !mounted) return;
      await _run(
        () => _storage.deletePages(widget.document, Set.of(_selected)),
        AppLocalizations.of(context).pageManagerDeleteFailed,
      );
    } finally {
      _deleting = false;
    }
  }

  @override
  Widget build(BuildContext context) =>
      DiscardGuard(dirty: false, busy: _busy, child: _buildScreen(context));

  Widget _buildScreen(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final paths = widget.document.imagePaths;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _selected.isEmpty
              ? l10n.pageManagerTitle
              : l10n.commonSelectedCount(_selected.length),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: _busy
                ? null
                : () => setState(() {
                    if (_selected.length == _total) {
                      _selected.clear();
                    } else {
                      _selected
                        ..clear()
                        ..addAll(List.generate(_total, (i) => i));
                    }
                  }),
            child: Text(
              _selected.length == _total
                  ? l10n.commonClear
                  : l10n.commonSelectAll,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (_busy) const LinearProgressIndicator(minHeight: 3),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 4),
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                l10n.pageManagerHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsetsDirectional.all(16),
              gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                maxCrossAxisExtent: 140,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.72,
              ),
              itemCount: paths.length,
              itemBuilder: (context, i) {
                final selected = _selected.contains(i);
                return Semantics(
                  button: true,
                  selected: selected,
                  label: l10n.commonPageNumber(i + 1),
                  excludeSemantics: true,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: _busy ? null : () => _toggle(i),
                    child: AnimatedScale(
                      scale: selected ? 0.94 : 1,
                      duration: const Duration(milliseconds: 150),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 150),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: selected
                                    ? scheme.primary
                                    : scheme.outlineVariant,
                                width: selected ? 3 : 1,
                              ),
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: DocThumbnail(
                              path: paths[i],
                              cacheWidth: 320,
                            ),
                          ),
                          if (selected)
                            DecoratedBox(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                color: scheme.primary.withValues(alpha: 0.18),
                              ),
                            ),
                          Positioned(
                            left: 6,
                            bottom: 6,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '${i + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          if (selected)
                            Positioned(
                              top: 6,
                              right: 6,
                              child: Icon(
                                Icons.check_circle,
                                color: scheme.primary,
                                size: 24,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _canAct ? _split : null,
                  icon: const Icon(Icons.call_split),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l10n.pageManagerSplitToNew, maxLines: 1),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  ),
                  onPressed: _canAct ? _delete : null,
                  icon: const Icon(Icons.delete_outline),
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l10n.commonDelete, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
