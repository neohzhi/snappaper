import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards that keep the privacy promises in the legal texts true.
void main() {
  test('legal documents exist and are registered as assets', () {
    for (final f in [
      'assets/legal/privacy_policy.md',
      'assets/legal/terms_of_service.md',
    ]) {
      final file = File(f);
      expect(file.existsSync(), isTrue, reason: f);
      expect(file.readAsStringSync(), contains('Snappaper'));
    }
    expect(File('pubspec.yaml').readAsStringSync(), contains('assets/legal/'));
  });

  test('release Android builds strip the INTERNET permission', () {
    final manifest = File('android/app/src/release/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android.permission.INTERNET'));
    expect(manifest, contains('tools:node="remove"'));
    // The main manifest must not add it back.
    expect(
      File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync()
          .contains('android.permission.INTERNET'),
      isFalse,
    );
  });

  test('Android backups stay disabled', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
  });

  test('iOS excludes app data from backup and ships a privacy manifest', () {
    expect(
      File('ios/Runner/AppDelegate.swift').readAsStringSync(),
      contains('isExcludedFromBackup = true'),
    );
    final manifest = File('ios/Runner/PrivacyInfo.xcprivacy');
    expect(manifest.existsSync(), isTrue);
    expect(manifest.readAsStringSync(), contains('NSPrivacyTracking'));
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains('PrivacyInfo.xcprivacy in Resources'),
    );
  });
}
