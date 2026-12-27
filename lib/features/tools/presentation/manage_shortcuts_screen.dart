import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/core/widgets/section_header.dart';
import 'package:snappaper/core/widgets/sheet_tile.dart';
import 'package:snappaper/features/tools/application/tool_pins_controller.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/tools_grid.dart';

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
    final pins = ref.watch(toolPinsProvider);
    final controller = ref.read(toolPinsProvider.notifier);
    final full = pins.length >= AppTools.maxPinned;
    final isDefault = controller.isDefault;
    final theme = Theme.of(context);

    void add(AppTool tool) {
      if (controller.add(tool.id)) {
        AppSnack.show(
          context,
          '${tool.label} added to Quick tools',
          duration: const Duration(seconds: 2),
        );
      } else {
        AppSnack.show(
          context,
          'Quick tools is full. Remove one first.',
          duration: const Duration(seconds: 3),
        );
      }
    }

    void remove(AppTool tool) {
      controller.remove(tool.id);
      AppSnack.show(
        context,
        '${tool.label} removed from Quick tools',
        duration: const Duration(seconds: 2),
      );
    }

    final pinnedTools = AppTools.toolsFor(pins);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick tools'),
        actions: [
          TextButton(
            onPressed: isDefault ? null : controller.reset,
            child: const Text('Reset'),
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
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              children: [
                const SectionHeader('Preview'),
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
                  'In Quick tools (${pins.length} of ${AppTools.maxPinned})',
                ),
                if (pinnedTools.isEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: Text(
                      'Only More tools is shown.',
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
                          title: pinnedTools[i].label,
                          // Only the buttons act, so a slip on the row does
                          // not remove anything.
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                tooltip:
                                    'Remove ${pinnedTools[i].label} from Quick tools',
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
                const SectionHeader('Add to Quick tools'),
                if (full)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        'Quick tools is full. Remove one to add another.',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ),
                  ),
                for (final section in ToolSection.values)
                  ..._section(context, section, pins, full, add),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _section(
    BuildContext context,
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
        padding: const EdgeInsets.fromLTRB(8, 12, 8, 4),
        child: Semantics(
          header: true,
          child: Text(
            section.label,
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
          title: tool.label,
          onTap: () => add(tool),
          trailing: IconButton(
            tooltip: 'Add ${tool.label} to Quick tools',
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
