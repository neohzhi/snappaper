import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens this app's own page in the system Settings, where a permission that
/// was turned off can be switched back on.
///
/// Android uses a small native channel (the "App info" screen has no web
/// address). iOS has a documented `app-settings:` address that url_launcher
/// opens.
class AppSettings {
  AppSettings._();

  static const MethodChannel _channel = MethodChannel('snappaper/system');

  /// Returns false when Settings could not be opened, so the caller can say
  /// where to find it instead.
  static Future<bool> open() async {
    try {
      if (Platform.isAndroid) {
        return await _channel.invokeMethod<bool>('openAppSettings') ?? false;
      }
      if (Platform.isIOS) {
        return await launchUrl(Uri.parse('app-settings:'));
      }
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
    return false;
  }
}
