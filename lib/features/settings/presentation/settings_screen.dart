import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/application/import_queue.dart';
import 'package:snappaper/features/home/application/home_providers.dart';
import 'package:snappaper/features/home/application/library_view_controller.dart';
import 'package:snappaper/features/ocr/application/ocr_language_controller.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/features/settings/application/data_eraser.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';
import 'package:snappaper/features/settings/presentation/about_screen.dart';
import 'package:snappaper/features/settings/presentation/developer_screen.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';
import 'package:snappaper/features/tools/application/tool_pins_controller.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/presentation/home_widgets_screen.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';

/// App settings: how the app looks, how the camera behaves, and a way to
/// delete everything the app keeps. Every change applies at once and is
/// remembered.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final text = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);
    final camera = ref.watch(cameraSettingsProvider);
    final developerMode = ref.watch(
      developerSettingsProvider.select((s) => s.developerMode),
    );
    final bottom = MediaQuery.viewPaddingOf(context).bottom;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
        children: [
          const SettingsSectionHeader('Appearance'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const SettingsIconBadge(Icons.palette_outlined),
                      const SizedBox(width: 12),
                      Text(
                        'Theme',
                        style: text.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SegmentedButton<ThemeMode>(
                    expandedInsets: EdgeInsets.zero,
                    showSelectedIcon: false,
                    segments: const [
                      ButtonSegment(
                        value: ThemeMode.system,
                        icon: Icon(Icons.brightness_auto_outlined),
                        label: Text('System'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.light,
                        icon: Icon(Icons.light_mode_outlined),
                        label: Text('Light'),
                      ),
                      ButtonSegment(
                        value: ThemeMode.dark,
                        icon: Icon(Icons.dark_mode_outlined),
                        label: Text('Dark'),
                      ),
                    ],
                    selected: {mode},
                    onSelectionChanged: (s) {
                      HapticFeedback.selectionClick();
                      ref.read(themeModeProvider.notifier).select(s.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SettingsSectionHeader('Camera'),
          Card(
            child: Column(
              children: [
                SettingsSwitchRow(
                  icon: Icons.motion_photos_auto_outlined,
                  title: 'Auto-capture',
                  value: camera.autoCapture,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    ref.read(cameraSettingsProvider.notifier).setAutoCapture(v);
                  },
                ),
                const SettingsDivider(),
                const _CameraQualityRow(),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.auto_fix_high_outlined,
                  title: 'Auto-adjust quality',
                  subtitle: 'Lowers the quality if this phone can\'t keep up',
                  value: camera.autoQuality,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    ref.read(cameraSettingsProvider.notifier).setAutoQuality(v);
                  },
                ),
              ],
            ),
          ),
          const SettingsSectionHeader('More'),
          Card(
            child: Column(
              children: [
                if (homeWidgetsAvailable) ...[
                  SettingsNavRow(
                    icon: Icons.widgets_outlined,
                    title: 'Home screen widgets',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const HomeWidgetsScreen(),
                      ),
                    ),
                  ),
                  const SettingsDivider(),
                ],
                SettingsNavRow(
                  icon: Icons.info_outline_rounded,
                  title: 'About',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const AboutScreen(),
                    ),
                  ),
                ),
                // Unlocked by tapping the build number seven times in About.
                if (developerMode) ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.developer_mode_rounded,
                    title: 'Developer options',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => const DeveloperScreen(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SettingsSectionHeader('Your data'),
          Card(
            child: SettingsNavRow(
              icon: Icons.delete_forever_outlined,
              title: 'Delete all my data',
              onTap: () => _deleteAllData(context, ref),
            ),
          ),
        ],
      ),
    );
  }
}

bool _erasingAllData = false;

/// Asks first, then removes every document, signature and setting from this
/// device. The consent record goes with them, so the app returns to the
/// consent screen.
Future<void> _deleteAllData(BuildContext context, WidgetRef ref) async {
  if (_erasingAllData) return;
  _erasingAllData = true;
  bool dialogShown = false;
  NavigatorState? rootNavigator;
  try {
    final ok = await showConfirmDeleteDialog(
      context,
      title: 'Delete all my data?',
      message:
          'This removes every document, signature and setting from this '
          'device, including your acceptance of the Terms and Privacy Policy. '
          'It cannot be undone, and there is no backup.',
      confirmLabel: 'Delete everything',
    );
    if (!ok || !context.mounted) return;

    // Capture everything before awaiting disk/widget I/O so we never touch a
    // disposed WidgetRef if anything pops during erasure.
    final container = ProviderScope.containerOf(context, listen: false);
    rootNavigator = Navigator.of(context, rootNavigator: true);
    final prefs = container.read(sharedPreferencesProvider);
    final storage = container.read(storageServiceProvider);
    final bridge = container.read(homeWidgetBridgeProvider);
    final importQueue = container.read(importQueueProvider.notifier);

    dialogShown = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text('Deleting all data…')),
            ],
          ),
        ),
      ),
    );

    final done = await DataEraser(
      prefs: prefs,
      clearLibrary: storage.clearLibrary,
      clearWidgets: bridge.clear,
      cancelImports: importQueue.cancelAll,
      clearImageCache: () {
        PaintingBinding.instance.imageCache
          ..clear()
          ..clearLiveImages();
      },
    ).eraseAll();

    if (dialogShown && rootNavigator.mounted && rootNavigator.canPop()) {
      rootNavigator.pop();
      dialogShown = false;
    }

    // Providers hold copies of what was just removed: rebuild them from the
    // (now empty) store. The consent one is last, so the app swaps to the
    // consent screen only after everything else is fresh.
    DeveloperSettingsStore.apply(DeveloperSettingsStore.load(prefs));
    container
      ..invalidate(documentsProvider)
      ..invalidate(importQueueProvider)
      ..invalidate(themeModeProvider)
      ..invalidate(cameraSettingsProvider)
      ..invalidate(developerSettingsProvider)
      ..invalidate(ocrLanguageProvider)
      ..invalidate(libraryViewProvider)
      ..invalidate(toolPinsProvider)
      ..invalidate(searchCacheProvider)
      ..invalidate(selectionProvider)
      ..invalidate(consentProvider);

    if (done) {
      rootNavigator.popUntil((route) => route.isFirst);
    } else if (context.mounted) {
      AppSnack.show(
        context,
        'Some data could not be removed. Please try again.',
      );
    }
  } finally {
    if (dialogShown &&
        rootNavigator != null &&
        rootNavigator.mounted &&
        rootNavigator.canPop()) {
      rootNavigator.pop();
    }
    _erasingAllData = false;
  }
}

/// Camera quality as one card row: a three-way choice with a line under it
/// saying what the chosen level means, in the same style as the Theme card.
class _CameraQualityRow extends ConsumerWidget {
  const _CameraQualityRow();

  static String _describe(CameraQuality q) => switch (q) {
    CameraQuality.standard =>
      '1080p. The smoothest live outline; small print is a little softer.',
    CameraQuality.hd =>
      '4K. Sharp text on a full page with a smooth outline. Recommended.',
    CameraQuality.max =>
      'The camera\'s maximum. Sharpest for small or distant pages; the '
          'outline can lag on some phones.',
  };

  static String _name(CameraQuality q) => switch (q) {
    CameraQuality.standard => 'Fast (1080p)',
    CameraQuality.hd => 'HD (4K)',
    CameraQuality.max => 'Maximum',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final camera = ref.watch(cameraSettingsProvider);
    // What the camera really runs at: a phone that could not keep up with the
    // chosen level was stepped down, and the choice shown is the real one.
    final shown = camera.effectiveQuality;
    final reduced = shown != camera.quality;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SettingsIconBadge(Icons.hd_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Camera quality',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SegmentedButton<CameraQuality>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: const [
              ButtonSegment(
                value: CameraQuality.standard,
                icon: Icon(Icons.speed_outlined),
                label: Text('Fast'),
              ),
              ButtonSegment(
                value: CameraQuality.hd,
                icon: Icon(Icons.hd_outlined),
                label: Text('HD'),
              ),
              ButtonSegment(
                value: CameraQuality.max,
                icon: Icon(Icons.high_quality_outlined),
                label: Text('Max'),
              ),
            ],
            selected: {shown},
            onSelectionChanged: (s) {
              HapticFeedback.selectionClick();
              ref.read(cameraSettingsProvider.notifier).setQuality(s.first);
            },
          ),
          const SizedBox(height: 10),
          Text(
            _describe(shown),
            style: theme.textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
            ),
          ),
          if (reduced) ...[
            const SizedBox(height: 10),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 16,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${_name(camera.quality)} ran slowly on this phone, so '
                    'the camera is using ${_name(shown)}. Pick '
                    '${_name(camera.quality)} again to retry.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
