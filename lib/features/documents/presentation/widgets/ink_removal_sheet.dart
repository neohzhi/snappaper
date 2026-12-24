import 'package:material_ui/material_ui.dart';

/// How to take writing off a page.
enum InkRemoval { brush, coloured, dark }

/// Null when dismissed.
Future<InkRemoval?> showInkRemovalSheet(BuildContext context) {
  return showModalBottomSheet<InkRemoval>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.brush_rounded),
            title: const Text('Brush over the writing'),
            subtitle: const Text(
              'Pen or pencil under the brush only; print stays.',
            ),
            onTap: () => Navigator.pop(ctx, InkRemoval.brush),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: const Text('Coloured pen, automatic'),
            subtitle: const Text(
              'Blue, red, green or purple ink on the whole page.',
            ),
            onTap: () => Navigator.pop(ctx, InkRemoval.coloured),
          ),
          ListTile(
            leading: const Icon(Icons.edit_off_outlined),
            title: const Text('All dark ink, automatic'),
            subtitle: const Text(
              'Every dark mark on the page, print included. Notebook pages only.',
            ),
            onTap: () => Navigator.pop(ctx, InkRemoval.dark),
          ),
        ],
      ),
    ),
  );
}
