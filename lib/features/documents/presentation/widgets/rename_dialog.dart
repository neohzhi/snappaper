import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoDialogAction, CupertinoTextField, OverlayVisibilityMode;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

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
    final l10n = AppLocalizations.of(context);
    final platform = Theme.of(context).platform;
    final isCupertino =
        platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
    return AlertDialog.adaptive(
      title: Text(l10n.docRenameTitle),
      content: isCupertino
          ? Padding(
              padding: const EdgeInsets.only(top: 12),
              child: CupertinoTextField(
                controller: _controller,
                autofocus: true,
                textCapitalization: TextCapitalization.sentences,
                placeholder: l10n.docRenameFieldLabel,
                clearButtonMode: OverlayVisibilityMode.editing,
                onSubmitted: (v) => Navigator.pop(context, v.trim()),
              ),
            )
          : TextField(
              controller: _controller,
              autofocus: true,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                border: const OutlineInputBorder(),
                labelText: l10n.docRenameFieldLabel,
              ),
              onSubmitted: (v) => Navigator.pop(context, v.trim()),
            ),
      actions: isCupertino
          ? [
              CupertinoDialogAction(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.commonCancel),
              ),
              CupertinoDialogAction(
                isDefaultAction: true,
                onPressed: () =>
                    Navigator.pop(context, _controller.text.trim()),
                child: Text(l10n.commonSave),
              ),
            ]
          : [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(l10n.commonCancel),
              ),
              FilledButton(
                onPressed: () =>
                    Navigator.pop(context, _controller.text.trim()),
                child: Text(l10n.commonSave),
              ),
            ],
    );
  }
}
