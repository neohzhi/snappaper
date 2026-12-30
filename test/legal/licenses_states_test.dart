import 'dart:async';

import 'package:flutter/foundation.dart'
    show LicenseEntryCollector, LicenseEntryWithLineBreaks, LicenseRegistry;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/features/legal/licenses_screen.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Replaces every registered licence with [collector] for one test.
void _useLicenses(LicenseEntryCollector collector) {
  LicenseRegistry.reset();
  addTearDown(LicenseRegistry.reset);
  LicenseRegistry.addLicense(collector);
}

Future<void> _pump(WidgetTester tester) => tester.pumpWidget(
  const MaterialApp(
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: LicensesScreen(),
  ),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final l10n = lookupAppLocalizations(const Locale('en'));

  // Runs first: the tests below clear the registry.
  test('the bundled font notice is listed once', () async {
    registerBundledFontLicenses();
    registerBundledFontLicenses();

    final fonts = await LicenseRegistry.licenses
        .where((entry) => entry.packages.contains('Noto Sans'))
        .toList();

    expect(fonts, hasLength(1));
    expect(fonts.single.packages, contains('Noto Sans SC'));
  });

  testWidgets('retry shows a labelled spinner, then the list', (tester) async {
    var loads = 0;
    final gate = Completer<void>();
    _useLicenses(() async* {
      loads++;
      if (loads == 1) throw StateError('unreadable');
      await gate.future;
      yield const LicenseEntryWithLineBreaks(<String>['alpha'], 'alpha text');
    });

    await _pump(tester);
    await tester.pump();
    expect(find.text(l10n.licensesLoadError), findsOneWidget);

    await tester.tap(find.text(l10n.commonTryAgain));
    await tester.pump();
    expect(tester.takeException(), isNull);
    // The old error must not stay up while the new load runs.
    expect(find.text(l10n.licensesLoadError), findsNothing);
    final spinner = tester.widget<CircularProgressIndicator>(
      find.byType(CircularProgressIndicator),
    );
    expect(spinner.semanticsLabel, l10n.commonLoading);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('alpha'), findsOneWidget);
  });

  testWidgets('an empty registry shows the error, not a blank page', (
    tester,
  ) async {
    _useLicenses(() async* {});

    await _pump(tester);
    await tester.pumpAndSettle();

    expect(find.text(l10n.licensesLoadError), findsOneWidget);
    expect(find.text(l10n.commonTryAgain), findsOneWidget);
  });
}
