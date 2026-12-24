import 'package:camera/camera.dart' show CameraException;
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/scan/data/camera_problem.dart';

void main() {
  group('CameraProblem.from', () {
    test('a refused permission offers Settings', () {
      for (final code in [
        CameraProblem.codeDenied,
        CameraProblem.codeDeniedWithoutPrompt,
      ]) {
        final problem = CameraProblem.from(CameraException(code, 'ignored'));
        expect(problem.canOpenSettings, isTrue, reason: code);
        expect(problem.message, contains('Settings'), reason: code);
      }
    });

    test('a restriction set by the device does not offer Settings', () {
      final problem = CameraProblem.from(
        CameraException(CameraProblem.codeRestricted, null),
      );
      expect(problem.canOpenSettings, isFalse);
      expect(problem.message, contains('restricted'));
    });

    test('other failures keep the plugin detail and do not offer Settings', () {
      final problem = CameraProblem.from(
        CameraException('noCamera', 'No camera was found on this device.'),
      );
      expect(problem.canOpenSettings, isFalse);
      expect(
        problem.message,
        'Could not open the camera: No camera was found on this device.',
      );
    });

    test('falls back to the code when there is no description', () {
      expect(
        CameraProblem.from(CameraException('weird', null)).message,
        'Could not open the camera: weird',
      );
      expect(
        CameraProblem.from(CameraException('weird', '')).message,
        'Could not open the camera: weird',
      );
    });
  });
}
