import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/doc_thumbnail.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Page thumbnails; keeps the current one in the middle.
class DocumentThumbStrip extends StatefulWidget {
  const DocumentThumbStrip({
    super.key,
    required this.paths,
    required this.pending,
    required this.currentPage,
    required this.onSelected,
  });

  final List<String> paths;

  /// Paths of pages still being enhanced.
  final Set<String> pending;
  final int currentPage;
  final ValueChanged<int> onSelected;

  @override
  State<DocumentThumbStrip> createState() => _DocumentThumbStripState();
}

class _DocumentThumbStripState extends State<DocumentThumbStrip> {
  final ScrollController _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _centerAfterFrame();
  }

  @override
  void didUpdateWidget(DocumentThumbStrip old) {
    super.didUpdateWidget(old);
    if (old.currentPage != widget.currentPage) _centerAfterFrame();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _centerAfterFrame() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_controller.hasClients) return;
      final width = MediaQuery.sizeOf(context).width;
      const item = 56.0;
      final target = widget.currentPage * item - width / 2 + item / 2 + 12;
      _controller.animateTo(
        target.clamp(0.0, _controller.position.maxScrollExtent),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: 76,
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: ListView.builder(
        controller: _controller,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemCount: widget.paths.length,
        itemBuilder: (context, index) {
          final path = widget.paths[index];
          final selected = index == widget.currentPage;
          return Semantics(
            button: true,
            selected: selected,
            label: AppLocalizations.of(context)
                .commonPageIndexOfTotal(index + 1, widget.paths.length),
            excludeSemantics: true,
            child: InkWell(
              onTap: () => widget.onSelected(index),
              borderRadius: BorderRadius.circular(10),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                width: 48,
                margin: const EdgeInsets.symmetric(horizontal: 4),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: selected ? scheme.primary : Colors.transparent,
                    width: 2.5,
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                clipBehavior: Clip.antiAlias,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    DocThumbnail(path: path, cacheWidth: 140),
                    if (widget.pending.contains(path))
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
            ),
          );
        },
      ),
    );
  }
}
