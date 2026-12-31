import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/widgets/app_menu.dart';

void main() {
  testWidgets('opens under the button and reports the chosen item', (
    tester,
  ) async {
    final picked = <int>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        theme: ThemeData(
          popupMenuTheme: const PopupMenuThemeData(
            position: PopupMenuPosition.under,
          ),
        ),
        home: Scaffold(
          appBar: AppBar(
            actions: [
              AppMenuButton<int>(
                itemBuilder: (_) => [
                  appMenuItem<int>(
                    value: 1,
                    icon: Icons.add,
                    label: 'First item',
                  ),
                  appMenuItem<int>(
                    value: 2,
                    icon: Icons.edit,
                    label: 'Second item',
                  ),
                ],
                onSelected: picked.add,
              ),
            ],
          ),
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('First item'), findsOneWidget);

    final button = tester.getRect(find.byType(IconButton));
    final menu = tester.getRect(find.byType(Material).last);
    expect(menu.top, greaterThanOrEqualTo(button.bottom - 12));

    await tester.tap(find.text('Second item'));
    await tester.pumpAndSettle();
    expect(picked, [2]);
  });

  testWidgets('does nothing while disabled', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        home: Scaffold(
          appBar: AppBar(
            actions: [
              AppMenuButton<int>(
                enabled: false,
                itemBuilder: (_) => [
                  appMenuItem<int>(value: 1, icon: Icons.add, label: 'Only'),
                ],
                onSelected: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Only'), findsNothing);
  });

  testWidgets('appMenuHeader renders sentence case using labelMedium', (
    tester,
  ) async {
    late TextTheme themeText;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        home: Builder(
          builder: (context) {
            themeText = Theme.of(context).textTheme;
            return Scaffold(
              appBar: AppBar(
                actions: [
                  AppMenuButton<int>(
                    itemBuilder: (_) => [
                      appMenuHeader<int>('Sort by'),
                      appMenuItem<int>(
                        value: 1,
                        icon: Icons.schedule_rounded,
                        label: 'Newest',
                      ),
                    ],
                    onSelected: (_) {},
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Sort by'), findsOneWidget);
    expect(find.text('SORT BY'), findsNothing);
    final header = tester.widget<Text>(find.text('Sort by'));
    expect(header.style?.fontSize, themeText.labelMedium?.fontSize);
  });
}
