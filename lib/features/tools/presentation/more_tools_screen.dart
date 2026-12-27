import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/section_header.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/manage_shortcuts_screen.dart';
import 'package:snappaper/features/tools/presentation/tool_icon_tile.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Every tool in the app, grouped by what it is for (Scan, Import, Convert,
/// Edit, Utilities) as rows of round icons. Picking one closes the screen and
/// hands the choice back, so the library screen runs it (it owns the progress
/// overlay and the "busy" state).
class MoreToolsScreen extends StatelessWidget {
  const MoreToolsScreen({super.key});

  static Future<ToolId?> open(BuildContext context) => Navigator.of(context)
      .push<ToolId>(MaterialPageRoute(builder: (_) => const MoreToolsScreen()));

  /// Icons per row: fewer when the text is enlarged or the screen is narrow,
  /// so labels keep their full words.
  static int columnsFor(double width, double textScale) {
    if (textScale > 1.9) return 2;
    if (textScale > 1.3 || width < 340) return 3;
    return 4;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final sections = [
      for (final s in ToolSection.values)
        if (AppTools.inSection(s).isNotEmpty) s,
    ];
    final textScale = MediaQuery.textScalerOf(context).scale(1);
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.toolsMoreTools),
        actions: [
          IconButton(
            tooltip: l10n.toolsEditQuickTools,
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => ManageShortcutsScreen.open(context),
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
                for (final section in sections) ...[
                  SectionHeader(section.localizedLabel(l10n)),
                  LayoutBuilder(
                    builder: (context, c) {
                      final cols = columnsFor(c.maxWidth, textScale);
                      final tileWidth = c.maxWidth / cols;
                      return Wrap(
                        children: [
                          for (final tool in AppTools.inSection(section))
                            SizedBox(
                              width: tileWidth,
                              child: ToolIconTile(
                                key: ValueKey('more-${tool.id.name}'),
                                icon: tool.icon,
                                label: tool.localizedLabel(l10n),
                                onTap: () => Navigator.of(context).pop(tool.id),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
