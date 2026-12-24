import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:snappaper/features/widgets/data/widget_bridge.dart';

void main() {
  // The Swift widgets derive their App Group from the extension's bundle id and read
  // the snapshot under the kind names below. A drift on either side shows empty
  // widgets with no error, so this checks the Xcode project against the Dart side.
  const appId = 'com.snappaper.app';
  const extensionId = '$appId.SnappaperWidgets';

  final project = File('ios/Runner.xcodeproj/project.pbxproj')
      .readAsStringSync();

  test('the extension bundle id is the app id plus the extension name', () {
    final ids = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
        .allMatches(project)
        .map((m) => m.group(1)!)
        .toSet();
    expect(ids, containsAll([appId, extensionId]));
  });

  test('the App Group is the same in Dart, Runner and the extension', () {
    const group = 'group.$appId';
    expect(HomeWidgetBridge.appGroupId, group);
    for (final path in [
      'ios/Runner/Runner.entitlements',
      'ios/SnappaperWidgets/SnappaperWidgets.entitlements',
    ]) {
      expect(
        File(path).readAsStringSync(),
        contains('<string>$group</string>'),
        reason: path,
      );
    }
  });

  test('Dart updates the widget kinds the Swift widgets declare', () {
    final dart = File('lib/features/widgets/data/widget_bridge.dart')
        .readAsStringSync();
    final dartKinds = RegExp(r"HomeWidgetKind\.\w+:\s*'(\w+)'")
        .allMatches(RegExp(r'_ios = \{([^}]*)\}').firstMatch(dart)!.group(1)!)
        .map((m) => m.group(1)!)
        .toSet();

    final swiftKinds = <String>{};
    for (final f in Directory('ios/SnappaperWidgets').listSync()) {
      if (f is File && f.path.endsWith('.swift')) {
        swiftKinds.addAll(
          RegExp(r'let kind = "(\w+)"')
              .allMatches(f.readAsStringSync())
              .map((m) => m.group(1)!),
        );
      }
    }
    expect(dartKinds, swiftKinds);
    expect(dartKinds.length, HomeWidgetKind.values.length);
  });

  test('the iOS flag matches whether the extension is in the project', () {
    expect(
      kIosWidgetExtensionBuilt,
      project.contains('SnappaperWidgets.appex in Embed Foundation Extensions'),
    );
  });
}
