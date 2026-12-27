import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/imaging/processing/model_speed_test.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/page_model_setup.dart';
import 'package:snappaper/core/perf/import_tuning.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/benchmark/presentation/detector_benchmark_screen.dart';
import 'package:snappaper/features/settings/application/developer_settings.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';

/// Developer options (unlocked by tapping the build number seven times in
/// About). Changes are remembered and apply from the next import or scan.
class DeveloperScreen extends ConsumerWidget {
  const DeveloperScreen({super.key});

  /// One line about the model file, shown under "Model speed".
  static Future<String> _modelInfo() async {
    final path = PageModelRuntime.modelPath;
    if (path == null) return 'No model file';
    try {
      final mb = await File(path).length() / (1024 * 1024);
      return 'Model file · ${mb.toStringAsFixed(1)} MB';
    } catch (_) {
      return 'Model file unreadable';
    }
  }

  /// Loads the newest model now: the override file if there is one, otherwise
  /// the bundled one. Needed when a new model was installed over the old build
  /// without changing the version; running scans, the live preview and the
  /// benchmark pick it up without restarting the app.
  static Future<void> _reloadModel(BuildContext context) async {
    AppSnack.show(
      context,
      'Loading the model…',
      duration: const Duration(seconds: 2),
    );
    final r = await PageModelSetup.prepare(force: true);
    if (!context.mounted) return;
    AppSnack.show(context, r.summary);
  }

  /// Times the model on this phone (it decides whether it can run live).
  static Future<void> _measureModel(BuildContext context) async {
    AppSnack.show(context, 'Measuring…', duration: const Duration(seconds: 2));
    String message;
    try {
      final r = await ModelSpeedTest.run();
      message = r == null
          ? 'The model could not be opened (missing, damaged or not supported on this phone).'
          : r.summary;
    } catch (e) {
      message = 'The measurement failed: $e';
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Model speed'),
        content: SelectableText(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dev = ref.watch(developerSettingsProvider);
    final notifier = ref.read(developerSettingsProvider.notifier);
    final bottom = MediaQuery.viewPaddingOf(context).bottom;
    final changed = dev != dev.optionsReset;

    // Turned off from here (or from anywhere else): nothing left to show.
    ref.listen(developerSettingsProvider.select((s) => s.developerMode), (
      _,
      on,
    ) {
      if (!on && Navigator.of(context).canPop()) Navigator.of(context).pop();
    });

    void tick() => HapticFeedback.selectionClick();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Developer options'),
        actions: [
          TextButton(
            onPressed: changed
                ? () {
                    notifier.resetOptions();
                    AppSnack.show(
                      context,
                      'Options reset',
                      duration: const Duration(seconds: 2),
                    );
                  }
                : null,
            child: const Text('Reset'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(16, 4, 16, 24 + bottom),
        children: [
          Card(
            child: SettingsSwitchRow(
              icon: Icons.developer_mode_rounded,
              title: 'Developer options',
              subtitle: 'Turning off resets every option.',
              value: dev.developerMode,
              onChanged: (v) {
                tick();
                if (!v) notifier.disable();
              },
            ),
          ),
          const SettingsSectionHeader('Detection'),
          Card(
            child: Column(
              children: [
                SettingsSwitchRow(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Learned page model',
                  subtitle: 'Finds the page first; the classical detector is the fallback.',
                  value: dev.pageModel,
                  onChanged: (v) {
                    tick();
                    notifier.setPageModel(v);
                  },
                ),
                const SettingsDivider(),
                _ChoiceRow(
                  icon: Icons.memory_outlined,
                  title: 'Model threads',
                  choices: DeveloperSettings.threadChoices,
                  labelOf: (n) => '$n',
                  selected: dev.modelThreads,
                  // Only meaningful while the model is on.
                  onChanged: dev.pageModel
                      ? (n) {
                          tick();
                          notifier.setModelThreads(n);
                        }
                      : null,
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.videocam_outlined,
                  title: 'Model in live preview',
                  subtitle: 'The camera outline uses the same model.',
                  value: dev.liveModel,
                  onChanged: (v) {
                    tick();
                    notifier.setLiveModel(v);
                  },
                ),
              ],
            ),
          ),
          const SettingsSectionHeader('Import'),
          Card(
            child: Column(
              children: [
                _ChoiceRow(
                  icon: Icons.view_week_outlined,
                  title: 'Workers',
                  hint: dev.importWorkers == 0
                      ? 'Auto = ${ImportTuning.autoWorkers}'
                      : null,
                  choices: DeveloperSettings.workerChoices,
                  labelOf: (n) => n == 0 ? 'Auto' : '$n',
                  selected: dev.importWorkers,
                  onChanged: (n) {
                    tick();
                    notifier.setImportWorkers(n);
                  },
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.bolt_outlined,
                  title: 'Native photo codec',
                  subtitle: 'The phone decodes and encodes photos (Android).',
                  value: dev.nativeCodec,
                  onChanged: (v) {
                    tick();
                    notifier.setNativeCodec(v);
                  },
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.content_cut_outlined,
                  title: 'Native page cut',
                  subtitle: 'The phone cuts the page from the full photo.',
                  value: dev.nativeWarp,
                  onChanged: (v) {
                    tick();
                    notifier.setNativeWarp(v);
                  },
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.timer_outlined,
                  title: 'Timing summary',
                  subtitle: 'Time per stage after an import.',
                  value: dev.perfLog,
                  onChanged: (v) {
                    tick();
                    notifier.setPerfLog(v);
                  },
                ),
              ],
            ),
          ),
          const SettingsSectionHeader('Tools'),
          Card(
            child: Column(
              children: [
                SettingsNavRow(
                  icon: Icons.speed_rounded,
                  title: 'Detector benchmark',
                  subtitle: 'Label photos, measure detectors',
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => const DetectorBenchmarkScreen(),
                    ),
                  ),
                ),
                const SettingsDivider(),
                ValueListenableBuilder<int>(
                  valueListenable: PageModelSetup.revision,
                  builder: (context, _, _) => FutureBuilder<String>(
                    future: _modelInfo(),
                    builder: (context, snap) => SettingsNavRow(
                      icon: Icons.timer_outlined,
                      title: 'Model speed',
                      subtitle: snap.data ?? 'Checking model file…',
                      onTap: () => _measureModel(context),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.sync_rounded,
                  title: 'Reload model',
                  subtitle: 'Use the newest bundled or override model now',
                  onTap: () => _reloadModel(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A title with a row of numbered choices (workers, threads). Passing no
/// [onChanged] greys the row out.
class _ChoiceRow extends StatelessWidget {
  const _ChoiceRow({
    required this.icon,
    required this.title,
    required this.choices,
    required this.labelOf,
    required this.selected,
    required this.onChanged,
    this.hint,
  });

  final IconData icon;
  final String title;
  final String? hint;
  final List<int> choices;
  final String Function(int) labelOf;
  final int selected;
  final ValueChanged<int>? onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              SettingsIconBadge(icon),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (hint != null)
                Text(
                  hint!,
                  style: text.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          SegmentedButton<int>(
            expandedInsets: EdgeInsets.zero,
            showSelectedIcon: false,
            segments: [
              for (final n in choices)
                ButtonSegment(value: n, label: Text(labelOf(n))),
            ],
            selected: {selected},
            onSelectionChanged: onChanged == null
                ? null
                : (s) => onChanged!(s.first),
          ),
        ],
      ),
    );
  }
}
