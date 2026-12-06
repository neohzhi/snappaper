import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:snappaper/core/platform/launch_action.dart';
import 'package:snappaper/core/utils/swallow.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

enum HomeWidgetKind { quick, library, recent }

/// Sends the library summary to the Android widgets and asks the launcher to
/// add them. Everything is best effort: widgets are a convenience, so a
/// failure here is logged and never reaches the person using the app. On
/// platforms without the channel every call quietly does nothing.
class HomeWidgetBridge {
  HomeWidgetBridge({MethodChannel? channel})
    : _channel = channel ?? const MethodChannel(LaunchActionService.channelName);

  final MethodChannel _channel;
  String? _lastSent;

  /// Pushes [snapshot] unless it is identical to the last one that got through.
  Future<void> sync(WidgetSnapshot snapshot) async {
    final json = jsonEncode(snapshot.toJson());
    if (json == _lastSent) return;
    try {
      final ok = await _channel.invokeMethod<bool>('sync', json);
      if (ok == true) _lastSent = json;
    } on MissingPluginException {
      // Not Android.
    } catch (e, st) {
      swallow('HomeWidgetBridge.sync', e, st);
    }
  }

  /// Whether the launcher lets an app add a widget by itself (Android 8+ and a
  /// launcher that supports it).
  Future<bool> canPin() async {
    try {
      return await _channel.invokeMethod<bool>('canPin') ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      swallow('HomeWidgetBridge.canPin', e, st);
      return false;
    }
  }

  /// Shows the launcher's own "add widget" prompt. False when it could not be
  /// shown.
  Future<bool> requestPin(HomeWidgetKind kind) async {
    try {
      return await _channel.invokeMethod<bool>('pin', kind.name) ?? false;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      swallow('HomeWidgetBridge.requestPin', e, st);
      return false;
    }
  }
}
