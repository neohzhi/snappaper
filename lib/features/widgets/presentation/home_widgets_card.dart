import 'dart:async';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/features/settings/presentation/widgets/settings_rows.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Settings > Home screen: one row per widget with its state (add, confirming,
/// added). Where the launcher cannot be asked, a single hint line.
class HomeWidgetsCard extends ConsumerStatefulWidget {
  const HomeWidgetsCard({super.key});

  /// Backstop for launchers whose confirmation prompt never backgrounds the
  /// app, so no resume event arrives to settle the request.
  @visibleForTesting
  static Duration giveUpAfter = const Duration(seconds: 30);

  @override
  ConsumerState<HomeWidgetsCard> createState() => _HomeWidgetsCardState();
}

class _HomeWidgetsCardState extends ConsumerState<HomeWidgetsCard>
    with WidgetsBindingObserver {
  static String _rowTitle(AppLocalizations l10n, HomeWidgetKind kind) =>
      switch (kind) {
        HomeWidgetKind.quick => l10n.widgetQuickScan,
        HomeWidgetKind.library => l10n.widgetLibrary,
        HomeWidgetKind.recent => l10n.widgetRecentScans,
      };

  static const _rows = <(HomeWidgetKind, IconData)>[
    (HomeWidgetKind.quick, Icons.bolt_outlined),
    (HomeWidgetKind.library, Icons.dashboard_outlined),
    (HomeWidgetKind.recent, Icons.history),
  ];

  /// Unknown (`null`) until the launcher answers, and again if it cannot say.
  Set<HomeWidgetKind>? _placed;
  final Set<HomeWidgetKind> _awaiting = {};
  final Map<HomeWidgetKind, Timer> _giveUp = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshPlaced());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final t in _giveUp.values) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_settleAfterResume());
  }

  Future<void> _refreshPlaced() async {
    final prev = _placed;
    final placed = await ref.read(homeWidgetBridgeProvider).placedKinds();
    if (!mounted) return;
    setState(() => _placed = placed);
    final recentJustPlaced =
        (placed?.contains(HomeWidgetKind.recent) ?? false) &&
        !(prev?.contains(HomeWidgetKind.recent) ?? false);
    // Notify widgetSyncProvider if active; bumping this pure counter never
    // touches sharedPreferencesProvider in isolated widget tests.
    if (recentJustPlaced) {
      ref.read(widgetSyncBumpProvider.notifier).bump();
    }
  }

  /// Launchers can report a freshly added widget a moment late, so a request
  /// that still looks unplaced is checked once more before it is settled.
  Future<void> _settleAfterResume() async {
    await _refreshPlaced();
    if (_awaiting.isEmpty) return;
    if (_awaiting.any((k) => !(_placed?.contains(k) ?? false))) {
      await Future<void>.delayed(const Duration(seconds: 1));
      if (!mounted) return;
      await _refreshPlaced();
    }
    if (!mounted) return;
    for (final k in _awaiting.toList()) {
      _settle(k);
    }
  }

  void _settle(HomeWidgetKind kind) {
    _giveUp.remove(kind)?.cancel();
    if (mounted) setState(() => _awaiting.remove(kind));
  }

  Future<void> _add(HomeWidgetKind kind) async {
    if (_awaiting.contains(kind) || (_placed?.contains(kind) ?? false)) return;
    unawaited(HapticFeedback.selectionClick());
    setState(() => _awaiting.add(kind));

    final shown = await ref.read(homeWidgetBridgeProvider).requestPin(kind);
    if (!mounted) return;

    if (!shown) {
      _settle(kind);
      AppSnack.show(
        context,
        AppLocalizations.of(context).widgetPinFailed(kAppName),
      );
      return;
    }

    // A declined prompt is a deliberate choice, so it gets no message.
    _giveUp[kind]?.cancel();
    _giveUp[kind] = Timer(HomeWidgetsCard.giveUpAfter, () async {
      await _refreshPlaced();
      _settle(kind);
    });
  }

  Widget _trailing(
    AppLocalizations l10n,
    HomeWidgetKind kind,
    ColorScheme scheme,
  ) {
    if (_placed?.contains(kind) ?? false) {
      return Semantics(
        label: l10n.widgetOnHomeScreen,
        excludeSemantics: true,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 112),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded, size: 18, color: scheme.primary),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.widgetAdded,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      );
    }
    if (_awaiting.contains(kind)) {
      return Semantics(
        label: l10n.widgetConfirming,
        excludeSemantics: true,
        child: const SizedBox(
          width: 20,
          height: 20,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      );
    }
    return Semantics(
      label: l10n.widgetAddToHome,
      excludeSemantics: true,
      child: const Icon(Icons.add_circle_outline),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final canPin = ref.watch(widgetPinSupportedProvider).value ?? false;
    if (!canPin) {
      // iOS never lets an app add its own widget; older Android launchers may not either.
      return SettingsNote(
        defaultTargetPlatform == TargetPlatform.iOS
            ? l10n.widgetIosNote(kAppName)
            : l10n.widgetAndroidNote(kAppName),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Column(
        children: [
          for (var i = 0; i < _rows.length; i++) ...[
            if (i > 0) const SettingsDivider(),
            SettingsNavRow(
              icon: _rows[i].$2,
              title: _rowTitle(l10n, _rows[i].$1),
              trailing: _trailing(l10n, _rows[i].$1, scheme),
              onTap: () => _add(_rows[i].$1),
            ),
          ],
        ],
      ),
    );
  }
}
