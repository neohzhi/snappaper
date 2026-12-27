import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/consent/consent_gate.dart';
import 'package:snappaper/features/home/presentation/home_screen.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';
import 'package:snappaper/l10n/app_localizations.dart';

class SnappaperApp extends ConsumerStatefulWidget {
  const SnappaperApp({super.key});

  @override
  ConsumerState<SnappaperApp> createState() => _SnappaperAppState();
}

class _SnappaperAppState extends ConsumerState<SnappaperApp> {
  late final SystemLocaleObserver _localeObserver = SystemLocaleObserver(
    (locales) =>
        ref.read(localeProvider.notifier).onSystemLocalesChanged(locales),
  );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(_localeObserver);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(_localeObserver);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final localeState = ref.watch(localeProvider);
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      locale: localeState.overrideLocale,
      localizationsDelegates: kAppLocalizationsDelegates,
      supportedLocales: kSupportedLocales,
      localeListResolutionCallback: resolveAppLocaleList,
      navigatorObservers: [AppSnack.observer],
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final icons = dark ? Brightness.light : Brightness.dark;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: icons,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: icons,
            systemNavigationBarContrastEnforced: false,
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: const ConsentGate(child: HomeScreen()),
    );
  }
}
