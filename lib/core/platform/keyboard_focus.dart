import 'dart:async';
import 'dart:ui' show PlatformDispatcher;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Whether the on-screen keyboard (or any bottom system inset) is showing.
///
/// Pass a [context] to read the view that context lives in; without one the
/// implicit view is used.
bool isKeyboardVisible([BuildContext? context]) {
  final view =
      (context == null ? null : View.maybeOf(context)) ??
      PlatformDispatcher.instance.implicitView;
  return (view?.viewInsets.bottom ?? 0) > 0;
}

/// Focuses [node] and makes sure the on-screen keyboard really comes up.
///
/// Two things make a plain `requestFocus()` unreliable when the app is opened
/// from a widget or shortcut:
///  * the tap can arrive before the window has input focus, so Android drops
///    the "show keyboard" request;
///  * a field that is already focused ignores `requestFocus()`, so the request
///    is never sent again after the system hid the keyboard.
///
/// [isActive] should return false once the owning screen is gone.
Future<void> focusWithKeyboard(
  FocusNode node, {
  required bool Function() isActive,
  Duration retryDelay = const Duration(milliseconds: 250),
}) async {
  // Wait until the app is resumed (up to ~1s) so Android accepts the request.
  for (var i = 0; i < 10; i++) {
    final state = WidgetsBinding.instance.lifecycleState;
    if (state == null || state == AppLifecycleState.resumed) break;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!isActive()) return;
  }
  // Let the screen finish laying out after the pages above it closed.
  await WidgetsBinding.instance.endOfFrame;
  if (!isActive()) return;

  // Focused and the keyboard is already up: nothing to do.
  if (node.hasFocus && isKeyboardVisible(node.context)) return;

  // Focused but no keyboard (stale focus): rebuild the connection from scratch.
  if (node.hasFocus) node.unfocus();
  node.requestFocus();

  // Window focus can land a moment later, so ask for the keyboard again.
  await Future<void>.delayed(retryDelay);
  if (!isActive() || !node.hasFocus) return;
  if (isKeyboardVisible(node.context)) return;
  await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
}

/// Makes Back and the keyboard behave the way people expect around a text
/// field that lives on a screen:
///
///  * Back while [focusNode] has focus only unfocuses it (the keyboard goes
///    away); it does not leave the screen or close the app. A further Back
///    then does what it normally does.
///  * When the keyboard is dismissed (its own button, the system Back, the app
///    going to the background), focus is released too. Without this the field
///    keeps a "ghost" focus with no keyboard, and the next Back would act on
///    the screen instead of feeling like a first press.
///
/// It sits next to any other `PopScope` on the screen; both are consulted, so
/// existing handlers (selection mode, unsaved changes) keep working.
class FocusBackScope extends StatefulWidget {
  const FocusBackScope({
    super.key,
    required this.focusNode,
    required this.child,
  });

  final FocusNode focusNode;
  final Widget child;

  @override
  State<FocusBackScope> createState() => _FocusBackScopeState();
}

class _FocusBackScopeState extends State<FocusBackScope>
    with WidgetsBindingObserver {
  bool _keyboardWasVisible = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeMetrics() {
    if (!mounted) return;
    final visible = isKeyboardVisible(context);
    if (_keyboardWasVisible && !visible && widget.focusNode.hasFocus) {
      widget.focusNode.unfocus();
    }
    _keyboardWasVisible = visible;
  }

  @override
  Widget build(BuildContext context) {
    // Only the PopScope rebuilds on focus changes, not the whole screen.
    return ListenableBuilder(
      listenable: widget.focusNode,
      child: widget.child,
      builder: (context, child) => PopScope(
        canPop: !widget.focusNode.hasFocus,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) widget.focusNode.unfocus();
        },
        child: child!,
      ),
    );
  }
}
