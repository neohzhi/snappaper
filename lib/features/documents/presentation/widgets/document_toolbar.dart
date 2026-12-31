import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/documents/presentation/widgets/tool_button.dart';
import 'package:snappaper/l10n/app_localizations.dart';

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
    required this.onOpenPdf,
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
  final VoidCallback onOpenPdf;
  final VoidCallback onSign;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final buttons = <Widget>[
      ToolButton(
        icon: Icons.add_a_photo_outlined,
        label: l10n.docToolbarAdd,
        onTap: enabled ? onAdd : null,
      ),
      ToolButton(
        icon: Icons.edit_outlined,
        label: l10n.commonEdit,
        dot: edited,
        onTap: enabled && hasPages ? onEdit : null,
      ),
      ToolButton(
        icon: Icons.adaptive.share,
        label: l10n.commonShare,
        highlight: true,
        onTap: enabled ? onShare : null,
      ),
      ToolButton(
        icon: Icons.picture_as_pdf_outlined,
        label: l10n.docOpenPdf,
        onTap: enabled && hasPages ? onOpenPdf : null,
      ),
      ToolButton(
        icon: Icons.draw_outlined,
        label: l10n.toolSign,
        dot: signed,
        onTap: enabled && hasPages ? onSign : null,
      ),
    ];
    final scale = MediaQuery.textScalerOf(context).scale(1).clamp(1.0, 2.0);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 10, 8, 6),
        child: LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth.isInfinite ||
                box.maxWidth / buttons.length >= 68 * scale) {
              return Row(children: buttons);
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final b in buttons)
                    SizedBox(
                      width: 84 * scale,
                      child: Row(children: [b]),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
