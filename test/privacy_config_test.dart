import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Guards that keep the promises in the Privacy Policy true.
void main() {
  test('release Android builds strip the INTERNET permission', () {
    final release = File('android/app/src/release/AndroidManifest.xml')
        .readAsStringSync();
    expect(release, contains('android.permission.INTERNET'));
    expect(release, contains('tools:node="remove"'));
    // The main manifest must not add it back.
    expect(
      File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync()
          .contains('android.permission.INTERNET'),
      isFalse,
    );
  });

  test('Android backups stay disabled', () {
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:allowBackup="false"'),
    );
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
    expect(manifest.readAsStringSync(), contains('1C8F.1'));
    final widgetManifest = File('ios/SnappaperWidgets/PrivacyInfo.xcprivacy');
    expect(widgetManifest.existsSync(), isTrue);
    expect(widgetManifest.readAsStringSync(), contains('1C8F.1'));
    expect(
      File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync(),
      contains(
        '5C0DE2A02F1A4B7C00A1B2C4 /* PrivacyInfo.xcprivacy in Resources */',
      ),
    );
  });

  test('the support email button can see a mail app', () {
    expect(
      File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      contains('android:scheme="mailto"'),
    );
    expect(
      File('ios/Runner/Info.plist').readAsStringSync(),
      contains('<string>mailto</string>'),
    );
  });
}
