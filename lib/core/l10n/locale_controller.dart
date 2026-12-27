import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/foundation.dart' show immutable, listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Current localization preference and live OS locales.
@immutable
class LocaleState {
  const LocaleState({
    required this.overrideLocale,
    required this.systemLocales,
  });

  /// Explicit user override from [kSupportedLocales], or `null` when following
  /// System Default.
  final Locale? overrideLocale;

  /// Latest OS preferred locale list reported by [PlatformDispatcher] or
  /// [SystemLocaleObserver].
  final List<Locale> systemLocales;

  /// Resolved language when System Default is active.
  Locale get resolvedSystemLocale =>
      resolveAppLocaleList(systemLocales, kSupportedLocales);

  /// Active resolved locale used by UI and context-free services.
  Locale get resolvedLocale => overrideLocale ?? resolvedSystemLocale;

  /// Context-free [AppLocalizations] matching [resolvedLocale].
  AppLocalizations get l10n => lookupSafeAppLocalizations(resolvedLocale);

  @override
  bool operator ==(Object other) =>
      other is LocaleState &&
      other.overrideLocale == overrideLocale &&
      listEquals(other.systemLocales, systemLocales);

  @override
  int get hashCode =>
      Object.hash(overrideLocale, Object.hashAll(systemLocales));
}

/// Manages the app's persisted locale override and live OS locale tracking.
final localeProvider = NotifierProvider<LocaleController, LocaleState>(
  LocaleController.new,
);

class LocaleController extends Notifier<LocaleState> {
  @override
  LocaleState build() {
    final prefs = ref.watch(sharedPreferencesProvider);
    return LocaleState(
      overrideLocale: readStoredLocale(prefs),
      systemLocales: List<Locale>.unmodifiable(
        PlatformDispatcher.instance.locales,
      ),
    );
  }

  /// Selects an explicit supported [locale], or `null` for System Default.
  ///
  /// Updates in-memory state immediately and persists safely to
  /// [SharedPreferences] (swallowing storage errors).
  Future<void> setLocale(Locale? locale) async {
    final canonical = locale == null ? null : tryMatchSupportedLocale(locale);
    if (canonical == state.overrideLocale) return;

    state = LocaleState(
      overrideLocale: canonical,
      systemLocales: state.systemLocales,
    );

    try {
      final prefs = ref.read(sharedPreferencesProvider);
      if (canonical == null) {
        await prefs.remove(kAppLocalePrefsKey);
      } else {
        await prefs.setString(kAppLocalePrefsKey, canonical.toLanguageTag());
      }
    } catch (_) {
      // Keep the chosen in-memory locale if persistence is unavailable.
    }
  }

  /// Updates the cached OS locale list so System Default tracks live OS
  /// language changes immediately.
  void onSystemLocalesChanged(List<Locale> locales) {
    final copy = List<Locale>.unmodifiable(locales);
    if (listEquals(copy, state.systemLocales)) return;
    state = LocaleState(
      overrideLocale: state.overrideLocale,
      systemLocales: copy,
    );
  }
}
