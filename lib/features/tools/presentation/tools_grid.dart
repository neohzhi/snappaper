import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/home/presentation/widgets/tool_tile.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';

/// The shortcut grid at the top of the library: [AppTools.gridColumns] wide,
/// at most [AppTools.gridMaxRows] rows, and a More tools tile in the last
/// used slot. Tiles in a row share one height, so a label that wraps at a
/// large text size makes its neighbours grow instead of overflowing.
class ToolsGrid extends StatelessWidget {
  const ToolsGrid({
    super.key,
    required this.tools,
    required this.onTool,
    required this.onMore,
    this.enabled = true,
  });

  final List<AppTool> tools;
  final ValueChanged<ToolId> onTool;
  final VoidCallback onMore;
  final bool enabled;

  static const _gap = 10.0;

  @override
  Widget build(BuildContext context) {
    // The More tile always fits: tools beyond the free slots are left out of
    // the grid (they are still on the More tools screen).
    final shown = tools.take(AppTools.maxPinned).toList();
    final tiles = <Widget>[
      for (final t in shown)
        ToolTile(
          key: ValueKey('tool-${t.id.name}'),
          icon: t.icon,
          label: t.label,
          enabled: enabled,
          onTap: () => onTool(t.id),
        ),
      ToolTile(
        key: const ValueKey('tool-more'),
        icon: Icons.apps_rounded,
        label: 'More tools',
        // Browsing is harmless while a job runs, and it is the way out if a
        // pinned tool is greyed out.
        onTap: onMore,
      ),
    ];

    final cols = AppTools.gridColumns;
    final rows = <Widget>[];
    for (var start = 0; start < tiles.length; start += cols) {
      final slice = tiles.skip(start).take(cols).toList();
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var i = 0; i < cols; i++) ...[
                if (i > 0) const SizedBox(width: _gap),
                Expanded(
                  child: i < slice.length ? slice[i] : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const SizedBox(height: _gap),
            rows[i],
          ],
        ],
      ),
    );
  }
}
