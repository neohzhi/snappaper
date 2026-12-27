import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/app_menu.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/features/scan/presentation/widgets/shutter_button.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The guidance line; green once a page is locked on.
class CameraStatusChip extends StatelessWidget {
  const CameraStatusChip({super.key, required this.text, required this.found});

  final String text;
  final bool found;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: 14,
          vertical: 7,
        ),
        decoration: BoxDecoration(
          color: found ? Colors.green.withValues(alpha: 0.85) : Colors.black54,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white),
        ),
      ),
    );
  }
}

/// Close, auto-capture, flash and the camera menu.
class CameraTopBar extends StatelessWidget {
  const CameraTopBar({
    super.key,
    required this.autoOn,
    required this.flash,
    required this.quality,
    required this.allowGallery,
    required this.onClose,
    required this.onToggleAuto,
    required this.onFlash,
    required this.onQuality,
    required this.onGallery,
  });

  final bool autoOn;
  final FlashMode flash;
  final CameraQuality quality;
  final bool allowGallery;
  final VoidCallback onClose;
  final VoidCallback onToggleAuto;
  final VoidCallback onFlash;
  final ValueChanged<CameraQuality> onQuality;
  final VoidCallback onGallery;

  /// "Auto" pill in the top bar: auto-capture on/off.
  Widget _autoSwitch(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final on = autoOn;
    return Semantics(
      button: true,
      toggled: on,
      label: l10n.cameraAutoCapture,
      child: Tooltip(
        message: on ? l10n.cameraAutoOn : l10n.cameraAutoOff,
        child: SizedBox(
          height: 48,
          child: Center(
            child: Material(
              color: on ? scheme.primary : Colors.black54,
              shape: const StadiumBorder(),
              child: InkWell(
                customBorder: const StadiumBorder(),
                onTap: onToggleAuto,
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: 12,
                    vertical: 7,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        on ? Icons.motion_photos_auto : Icons.motion_photos_off,
                        size: 18,
                        color: on ? scheme.onPrimary : Colors.white,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          l10n.commonAuto,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: on ? scheme.onPrimary : Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final flashIcon = switch (flash) {
      FlashMode.off => Icons.flash_off,
      FlashMode.auto => Icons.flash_auto,
      _ => Icons.flashlight_on,
    };
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 4),
      child: Row(
        children: [
          IconButton(
            color: Colors.white,
            icon: const Icon(Icons.close),
            tooltip: l10n.commonClose,
            onPressed: onClose,
          ),
          const Spacer(),
          Flexible(child: _autoSwitch(context)),
          IconButton(
            color: Colors.white,
            icon: Icon(flashIcon),
            tooltip: l10n.cameraFlashTooltip,
            onPressed: onFlash,
          ),
          AppMenuButton<String>(
            dark: true,
            iconColor: Colors.white,
            tooltip: l10n.cameraOptionsTooltip,
            onSelected: (v) {
              switch (v) {
                case 'q_standard':
                  onQuality(CameraQuality.standard);
                case 'q_hd':
                  onQuality(CameraQuality.hd);
                case 'q_max':
                  onQuality(CameraQuality.max);
                case 'gallery':
                  onGallery();
              }
            },
            itemBuilder: (_) => [
              appMenuHeader<String>(l10n.settingsCameraQuality),
              appMenuItem<String>(
                value: 'q_standard',
                icon: Icons.speed_outlined,
                label: l10n.settingsQualityFastName,
                selected: quality == CameraQuality.standard,
              ),
              appMenuItem<String>(
                value: 'q_hd',
                icon: Icons.hd_outlined,
                label: l10n.settingsQualityHdName,
                selected: quality == CameraQuality.hd,
              ),
              appMenuItem<String>(
                value: 'q_max',
                icon: Icons.high_quality_outlined,
                label: l10n.settingsQualityMaxName,
                subtitle: l10n.cameraQualityMaxSubtitle,
                selected: quality == CameraQuality.max,
              ),
              if (allowGallery) ...[
                appMenuDivider,
                appMenuItem<String>(
                  value: 'gallery',
                  icon: Icons.photo_library_outlined,
                  label: l10n.homeEmptyImportGallery,
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Latest shot, shutter and Done.
class CameraBottomBar extends StatelessWidget {
  const CameraBottomBar({
    super.key,
    required this.shots,
    required this.autoProgress,
    required this.capturing,
    required this.finishing,
    required this.onReview,
    required this.onCapture,
    required this.onDone,
  });

  final List<Shot> shots;
  final ValueListenable<double> autoProgress;
  final bool capturing;
  final bool finishing;
  final VoidCallback onReview;
  final VoidCallback onCapture;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 0, 20, 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: _thumb(context),
            ),
          ),
          ShutterButton(
            progress: autoProgress,
            capturing: capturing,
            ringColor: Theme.of(context).colorScheme.primary,
            onTap: capturing ? null : onCapture,
          ),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              child: shots.isEmpty
                  ? const SizedBox(width: 56)
                  : FilledButton.icon(
                      onPressed: finishing ? null : onDone,
                      icon: const Icon(Icons.check),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          l10n.commonDone,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumb(BuildContext context) {
    if (shots.isEmpty) return const SizedBox(width: 56, height: 56);
    final last = shots.last;
    final path = last.preview;
    final count = shots.length;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).cameraReviewPagesSemantics(count),
      excludeSemantics: true,
      child: GestureDetector(
        onTap: onReview,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white, width: 2),
                color: Colors.black,
              ),
              clipBehavior: Clip.antiAlias,
              child: Image.file(
                File(path),
                fit: BoxFit.cover,
                cacheWidth: 160,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.image, color: Colors.white54),
              ),
            ),
            if (last.processing)
              const Positioned.fill(
                child: Center(
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                ),
              ),
            Positioned(
              right: -6,
              top: -6,
              child: CircleAvatar(
                radius: 11,
                backgroundColor: Theme.of(context).colorScheme.primary,
                child: Text(
                  '${shots.length}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).colorScheme.onPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class FinishingOverlay extends StatelessWidget {
  const FinishingOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black54,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const CircularProgressIndicator(),
          const SizedBox(height: 12),
          Text(
            AppLocalizations.of(context).cameraFinishingPages,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
        ],
      ),
    );
  }
}
