import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/platform/launch_action.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

final launchActionServiceProvider = Provider<LaunchActionService>((ref) {
  final service = LaunchActionService();
  ref.onDispose(service.dispose);
  return service;
});

final homeWidgetBridgeProvider = Provider<HomeWidgetBridge>(
  (ref) => HomeWidgetBridge(),
);

/// Whether the widgets may show document titles. Off by default: a home screen
/// is seen by more people than the app is, and scans are often IDs and
/// contracts.
final showRecentOnWidgetsProvider =
    NotifierProvider<ShowRecentOnWidgetsController, bool>(
      ShowRecentOnWidgetsController.new,
    );

class ShowRecentOnWidgetsController extends Notifier<bool> {
  static const key = 'widget_show_recent';

  @override
  bool build() => ref.read(sharedPreferencesProvider).getBool(key) ?? false;

  void set(bool value) {
    if (value == state) return;
    state = value;
    ref.read(sharedPreferencesProvider).setBool(key, value);
  }
}

/// Whether this launcher can add a widget from inside the app.
final widgetPinSupportedProvider = FutureProvider<bool>(
  (ref) => ref.read(homeWidgetBridgeProvider).canPin(),
);

/// Keeps the widgets in step with the library. Watched once from the app root.
///
/// Waits a moment after the last change so a burst (an import finishing page by
/// page) becomes a single update. A deleted document is gone from the widgets
/// as soon as it leaves the library list, which includes the Undo window.
final widgetSyncProvider = Provider<void>((ref) {
  final bridge = ref.watch(homeWidgetBridgeProvider);
  Timer? timer;

  void schedule() {
    timer?.cancel();
    timer = Timer(const Duration(milliseconds: 600), () {
      final docs = ref.read(documentsProvider).value;
      if (docs == null) return;
      unawaited(
        bridge.sync(
          WidgetSnapshot.fromDocuments(
            docs,
            showRecent: ref.read(showRecentOnWidgetsProvider),
          ),
        ),
      );
    });
  }

  ref.listen(documentsProvider, (_, _) => schedule(), fireImmediately: true);
  ref.listen(showRecentOnWidgetsProvider, (_, _) => schedule());
  ref.onDispose(() => timer?.cancel());
});
