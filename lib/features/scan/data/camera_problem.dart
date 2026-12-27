import 'package:camera/camera.dart' show CameraException;
import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/l10n/app_localizations.dart';

enum CameraProblemKind { denied, restricted, unknown }

/// What the camera screen tells the person when the camera cannot be opened,
/// and whether it can offer a shortcut to the system Settings.
class CameraProblem {
  const CameraProblem(
    this.message, {
    this.canOpenSettings = false,
    this.kind = CameraProblemKind.unknown,
    this.detail,
  });

  /// English fallback message for non-UI callers/tests.
  final String message;

  /// True when the person can fix this themselves in Settings.
  final bool canOpenSettings;

  /// Typed problem kind for localized UI rendering.
  final CameraProblemKind kind;

  /// Optional plugin detail or error code for [CameraProblemKind.unknown].
  final String? detail;

  /// Localized message for UI rendering.
  String localizedMessage(AppLocalizations l10n) => switch (kind) {
    CameraProblemKind.denied => l10n.cameraProblemDenied(kAppName),
    CameraProblemKind.restricted => l10n.cameraProblemRestricted,
    CameraProblemKind.unknown => l10n.cameraProblemOpenFailed(detail ?? ''),
  };

  /// The person said no, on Android or iOS.
  static const String codeDenied = 'CameraAccessDenied';

  /// iOS: refused earlier, so the system will not prompt again.
  static const String codeDeniedWithoutPrompt =
      'CameraAccessDeniedWithoutPrompt';

  /// iOS: blocked by Screen Time, a device-management profile or similar.
  static const String codeRestricted = 'CameraAccessRestricted';

  factory CameraProblem.from(CameraException error) {
    switch (error.code) {
      case codeDenied:
      case codeDeniedWithoutPrompt:
        return const CameraProblem(
          'Camera access is turned off for Snappaper. Allow it in Settings, '
          'then come back to scan.',
          canOpenSettings: true,
          kind: CameraProblemKind.denied,
        );
      case codeRestricted:
        return const CameraProblem(
          'Camera access is restricted on this device, for example by Screen '
          'Time or a work profile. Ask whoever manages the device to allow it.',
          kind: CameraProblemKind.restricted,
        );
    }
    final detail = error.description;
    final shown = (detail != null && detail.isNotEmpty) ? detail : error.code;
    return CameraProblem(
      'Could not open the camera: $shown',
      kind: CameraProblemKind.unknown,
      detail: shown,
    );
  }
}
