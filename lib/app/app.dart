import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/home/presentation/home_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';

class SnappaperApp extends ConsumerWidget {
  const SnappaperApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keeps the home screen widgets in step with the library.
    ref.watch(widgetSyncProvider);
    return MaterialApp(
      title: 'Snappaper',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ref.watch(themeModeProvider),
      navigatorObservers: [AppSnack.observer],
      builder: (context, child) {
        // The theme in use (the chosen one, or the phone's when on System).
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
      home: const HomeScreen(),
    );
  }
}
