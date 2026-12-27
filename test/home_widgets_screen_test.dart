import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/settings/presentation/settings_screen.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';

class _Bridge extends HomeWidgetBridge {
  @override
  Future<bool> canPin() async => true;

  @override
  Future<Set<HomeWidgetKind>?> placedKinds() async => <HomeWidgetKind>{};
}

void main() {
  testWidgets('Settings opens the widgets screen from one row', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          homeWidgetBridgeProvider.overrideWithValue(_Bridge()),
        ],
        child: const MaterialApp(
          locale: Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          home: SettingsScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Recent scans'), findsNothing);

    final row = find.text('Home screen widgets');
    await tester.scrollUntilVisible(
      row,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.text('Quick scan'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Recent scans'), findsOneWidget);
  });
}
