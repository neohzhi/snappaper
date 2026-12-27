import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/tool_icon_tile.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The shortcuts at the top of the library: round icons in rows of
/// [AppTools.gridColumns], the last one always More tools. With the default
/// shortcuts it is a single row; it only grows to a second row (at most
/// [AppTools.gridMaxRows]) when more shortcuts are added. Same look as the
/// More tools screen. Labels may wrap at large text sizes; rows grow in
/// height instead of overflowing.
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
    final l10n = AppLocalizations.of(context);
    // More tools always fits: tools beyond the free slots are left out of the
    // row (they are all on the More tools screen).
    final shown = tools.take(AppTools.maxPinned).toList();
    final tiles = <Widget>[
      for (final t in shown)
        ToolIconTile(
          key: ValueKey('tool-${t.id.name}'),
          icon: t.icon,
          label: t.localizedLabel(l10n),
          enabled: enabled,
          onTap: () => onTool(t.id),
        ),
      // Browsing stays possible while a job runs.
      ToolIconTile(
        key: const ValueKey('tool-more'),
        icon: Icons.apps_rounded,
        label: l10n.toolsMoreTools,
        onTap: onMore,
      ),
    ];
    const cols = AppTools.gridColumns;
    final rows = <Widget>[
      for (var start = 0; start < tiles.length; start += cols)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < cols; i++)
              Expanded(
                child: start + i < tiles.length
                    ? tiles[start + i]
                    : const SizedBox(),
              ),
          ],
        ),
    ];
    // The row is named for screen readers, so its buttons are heard as part
    // of "Quick tools" rather than as loose items above the documents.
    return Semantics(
      container: true,
      explicitChildNodes: true,
      label: l10n.toolsQuickTools,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 4),
        child: Column(children: rows),
      ),
    );
  }
}
