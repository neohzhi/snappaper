import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/widgets/app_menu.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/features/scan/presentation/widgets/shutter_button.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The guidance line; dark green once a page is locked on.
class CameraStatusChip extends StatefulWidget {
  const CameraStatusChip({super.key, required this.text, required this.found});

  final String text;
  final bool found;

  /// High-contrast dark green (>= 7.8:1 against white text).
  static const Color lockedColor = Color(0xFF1B5E20);

  @override
  State<CameraStatusChip> createState() => _CameraStatusChipState();
}

class _CameraStatusChipState extends State<CameraStatusChip> {
  static const Duration _throttle = Duration(milliseconds: 1200);

  late String _announcedText = widget.text;
  DateTime _lastAnnounce = DateTime.now();
  Timer? _announceTimer;

  @override
  void didUpdateWidget(CameraStatusChip oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text == widget.text) return;
    _announceTimer?.cancel();
    final elapsed = DateTime.now().difference(_lastAnnounce);
    if (elapsed >= _throttle) {
      _announcedText = widget.text;
      _lastAnnounce = DateTime.now();
    } else {
      final remaining = _throttle - elapsed;
      _announceTimer = Timer(remaining, () {
        if (!mounted || _announcedText == widget.text) return;
        setState(() {
          _announcedText = widget.text;
          _lastAnnounce = DateTime.now();
        });
      });
    }
  }

  @override
  void dispose() {
    _announceTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final instant = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(horizontal: 16),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: _announcedText,
        excludeSemantics: true,
        child: AnimatedContainer(
          duration: instant ? Duration.zero : const Duration(milliseconds: 200),
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: 14,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: widget.found
                ? CameraStatusChip.lockedColor
                : Colors.black.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            widget.text,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white),
          ),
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
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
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
    final flashLabel = switch (flash) {
      FlashMode.off => l10n.cameraFlashOff,
      FlashMode.auto => l10n.cameraFlashAuto,
      _ => l10n.cameraFlashOn,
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
            tooltip: flashLabel,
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
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                      ),
                      onPressed: finishing ? null : onDone,
                      icon: const Icon(Icons.check),
                      label: Text(
                        l10n.commonDone,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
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
    return _ShotThumbButton(
      last: shots.last,
      count: shots.length,
      onTap: onReview,
    );
  }
}

class _ShotThumbButton extends StatefulWidget {
  const _ShotThumbButton({
    required this.last,
    required this.count,
    required this.onTap,
  });

  final Shot last;
  final int count;
  final VoidCallback onTap;

  @override
  State<_ShotThumbButton> createState() => _ShotThumbButtonState();
}

class _ShotThumbButtonState extends State<_ShotThumbButton> {
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final theme = Theme.of(context);
    final radius = BorderRadius.circular(10);
    return Semantics(
      button: true,
      label: l10n.cameraReviewPagesSemantics(widget.count),
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          AnimatedScale(
            scale: _pressed ? 0.94 : 1.0,
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 100),
            child: Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: _focused ? scheme.primary : Colors.white,
                  width: _focused ? 3 : 2,
                ),
                color: Colors.black,
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(
                    File(widget.last.preview),
                    fit: BoxFit.cover,
                    cacheWidth: 160,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.image, color: Colors.white54),
                  ),
                  if (widget.last.processing)
                    const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2.5),
                      ),
                    ),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: radius,
                      onTap: widget.onTap,
                      onFocusChange: (v) {
                        if (_focused != v) setState(() => _focused = v);
                      },
                      onHighlightChanged: (v) {
                        if (_pressed != v) setState(() => _pressed = v);
                      },
                      splashColor: Colors.white24,
                      highlightColor: Colors.white12,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            right: -6,
            top: -6,
            child: IgnorePointer(
              child: Container(
                constraints: const BoxConstraints(minWidth: 22, minHeight: 22),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                alignment: Alignment.center,
                decoration: ShapeDecoration(
                  color: scheme.primary,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  '${widget.count}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: scheme.onPrimary,
                    fontWeight: FontWeight.w700,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ),
          ),
        ],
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
