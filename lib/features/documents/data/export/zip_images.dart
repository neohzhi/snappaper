import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:snappaper/core/utils/file_share.dart';

/// Top level on purpose: a closure made inside a State method could drag the
/// whole State object into the isolate message.
Future<Uint8List> zipImagesInBackground(List<String> paths, String base) =>
    Isolate.run(() => _zipImages(paths, base));

/// Zips page images (runs in a background isolate).
Uint8List _zipImages(List<String> paths, String base) {
  final archive = Archive();
  for (var i = 0; i < paths.length; i++) {
    archive.addFile(
      ArchiveFile.bytes(
        FileShare.pageName(base, i, paths.length, 'jpg'),
        File(paths[i]).readAsBytesSync(),
      ),
    );
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}
