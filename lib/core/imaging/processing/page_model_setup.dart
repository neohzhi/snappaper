import 'dart:io';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter/services.dart' show rootBundle;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';

/// Main isolate, once at start: picks the model file for [PageModelRuntime].
/// Order: `<app support>/page_model/override.tflite` (put a file there to try a
/// new model without rebuilding the app), then the bundled
/// [PageModelRuntime.assetPath] (copied to a file because worker isolates
/// cannot read assets). On any problem no model is set and the classical
/// detector is used alone.
class PageModelSetup {
  PageModelSetup._();

  static bool _sameBytes(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static Future<String?> _buildId() async {
    try {
      final info = await PackageInfo.fromPlatform();
      return '${info.version}+${info.buildNumber}';
    } catch (_) {
      return null;
    }
  }

  static Future<void> prepare() async {
    try {
      final base = await getApplicationSupportDirectory();
      final dir = Directory('${base.path}/page_model')
        ..createSync(recursive: true);
      final override = File('${dir.path}/override.tflite');
      if (override.existsSync() && override.lengthSync() > 0) {
        PageModelRuntime.modelPath = override.path;
        return;
      }
      final bundled = File('${dir.path}/bundled.tflite');
      final marker = File('${dir.path}/bundled.version');
      // The copy only changes with a new build, so skip reading and comparing 6 MB at launch.
      // Debug builds still compare content (a retrained model keeps its version).
      final build = await _buildId();
      if (!kDebugMode &&
          build != null &&
          bundled.existsSync() &&
          bundled.lengthSync() > 0 &&
          marker.existsSync() &&
          marker.readAsStringSync() == build) {
        PageModelRuntime.modelPath = bundled.path;
        return;
      }
      final data = await rootBundle.load(PageModelRuntime.assetPath);
      final bytes = data.buffer.asUint8List(
        data.offsetInBytes,
        data.lengthInBytes,
      );
      // Compared by content: a retrained model of the same architecture has the
      // same size, and the old copy used to be kept after an app update.
      if (!bundled.existsSync() ||
          !_sameBytes(bundled.readAsBytesSync(), bytes)) {
        bundled.writeAsBytesSync(bytes, flush: true);
      }
      if (build != null) marker.writeAsStringSync(build, flush: true);
      PageModelRuntime.modelPath = bundled.path;
    } catch (_) {
      PageModelRuntime.modelPath = null;
    }
  }
}
