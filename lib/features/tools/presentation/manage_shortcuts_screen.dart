import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/core/widgets/section_header.dart';
import 'package:snappaper/core/widgets/sheet_tile.dart';
import 'package:snappaper/features/tools/application/tool_pins_controller.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/tools_grid.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Choose which tools sit on the library's shortcut row, and in what order.
/// A preview at the top shows the row as it will look. Rows can be reordered
/// by dragging the handle, or with the "move up / move down" actions that
/// screen readers get on every row.
class ManageShortcutsScreen extends ConsumerWidget {
  const ManageShortcutsScreen({super.key});

  static Future<void> open(BuildContext context) => Navigator.of(context)
      .push<void>(
        MaterialPageRoute(builder: (_) => const ManageShortcutsScreen()),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pins = ref.watch(toolPinsProvider);
    final controller = ref.read(toolPinsProvider.notifier);
    final full = pins.length >= AppTools.maxPinned;
    final isDefault = controller.isDefault;
    final theme = Theme.of(context);

    void add(AppTool tool) {
      final label = tool.localizedLabel(l10n);
      if (controller.add(tool.id)) {
        AppSnack.show(
          context,
          l10n.toolsAddedToQuick(label),
          duration: const Duration(seconds: 2),
        );
      } else {
        AppSnack.show(
          context,
          l10n.toolsQuickToolsFullSnack,
          duration: const Duration(seconds: 3),
        );
      }
    }

    void remove(AppTool tool) {
      controller.remove(tool.id);
      AppSnack.show(
        context,
        l10n.toolsRemovedFromQuick(tool.localizedLabel(l10n)),
        duration: const Duration(seconds: 2),
      );
    }

    final pinnedTools = AppTools.toolsFor(pins);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.toolsQuickTools),
        actions: [
          TextButton(
            onPressed: isDefault ? null : controller.reset,
            child: Text(l10n.commonReset),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 24),
              children: [
                SectionHeader(l10n.toolsPreviewHeader),
                // A picture of the row, not controls: no taps, no focus, and
                // the lists below say the same thing to a screen reader.
                ExcludeSemantics(
                  child: IgnorePointer(
                    child: ToolsGrid(
                      tools: pinnedTools,
                      onTool: (_) {},
                      onMore: () {},
                    ),
                  ),
                ),
                SectionHeader(
                  l10n.toolsInQuickToolsHeader(pins.length, AppTools.maxPinned),
                ),
                if (pinnedTools.isEmpty)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 8),
                    child: Text(
                      l10n.toolsOnlyMoreShown,
                      style: theme.textTheme.bodyMedium,
                    ),
                  )
                else
                  ReorderableListView(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    buildDefaultDragHandles: false,
                    onReorderItem: controller.reorder,
                    children: [
                      for (var i = 0; i < pinnedTools.length; i++)
                        SheetTile(
                          key: ValueKey('pinned-${pinnedTools[i].id.name}'),
                          icon: pinnedTools[i].icon,
                          title: pinnedTools[i].localizedLabel(l10n),
                          // Only the buttons act, so a slip on the row does
                          // not remove anything.
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip: l10n.toolsRemoveTooltip(
                                  pinnedTools[i].localizedLabel(l10n),
                                ),
                                icon: const Icon(Icons.remove_circle_outline),
                                onPressed: () => remove(pinnedTools[i]),
                              ),
                              ExcludeSemantics(
                                child: ReorderableDragStartListener(
                                  index: i,
                                  child: const SizedBox(
                                    width: 48,
                                    height: 48,
                                    child: Icon(Icons.drag_handle),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                SectionHeader(l10n.toolsAddToQuickTools),
                if (full)
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 8, 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        l10n.toolsQuickToolsFullNote,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                for (final section in ToolSection.values)
                  ..._section(context, l10n, section, pins, full, add),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context,
    AppLocalizations l10n,
    ToolSection section,
    List<ToolId> pins,
    bool full,
    void Function(AppTool) add,
  ) {
    final tools = [
      for (final t in AppTools.inSection(section))
        if (!pins.contains(t.id)) t,
    ];
    if (tools.isEmpty) return const [];
    final theme = Theme.of(context);
    return [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 12, 8, 4),
        child: Semantics(
          header: true,
          child: Text(
            section.localizedLabel(l10n),
            style: theme.textTheme.labelLarge?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
      for (final tool in tools)
        SheetTile(
          key: ValueKey('add-${tool.id.name}'),
          icon: tool.icon,
          title: tool.localizedLabel(l10n),
          onTap: () => add(tool),
          trailing: IconButton(
            tooltip: l10n.toolsAddTooltip(tool.localizedLabel(l10n)),
            icon: Icon(
              Icons.add_circle_outline,
              color: full ? theme.colorScheme.outline : null,
            ),
            onPressed: () => add(tool),
          ),
        ),
    ];
  }
}
