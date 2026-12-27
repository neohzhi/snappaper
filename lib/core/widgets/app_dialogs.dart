import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The app's "are you sure you want to delete this?" dialog. It takes its
/// shape and surface from the dialog theme and uses the error colours for the
/// icon and the confirm button, so every delete asks the same way.
///
/// Returns true only when the person taps the confirm button.
Future<bool> showConfirmDeleteDialog(
  BuildContext context, {
  required String title,
  required String message,
  Widget? preview,
  String? confirmLabel,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      final scheme = Theme.of(ctx).colorScheme;
      final text = Theme.of(ctx).textTheme;
      return AlertDialog(
        icon: Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.delete_outline_rounded,
            size: 28,
            color: scheme.onErrorContainer,
          ),
        ),
        iconPadding: const EdgeInsets.only(top: 24),
        title: Text(title, textAlign: TextAlign.center),
        titleTextStyle: text.titleLarge?.copyWith(
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (preview != null) ...[preview, const SizedBox(height: 16)],
            Text(
              message,
              textAlign: TextAlign.center,
              style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ],
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsetsDirectional.fromSTEB(24, 8, 24, 24),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(l10n.commonCancel, maxLines: 1),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: scheme.error,
                    foregroundColor: scheme.onError,
                  ),
                  onPressed: () {
                    HapticFeedback.selectionClick();
                    Navigator.pop(ctx, true);
                  },
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(confirmLabel ?? l10n.commonDelete, maxLines: 1),
                  ),
                ),
              ),
            ],
          ),
        ],
      );
    },
  );
  return result == true;
}

/// A small page thumbnail with a title and a subtitle, shown at the top of a
/// [showConfirmDeleteDialog] so it is clear which document is affected.
class DeletePreview extends StatelessWidget {
  const DeletePreview({
    super.key,
    required this.thumbnail,
    required this.title,
    required this.subtitle,
  });

  final Widget thumbnail;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(width: 48, height: 64, child: thumbnail),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
