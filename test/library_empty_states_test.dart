import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/home/presentation/widgets/library_empty_states.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: kAppLocalizationsDelegates,
  supportedLocales: kSupportedLocales,
  localeListResolutionCallback: resolveAppLocaleList,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('the empty library cannot start a second job', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        LibraryEmptyState(
          busy: true,
          onScan: () => taps++,
          onImport: () => taps++,
        ),
      ),
    );
    await tester.tap(find.text('Start scanning'), warnIfMissed: false);
    await tester.tap(find.text('Import from gallery'), warnIfMissed: false);
    expect(taps, 0);
  });

  testWidgets('a search inside favorites can be widened', (tester) async {
    var widened = false;
    await tester.pumpWidget(
      _app(
        LibraryNoResults(
          query: 'bill',
          favoritesOnly: true,
          onSearchAll: () => widened = true,
          onClearSearch: () {},
        ),
      ),
    );
    await tester.tap(find.text('Search all documents'));
    expect(widened, isTrue);
  });
}
