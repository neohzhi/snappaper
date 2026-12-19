import 'dart:async';

import 'package:flutter/services.dart';

/// A file another app opened or shared with Snappaper, already copied into
/// the app's own temporary storage (see IncomingFiles.kt).
class IncomingFile {
  const IncomingFile({required this.path, required this.name});
  final String path;
  final String name;
}

/// Everything from one "Open with" / "Share to": the files, and plain-language
/// notes about files that could not be copied (too large, empty, unreadable).
class IncomingBatch {
  const IncomingBatch({this.files = const [], this.notices = const []});
  final List<IncomingFile> files;
  final List<String> notices;

  bool get isEmpty => files.isEmpty && notices.isEmpty;

  /// Reads what the Android side sends. Anything malformed is skipped rather
  /// than guessed at; null when nothing usable is left.
  static IncomingBatch? fromChannel(Object? raw) {
    if (raw is! List) return null;
    final files = <IncomingFile>[];
    final notices = <String>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final path = item['path'];
      final name = item['name'];
      final error = item['error'];
      if (path is String && path.isNotEmpty && name is String) {
        files.add(IncomingFile(path: path, name: name));
      } else if (error is String && error.isNotEmpty) {
        notices.add(error);
      }
    }
    final batch = IncomingBatch(files: files, notices: notices);
    return batch.isEmpty ? null : batch;
  }
}

/// Receives files opened or shared from other apps: the ones that started the
/// app ([attach]) and later ones while it runs ([batches]). Without the
/// Android side (tests, desktop) it is a quiet no-op.
class IncomingFilesService {
  static const MethodChannel _channel = MethodChannel('snappaper/incoming');

  final StreamController<IncomingBatch> _controller =
      StreamController<IncomingBatch>.broadcast();

  Stream<IncomingBatch> get batches => _controller.stream;

  /// Starts listening, then returns what arrived before the app was ready
  /// (listening first, so nothing arriving in between is lost).
  Future<List<IncomingBatch>> attach() async {
    _channel.setMethodCallHandler(_onCall);
    try {
      final raw = await _channel.invokeMethod<List<Object?>>('takeInitial');
      return [
        for (final item in raw ?? const <Object?>[])
          ?IncomingBatch.fromChannel(item),
      ];
    } on MissingPluginException {
      return const [];
    } on PlatformException {
      return const [];
    }
  }

  Future<void> _onCall(MethodCall call) async {
    if (call.method != 'files') return;
    final batch = IncomingBatch.fromChannel(call.arguments);
    if (batch != null && !_controller.isClosed) _controller.add(batch);
  }

  void dispose() {
    _channel.setMethodCallHandler(null);
    _controller.close();
  }
}
