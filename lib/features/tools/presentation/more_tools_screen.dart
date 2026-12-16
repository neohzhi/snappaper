import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/section_header.dart';
import 'package:snappaper/core/widgets/sheet_tile.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';

/// Every tool in the app, grouped by what it is for. Picking one closes the
/// screen and hands the choice back, so the library screen runs it (it owns
/// the progress overlay and the "busy" state).
class MoreToolsScreen extends StatelessWidget {
  const MoreToolsScreen({super.key});

  static Future<ToolId?> open(BuildContext context) =>
      Navigator.of(context).push<ToolId>(
        MaterialPageRoute(builder: (_) => const MoreToolsScreen()),
      );

  @override
  Widget build(BuildContext context) {
    final sections = [
      for (final s in ToolSection.values)
        if (AppTools.inSection(s).isNotEmpty) s,
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('More tools')),
      body: SafeArea(
        top: false,
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
              children: [
                for (final section in sections) ...[
                  SectionHeader(section.label),
                  for (final tool in AppTools.inSection(section))
                    SheetTile(
                      key: ValueKey('more-${tool.id.name}'),
                      icon: tool.icon,
                      title: tool.label,
                      onTap: () => Navigator.of(context).pop(tool.id),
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
