import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/package_info_provider.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/consent/consent_gate.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/presentation/home_screen.dart';
import 'package:snappaper/features/id_card/presentation/id_card_screen.dart';
import 'package:snappaper/features/onboarding/onboarding_screen.dart';
import 'package:snappaper/features/settings/presentation/about_screen.dart';
import 'package:snappaper/features/settings/presentation/developer_screen.dart';
import 'package:snappaper/features/settings/presentation/settings_screen.dart';
import 'package:snappaper/features/settings/presentation/widgets/language_picker_sheet.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

class _FakeBridge extends HomeWidgetBridge {
  @override
  Future<bool> canPin() async => true;

  @override
  Future<Set<HomeWidgetKind>?> placedKinds() async => <HomeWidgetKind>{};

  @override
  Future<void> sync(
    WidgetSnapshot snapshot, {
    bool force = false,
    Set<HomeWidgetKind>? placed,
  }) async {}
}

class _FakeDocumentsController extends DocumentsController {
  _FakeDocumentsController(this._docs);
  final List<ScannedDocument> _docs;

  @override
  Future<List<ScannedDocument>> build() async => _docs;
}

final List<ScannedDocument> _sampleDocs = [
  ScannedDocument(
    id: 'doc-1',
    title: 'Quarterly Financial Report 2026',
    createdAt: DateTime(2026, 12, 27, 14, 30),
    imagePaths: const ['/missing/page_1.jpg', '/missing/page_2.jpg'],
    ocrText: 'Revenue increased across all regional divisions.',
    favorite: true,
  ),
  ScannedDocument(
    id: 'doc-2',
    title: 'Receipt',
    createdAt: DateTime(2026, 12, 20, 9, 15),
    imagePaths: const ['/missing/page_3.jpg'],
  ),
];

final RegExp _flagEmojiRegex = RegExp(r'[\u{1F1E6}-\u{1F1FF}]', unicode: true);

Future<ProviderContainer> _pumpLocalized(
  WidgetTester tester,
  Widget child, {
  required Locale locale,
  double textScale = 1.5,
  Size viewport = const Size(360, 640),
  List<ScannedDocument> docs = const [],
  Map<String, Object> prefsInitial = const {},
  ThemeData? theme,
}) async {
  SharedPreferences.setMockInitialValues({
    kAppLocalePrefsKey: locale.toLanguageTag(),
    ...prefsInitial,
  });
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [
      sharedPreferencesProvider.overrideWithValue(prefs),
      homeWidgetBridgeProvider.overrideWithValue(_FakeBridge()),
      widgetSyncProvider.overrideWithValue(null),
      documentsProvider.overrideWith(() => _FakeDocumentsController(docs)),
      packageInfoProvider.overrideWith(
        (ref) async => PackageInfo(
          appName: 'Snappaper',
          packageName: 'com.snappaper.app',
          version: '1.0.0',
          buildNumber: '1',
        ),
      ),
    ],
  );
  addTearDown(container.dispose);

  tester.view.physicalSize = viewport;
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: theme ?? AppTheme.light(),
        locale: locale,
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        builder: (context, home) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: home!,
        ),
        home: child,
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

void main() {
  group('LanguagePickerSheet', () {
    testWidgets(
      'opens from Settings, lists System Default + 5 endonyms, no flags, '
      'exposes Semantics(selected: true), updates locale and closes sheet',
      (tester) async {
        final handle = tester.ensureSemantics();
        try {
          SharedPreferences.setMockInitialValues({});
          final prefs = await SharedPreferences.getInstance();
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(prefs),
              homeWidgetBridgeProvider.overrideWithValue(_FakeBridge()),
              widgetSyncProvider.overrideWithValue(null),
            ],
          );
          addTearDown(container.dispose);

          tester.view.physicalSize = const Size(360, 800);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: Consumer(
                builder: (context, ref, _) {
                  final localeState = ref.watch(localeProvider);
                  return MaterialApp(
                    theme: AppTheme.light(),
                    locale: localeState.overrideLocale,
                    localizationsDelegates: kAppLocalizationsDelegates,
                    supportedLocales: kSupportedLocales,
                    localeListResolutionCallback: resolveAppLocaleList,
                    home: const SettingsScreen(),
                  );
                },
              ),
            ),
          );
          await tester.pumpAndSettle();

          await tester.tap(find.text('Language'));
          await tester.pumpAndSettle();

          expect(find.byType(LanguagePickerSheet), findsOneWidget);
          expect(find.text('System default'), findsOneWidget);
          expect(find.text('English'), findsAtLeastNWidgets(1));
          for (final endonym in const [
            'Bahasa Melayu',
            'தமிழ்',
            '简体中文',
            '繁體中文',
          ]) {
            expect(find.text(endonym), findsOneWidget);
          }

          // No country flag emojis inside the picker.
          for (final textWidget in tester.widgetList<Text>(
            find.descendant(
              of: find.byType(LanguagePickerSheet),
              matching: find.byType(Text),
            ),
          )) {
            final value =
                textWidget.data ?? textWidget.textSpan?.toPlainText() ?? '';
            expect(
              _flagEmojiRegex.hasMatch(value),
              isFalse,
              reason: 'Found flag emoji in "$value"',
            );
          }

          // System Default starts selected.
          final systemNode = tester.getSemantics(find.text('System default'));
          expect(
            systemNode.getSemanticsData().flagsCollection.isSelected,
            Tristate.isTrue,
          );

          // Selecting Bahasa Melayu updates localeProvider and closes sheet.
          await tester.tap(find.text('Bahasa Melayu'));
          await tester.pumpAndSettle();

          expect(find.byType(LanguagePickerSheet), findsNothing);
          expect(
            container.read(localeProvider).overrideLocale,
            const Locale('ms'),
          );
          expect(find.text('Tetapan'), findsOneWidget);
        } finally {
          handle.dispose();
        }
      },
    );
  });

  group('No overflow across all 5 locales at 1.5x text scale', () {
    for (final locale in kSupportedLocales) {
      final tag = locale.toLanguageTag();

      testWidgets('LanguagePickerSheet [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const Scaffold(body: LanguagePickerSheet()),
          locale: locale,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('SettingsScreen [$tag]', (tester) async {
        await _pumpLocalized(tester, const SettingsScreen(), locale: locale);
        expect(tester.takeException(), isNull);
      });

      testWidgets('HomeScreen empty [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const HomeScreen(),
          locale: locale,
          docs: const [],
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      });

      testWidgets('HomeScreen with sample docs [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const HomeScreen(),
          locale: locale,
          docs: _sampleDocs,
        );
        await tester.pump(const Duration(milliseconds: 400));
        expect(tester.takeException(), isNull);
      });

      testWidgets('OnboardingScreen all slides [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const OnboardingScreen(replay: true),
          locale: locale,
        );
        for (var slide = 0; slide < 3; slide++) {
          expect(tester.takeException(), isNull, reason: 'slide $slide [$tag]');
          if (slide < 2) {
            final l10n = lookupSafeAppLocalizations(locale);
            await tester.tap(find.text(l10n.commonNext));
            await tester.pumpAndSettle();
          }
        }
      });

      testWidgets('ConsentScreen [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const ConsentScreen(reconsent: false, showAgeCheck: true),
          locale: locale,
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('AboutScreen [$tag]', (tester) async {
        await _pumpLocalized(tester, const AboutScreen(), locale: locale);
        expect(tester.takeException(), isNull);
      });

      testWidgets('DeveloperScreen [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const DeveloperScreen(),
          locale: locale,
          prefsInitial: const {
            'developer_mode': true,
            'developer_warning_ack': true,
          },
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('IdCardScreen light [$tag]', (tester) async {
        await _pumpLocalized(tester, const IdCardScreen(), locale: locale);
        expect(tester.takeException(), isNull);
      });

      testWidgets('IdCardScreen dark [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const IdCardScreen(),
          locale: locale,
          theme: AppTheme.dark(),
        );
        expect(tester.takeException(), isNull);
      });

      testWidgets('SettingsScreen dark [$tag]', (tester) async {
        await _pumpLocalized(
          tester,
          const SettingsScreen(),
          locale: locale,
          theme: AppTheme.dark(),
        );
        expect(tester.takeException(), isNull);
      });
    }
  });
}
