import 'package:flutter/gestures.dart' show TapGestureRecognizer;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/consent/consent_gate.dart';
import 'package:snappaper/features/consent/consent_provider.dart';

Future<SharedPreferences> _pump(
  WidgetTester tester,
  Map<String, Object> initial, {
  double textScale = 1,
}) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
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
  return prefs;
}

FilledButton _continue(WidgetTester tester) =>
    tester.widget<FilledButton>(find.byType(FilledButton));

void main() {
  testWidgets('continue stays disabled until both boxes are ticked', (
    tester,
  ) async {
    await _pump(tester, {});
    expect(find.text('HOME'), findsNothing);
    expect(_continue(tester).onPressed, isNull);

    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();
    expect(_continue(tester).onPressed, isNull, reason: 'age box still open');

    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    expect(_continue(tester).onPressed, isNotNull);
  });

  testWidgets('the boxes start unticked', (tester) async {
    await _pump(tester, {});
    for (final box in tester.widgetList<Checkbox>(find.byType(Checkbox))) {
      expect(box.value, isFalse);
    }
  });

  testWidgets('a link opens the document and the box keeps its state', (
    tester,
  ) async {
    await _pump(tester, {});
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pump();

    final sentence = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('I agree to the'),
    );
    TapGestureRecognizer? terms;
    tester.widget<RichText>(sentence).text.visitChildren((span) {
      if (span is TextSpan &&
          span.text == 'Terms of Service' &&
          span.recognizer is TapGestureRecognizer) {
        terms = span.recognizer as TapGestureRecognizer;
      }
      return true;
    });
    expect(terms, isNotNull);
    terms!.onTap!();
    await tester.pumpAndSettle();
    expect(find.text('Terms of Service for Snappaper'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
  });

  testWidgets('tapping the label text toggles the box', (tester) async {
    await _pump(tester, {});
    final sentence = find.byWidgetPredicate(
      (w) => w is RichText && w.text.toPlainText().contains('I agree to the'),
    );
    // The start of the sentence is plain text, not a link.
    await tester.tapAt(tester.getTopLeft(sentence) + const Offset(8, 8));
    await tester.pump();
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
  });

  testWidgets('accepting shows the intro, not the app', (tester) async {
    final prefs = await _pump(tester, {});
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.ensureVisible(find.byType(Checkbox).last);
    await tester.tap(find.byType(Checkbox).last);
    await tester.pump();
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(find.text('HOME'), findsNothing);
    expect(find.text('Scan a page in seconds'), findsOneWidget);
    expect(prefs.getString(ConsentNotifier.recordKey), isNotNull);
  });

  testWidgets('the re-consent screen is short and has no second age box', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          theme: AppTheme.light(),
          home: const ConsentScreen(reconsent: true, showAgeCheck: false),
        ),
      ),
    );
    expect(find.text('We updated our terms'), findsOneWidget);
    expect(find.byType(Checkbox), findsOneWidget);
  });

  testWidgets('a current, finished record goes straight to the app', (
    tester,
  ) async {
    await _pump(tester, {
      ConsentNotifier.recordKey:
          '{"version":$kTermsVersion,"at":null,"age":true,"onboarded":true}',
    });
    expect(find.text('HOME'), findsOneWidget);
  });

  testWidgets('consent screen fits 360dp wide at 2x text', (tester) async {
    await _pump(tester, {}, textScale: 2);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ConsentScreen discloses ML Kit diagnostics on iOS only', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light().copyWith(platform: TargetPlatform.iOS),
          locale: const Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          home: const ConsentScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ML Kit'), findsOneWidget);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: MaterialApp(
          theme: AppTheme.light().copyWith(platform: TargetPlatform.android),
          locale: const Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          home: const ConsentScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('ML Kit'), findsNothing);
    expect(
      find.text('No accounts, ads, analytics or tracking.'),
      findsOneWidget,
    );
  });
}
