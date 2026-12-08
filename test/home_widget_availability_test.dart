import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  test('Android always has home-screen widgets', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    expect(homeWidgetsAvailable, isTrue);
  });

  test('iOS has them only once the WidgetKit extension is in the project', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    expect(homeWidgetsAvailable, kIosWidgetExtensionBuilt);
  });

  test('platforms without widgets report none', () {
    for (final platform in [
      TargetPlatform.windows,
      TargetPlatform.linux,
      TargetPlatform.macOS,
    ]) {
      debugDefaultTargetPlatformOverride = platform;
      expect(homeWidgetsAvailable, isFalse, reason: '$platform');
    }
  });
}
