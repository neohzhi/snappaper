import 'dart:ui' show Locale;

import 'package:intl/intl.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Resolves a [Locale] into a date-formatting tag accepted by `package:intl`.
///
/// Maps `zh-Hant` to `zh_TW` (when available) so Traditional Chinese dates use
/// Traditional characters, and falls back safely to `'en_US'` in bare unit
/// tests where `dateTimeSymbols` has not been initialized.
String safeDateLocale(Locale locale) {
  final canonical = resolveAppLocaleList(<Locale>[locale], kSupportedLocales);
  try {
    if (canonical.languageCode == 'zh' &&
        canonical.scriptCode == 'Hant' &&
        DateFormat.localeExists('zh_TW')) {
      return 'zh_TW';
    }
    final underscored = canonical.toLanguageTag().replaceAll('-', '_');
    if (DateFormat.localeExists(underscored)) return canonical.toLanguageTag();
    if (DateFormat.localeExists(canonical.languageCode)) {
      return canonical.languageCode;
    }
  } catch (_) {
    // dateTimeSymbols is uninitialized in bare unit tests; fall back to en_US.
  }
  return 'en_US';
}

/// Localized relative date + time label ("Today, 3:45 PM" / "Yesterday, ..." /
/// "Mar 4, 1:20 PM" / "Mar 4, 2025").
String formatDocDate(DateTime d, {AppLocalizations? l10n, Locale? locale}) {
  final resolvedL10n = l10n ?? lookupSafeAppLocalizations(locale);
  final resolvedLocale =
      locale ??
      tryParseStoredLocale(resolvedL10n.localeName) ??
      const Locale('en');
  final tag = safeDateLocale(resolvedLocale);
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  final time = DateFormat.jm(tag).format(d);
  if (diff == 0) return resolvedL10n.dateToday(time);
  if (diff == 1) return resolvedL10n.dateYesterday(time);
  if (d.year == now.year) {
    return resolvedL10n.dateMonthDayTime(DateFormat.MMMd(tag).format(d), time);
  }
  return DateFormat.yMMMd(tag).format(d);
}

const _englishMonths = <String>[
  '',
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Formats a [DateTime] legal date in canonical English (e.g. "December 9, 2026").
String formatEnglishLegalDate(DateTime date) =>
    '${_englishMonths[date.month]} ${date.day}, ${date.year}';

/// Formats a legal [DateTime] for the active locale, falling back to canonical
/// English if `dateTimeSymbols` has not been initialized (e.g. bare unit tests).
String formatLegalDate(
  DateTime date, {
  AppLocalizations? l10n,
  Locale? locale,
}) {
  final resolvedLocale =
      locale ?? tryParseStoredLocale(l10n?.localeName) ?? const Locale('en');
  try {
    return DateFormat.yMMMMd(safeDateLocale(resolvedLocale)).format(date);
  } catch (_) {
    // dateTimeSymbols is uninitialized in bare unit tests; keep English text.
    return formatEnglishLegalDate(date);
  }
}

/// Localized plural page count ("1 page" / "3 pages").
String pluralPages(int n, {AppLocalizations? l10n}) =>
    (l10n ?? lookupSafeAppLocalizations(null)).pageCount(n);
