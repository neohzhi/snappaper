import 'package:snappaper/core/widgets/double_tap_zoom_viewer.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/features/adjust/application/page_preview_controller.dart';
import 'package:snappaper/features/adjust/presentation/widgets/enhance_widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Filter and Adjust: the shared [EditorScaffold] plus a live preview of the
/// page, a page switcher and the "pages to apply" bar.
///
///   preview of the page (pinch to zoom)
///   ‹ 1/5 ›                 [extra]  [Hold to compare]
///   Pages to apply          [All] [Pages ›]
///   ...the screen's own controls...
///   ✕            Title             ✓
class EnhanceScaffold extends ConsumerStatefulWidget {
  const EnhanceScaffold({
    super.key,
    required this.title,
    required this.preview,
    required this.pageIndex,
    required this.pageCount,
    required this.onPageChanged,
    required this.scopeSize,
    required this.onSelectAll,
    required this.onPickPages,
    required this.panel,
    required this.dirty,
    required this.onConfirm,
    this.pageIncluded = true,
    this.notice,
    this.extraAction,
    this.hint,
    this.hintKey,
  });

  final String title;

  /// Which live preview to show (see [pagePreviewProvider]).
  final PreviewPaths preview;
  final int pageIndex;
  final int pageCount;
  final ValueChanged<int> onPageChanged;

  /// How many pages the change will be applied to.
  final int scopeSize;
  final VoidCallback onSelectAll;
  final VoidCallback onPickPages;

  final List<Widget> panel;

  /// Something was changed: closing asks first, and the tick is enabled.
  final bool dirty;

  /// Called by the tick (only when [dirty]); the screen pops with its result.
  final VoidCallback onConfirm;

  /// The page on screen is outside the chosen pages, so it is shown unchanged.
  final bool pageIncluded;

  /// Warning drawn over the top of the preview.
  final String? notice;

  /// Small pill next to "Compare" (for example Reset).
  final Widget? extraAction;

  /// A short description of the control being used. It shows over the page for
  /// a moment and fades out by itself, so it never takes room in the panel.
  final String? hint;

  /// Shows [hint] again, for the same time, whenever this value changes
  /// (for example the selected tool). Defaults to the hint text itself.
  final Object? hintKey;

  @override
  ConsumerState<EnhanceScaffold> createState() => _EnhanceScaffoldState();
}

class _EnhanceScaffoldState extends ConsumerState<EnhanceScaffold> {
  bool _showBefore = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return EditorScaffold(
      title: widget.title,
      dirty: widget.dirty,
      onConfirm: widget.dirty ? widget.onConfirm : null,
      // Only the stage rebuilds when a new preview image arrives.
      stage: Consumer(
        builder: (context, ref, _) =>
            _buildStage(scheme, ref.watch(pagePreviewProvider(widget.preview))),
      ),
      leading: [
        if (widget.pageCount > 1)
          EditorPager(
            index: widget.pageIndex,
            count: widget.pageCount,
            onChanged: widget.onPageChanged,
          ),
      ],
      trailing: [
        if (widget.extraAction != null) widget.extraAction!,
        EditorCompareButton(
          active: _showBefore,
          onChanged: (v) => setState(() => _showBefore = v),
        ),
      ],
      sheet: [
        if (widget.pageCount > 1)
          PageScopeBar(
            selected: widget.scopeSize,
            total: widget.pageCount,
            onAll: widget.onSelectAll,
            onPick: widget.onPickPages,
          ),
        ...widget.panel,
      ],
    );
  }

  Widget _buildStage(ColorScheme scheme, PagePreviewState c) {
    final shown = _showBefore ? (c.before ?? c.preview) : c.preview;
    final busy = c.switching || (shown == null && c.error == null);
    return Stack(
      children: [
        if (shown != null)
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
              child: AnimatedOpacity(
                duration: const Duration(milliseconds: 120),
                opacity: c.switching ? 0.35 : 1,
                child: DoubleTapZoomViewer(
                  key: ValueKey(widget.pageIndex),
                  // Room at the bottom: the page rests above the floating pill
                  // row, and zoomed in it can be moved up clear of it.
                  child: Padding(
                    padding: const EdgeInsets.only(
                      bottom: EditorScaffold.pillRowHeight,
                    ),
                    child: SizedBox.expand(
                      child: RawImage(
                        image: shown,
                        fit: BoxFit.contain,
                        filterQuality: FilterQuality.medium,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        if (busy)
          const Center(
            child: SizedBox(
              width: 32,
              height: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
          ),
        if (c.error != null)
          Center(
            child: Padding(
              padding: const EdgeInsetsDirectional.all(24),
              child: Text(
                AppLocalizations.of(context).enhanceOpenPageFailed(
                  c.errorObject != null
                      ? friendlyErrorFor(
                          c.errorObject!,
                          l10n: AppLocalizations.of(context),
                        )
                      : c.error!,
                ),
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),
          ),
        if (widget.notice != null)
          Positioned(
            top: 8,
            left: 12,
            right: 12,
            child: _Banner(
              text: widget.notice!,
              background: scheme.errorContainer,
              foreground: scheme.onErrorContainer,
            ),
          ),
        if (widget.hint != null)
          EditorStageHint(
            key: ValueKey(widget.hintKey ?? widget.hint),
            text: widget.hint!,
            // Stacks above "Not in the chosen pages".
            bottomOffset: !widget.pageIncluded && widget.pageCount > 1 ? 44 : 0,
          ),
        if (!widget.pageIncluded && widget.pageCount > 1)
          EditorStageHint(
            key: ValueKey('not-in-pages-${widget.pageIndex}'),
            text: AppLocalizations.of(context).enhanceNotInChosen,
            alignment: AlignmentDirectional.bottomStart,
          ),
      ],
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({
    required this.text,
    required this.background,
    required this.foreground,
  });

  final String text;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(Icons.info_outline, size: 18, color: foreground),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: foreground),
            ),
          ),
        ],
      ),
    );
  }
}
