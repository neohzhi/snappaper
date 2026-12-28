import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/imaging/processing/model_speed_test.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/page_model_setup.dart';
import 'package:snappaper/core/perf/import_tuning.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/benchmark/presentation/detector_benchmark_screen.dart';
import 'package:snappaper/features/settings/application/developer_settings.dart';
import 'package:snappaper/features/settings/application/developer_settings_controller.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Developer options (unlocked by tapping the build number seven times in
/// About). Changes are remembered and apply from the next import or scan.
class DeveloperScreen extends ConsumerWidget {
  const DeveloperScreen({super.key});

  /// One line about the model file, shown under "Model speed".
  static Future<String> _modelInfo(AppLocalizations l10n) async {
    final path = PageModelRuntime.modelPath;
    if (path == null) return l10n.devNoModelFile;
    try {
      final mb = await File(path).length() / (1024 * 1024);
      return l10n.devModelFileSize(mb.toStringAsFixed(1));
    } catch (_) {
      return l10n.devModelFileUnreadable;
    }
  }

  /// Loads the newest model now: the override file if there is one, otherwise
  /// the bundled one. Needed when a new model was installed over the old build
  /// without changing the version; running scans, the live preview and the
  /// benchmark pick it up without restarting the app.
  static Future<void> _reloadModel(BuildContext context) async {
    AppSnack.show(
      context,
      AppLocalizations.of(context).devLoadingModel,
      duration: const Duration(seconds: 2),
    );
    final r = await PageModelSetup.prepare(force: true);
    if (!context.mounted) return;
    AppSnack.show(context, r.summary);
  }

  /// Times the model on this phone (it decides whether it can run live).
  static Future<void> _measureModel(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    AppSnack.show(
      context,
      l10n.devMeasuring,
      duration: const Duration(seconds: 2),
    );
    String message;
    try {
      final r = await ModelSpeedTest.run();
      message = r == null ? l10n.devModelOpenFailed : r.summary;
    } catch (e) {
      message = l10n.devMeasureFailed(friendlyErrorFor(e, l10n: l10n));
    }
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (ctx) {
        final dl10n = AppLocalizations.of(ctx);
        return AlertDialog(
          title: Text(dl10n.devModelSpeedTitle),
          content: SelectableText(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(dl10n.commonOk),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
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
        title: Text(l10n.settingsDeveloperOptions),
        actions: [
          TextButton(
            onPressed: changed
                ? () {
                    notifier.resetOptions();
                    AppSnack.show(
                      context,
                      l10n.devOptionsResetSnack,
                      duration: const Duration(seconds: 2),
                    );
                  }
                : null,
            child: Text(l10n.commonReset),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListView(
        padding: EdgeInsetsDirectional.fromSTEB(16, 4, 16, 24 + bottom),
        children: [
          Card(
            child: SettingsSwitchRow(
              icon: Icons.developer_mode_rounded,
              title: l10n.settingsDeveloperOptions,
              subtitle: l10n.devTurnOffSubtitle,
              value: dev.developerMode,
              onChanged: (v) {
                tick();
                if (!v) notifier.disable();
              },
            ),
          ),
          SettingsSectionHeader(l10n.devSectionDetection),
          Card(
            child: Column(
              children: [
                SettingsSwitchRow(
                  icon: Icons.auto_awesome_outlined,
                  title: l10n.devLearnedModelTitle,
                  subtitle: l10n.devLearnedModelSubtitle,
                  value: dev.pageModel,
                  onChanged: (v) {
                    tick();
                    notifier.setPageModel(v);
                  },
                ),
                const SettingsDivider(),
                _ChoiceRow(
                  icon: Icons.memory_outlined,
                  title: l10n.devModelThreads,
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
                  title: l10n.devLiveModelTitle,
                  subtitle: l10n.devLiveModelSubtitle,
                  value: dev.liveModel,
                  onChanged: (v) {
                    tick();
                    notifier.setLiveModel(v);
                  },
                ),
              ],
            ),
          ),
          SettingsSectionHeader(l10n.toolSectionImport),
          Card(
            child: Column(
              children: [
                _ChoiceRow(
                  icon: Icons.view_week_outlined,
                  title: l10n.devWorkersTitle,
                  hint: dev.importWorkers == 0
                      ? l10n.devWorkersAutoHint(ImportTuning.autoWorkers)
                      : null,
                  choices: DeveloperSettings.workerChoices,
                  labelOf: (n) => n == 0 ? l10n.commonAuto : '$n',
                  selected: dev.importWorkers,
                  onChanged: (n) {
                    tick();
                    notifier.setImportWorkers(n);
                  },
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.bolt_outlined,
                  title: l10n.devNativeCodecTitle,
                  subtitle: l10n.devNativeCodecSubtitle,
                  value: dev.nativeCodec,
                  onChanged: (v) {
                    tick();
                    notifier.setNativeCodec(v);
                  },
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.content_cut_outlined,
                  title: l10n.devNativeWarpTitle,
                  subtitle: l10n.devNativeWarpSubtitle,
                  value: dev.nativeWarp,
                  onChanged: (v) {
                    tick();
                    notifier.setNativeWarp(v);
                  },
                ),
                const SettingsDivider(),
                SettingsSwitchRow(
                  icon: Icons.timer_outlined,
                  title: l10n.devTimingTitle,
                  subtitle: l10n.devTimingSubtitle,
                  value: dev.perfLog,
                  onChanged: (v) {
                    tick();
                    notifier.setPerfLog(v);
                  },
                ),
              ],
            ),
          ),
          SettingsSectionHeader(l10n.toolSectionUtilities),
          Card(
            child: Column(
              children: [
                SettingsNavRow(
                  icon: Icons.speed_rounded,
                  title: l10n.devDetectorBenchmarkTitle,
                  subtitle: l10n.devDetectorBenchmarkSubtitle,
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
                    future: _modelInfo(l10n),
                    builder: (context, snap) => SettingsNavRow(
                      icon: Icons.timer_outlined,
                      title: l10n.devModelSpeedTitle,
                      subtitle: snap.data ?? l10n.devCheckingModel,
                      onTap: () => _measureModel(context),
                    ),
                  ),
                ),
                const SettingsDivider(),
                SettingsNavRow(
                  icon: Icons.sync_rounded,
                  title: l10n.devReloadModelTitle,
                  subtitle: l10n.devReloadModelSubtitle,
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
      padding: const EdgeInsetsDirectional.fromSTEB(16, 14, 16, 14),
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
                ButtonSegment(
                  value: n,
                  label: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(labelOf(n), maxLines: 1),
                  ),
                ),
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
