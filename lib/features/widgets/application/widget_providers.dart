import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleListener;
import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Whether this launcher can add a widget from inside the app.
final widgetPinSupportedProvider = FutureProvider<bool>(
  (ref) => ref.watch(homeWidgetBridgeProvider).canPin(),
);

/// Keeps the widgets in step with the library. Watched once from the app root.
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
  final bridge = ref.watch(homeWidgetBridgeProvider);
  Timer? timer;
  Timer? lateCheck;

  Future<void> push({required bool force}) async {
    final docs = ref.read(documentsProvider).value;
    if (docs == null) return;
    final includeRecent = await bridge.recentWidgetPlaced();
    await bridge.sync(
      WidgetSnapshot.fromDocuments(docs, includeRecent: includeRecent),
      force: force,
    );
  }

  void schedule({bool force = false}) {
    timer?.cancel();
    timer = Timer(
      const Duration(milliseconds: 600),
      () => unawaited(push(force: force)),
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

  ref.listen(documentsProvider, (_, _) => schedule(), fireImmediately: true);
  ref.onDispose(() {
    timer?.cancel();
    lateCheck?.cancel();
    lifecycle.dispose();
  });
});
