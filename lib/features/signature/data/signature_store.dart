import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

/// A signature the user drew once and saved for reuse.
class SavedSignature {
  const SavedSignature({required this.path, required this.savedAt});

  /// Transparent PNG.
  final String path;
  final DateTime savedAt;
}

/// Keeps drawn signatures as transparent PNGs in the app's private storage
/// (never in the gallery or the shared downloads folder).
class SignatureStore {
  static const int maxSignatures = 6;

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/signatures');
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Newest first.
  Future<List<SavedSignature>> list() async {
    final dir = await _dir();
    final out = <SavedSignature>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.png')) {
        out.add(
          SavedSignature(
            path: entity.path,
            savedAt: (await entity.stat()).modified,
          ),
        );
      }
    }
    out.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return out;
  }

  Future<SavedSignature> save(Uint8List png) async {
    final dir = await _dir();
    final file = File(
      '${dir.path}/sig_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(png, flush: true);
    return SavedSignature(path: file.path, savedAt: DateTime.now());
  }

  Future<void> delete(SavedSignature s) async {
    try {
      final f = File(s.path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
  }
}
