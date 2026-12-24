import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The one way the app shows a short notice ("Signature added", errors...).
///
/// Notices float as rounded cards just above whatever sits at the bottom of
/// the screen, never over it. A real `Scaffold.bottomNavigationBar` or
/// floating button is cleared automatically by the Scaffold. Bars that are
/// part of the screen's body (editor toolbars, the camera shutter row, the
/// thumbnail strip) are not known to the Scaffold, so pass their keys in
/// [above] and the notice is lifted over the tallest of them.
///
/// Dismissal does not rely on Flutter's own snack bar timer alone. That timer
/// is started from the messenger's build, and it can be lost when a route is
/// pushed while the notice is animating in (opening Filter, Adjust, Crop...),
/// which left the notice on screen for good. So every notice also gets a
/// watchdog that hides it, then force-removes it, and [observer] clears a
/// notice when a new full screen is opened over it. Add [observer] to
/// `MaterialApp.navigatorObservers`.
class AppSnack {
  const AppSnack._();

  /// Clears the current notice whenever a full-screen route is pushed.
  static final NavigatorObserver observer = _SnackRouteObserver();

  static const double _gap = 12;
  static const double _side = 16;

  /// Margin for the entry animation Flutter plays before its own timer starts.
  static const Duration _hideGrace = Duration(milliseconds: 350);

  /// Extra time after the hide before the notice is removed outright.
  static const Duration _removeGrace = Duration(milliseconds: 1200);

  /// The notice that carries a pending Undo. Other notices wait for it and a
  /// new screen does not clear it, so the Undo window is never cut short.
  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason>? _held;

  static Timer? _hideTimer;
  static Timer? _removeTimer;
  static int _serial = 0;

  static void _cancelTimers() {
    _hideTimer?.cancel();
    _removeTimer?.cancel();
    _hideTimer = null;
    _removeTimer = null;
  }

  static ScaffoldFeatureController<SnackBar, SnackBarClosedReason> show(
    BuildContext context,
    String message, {
    String? actionLabel,
    VoidCallback? onAction,
    Duration duration = const Duration(seconds: 4),
    List<GlobalKey> above = const [],
    bool protect = false,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    final held = _held;
    if (held != null && !protect) {
      held.closed.whenComplete(() {
        if (context.mounted) {
          show(
            context,
            message,
            actionLabel: actionLabel,
            onAction: onAction,
            duration: duration,
            above: above,
          );
        }
      });
      return held;
    }
    // Replace, don't queue: a stale notice must never sit in front of (or
    // block) the new one.
    _cancelTimers();
    messenger.removeCurrentSnackBar();
    final controller = messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: EdgeInsets.fromLTRB(
          _side,
          0,
          _side,
          _gap + _clearance(context, above),
        ),
        duration: duration,
        content: Text(message),
        action: actionLabel == null
            ? null
            : SnackBarAction(label: actionLabel, onPressed: onAction ?? () {}),
      ),
    );

    if (protect) {
      _held = controller;
      controller.closed.whenComplete(() {
        if (identical(_held, controller)) _held = null;
      });
    }

    // Screen-reader users keep notices that carry an action until they act.
    final keepForA11y =
        actionLabel != null && MediaQuery.accessibleNavigationOf(context);
    if (!keepForA11y) {
      final id = ++_serial;
      var closed = false;
      controller.closed.whenComplete(() => closed = true);
      bool stale() => closed || id != _serial;

      _hideTimer = Timer(duration + _hideGrace, () {
        if (stale()) return;
        messenger.hideCurrentSnackBar(reason: SnackBarClosedReason.timeout);
      });
      _removeTimer = Timer(duration + _hideGrace + _removeGrace, () {
        if (stale()) return;
        // hideCurrentSnackBar is a no-op when the animation state is stuck;
        // removing is not.
        messenger.removeCurrentSnackBar(reason: SnackBarClosedReason.timeout);
      });
    }
    return controller;
  }

  /// How far to lift the notice above the Scaffold's own resting place.
  ///
  /// A floating notice already rests above the system navigation area (the
  /// gesture bar or the 3 buttons), so only the part of the screen between
  /// that line and the highest top edge among [keys] is added. Counting the
  /// system inset again would leave the notice floating too high, and on
  /// every phone the inset is different. 0 when none of the keys is on
  /// screen.
  static double _clearance(BuildContext context, List<GlobalKey> keys) {
    final media = MediaQuery.of(context);
    final restingLine = media.size.height - media.viewPadding.bottom;
    var top = restingLine;
    for (final key in keys) {
      final box = key.currentContext?.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize) {
        top = math.min(top, box.localToGlobal(Offset.zero).dy);
      }
    }
    return math.max(0, restingLine - top);
  }
}

class _SnackRouteObserver extends NavigatorObserver {
  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    // Dialogs and sheets are PopupRoutes: a notice may stay under them. A new
    // screen takes over the whole view, and the notice (and the bottom bar
    // it was lifted above) belongs to the screen that raised it.
    if (route is! PageRoute || previousRoute == null) return;
    if (AppSnack._held != null) return; // a pending Undo must stay
    final ctx = navigator?.context;
    if (ctx == null) return;
    final messenger = ScaffoldMessenger.maybeOf(ctx);
    if (messenger == null) return;
    AppSnack._cancelTimers();
    messenger.removeCurrentSnackBar(reason: SnackBarClosedReason.hide);
  }
}
