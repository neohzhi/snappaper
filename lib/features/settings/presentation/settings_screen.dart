import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';
import 'package:snappaper/features/settings/application/settings_controllers.dart';
import 'package:snappaper/features/settings/presentation/about_screen.dart';
import 'package:snappaper/features/settings/presentation/developer_screen.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';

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
                SettingsSwitchRow(
                  icon: Icons.hd_outlined,
                  title: 'HD quality',
                  value: camera.hdQuality,
                  onChanged: (v) {
                    HapticFeedback.selectionClick();
                    ref.read(cameraSettingsProvider.notifier).setHdQuality(v);
                  },
                ),
              ],
            ),
          ),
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
