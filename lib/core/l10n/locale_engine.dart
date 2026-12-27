import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/widgets.dart'
    show LocalizationsDelegate, WidgetsBindingObserver;
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// SharedPreferences key storing the user's explicit locale override as a
/// canonical BCP-47 tag (`en`, `ms`, `ta`, `zh-Hans`, `zh-Hant`), or absent
/// when following System Default.
const String kAppLocalePrefsKey = 'app_locale';

/// Canonical supported locales with explicit Chinese script subtags.
const List<Locale> kSupportedLocales = <Locale>[
  Locale('en'),
  Locale('ms'),
  Locale('ta'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
  Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
];

/// Localization delegates compatible with `package:material_ui`.
///
/// `GlobalMaterialLocalizations.delegates` bundles `material_ui`'s Material
/// delegate, `cupertino_ui`'s Cupertino delegate, and `flutter_localizations`'s
/// Widgets delegate without ambiguous imports.
const List<LocalizationsDelegate<dynamic>> kAppLocalizationsDelegates =
    <LocalizationsDelegate<dynamic>>[
      AppLocalizations.delegate,
      ...GlobalMaterialLocalizations.delegates,
    ];

/// Matches a single device [Locale] to one of [kSupportedLocales], or `null`
/// if unsupported.
Locale? tryMatchSupportedLocale(Locale locale) {
  final lang = locale.languageCode.toLowerCase();
  final script = locale.scriptCode?.toLowerCase();
  final country = locale.countryCode?.toUpperCase();

  if (lang == 'zh') {
    const traditionalRegions = {'TW', 'HK', 'MO'};
    final isTraditional =
        script == 'hant' ||
        (script == null && traditionalRegions.contains(country));
    return isTraditional
        ? const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
        : const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
  }

  for (final supported in kSupportedLocales) {
    if (supported.languageCode == lang) return supported;
  }
  return null;
}

/// Script-aware `MaterialApp.localeListResolutionCallback`.
///
/// Examples:
/// - `zh_MY`, `zh_SG`, `zh_CN`, `zh_Hans_TW` -> `zh_Hans`
/// - `zh_TW`, `zh_HK`, `zh_MO`, `zh_Hant_CN` -> `zh_Hant`
/// - `ms_SG`, `ms_MY` -> `ms`
/// - `en_MY`, `en_GB`, `en_US` -> `en`
/// - `ta_SG`, `ta_MY`, `ta_IN` -> `ta`
/// - `fr_FR`, `[]`, `null` -> `en`
Locale resolveAppLocaleList(
  List<Locale>? locales,
  Iterable<Locale> supportedLocales,
) {
  if (locales != null) {
    for (final locale in locales) {
      final matched = tryMatchSupportedLocale(locale);
      if (matched != null) return matched;
    }
  }
  return const Locale('en');
}

/// Parses persisted storage into a canonical supported [Locale], or `null`
/// (System Default) for missing, wrong-type, legacy, or corrupt values.
Locale? tryParseStoredLocale(Object? raw) {
  if (raw is! String) return null;
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  final normalized = trimmed.replaceAll('_', '-').toLowerCase();
  for (final supported in kSupportedLocales) {
    if (supported.toLanguageTag().toLowerCase() == normalized) {
      return supported;
    }
  }
  if (normalized == 'zh') {
    return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans');
  }
  if (normalized == 'zhhant') {
    return const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant');
  }
  return null;
}

/// Safely reads the persisted locale override from [prefs], falling back
/// silently to `null` (System Default) on wrong-type or unavailable storage.
Locale? readStoredLocale(SharedPreferences prefs) {
  try {
    return tryParseStoredLocale(prefs.get(kAppLocalePrefsKey));
  } catch (_) {
    return null;
  }
}

/// Context-free [AppLocalizations] lookup for services, PDF builders, and
/// headless contexts. Never throws on regional or unsupported locales.
AppLocalizations lookupSafeAppLocalizations(Locale? locale) {
  final resolved = resolveAppLocaleList(
    locale == null ? null : <Locale>[locale],
    kSupportedLocales,
  );
  return lookupAppLocalizations(resolved);
}

/// Native endonym for a supported [Locale]. Always shown untranslated as the
/// primary language label.
String languageEndonym(Locale locale) {
  final canonical = resolveAppLocaleList(<Locale>[locale], kSupportedLocales);
  if (canonical.languageCode == 'zh') {
    return canonical.scriptCode == 'Hant' ? '繁體中文' : '简体中文';
  }
  return switch (canonical.languageCode) {
    'ms' => 'Bahasa Melayu',
    'ta' => 'தமிழ்',
    _ => 'English',
  };
}

/// Localized secondary name for a supported [Locale] in the active UI language.
String localizedLanguageName(AppLocalizations l10n, Locale locale) {
  final canonical = resolveAppLocaleList(<Locale>[locale], kSupportedLocales);
  if (canonical.languageCode == 'zh') {
    return canonical.scriptCode == 'Hant'
        ? l10n.languageNameZhHant
        : l10n.languageNameZhHans;
  }
  return switch (canonical.languageCode) {
    'ms' => l10n.languageNameMs,
    'ta' => l10n.languageNameTa,
    _ => l10n.languageNameEn,
  };
}

/// Tracks live OS locale changes while the app is running.
class SystemLocaleObserver with WidgetsBindingObserver {
  SystemLocaleObserver(this._onChanged);

  final FutureOr<void> Function(List<Locale> locales) _onChanged;

  @override
  void didChangeLocales(List<Locale>? locales) {
    if (locales == null || locales.isEmpty) return;
    unawaited(Future<void>.sync(() => _onChanged(locales)));
  }
}
