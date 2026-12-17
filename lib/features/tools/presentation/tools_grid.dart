import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/tool_icon_tile.dart';

/// The shortcuts at the top of the library: a single row of round icons
/// ([AppTools.gridColumns] slots, the last one always More tools). Same look
/// as the More tools screen. Labels may wrap at large text sizes; the row
/// grows in height instead of overflowing.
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

  @override
  Widget build(BuildContext context) {
    // More tools always fits: tools beyond the free slots are left out of the
    // row (they are all on the More tools screen).
    final shown = tools.take(AppTools.maxPinned).toList();
    final tiles = <Widget>[
      for (final t in shown)
        ToolIconTile(
          key: ValueKey('tool-${t.id.name}'),
          icon: t.icon,
          label: t.label,
          enabled: enabled,
          onTap: () => onTool(t.id),
        ),
      // Browsing stays possible while a job runs.
      ToolIconTile(
        key: const ValueKey('tool-more'),
        icon: Icons.apps_rounded,
        label: 'More tools',
        onTap: onMore,
      ),
    ];
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < AppTools.gridColumns; i++)
            Expanded(child: i < tiles.length ? tiles[i] : const SizedBox()),
        ],
      ),
    );
  }
}
