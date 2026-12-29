import 'dart:convert';

import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, visibleForTesting;
import 'package:flutter/services.dart';
import 'package:home_widget/home_widget.dart';
import 'package:snappaper/core/utils/swallow.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

enum HomeWidgetKind { quick, library, recent }

/// Whether this build contains the iOS WidgetKit extension.
///
/// The `SnappaperWidgets` target (sources in `ios/SnappaperWidgets/`) is part of the
/// Xcode project, so iOS has widgets to update and to offer in Settings. Set this
/// back to false only if the extension is removed from the project.
const bool kIosWidgetExtensionBuilt = true;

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
  String? _lastLocale;
  bool _recentPlaced = false;

  /// Whether the Recent scans widget is on a home screen. When the launcher
  /// cannot say, the last known answer stands (false before the first one), so
  /// titles are never shared on a guess.
  Future<bool> recentWidgetPlaced() async {
    if (!homeWidgetsAvailable) return false;
    final placed = await placedKinds();
    if (placed != null) _recentPlaced = placed.contains(HomeWidgetKind.recent);
    return _recentPlaced;
  }

  /// Saves [snapshot] and redraws data-driven widgets, unless it is identical
  /// to the last one that got through. [force] sends it anyway: the widget
  /// side can drop titles by itself when its last Recent scans widget is
  /// removed, so a copy of what was sent before may no longer be what is
  /// stored. When [placed] is known, only placed data-driven widgets are
  /// asked to reload (the static quick-scan widget never reads the snapshot).
  Future<void> sync(
    WidgetSnapshot snapshot, {
    bool force = false,
    Set<HomeWidgetKind>? placed,
  }) async {
    if (!homeWidgetsAvailable) return;
    final json = jsonEncode(snapshot.toJson());
    if (!force && json == _lastSent) return;
    try {
      if (!_groupSet) {
        await HomeWidget.setAppGroupId(appGroupId);
        _groupSet = true;
      }
      final saved = await HomeWidget.saveWidgetData<String>(snapshotKey, json);
      if (saved != true) return;
      final reloadQuick = force || snapshot.localeTag != _lastLocale;
      _lastSent = json;
      _lastLocale = snapshot.localeTag;
      final kinds = reloadQuick
          ? HomeWidgetKind.values
          : const [HomeWidgetKind.library, HomeWidgetKind.recent];
      for (final kind in kinds) {
        if (placed != null && !placed.contains(kind)) continue;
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

  /// Removes the stored widget snapshot (including any shared document titles)
  /// and asks data-driven widgets to reload. Used by "Delete all my data".
  Future<void> clear() async {
    _lastSent = null;
    _lastLocale = null;
    _recentPlaced = false;
    if (!homeWidgetsAvailable) return;
    try {
      if (!_groupSet) {
        await HomeWidget.setAppGroupId(appGroupId);
        _groupSet = true;
      }
      await HomeWidget.saveWidgetData<String?>(snapshotKey, null);
      for (final kind in HomeWidgetKind.values) {
        try {
          await HomeWidget.updateWidget(
            qualifiedAndroidName: _android[kind],
            iOSName: _ios[kind],
          );
        } on PlatformException catch (e, st) {
          swallow('HomeWidgetBridge.clear.updateWidget(${kind.name})', e, st);
        }
      }
    } on MissingPluginException {
      // No native side here.
    } catch (e, st) {
      swallow('HomeWidgetBridge.clear', e, st);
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

  /// The kinds with at least one widget on a home screen, or `null` when the
  /// launcher cannot say. Display only: an unknown answer must never be read
  /// as "none placed".
  Future<Set<HomeWidgetKind>?> placedKinds() async {
    if (!homeWidgetsAvailable) return null;
    try {
      final installed = await HomeWidget.getInstalledWidgets();
      return {
        for (final kind in HomeWidgetKind.values)
          if (installed.any(
            (i) => defaultTargetPlatform == TargetPlatform.iOS
                ? i.iOSKind == _ios[kind]
                : sameProviderClass(i.androidClassName, _android[kind]!),
          ))
            kind,
      };
    } on MissingPluginException {
      return null;
    } catch (e, st) {
      swallow('HomeWidgetBridge.placedKinds', e, st);
      return null;
    }
  }

  /// Android reports a provider as `ComponentName.shortClassName`: relative to
  /// the app's package and starting with a dot (`.widget.RecentWidget`) when
  /// the class lives inside it, otherwise the full name.
  @visibleForTesting
  static bool sameProviderClass(String? reported, String qualified) {
    if (reported == null || reported.isEmpty) return false;
    if (reported == qualified) return true;
    final suffix = reported.startsWith('.') ? reported : '.$reported';
    return qualified.endsWith(suffix);
  }
}
