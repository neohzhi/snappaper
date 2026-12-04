import 'package:snappaper/app/app.dart';
import 'package:snappaper/core/imaging/processing/page_model_setup.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  _installErrorHandlers();
  ErrorWidget.builder = _errorCard;
  // Draw behind the status and navigation bars; screens pad themselves with
  // the system insets so nothing is hidden under a gesture bar or 3 buttons.
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);

  final prefs = await SharedPreferences.getInstance();

  // Developer options (Settings -> Developer options, unlocked in About):
  // learned page model on/off, import workers, model threads, timing summary.
  // They are remembered and applied here before the first scan. The benchmark's
  // 'photo-fused-model' detector uses the model whatever the page-model switch
  // says. Without a model file nothing changes.
  DeveloperSettingsStore.apply(DeveloperSettingsStore.load(prefs));
  await PageModelSetup.prepare();

  runApp(
    ProviderScope(
      overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
      // Riverpod 3 retries failed providers automatically. A failing disk
      // read won't fix itself, so surface the error and let the user retry.
      retry: (retryCount, error) => null,
      child: const SnappaperApp(),
    ),
  );
}

/// Offline app: errors are only logged. An uncaught async error no longer ends the app in release.
void _installErrorHandlers() {
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    debugPrint('[FlutterError] ${details.exceptionAsString()}');
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    debugPrint('[Uncaught] $error\n$stack');
    return true; // handled: keep running
  };
}

/// Show exception details only in debug/profile builds, never in release.
const bool _showErrorDetails = kDebugMode;

/// Replaces a widget that failed to build, so the cause is visible instead of a plain grey box.
/// Uses only basic widgets: it can be built above any Theme or MediaQuery.
Widget _errorCard(FlutterErrorDetails details) {
  debugPrint('[ErrorWidget] ${details.exceptionAsString()}\n${details.stack}');
  final detail = details.exceptionAsString();
  return Directionality(
    textDirection: TextDirection.ltr,
    child: ColoredBox(
      color: const Color(0xFFFFF3E0),
      child: Align(
        alignment: Alignment.topLeft,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: DefaultTextStyle(
            style: const TextStyle(
              color: Color(0xFF3E2723),
              fontSize: 13,
              height: 1.35,
              decoration: TextDecoration.none,
              fontWeight: FontWeight.w400,
            ),
            child: Text(
              _showErrorDetails
                  ? 'This part of the screen could not be shown.\n\n'
                        '${detail.length > 600 ? detail.substring(0, 600) : detail}'
                  : 'This part of the screen could not be shown. Go back and try again.',
              maxLines: 14,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
      ),
    ),
  );
}
