import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform;
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:snappaper/core/utils/swallow.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

enum HomeWidgetKind { quick, library, recent }

/// Whether this build contains the iOS WidgetKit extension.
///
/// The Swift sources in `ios/SnappaperWidgetsSource/` are not part of any Xcode
/// target yet, so on iOS there is no widget to update and nothing to offer. Set
/// this to true after adding the target (see `ios/WIDGETS_IOS.md`).
const bool kIosWidgetExtensionBuilt = false;

/// True where this build has home-screen widgets: Android always, iOS once
/// [kIosWidgetExtensionBuilt] is true. Settings shows its widget section, and
/// [HomeWidgetBridge.sync] does any work, only then.
bool get homeWidgetsAvailable =>
    defaultTargetPlatform == TargetPlatform.android ||
    (defaultTargetPlatform == TargetPlatform.iOS && kIosWidgetExtensionBuilt);

/// Sends the library summary to the home screen widgets and asks the launcher
/// to add them, using the home_widget plugin. Everything is best effort:
/// widgets are a convenience, so a failure is logged and never reaches the
/// person using the app. Where the plugin has no native side (tests,
/// desktop) every call quietly does nothing.
class HomeWidgetBridge {
  /// "group." + the iOS bundle id. Must match the App Group enabled on the
  /// Runner and widget extension targets in Xcode (the Swift widgets derive
  /// the same value). Android ignores it.
  static const String appGroupId = 'group.com.snappaper.app';

  /// The key the widgets read (WidgetStore.kt, Support.swift).
  static const String snapshotKey = 'snappaper.widget.snapshot';

  static const Map<HomeWidgetKind, String> _android = {
    HomeWidgetKind.quick: 'com.snappaper.app.widget.QuickActionsWidget',
    HomeWidgetKind.library: 'com.snappaper.app.widget.LibraryWidget',
    HomeWidgetKind.recent: 'com.snappaper.app.widget.RecentWidget',
  };

  /// WidgetKit `kind` strings of the Swift widgets.
  static const Map<HomeWidgetKind, String> _ios = {
    HomeWidgetKind.quick: 'QuickScanWidget',
    HomeWidgetKind.library: 'LibraryWidget',
    HomeWidgetKind.recent: 'RecentScansWidget',
  };

  bool _groupSet = false;
  String? _lastSent;

  /// Saves [snapshot] and redraws the widgets, unless it is identical to the
  /// last one that got through.
  Future<void> sync(WidgetSnapshot snapshot) async {
    if (!homeWidgetsAvailable) return;
    final json = jsonEncode(snapshot.toJson());
    if (json == _lastSent) return;
    try {
      if (!_groupSet) {
        await HomeWidget.setAppGroupId(appGroupId);
        _groupSet = true;
      }
      final saved = await HomeWidget.saveWidgetData<String>(snapshotKey, json);
      if (saved != true) return;
      _lastSent = json;
      for (final kind in HomeWidgetKind.values) {
        try {
          await HomeWidget.updateWidget(
            qualifiedAndroidName: _android[kind],
            iOSName: _ios[kind],
          );
        } on PlatformException catch (e, st) {
          // One widget missing (not added yet on some launchers) must not stop the rest.
          swallow('HomeWidgetBridge.updateWidget(${kind.name})', e, st);
        }
      }
    } on MissingPluginException {
      // No native side here.
    } catch (e, st) {
      swallow('HomeWidgetBridge.sync', e, st);
    }
  }

  /// Whether the launcher lets an app add a widget by itself (Android 8+ and a
  /// launcher that supports it). iOS never does.
  Future<bool> canPin() async {
    try {
      return await HomeWidget.isRequestPinWidgetSupported() ?? false;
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
      await HomeWidget.requestPinWidget(qualifiedAndroidName: _android[kind]);
      return true;
    } on MissingPluginException {
      return false;
    } catch (e, st) {
      swallow('HomeWidgetBridge.requestPin', e, st);
      return false;
    }
  }
}
