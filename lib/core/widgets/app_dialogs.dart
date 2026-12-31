import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoDialogAction;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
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
  final result = await showAdaptiveDialog<bool>(
    context: context,
    builder: (ctx) {
      final l10n = AppLocalizations.of(ctx);
      final theme = Theme.of(ctx);
      final scheme = theme.colorScheme;
      final text = theme.textTheme;
      final isCupertino =
          theme.platform == TargetPlatform.iOS ||
          theme.platform == TargetPlatform.macOS;
      if (isCupertino) {
        return AlertDialog.adaptive(
          title: Text(title),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (preview != null) ...[
                const SizedBox(height: 12),
                Material(type: MaterialType.transparency, child: preview),
                const SizedBox(height: 12),
              ],
              Text(message, textAlign: TextAlign.center),
            ],
          ),
          actions: [
            CupertinoDialogAction(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.commonCancel),
            ),
            CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () {
                HapticFeedback.selectionClick();
                Navigator.pop(ctx, true);
              },
              child: Text(confirmLabel ?? l10n.commonDelete),
            ),
          ],
        );
      }
      final stackActions = MediaQuery.textScalerOf(ctx).scale(1) > 1.35;
      final cancelBtn = OutlinedButton(
        onPressed: () => Navigator.pop(ctx, false),
        child: Text(
          l10n.commonCancel,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      );
      final confirmBtn = FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: scheme.error,
          foregroundColor: scheme.onError,
        ),
        onPressed: () {
          HapticFeedback.selectionClick();
          Navigator.pop(ctx, true);
        },
        child: Text(
          confirmLabel ?? l10n.commonDelete,
          maxLines: 2,
          textAlign: TextAlign.center,
          overflow: TextOverflow.ellipsis,
        ),
      );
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
          if (stackActions)
            SizedBox(
              width: double.infinity,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [confirmBtn, const SizedBox(height: 8), cancelBtn],
              ),
            )
          else
            Row(
              children: [
                Expanded(child: cancelBtn),
                const SizedBox(width: 12),
                Expanded(child: confirmBtn),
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
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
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
