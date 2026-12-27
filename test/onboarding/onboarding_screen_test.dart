import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/consent/consent_gate.dart';
import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/onboarding/onboarding_screen.dart';
import 'package:snappaper/features/onboarding/sample_preview.dart';

const _accepted =
    '{"version":$kTermsVersion,"at":"2026-12-08T09:30:00.000Z",'
    '"age":true,"onboarded":false}';

Future<SharedPreferences> _prefs(Map<String, Object> initial) async {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

void _phone(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _pumpGate(
  WidgetTester tester,
  SharedPreferences prefs, {
  double textScale = 1,
}) async {
  _phone(tester);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      child: MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        theme: AppTheme.light(),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: const ConsentGate(child: Text('HOME')),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Next, Next, Get started finishes the intro and shows the app', (
    tester,
  ) async {
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs);

    expect(find.text('SAMPLE'), findsOneWidget);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Your scans stay with you'), findsOneWidget);

    await tester.tap(find.text('Get started'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
    expect(
      prefs.getString(ConsentNotifier.recordKey),
      contains('"onboarded":true'),
    );
  });

  testWidgets('Skip finishes the intro, consent is already on file', (
    tester,
  ) async {
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('system Back steps back one slide and never opens the app', (
    tester,
  ) async {
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs);
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text('Clean it up, then share'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Scan a page in seconds'), findsOneWidget);
    expect(find.text('HOME'), findsNothing);
  });

  testWidgets('replay: Done returns to the caller and writes nothing', (
    tester,
  ) async {
    final prefs = await _prefs({
      ConsentNotifier.recordKey: _accepted.replaceAll('false', 'true'),
    });
    final before = prefs.getString(ConsentNotifier.recordKey);
    _phone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const OnboardingScreen(replay: true),
                  ),
                ),
                child: const Text('SETTINGS'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.textContaining('You accepted the Terms'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
    expect(prefs.getString(ConsentNotifier.recordKey), before);
  });

  testWidgets('replay: system Back on the first slide returns to the caller', (
    tester,
  ) async {
    final prefs = await _prefs({
      ConsentNotifier.recordKey: _accepted.replaceAll('false', 'true'),
    });
    _phone(tester);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          theme: AppTheme.light(),
          home: Builder(
            builder: (context) => TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const OnboardingScreen(replay: true),
                ),
              ),
              child: const Text('SETTINGS'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('SETTINGS'));
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('SETTINGS'), findsOneWidget);
  });

  for (final scale in [1.0, 2.0, 3.0]) {
    testWidgets('no overflow on any slide at ${scale}x text, 360dp', (
      tester,
    ) async {
      final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
      await _pumpGate(tester, prefs, textScale: scale);
      for (var i = 0; i < 3; i++) {
        expect(tester.takeException(), isNull, reason: 'slide $i');
        if (i < 2) {
          await tester.tap(find.text('Next'));
          await tester.pumpAndSettle();
        }
      }
    });
  }

  testWidgets('no overflow on a short landscape screen', (tester) async {
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs, textScale: 1.5);
    tester.view.physicalSize = const Size(640, 360);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('slide content is centred, not stuck to the top', (tester) async {
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs);
    final title = tester.getCenter(find.text('Scan a page in seconds'));
    expect(title.dx, closeTo(180, 1)); // horizontally centred on 360dp
    expect(title.dy, greaterThan(250)); // well below the top
  });

  test('sample paper draws only the rows that fit', () {
    expect(SamplePaper.rowsThatFit(4, 56), 3);
    expect(SamplePaper.rowsThatFit(7, 10), 0);
    expect(SamplePaper.rowsThatFit(7, 1000), 7);
  });

  testWidgets('the sample announces one label and is not interactive', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs);

    expect(
      find.bySemanticsLabel('Sample: a page outlined by the scanner'),
      findsOneWidget,
    );
    // The SAMPLE tag is inside the hidden part: it is not announced on its own.
    expect(find.bySemanticsLabel('SAMPLE'), findsNothing);
    expect(
      find.descendant(
        of: find.byType(ExcludeFocus),
        matching: find.byType(IgnorePointer),
      ),
      findsWidgets,
    );
    handle.dispose();
  });

  testWidgets('every control is at least 48dp tall', (tester) async {
    final prefs = await _prefs({ConsentNotifier.recordKey: _accepted});
    await _pumpGate(tester, prefs);
    for (final label in ['Skip', 'Next']) {
      final size = tester.getSize(
        find.ancestor(
          of: find.text(label),
          matching: find.byWidgetPredicate(
            (w) => w is TextButton || w is FilledButton,
          ),
        ),
      );
      expect(size.height, greaterThanOrEqualTo(48), reason: label);
    }
  });
}
