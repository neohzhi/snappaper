import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/platform/launch_action.dart';
import 'package:snappaper/features/consent/consent_provider.dart';
import 'package:snappaper/features/consent/start_destination.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

class _WidgetSyncBumpNotifier extends Notifier<int> {
  @override
  int build() => 0;
  void bump() => state++;
}

/// Incremented when a newly placed widget needs a forced snapshot push.
final widgetSyncBumpProvider = NotifierProvider<_WidgetSyncBumpNotifier, int>(
  _WidgetSyncBumpNotifier.new,
);

final launchActionServiceProvider = Provider<LaunchActionService>((ref) {
  final service = LaunchActionService();
  ref.onDispose(service.dispose);
  return service;
});

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (ref) => HomeWidgetBridge(),
);

/// Whether this launcher can add a widget from inside the app.
final widgetPinSupportedProvider = FutureProvider<bool>(
  (ref) => ref.watch(homeWidgetBridgeProvider).canPin(),
);

/// Keeps the widgets in step with the library. Watched inside HomeScreen
/// (behind ConsentGate) and gated on consent so no database read or widget
/// export runs before Terms & Privacy acceptance.
///
/// Waits a moment after the last change so a burst (an import finishing page by
/// page) becomes a single update. A deleted document is gone from the widgets
/// as soon as it leaves the library list, which includes the Undo window.
///
/// Titles go out only while the Recent scans widget is on a home screen. The
/// widget can be added or removed while the app is closed, so the app also
/// re-checks when it returns to the foreground, once more shortly after
/// because launchers can report a new widget late.
final widgetSyncProvider = Provider<void>((ref) {
  final consent = ref.watch(consentProvider);
  if (resolveStart(consent, currentVersion: kTermsVersion) !=
      StartDestination.app) {
    return;
  }
  final bridge = ref.watch(homeWidgetBridgeProvider);
  Timer? timer;
  Timer? lateCheck;
  var pendingForce = false;

  Future<void> push({required bool force}) async {
    final docs = ref.read(documentsProvider).value;
    if (docs == null) return;
    final useForce = force || pendingForce;
    pendingForce = false;
    final placed = await bridge.placedKinds();
    final includeRecent = placed != null
        ? placed.contains(HomeWidgetKind.recent)
        : await bridge.recentWidgetPlaced();
    final localeState = ref.read(localeProvider);
    await bridge.sync(
      WidgetSnapshot.fromDocuments(
        docs,
        includeRecent: includeRecent,
        untitled: localeState.l10n.widgetUntitledScan,
        localeTag: localeState.overrideLocale?.toLanguageTag(),
      ),
      force: useForce,
      placed: placed,
    );
  }

  void schedule({bool force = false}) {
    pendingForce = pendingForce || force;
    timer?.cancel();
    timer = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(push(force: false)),
    );
  }

  final lifecycle = AppLifecycleListener(
    onResume: () {
      schedule(force: true);
      lateCheck?.cancel();
      lateCheck = Timer(
        const Duration(milliseconds: 2500),
        () => unawaited(push(force: false)),
      );
    },
  );

  ref.listen(widgetSyncBumpProvider, (_, _) => schedule(force: true));
  ref.listen(localeProvider, (_, _) => schedule(force: true));
  ref.listen(documentsProvider, (_, _) => schedule(), fireImmediately: true);
  ref.onDispose(() {
    timer?.cancel();
    lateCheck?.cancel();
    lifecycle.dispose();
  });
});
