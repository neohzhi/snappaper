import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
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
import 'package:snappaper/features/settings/presentation/widgets/language_picker_sheet.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';
import 'package:snappaper/features/tools/application/tool_pins_controller.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/features/widgets/presentation/home_widgets_screen.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// App settings: how the app looks, how the camera behaves, and a way to
/// delete everything the app keeps. Every change applies at once and is
/// remembered.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);
    final localeState = ref.watch(localeProvider);
    final camera = ref.watch(cameraSettingsProvider);
    final developerMode = ref.watch(
      developerSettingsProvider.select((s) => s.developerMode),
    );
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final languageSubtitle = localeState.overrideLocale == null
        ? l10n.settingsLanguageSystemSummary(
            languageEndonym(localeState.resolvedSystemLocale),
          )
        : languageEndonym(localeState.overrideLocale!);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24 + bottom),
        children: [
          SettingsSectionHeader(l10n.settingsSectionAppearance),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsetsDirectional.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const SettingsIconBadge(Icons.palette_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              l10n.settingsTheme,
                              style: text.titleMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, box) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: ConstrainedBox(
                            constraints: BoxConstraints(minWidth: box.maxWidth),
                            child: SegmentedButton<ThemeMode>(
                              showSelectedIcon: false,
                              segments: [
                                ButtonSegment(
                                  value: ThemeMode.system,
                                  icon: const Icon(
                                    Icons.brightness_auto_outlined,
                                  ),
                                  label: Text(
                                    l10n.settingsThemeSystem,
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.light,
                                  icon: const Icon(Icons.light_mode_outlined),
                                  label: Text(
                                    l10n.settingsThemeLight,
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                                ButtonSegment(
                                  value: ThemeMode.dark,
                                  icon: const Icon(Icons.dark_mode_outlined),
                                  label: Text(
                                    l10n.settingsThemeDark,
                                    maxLines: 1,
                                    softWrap: false,
                                  ),
                                ),
                              ],
                              selected: {mode},
                              onSelectionChanged: (s) {
                                HapticFeedback.selectionClick();
                                ref
                                    .read(themeModeProvider.notifier)
                                    .select(s.first);
                              },
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.language_rounded,
                  title: l10n.settingsLanguage,
                  subtitle: languageSubtitle,
                  onTap: () => showLanguagePickerSheet(context),
                ),
              ],
            ),
          ),
          SettingsSectionHeader(l10n.settingsSectionCamera),
          Card(
            child: Column(
              children: [
                SettingsSwitchRow(
                  icon: Icons.motion_photos_auto_outlined,
                  title: l10n.settingsAutoCapture,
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
                  icon: Icons.tune_rounded,
                  title: l10n.settingsAutoAdjustQuality,
                  subtitle: l10n.settingsAutoAdjustQualitySubtitle,
                  value: camera.autoQuality,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    ref.read(cameraSettingsProvider.notifier).setAutoQuality(v);
                  },
                ),
              ],
            ),
          ),
          SettingsSectionHeader(l10n.settingsSectionMore),
          Card(
            child: Column(
              children: [
                if (homeWidgetsAvailable) ...[
                  SettingsNavRow(
                    icon: Icons.widgets_outlined,
                    title: l10n.settingsHomeWidgets,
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
                  title: l10n.settingsAbout,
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
                    title: l10n.settingsDeveloperOptions,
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
          SettingsSectionHeader(l10n.settingsSectionYourData),
          Card(
            child: SettingsNavRow(
              icon: Icons.delete_forever_outlined,
              title: l10n.settingsDeleteAllData,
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
    final l10n = AppLocalizations.of(context);
    final ok = await showConfirmDeleteDialog(
      context,
      title: l10n.settingsDeleteAllDataTitle,
      message: l10n.settingsDeleteAllDataMessage,
      confirmLabel: l10n.settingsDeleteAllDataConfirm,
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
      builder: (ctx) => PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 20),
              Expanded(
                child: Text(AppLocalizations.of(ctx).settingsDeletingAllData),
              ),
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
      ..invalidate(localeProvider)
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
        AppLocalizations.of(context).settingsDeleteAllDataError,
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

  static String _describe(AppLocalizations l10n, CameraQuality q) =>
      switch (q) {
        CameraQuality.standard => l10n.settingsQualityFastDesc,
        CameraQuality.hd => l10n.settingsQualityHdDesc,
        CameraQuality.max => l10n.settingsQualityMaxDesc,
      };

  static String _name(AppLocalizations l10n, CameraQuality q) => switch (q) {
    CameraQuality.standard => l10n.settingsQualityFastName,
    CameraQuality.hd => l10n.settingsQualityHdName,
    CameraQuality.max => l10n.settingsQualityMaxName,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final camera = ref.watch(cameraSettingsProvider);
    final shown = camera.effectiveQuality;
    final reduced = shown != camera.quality;

    return Padding(
      padding: const EdgeInsetsDirectional.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const SettingsIconBadge(Icons.hd_outlined),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  l10n.settingsCameraQuality,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: box.maxWidth),
                child: SegmentedButton<CameraQuality>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: CameraQuality.standard,
                      icon: const Icon(Icons.speed_outlined),
                      label: Text(
                        l10n.settingsQualityFast,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: CameraQuality.hd,
                      icon: const Icon(Icons.hd_outlined),
                      label: Text(
                        l10n.settingsQualityHd,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                    ButtonSegment(
                      value: CameraQuality.max,
                      icon: const Icon(Icons.high_quality_outlined),
                      label: Text(
                        l10n.settingsQualityMax,
                        maxLines: 1,
                        softWrap: false,
                      ),
                    ),
                  ],
                  selected: {shown},
                  onSelectionChanged: (s) {
                    HapticFeedback.selectionClick();
                    ref
                        .read(cameraSettingsProvider.notifier)
                        .setQuality(s.first);
                  },
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _describe(l10n, shown),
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
                    l10n.settingsQualityReducedNote(
                      _name(l10n, camera.quality),
                      _name(l10n, shown),
                    ),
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
