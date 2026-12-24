import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';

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
    return Theme(
      data: AppTheme.dark(),
      child: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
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
                    child: const Text('Open Settings'),
                  ),
                  TextButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                ] else
                  FilledButton(
                    onPressed: onRetry,
                    child: const Text('Try again'),
                  ),
                if (allowGallery)
                  TextButton(
                    onPressed: onGallery,
                    child: const Text('Import from gallery'),
                  ),
                TextButton(onPressed: onClose, child: const Text('Close')),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
