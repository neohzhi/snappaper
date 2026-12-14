import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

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

  // Drop a stale focus so the keyboard connection is rebuilt from scratch.
  if (node.hasFocus) node.unfocus();
  node.requestFocus();

  // Window focus can land a moment later, so ask for the keyboard again.
  await Future<void>.delayed(retryDelay);
  if (!isActive() || !node.hasFocus) return;
  await SystemChannels.textInput.invokeMethod<void>('TextInput.show');
}
