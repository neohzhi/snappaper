import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Pick which pages a filter or adjustment is applied to.
/// Returns the chosen page indices, or null when dismissed.
Future<Set<int>?> pickPages(
  BuildContext context, {
  required List<String> thumbPaths,
  required Set<int> initial,
}) {
  return Navigator.of(context).push<Set<int>>(
    MaterialPageRoute(
      fullscreenDialog: true,
      builder: (_) =>
          PageSelectScreen(thumbPaths: thumbPaths, initial: initial),
    ),
  );
}

class PageSelectScreen extends StatefulWidget {
  const PageSelectScreen({
    super.key,
    required this.thumbPaths,
    required this.initial,
  });

  final List<String> thumbPaths;
  final Set<int> initial;

  @override
  State<PageSelectScreen> createState() => _PageSelectScreenState();
}

class _PageSelectScreenState extends State<PageSelectScreen> {
  late final Set<int> _sel = {...widget.initial};

  int get _total => widget.thumbPaths.length;
  bool get _all => _sel.length == _total;

  void _toggle(int i) {
    HapticFeedback.selectionClick();
    setState(() => _sel.contains(i) ? _sel.remove(i) : _sel.add(i));
  }

  void _toggleAll() {
    HapticFeedback.selectionClick();
    setState(() {
      if (_all) {
        _sel.clear();
      } else {
        _sel.addAll([for (var i = 0; i < _total; i++) i]);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: true,
        title: Text(
          _sel.isEmpty
              ? l10n.pageSelectTitle
              : l10n.commonSelectedCount(_sel.length),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          TextButton(
            onPressed: _toggleAll,
            child: Text(
              _all ? l10n.commonDeselectAll : l10n.commonSelectAll,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: GridView.builder(
        padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 16),
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 150,
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 0.6,
        ),
        itemCount: _total,
        itemBuilder: (context, i) {
          final selected = _sel.contains(i);
          return Semantics(
            button: true,
            selected: selected,
            label: l10n.commonPageNumber(i + 1),
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => _toggle(i),
              child: Column(
                children: [
                  Expanded(
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 150),
                          decoration: BoxDecoration(
                            color: scheme.surfaceContainerHighest,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: selected
                                  ? scheme.primary
                                  : scheme.outlineVariant,
                              width: selected ? 3 : 1,
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: DocThumbnail(
                            path: widget.thumbPaths[i],
                            cacheWidth: 320,
                            fit: BoxFit.contain,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: _Mark(selected: selected),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? scheme.primary : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      '${i + 1}',
                      style: theme.textTheme.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: selected
                            ? scheme.onPrimary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
      bottomNavigationBar: Material(
        color: scheme.surface,
        elevation: 3,
        child: SafeArea(
          top: false,
          child: EditorBottomBar(
            title: l10n.pageSelectApplyTitle,
            confirmLabel: l10n.commonDone,
            onClose: () => Navigator.pop(context),
            onConfirm: _sel.isEmpty
                ? null
                : () => Navigator.pop(context, {..._sel}),
          ),
        ),
      ),
    );
  }
}

class _Mark extends StatelessWidget {
  const _Mark({required this.selected});
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width: 26,
      height: 26,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: selected ? scheme.primary : Colors.black.withValues(alpha: 0.25),
        border: Border.all(
          color: selected ? scheme.primary : Colors.white,
          width: 2,
        ),
      ),
      child: selected
          ? Icon(Icons.check, size: 16, color: scheme.onPrimary)
          : null,
    );
  }
}
