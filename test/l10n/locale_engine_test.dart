import 'dart:io';
import 'dart:ui' show Locale;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/features/legal/localized_legal_content.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:xml/xml.dart';

const Locale _zhHans = Locale.fromSubtags(
  languageCode: 'zh',
  scriptCode: 'Hans',
);
const Locale _zhHant = Locale.fromSubtags(
  languageCode: 'zh',
  scriptCode: 'Hant',
);

Future<ProviderContainer> _makeContainer([
  Map<String, Object> initial = const {},
]) async {
  SharedPreferences.setMockInitialValues(initial);
  final prefs = await SharedPreferences.getInstance();
  final container = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  group('resolveAppLocaleList', () {
    test('maps Chinese script and regional tags accurately', () {
      expect(
        resolveAppLocaleList(const [Locale('zh', 'MY')], kSupportedLocales),
        _zhHans,
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'SG')], kSupportedLocales),
        _zhHans,
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'CN')], kSupportedLocales),
        _zhHans,
      );
      expect(
        resolveAppLocaleList(const [
          Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hans',
            countryCode: 'TW',
          ),
        ], kSupportedLocales),
        _zhHans,
      );
      expect(
        resolveAppLocaleList(const [Locale('zh')], kSupportedLocales),
        _zhHans,
      );

      expect(
        resolveAppLocaleList(const [Locale('zh', 'TW')], kSupportedLocales),
        _zhHant,
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'HK')], kSupportedLocales),
        _zhHant,
      );
      expect(
        resolveAppLocaleList(const [Locale('zh', 'MO')], kSupportedLocales),
        _zhHant,
      );
      expect(
        resolveAppLocaleList(const [
          Locale.fromSubtags(
            languageCode: 'zh',
            scriptCode: 'Hant',
            countryCode: 'CN',
          ),
        ], kSupportedLocales),
        _zhHant,
      );
      expect(resolveAppLocaleList(const [_zhHant], kSupportedLocales), _zhHant);
    });

    test(
      'maps supported non-Chinese regional locales and falls back to en',
      () {
        expect(
          resolveAppLocaleList(const [Locale('ms', 'SG')], kSupportedLocales),
          const Locale('ms'),
        );
        expect(
          resolveAppLocaleList(const [Locale('ms', 'MY')], kSupportedLocales),
          const Locale('ms'),
        );
        expect(
          resolveAppLocaleList(const [Locale('en', 'MY')], kSupportedLocales),
          const Locale('en'),
        );
        expect(
          resolveAppLocaleList(const [Locale('en', 'GB')], kSupportedLocales),
          const Locale('en'),
        );
        expect(
          resolveAppLocaleList(const [Locale('en', 'US')], kSupportedLocales),
          const Locale('en'),
        );
        expect(
          resolveAppLocaleList(const [Locale('ta', 'SG')], kSupportedLocales),
          const Locale('ta'),
        );
        expect(
          resolveAppLocaleList(const [Locale('ta', 'MY')], kSupportedLocales),
          const Locale('ta'),
        );
        expect(
          resolveAppLocaleList(const [Locale('ta', 'IN')], kSupportedLocales),
          const Locale('ta'),
        );
        expect(
          resolveAppLocaleList(const [Locale('fr', 'FR')], kSupportedLocales),
          const Locale('en'),
        );
        expect(
          resolveAppLocaleList(const [], kSupportedLocales),
          const Locale('en'),
        );
        expect(
          resolveAppLocaleList(null, kSupportedLocales),
          const Locale('en'),
        );
      },
    );

    test('respects OS locale preference order', () {
      expect(
        resolveAppLocaleList(const [
          Locale('fr', 'FR'),
          Locale('zh', 'TW'),
        ], kSupportedLocales),
        _zhHant,
      );
    });
  });

  group('tryParseStoredLocale & readStoredLocale', () {
    test('returns null for corrupt, invalid, or wrong-type values', () {
      for (final raw in <Object?>[
        null,
        '',
        '   ',
        'xx_BAD',
        'ja',
        123,
        true,
        ['en'],
      ]) {
        expect(tryParseStoredLocale(raw), isNull, reason: 'raw=$raw');
      }
    });

    test('parses canonical and legacy tags', () {
      expect(tryParseStoredLocale('en'), const Locale('en'));
      expect(tryParseStoredLocale('ms'), const Locale('ms'));
      expect(tryParseStoredLocale('ta'), const Locale('ta'));
      expect(tryParseStoredLocale('zh'), _zhHans);
      expect(tryParseStoredLocale('zh-Hans'), _zhHans);
      expect(tryParseStoredLocale('zh_Hans'), _zhHans);
      expect(tryParseStoredLocale('zh-Hant'), _zhHant);
      expect(tryParseStoredLocale('zh_Hant'), _zhHant);
    });

    test('readStoredLocale silently falls back on wrong-type prefs', () async {
      SharedPreferences.setMockInitialValues({kAppLocalePrefsKey: 42});
      final prefs = await SharedPreferences.getInstance();
      expect(readStoredLocale(prefs), isNull);
    });
  });

  group('LocaleController', () {
    test(
      'cold-boot reads valid override and falls back on corrupt value',
      () async {
        final validMs = await _makeContainer({kAppLocalePrefsKey: 'ms'});
        expect(validMs.read(localeProvider).overrideLocale, const Locale('ms'));

        final validHant = await _makeContainer({kAppLocalePrefsKey: 'zh-Hant'});
        expect(validHant.read(localeProvider).overrideLocale, _zhHant);

        final corruptStr = await _makeContainer({
          kAppLocalePrefsKey: 'invalid',
        });
        expect(corruptStr.read(localeProvider).overrideLocale, isNull);

        final corruptInt = await _makeContainer({kAppLocalePrefsKey: 999});
        expect(corruptInt.read(localeProvider).overrideLocale, isNull);
      },
    );

    test(
      'setLocale persists explicit override and clears on System Default',
      () async {
        final container = await _makeContainer();
        final prefs = container.read(sharedPreferencesProvider);
        final notifier = container.read(localeProvider.notifier);

        await notifier.setLocale(const Locale('ta'));
        expect(
          container.read(localeProvider).overrideLocale,
          const Locale('ta'),
        );
        expect(prefs.getString(kAppLocalePrefsKey), 'ta');

        await notifier.setLocale(_zhHant);
        expect(container.read(localeProvider).overrideLocale, _zhHant);
        expect(prefs.getString(kAppLocalePrefsKey), 'zh-Hant');

        await notifier.setLocale(null);
        expect(container.read(localeProvider).overrideLocale, isNull);
        expect(prefs.containsKey(kAppLocalePrefsKey), isFalse);
      },
    );

    test('onSystemLocalesChanged tracks OS when no override is set', () async {
      final container = await _makeContainer();
      final notifier = container.read(localeProvider.notifier);

      notifier.onSystemLocalesChanged(const [Locale('ms', 'MY')]);
      expect(
        container.read(localeProvider).resolvedSystemLocale,
        const Locale('ms'),
      );
      expect(container.read(localeProvider).resolvedLocale, const Locale('ms'));

      await notifier.setLocale(const Locale('ta'));
      notifier.onSystemLocalesChanged(const [Locale('zh', 'TW')]);
      expect(container.read(localeProvider).resolvedSystemLocale, _zhHant);
      expect(container.read(localeProvider).resolvedLocale, const Locale('ta'));
    });
  });

  group('lookupSafeAppLocalizations & legal docs', () {
    test(
      'never throws and distinguishes Simplified vs Traditional Chinese',
      () {
        expect(lookupSafeAppLocalizations(null).localeName, 'en');
        expect(
          lookupSafeAppLocalizations(const Locale('fr', 'FR')).localeName,
          'en',
        );

        final zhMy = lookupSafeAppLocalizations(const Locale('zh', 'MY'));
        final zhTw = lookupSafeAppLocalizations(const Locale('zh', 'TW'));
        expect(zhMy.settingsTitle, isNot(zhTw.settingsTitle));
      },
    );

    test(
      'localized legal documents are non-empty for every supported locale',
      () {
        for (final locale in kSupportedLocales) {
          final l10n = lookupSafeAppLocalizations(locale);
          final privacy = localizedPrivacyPolicy(l10n);
          final terms = localizedTermsOfService(l10n);
          expect(privacy.title, isNotEmpty, reason: 'privacy title $locale');
          expect(
            privacy.sections,
            isNotEmpty,
            reason: 'privacy sections $locale',
          );
          expect(
            privacy.sections.every(
              (s) => s.title.isNotEmpty && s.lines.isNotEmpty,
            ),
            isTrue,
            reason: 'privacy section content $locale',
          );
          expect(terms.title, isNotEmpty, reason: 'terms title $locale');
          expect(terms.sections, isNotEmpty, reason: 'terms sections $locale');
          expect(
            terms.sections.every(
              (s) => s.title.isNotEmpty && s.lines.isNotEmpty,
            ),
            isTrue,
            reason: 'terms section content $locale',
          );
        }
      },
    );
  });

  group('native platform locale parity', () {
    test('Info.plist and locales_config.xml match kSupportedLocales', () {
      final expected = kSupportedLocales.map((l) => l.toLanguageTag()).toSet();

      final plistDoc = XmlDocument.parse(
        File('ios/Runner/Info.plist').readAsStringSync(),
      );
      final dict = plistDoc.rootElement.findElements('dict').single;
      final children = dict.childElements.toList();
      final keyIndex = children.indexWhere(
        (e) => e.name.local == 'key' && e.innerText == 'CFBundleLocalizations',
      );
      expect(keyIndex, greaterThanOrEqualTo(0));
      final iosLocales = children[keyIndex + 1]
          .findElements('string')
          .map((e) => e.innerText.trim())
          .toSet();
      expect(iosLocales, expected);

      final androidDoc = XmlDocument.parse(
        File('android/app/src/main/res/xml/locales_config.xml')
            .readAsStringSync(),
      );
      final androidLocales = androidDoc.rootElement
          .findElements('locale')
          .map((e) => e.getAttribute('android:name')?.trim())
          .whereType<String>()
          .toSet();
      expect(androidLocales, expected);

      final manifest = File('android/app/src/main/AndroidManifest.xml')
          .readAsStringSync();
      expect(manifest, contains('android:localeConfig="@xml/locales_config"'));

      final gradle = File('android/app/build.gradle.kts').readAsStringSync();
      expect(gradle, isNot(contains('generateLocaleConfig = true')));
    });
  });

  group('formatDocDate & OcrService.joinPages localization', () {
    test('formatDocDate preserves script subtags when only l10n is passed', () {
      final zhHantL10n = lookupSafeAppLocalizations(_zhHant);
      final tag = safeDateLocale(
        tryParseStoredLocale(zhHantL10n.localeName) ?? const Locale('en'),
      );
      expect(tag, isNot('en'));
      final formatted = formatDocDate(DateTime.now(), l10n: zhHantL10n);
      expect(formatted, startsWith('今天'));
    });

    test(
      'OcrService.joinPages applies localized pageHeader across locales',
      () {
        const pages = [
          OcrPage(text: 'Alpha', paragraphs: ['Alpha'], lines: []),
          OcrPage(text: 'Beta', paragraphs: ['Beta'], lines: []),
        ];
        for (final locale in kSupportedLocales) {
          final l10n = lookupSafeAppLocalizations(locale);
          final joined = OcrService.joinPages(
            pages,
            pageHeader: (n) => l10n.ocrJoinPageHeader(n),
          );
          expect(joined, contains(l10n.ocrJoinPageHeader(1)));
          expect(joined, contains(l10n.ocrJoinPageHeader(2)));
        }
      },
    );

    test('formatLegalDate localizes canonical English date and falls back', () {
      expect(
        formatLegalDate(
          'December 9, 2026',
          l10n: lookupSafeAppLocalizations(const Locale('en')),
        ),
        'December 9, 2026',
      );
      for (final locale in kSupportedLocales) {
        final formatted = formatLegalDate(
          'December 9, 2026',
          l10n: lookupSafeAppLocalizations(locale),
        );
        expect(formatted, isNotEmpty, reason: locale.toLanguageTag());
      }
      expect(
        formatLegalDate(
          'not-a-date',
          l10n: lookupSafeAppLocalizations(const Locale('ms')),
        ),
        'not-a-date',
      );
    });
  });
}
