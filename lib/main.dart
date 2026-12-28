import 'dart:async' show unawaited;

import 'package:snappaper/app/app.dart';
import 'package:snappaper/core/imaging/processing/page_model_setup.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

SharedPreferences? _bootPrefs;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorHandlers();
  ErrorWidget.builder = _errorCard;
  // Draw behind the system bars; screens pad themselves with the insets.
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));

  final prefs = await SharedPreferences.getInstance();
  _bootPrefs = prefs;
  // Validate persisted locale before frame 1 (zero-flicker cold boot).
  readStoredLocale(prefs);

  // Developer options (unlocked in About) are applied here, before the first
  // scan. The benchmark's 'photo-fused-model' detector uses the model
  // regardless of the page-model switch.
  DeveloperSettingsStore.apply(DeveloperSettingsStore.load(prefs));

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      // A failing disk read won't fix itself, so show the error and let the
      // user retry instead of Riverpod's automatic retry.
      retry: (retryCount, error) => null,
      child: const SnappaperApp(),
    ),
  );
  unawaited(PageModelSetup.prepare());
}

/// Offline app: errors are only logged, and an uncaught async error must not
/// end the app.
void _installErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    if (kDebugMode) debugPrint('[FlutterError] ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) debugPrint('[Uncaught] $error\n$stack');
    return true; // handled: keep running
  };
}

/// Exception details only in debug builds.
const bool _showErrorDetails = kDebugMode;

/// Uses only basic widgets so it can be built above any Theme or MediaQuery.
Widget _errorCard(FlutterErrorDetails details) {
  if (kDebugMode) {
    debugPrint(
      '[ErrorWidget] ${details.exceptionAsString()}\n${details.stack}',
    );
  }
  final detail = details.exceptionAsString();
  final truncated = detail.length > 600 ? detail.substring(0, 600) : detail;
  final override = _bootPrefs == null ? null : readStoredLocale(_bootPrefs!);
  final resolved =
      override ??
      resolveAppLocaleList(
        PlatformDispatcher.instance.locales,
        kSupportedLocales,
      );
  final l10n = lookupSafeAppLocalizations(resolved);
  final message = _showErrorDetails
      ? l10n.errorWidgetDebug(truncated)
      : l10n.errorWidgetRelease;
  return Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFFFFF3E0),
      child: Align(
        alignment: AlignmentDirectional.topStart,
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Color(0xFF3E2723),
              fontSize: 13,
              height: 1.35,
              decoration: TextDecoration.none,
              fontWeight: FontWeight.w400,
            ),
            child: Text(message, maxLines: 14, overflow: TextOverflow.ellipsis),
          ),
        ),
      ),
    ),
  );
}
