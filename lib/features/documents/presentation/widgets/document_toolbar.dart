import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/documents/presentation/widgets/tool_button.dart';

/// Document view: the everyday actions. Everything that changes a page lives
/// under Edit.
class DocumentToolbar extends StatelessWidget {
  const DocumentToolbar({
    super.key,
    required this.enabled,
    required this.hasPages,
    required this.edited,
    required this.signed,
    required this.onAdd,
    required this.onEdit,
    required this.onShare,
    required this.onWord,
    required this.onSign,
  });

  /// False while the screen or the document is busy.
  final bool enabled;
  final bool hasPages;
  final bool edited;
  final bool signed;
  final VoidCallback onAdd;
  final VoidCallback onEdit;
  final VoidCallback onShare;
  final VoidCallback onWord;
  final VoidCallback onSign;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 6),
        child: Row(
          children: [
            ToolButton(
              icon: Icons.add_a_photo_outlined,
              label: 'Add',
              onTap: enabled ? onAdd : null,
            ),
            ToolButton(
              icon: Icons.edit_outlined,
              label: 'Edit',
              dot: edited,
              onTap: enabled && hasPages ? onEdit : null,
            ),
            ToolButton(
              icon: Icons.ios_share,
              label: 'Share',
              highlight: true,
              onTap: enabled ? onShare : null,
            ),
            ToolButton(
              icon: Icons.description_outlined,
              label: 'To Word',
              onTap: enabled ? onWord : null,
            ),
            ToolButton(
              icon: Icons.draw_outlined,
              label: 'Sign',
              dot: signed,
              onTap: enabled && hasPages ? onSign : null,
            ),
          ],
        ),
      ),
    );
  }
}
