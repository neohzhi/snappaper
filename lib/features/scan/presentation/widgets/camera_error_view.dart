import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Shown when the camera cannot be opened, with the ways forward.
class CameraErrorView extends StatelessWidget {
  const CameraErrorView({
    super.key,
    required this.message,
    required this.canOpenSettings,
    required this.allowGallery,
    required this.onOpenSettings,
    required this.onRetry,
    required this.onGallery,
    required this.onClose,
  });

  final String message;

  /// True for a turned-off permission the person can fix in Settings.
  final bool canOpenSettings;
  final bool allowGallery;
  final VoidCallback onOpenSettings;
  final VoidCallback onRetry;
  final VoidCallback onGallery;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Theme(
      data: AppTheme.dark(),
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            padding: const EdgeInsetsDirectional.all(24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: math.max(0.0, box.maxHeight - 48),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.no_photography_outlined,
                      color: Colors.white70,
                      size: 48,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      message,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white),
                    ),
                    const SizedBox(height: 20),
                    if (canOpenSettings) ...[
                      FilledButton(
                        onPressed: onOpenSettings,
                        child: Text(l10n.cameraOpenSettings),
                      ),
                      TextButton(
                        onPressed: onRetry,
                        child: Text(l10n.commonTryAgain),
                      ),
                    ] else
                      FilledButton(
                        onPressed: onRetry,
                        child: Text(l10n.commonTryAgain),
                      ),
                    if (allowGallery)
                      TextButton(
                        onPressed: onGallery,
                        child: Text(l10n.homeEmptyImportGallery),
                      ),
                    TextButton(
                      onPressed: onClose,
                      child: Text(l10n.commonClose),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
