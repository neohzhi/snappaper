import 'package:material_ui/material_ui.dart';

class RenameDialog extends StatefulWidget {
  const RenameDialog({super.key, required this.initial});

  final String initial;

  @override
  State<RenameDialog> createState() => _RenameDialogState();
}

/// Owns its [TextEditingController], so the controller is disposed only after
/// the dialog's closing animation has finished (disposing it right after
/// `showDialog` returns crashes while the field is still on screen).
class _RenameDialogState extends State<RenameDialog> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initial,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rename document'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          border: OutlineInputBorder(),
          labelText: 'Document name',
        ),
        onSubmitted: (v) => Navigator.pop(context, v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
