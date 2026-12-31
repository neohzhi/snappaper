import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/features/documents/presentation/widgets/enhancing_overlay.dart';
import 'package:snappaper/features/documents/presentation/widgets/zoomable_page.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The zoomable page viewer. It owns the zoom and touch state, which only
/// decide whether a swipe turns the page.
class DocumentPageStage extends StatefulWidget {
  const DocumentPageStage({
    super.key,
    required this.controller,
    required this.paths,
    required this.pending,
    required this.currentPage,
    required this.editing,
    required this.busyLabel,
    required this.onPageChanged,
  });

  final PageController controller;
  final List<String> paths;

  /// Paths of pages still being enhanced.
  final Set<String> pending;
  final int currentPage;

  /// The editor draws its own pager and busy notice.
  final bool editing;
  final String? busyLabel;
  final ValueChanged<int> onPageChanged;

  @override
  State<DocumentPageStage> createState() => _DocumentPageStageState();
}

class _DocumentPageStageState extends State<DocumentPageStage> {
  /// Zoomed pages by file path. Paging locks only while the page on screen is
  /// zoomed.
  final Set<String> _zoomed = {};
  bool _multiTouch = false;

  bool get _pagingLocked {
    if (_multiTouch) return true;
    final page = widget.currentPage;
    return page < widget.paths.length && _zoomed.contains(widget.paths[page]);
  }

  void _setZoom(String path, bool zoomed) {
    if (!mounted) return;
    final before = _pagingLocked;
    if (zoomed ? !_zoomed.add(path) : !_zoomed.remove(path)) return;
    if (before != _pagingLocked) setState(() {});
  }

  void _setMultiTouch(bool multi) {
    if (!mounted || multi == _multiTouch) return;
    setState(() => _multiTouch = multi);
  }

  @override
  Widget build(BuildContext context) {
    final paths = widget.paths;
    final showPager = !widget.editing && paths.length > 1;
    final pagePadding = EdgeInsets.fromLTRB(
      14,
      14,
      14,
      14 + (widget.editing || showPager ? EditorScaffold.pillRowHeight : 0),
    );
    final busyLabel = widget.busyLabel;
    return Stack(
      children: [
        paths.isEmpty
            ? Center(child: Text(AppLocalizations.of(context).docNoImagesFound))
            : PageView.builder(
                controller: widget.controller,
                physics: _pagingLocked
                    ? const NeverScrollableScrollPhysics()
                    : const PageScrollPhysics(),
                itemCount: paths.length,
                onPageChanged: (index) {
                  _multiTouch = false;
                  widget.onPageChanged(index);
                },
                itemBuilder: (context, index) {
                  // Captured now: the callbacks can fire after this page is
                  // gone, when the index may point at another page.
                  final path = paths[index];
                  final page = ZoomablePage(
                    key: ValueKey(path),
                    path: path,
                    padding: pagePadding,
                    onZoomChanged: (z) => _setZoom(path, z),
                    onMultiTouchChanged: _setMultiTouch,
                  );
                  if (!widget.pending.contains(path)) return page;
                  return Stack(
                    fit: StackFit.expand,
                    children: [page, const EnhancingOverlay()],
                  );
                },
              ),
        // What the app is busy with (not the page number).
        if (!widget.editing && busyLabel != null)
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
              index: widget.currentPage,
              count: paths.length,
              onChanged: (i) {
                if (MediaQuery.disableAnimationsOf(context)) {
                  widget.controller.jumpToPage(i);
                } else {
                  widget.controller.animateToPage(
                    i,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  );
                }
              },
            ),
          ),
      ],
    );
  }
}
