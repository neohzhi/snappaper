import 'package:material_ui/material_ui.dart';
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/features/settings/application/camera_quality.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';
import 'package:snappaper/features/settings/presentation/about_screen.dart';
import 'package:snappaper/features/settings/presentation/developer_screen.dart';
import 'package:snappaper/features/settings/presentation/legal_screen.dart';
import 'package:snappaper/features/settings/presentation/licenses_screen.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/core/widgets/app_snack.dart';

/// App settings: how the app looks and how the camera behaves. Every change
/// applies at once and is remembered.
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
          if (defaultTargetPlatform == TargetPlatform.android ||
              defaultTargetPlatform == TargetPlatform.iOS) ...[
            const SettingsSectionHeader('Home screen'),
            const _HomeWidgetsCard(),
          ],
          const SettingsSectionHeader('More'),
          Card(
            child: Column(
              children: [
                SettingsNavRow(
                  icon: Icons.info_outline_rounded,
                  title: 'About',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AboutScreen()),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy policy',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LegalScreen(
                        title: 'Privacy policy',
                        assetPath: LegalScreen.privacyPolicyAsset,
                      ),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.description_outlined,
                  title: 'Terms of service',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const LegalScreen(
                        title: 'Terms of service',
                        assetPath: LegalScreen.termsAsset,
                      ),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.code_rounded,
                  title: 'Open-source licences',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const LicensesScreen()),
                  ),
                ),
                // Unlocked by tapping the build number seven times in About.
                if (developerMode) ...[
                  const SettingsDivider(),
                  SettingsNavRow(
                    icon: Icons.developer_mode_rounded,
                    title: 'Developer options',
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const DeveloperScreen(),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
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

/// Add the widgets from inside the app, and choose what they may show.
class _HomeWidgetsCard extends ConsumerWidget {
  const _HomeWidgetsCard();

  Future<void> _add(
    BuildContext context,
    WidgetRef ref,
    HomeWidgetKind kind,
  ) async {
    HapticFeedback.selectionClick();
    final shown = await ref.read(homeWidgetBridgeProvider).requestPin(kind);
    if (!shown && context.mounted) {
      AppSnack.show(
        context,
        'Could not open the launcher prompt. Long-press your home screen, '
        'choose Widgets, then Snappaper.',
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final canPin = ref.watch(widgetPinSupportedProvider).value ?? false;
    if (!canPin) {
      // iOS never lets an app add its own widget; older Android launchers may not either.
      return SettingsNote(
        defaultTargetPlatform == TargetPlatform.iOS
            ? 'To add a widget, touch and hold your home screen, tap +, '
                  'then choose Snappaper.'
            : 'To add a widget, long-press your home screen, choose Widgets, '
                  'then Snappaper.',
      );
    }
    return Card(
      child: Column(
        children: [
          SettingsNavRow(
            icon: Icons.bolt_outlined,
            title: 'Add Quick scan',
            subtitle: 'Scan, import, ID card, PDF',
            trailing: const Icon(Icons.add_circle_outline),
            onTap: () => _add(context, ref, HomeWidgetKind.quick),
          ),
          const SettingsDivider(),
          SettingsNavRow(
            icon: Icons.dashboard_outlined,
            title: 'Add Library',
            subtitle: 'Document count and shortcuts',
            trailing: const Icon(Icons.add_circle_outline),
            onTap: () => _add(context, ref, HomeWidgetKind.library),
          ),
          const SettingsDivider(),
          SettingsNavRow(
            icon: Icons.history,
            title: 'Add Recent scans',
            subtitle: 'Latest scans, as many as fit',
            trailing: const Icon(Icons.add_circle_outline),
            onTap: () => _add(context, ref, HomeWidgetKind.recent),
          ),
        ],
      ),
    );
  }
}
