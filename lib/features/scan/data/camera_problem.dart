import 'package:camera/camera.dart' show CameraException;

/// What the camera screen tells the person when the camera cannot be opened,
/// and whether it can offer a shortcut to the system Settings.
///
/// The camera plugin reports a blocked permission with different codes on each
/// platform and in each state, so they are sorted out here once, in plain Dart,
/// where they can be tested without a device.
class CameraProblem {
  const CameraProblem(this.message, {this.canOpenSettings = false});

  /// Written for the person using the app, never a raw error.
  final String message;

  /// True when the person can fix this themselves in Settings (the permission
  /// was turned off). Retrying alone cannot help once the system has stopped
  /// asking, so the screen offers Settings first.
  final bool canOpenSettings;

  /// The person said no, on Android or iOS. After the first refusal the system
  /// may never show its prompt again, so Settings is the only way back.
  static const String codeDenied = 'CameraAccessDenied';

  /// iOS: refused earlier, so the system will not prompt again.
  static const String codeDeniedWithoutPrompt =
      'CameraAccessDeniedWithoutPrompt';

  /// iOS: blocked by Screen Time, a device-management profile or similar. The
  /// person cannot change it in the app's own Settings page.
  static const String codeRestricted = 'CameraAccessRestricted';

  factory CameraProblem.from(CameraException error) {
    switch (error.code) {
      case codeDenied:
      case codeDeniedWithoutPrompt:
        return const CameraProblem(
          'Camera access is turned off for Snappaper. Allow it in Settings, '
          'then come back to scan.',
          canOpenSettings: true,
        );
      case codeRestricted:
        return const CameraProblem(
          'Camera access is restricted on this device, for example by Screen '
          'Time or a work profile. Ask whoever manages the device to allow it.',
        );
    }
    final detail = error.description;
    return CameraProblem(
      'Could not open the camera: '
      '${detail != null && detail.isNotEmpty ? detail : error.code}',
    );
  }
}
