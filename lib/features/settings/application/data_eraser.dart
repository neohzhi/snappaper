import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:snappaper/core/utils/swallow.dart';

/// "Delete all my data": removes everything the app keeps on this device
/// (documents and their index, saved signatures, detector benchmark files and
/// every saved setting). Saved settings include the consent record, so the
/// consent screen appears again afterwards.
///
/// Folder and file names mirror `StorageService`, `SignatureStore` and
/// `BenchmarkStore`; `test/data_eraser_test.dart` keeps them in step.
class DataEraser {
  DataEraser({
    required this.prefs,
    required this.clearLibrary,
    Future<Directory> Function()? documentsDirectory,
  }) : _documentsDirectory =
           documentsDirectory ?? getApplicationDocumentsDirectory;

  final SharedPreferences prefs;

  /// Empties the library database.
  final Future<void> Function() clearLibrary;
  final Future<Directory> Function() _documentsDirectory;

  static const folders = ['scans', 'signatures', 'detector_benchmark'];

  /// Returns true only when every step worked. A step that fails does not stop
  /// the others, so a retry has less left to do.
  Future<bool> eraseAll() async {
    var ok = true;
    try {
      final root = await _documentsDirectory();
      for (final name in folders) {
        final dir = Directory('${root.path}/$name');
        try {
          if (await dir.exists()) await dir.delete(recursive: true);
        } catch (e, st) {
          swallow('DataEraser.folder($name)', e, st);
          ok = false;
        }
      }
    } catch (e, st) {
      swallow('DataEraser.root', e, st);
      ok = false;
    }
    try {
      await clearLibrary();
    } catch (e, st) {
      swallow('DataEraser.library', e, st);
      ok = false;
    }
    try {
      if (!await prefs.clear()) ok = false;
    } catch (e, st) {
      swallow('DataEraser.prefs', e, st);
      ok = false;
    }
    return ok;
  }
}
