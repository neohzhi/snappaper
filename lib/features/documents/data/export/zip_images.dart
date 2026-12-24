import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:flutter/foundation.dart';
import 'package:snappaper/core/utils/file_share.dart';

String _extOf(String path) {
  final dot = path.lastIndexOf('.');
  if (dot == -1 || dot == path.length - 1) return 'jpg';
  return path.substring(dot + 1).toLowerCase();
}

/// Top level on purpose: a closure made inside a State method could drag the
/// whole State object into the isolate message.
Future<Uint8List> zipImagesInBackground(List<String> paths, String base) =>
    Isolate.run(() => _zipImages(paths, base));

/// Streams page images straight into a zip file at [outPath] off the UI thread.
Future<void> writeZipImagesInBackground(
  List<String> paths,
  String base,
  String outPath,
) {
  final copy = List<String>.of(paths);
  return Isolate.run(() => _writeZipImages(copy, base, outPath));
}

/// Zips page images (runs in a background isolate).
Uint8List _zipImages(List<String> paths, String base) {
  final archive = Archive();
  for (var i = 0; i < paths.length; i++) {
    archive.addFile(
      ArchiveFile.bytes(
        FileShare.pageName(base, i, paths.length, _extOf(paths[i])),
        File(paths[i]).readAsBytesSync(),
      ),
    );
  }
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

void _writeZipImages(List<String> paths, String base, String outPath) {
  final encoder = ZipFileEncoder();
  encoder.create(outPath, level: ZipFileEncoder.store);
  try {
    for (var i = 0; i < paths.length; i++) {
      encoder.addFileSync(
        File(paths[i]),
        FileShare.pageName(base, i, paths.length, _extOf(paths[i])),
        ZipFileEncoder.store,
      );
    }
  } finally {
    encoder.closeSync();
  }
}
