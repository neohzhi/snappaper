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

  test(
    'placed widgets are matched on the short class name Android reports',
    () {
      const qualified = 'com.snappaper.app.widget.RecentWidget';
      bool match(String? reported) =>
          HomeWidgetBridge.sameProviderClass(reported, qualified);

      expect(match('.widget.RecentWidget'), isTrue);
      expect(match(qualified), isTrue);
      expect(match('RecentWidget'), isTrue);
      expect(match('.widget.LibraryWidget'), isFalse);
      expect(match('.widget.MyRecentWidget'), isFalse);
      expect(match(''), isFalse);
      expect(match(null), isFalse);
    },
  );

  group('recentWidgetPlaced', () {
    setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.android);

    test(
      'follows the launcher and keeps the last answer when it cannot say',
      () async {
        final bridge = _ScriptedBridge([
          {HomeWidgetKind.recent},
          null,
          <HomeWidgetKind>{},
          null,
        ]);
        expect(await bridge.recentWidgetPlaced(), isTrue);
        expect(await bridge.recentWidgetPlaced(), isTrue);
        expect(await bridge.recentWidgetPlaced(), isFalse);
        expect(await bridge.recentWidgetPlaced(), isFalse);
      },
    );

    test('is false before the launcher has answered', () async {
      expect(await _ScriptedBridge([null]).recentWidgetPlaced(), isFalse);
    });
  });
}

class _ScriptedBridge extends HomeWidgetBridge {
  _ScriptedBridge(this._answers);
  final List<Set<HomeWidgetKind>?> _answers;

  @override
  Future<Set<HomeWidgetKind>?> placedKinds() async => _answers.removeAt(0);
}
