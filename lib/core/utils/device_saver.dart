import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/l10n/app_localizations.dart';

enum SaveOutcome { saved, cancelled }

/// "Save to device": the user picks where the file goes.
///
/// Android streams the file through a native channel with a truncating write, so Replace works.
/// Other platforms use the file_picker save screen.
class DeviceSaver {
  DeviceSaver._();

  static const MethodChannel _channel = MethodChannel('snappaper/save');
  static bool _busy = false;

  /// True while a save screen is open; a second tap must not start another.
  static bool get busy => _busy;

  /// Saves either the file at [path] or [bytes] under [name]. Throws on
  /// failure; returns [SaveOutcome.cancelled] when the user backs out.
  static Future<SaveOutcome> save({
    String? path,
    Uint8List? bytes,
    required String name,
    required String mime,
    AppLocalizations? l10n,
  }) async {
    assert(path != null || bytes != null);
    final resolved = l10n ?? lookupSafeAppLocalizations(null);
    if (_busy) throw StateError(resolved.commonSaveInProgress);
    _busy = true;
    File? temp;
    try {
      if (Platform.isAndroid) {
        var source = path;
        if (source == null) {
          final dir = await getTemporaryDirectory();
          temp = File(
            '${dir.path}/save_${DateTime.now().microsecondsSinceEpoch}.tmp',
          );
          await temp.writeAsBytes(bytes!, flush: true);
          source = temp.path;
        }
        final String? saved;
        try {
          saved = await _channel.invokeMethod<String>('saveFile', {
            'path': source,
            'name': name,
            'mime': mime,
          });
        } on PlatformException catch (e) {
          throw StateError(switch (e.code) {
            'busy' => resolved.commonSaveInProgress,
            'bad_args' => resolved.errorFileNotFound,
            'no_picker' => resolved.errorNoFilePicker,
            'write_failed' => resolved.errorFileIo,
            _ => resolved.errorSystem,
          });
        }
        return saved == null ? SaveOutcome.cancelled : SaveOutcome.saved;
      }
      final data = bytes ?? await File(path!).readAsBytes();
      final saved = await FilePicker.saveFile(
        dialogTitle: resolved.commonSaveToDevice,
        fileName: name,
        bytes: data,
        mimeType: mime,
      );
      return saved == null ? SaveOutcome.cancelled : SaveOutcome.saved;
    } finally {
      _busy = false;
      try {
        await temp?.delete();
      } catch (_) {}
    }
  }
}
