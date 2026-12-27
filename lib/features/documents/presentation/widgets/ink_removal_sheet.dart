import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// How to take writing off a page.
enum InkRemoval { brush, coloured, dark }

/// Null when dismissed.
Future<InkRemoval?> showInkRemovalSheet(BuildContext context) {
  return showModalBottomSheet<InkRemoval>(
    context: context,
    showDragHandle: true,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.brush_rounded),
              title: Text(l10n.inkSheetBrushTitle),
              subtitle: Text(l10n.inkSheetBrushDesc),
              onTap: () => Navigator.pop(ctx, InkRemoval.brush),
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(l10n.inkSheetColorTitle),
              subtitle: Text(l10n.inkSheetColorDesc),
              onTap: () => Navigator.pop(ctx, InkRemoval.coloured),
            ),
            ListTile(
              leading: const Icon(Icons.edit_off_outlined),
              title: Text(l10n.inkSheetDarkTitle),
              subtitle: Text(l10n.inkSheetDarkDesc),
              onTap: () => Navigator.pop(ctx, InkRemoval.dark),
            ),
          ],
        ),
      );
    },
  );
}
