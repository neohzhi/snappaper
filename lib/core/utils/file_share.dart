import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:snappaper/core/utils/default_share_origin.dart';

/// One file to hand to another app: where it lives, the name the receiver
/// should see, and its type.
class ShareItem {
  const ShareItem(this.path, this.name, this.mime);
  final String path;
  final String name;
  final String mime;
}

/// The single place the app shares files and text.
///
/// share_plus ignores `XFile(name: ...)` for files on Android and iOS: Android
/// copies the file into `cache/share_plus/<file name on disk>` and the receiver
/// sees that name. Our PDFs are all stored as `document.pdf`, so shared PDFs
/// would get one name and overwrite each other in that cache folder. So each
/// file is copied under its wanted, unique name into a private temp folder and
/// that copy is shared.
///
/// The folders start with `share_`, are removed by [TempCleaner] and by the
/// next share, and must outlive the call because the target app reads the file
/// after the sheet closes.
class FileShare {
  FileShare._();

  static bool _busy = false;

  /// Longest file name in UTF-8 bytes. Android and iOS file systems allow 255
  /// bytes; 200 leaves room for " (2)" and the extension. Counting bytes (not
  /// characters) matters for Chinese, Arabic or emoji titles.
  static const int _maxNameBytes = 200;

  /// Turns a title into a file name that every platform and receiving app
  /// accepts: no separators or control characters, no leading or trailing
  /// dots or spaces, never empty, never longer than the file system allows.
  static String safeBaseName(String name, {String fallback = 'document'}) {
    var t = name
        .replaceAll(RegExp(r'[\\/:*?"<>|\u0000-\u001F\u007F]'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim()
        .replaceAll(RegExp(r'^[. ]+|[. ]+$'), '');
    t = _truncateBytes(t, _maxNameBytes - 12).trim();
    t = t.replaceAll(RegExp(r'[. ]+$'), '');
    return t.isEmpty ? fallback : t;
  }

  /// Makes [wanted] a safe name that ends in [ext] (without the dot), keeping an
  /// extension it already has.
  static String withExtension(
    String wanted,
    String ext, {
    String fallback = 'document',
  }) {
    final suffix = '.${ext.toLowerCase()}';
    final base = wanted.toLowerCase().endsWith(suffix)
        ? wanted.substring(0, wanted.length - suffix.length)
        : wanted;
    return '${safeBaseName(base, fallback: fallback)}$suffix';
  }

  /// "Title_1.jpg" for a few pages, "Title_01.jpg" from 10 pages and
  /// "Title_001.jpg" from 100, so the pages sort in order in any file list.
  /// A single page is just "Title.jpg".
  static String pageName(
    String base,
    int index,
    int count,
    String ext, {
    String fallback = 'document',
  }) {
    final safe = safeBaseName(base, fallback: fallback);
    if (count <= 1) return withExtension(safe, ext, fallback: fallback);
    final width = count.toString().length;
    final n = (index + 1).toString().padLeft(width, '0');
    return withExtension('${safe}_$n', ext, fallback: fallback);
  }

  /// Shares [items] under their own names. Two items with the same name get
  /// " (2)", " (3)" ... so none replaces another. Throws
  /// [FileSystemException] if a source file is gone, and ignores a second call
  /// while a share is being set up (double taps).
  static Future<ShareResult?> share(
    List<ShareItem> items, {
    String? text,
    String? subject,
  }) async {
    if (items.isEmpty) return null;
    if (_busy) return null;
    _busy = true;
    try {
      await _removeOldFolders();
      final files = <XFile>[];
      Directory? dir;
      final used = <String>{};
      for (final item in items) {
        final source = File(item.path);
        if (!await source.exists()) {
          throw FileSystemException('The file is no longer there', item.path);
        }
        var path = item.path;
        try {
          dir ??= await (await getTemporaryDirectory()).createTemp('share_');
          final name = _unique(item.name, used);
          path = (await source.copy('${dir.path}/$name')).path;
        } on FileSystemException {
          // Out of space or no temp folder: share the original rather than
          // fail; only the name is lost.
        }
        files.add(XFile(path, mimeType: item.mime));
      }
      return await SharePlus.instance.share(
        ShareParams(
          files: files,
          text: _nonEmpty(text),
          subject: _nonEmpty(subject),
          sharePositionOrigin: defaultShareOrigin(),
        ),
      );
    } finally {
      _busy = false;
    }
  }

  /// Shares plain text. share_plus throws on empty text, so blank text is
  /// ignored; returns false then.
  static Future<bool> shareText(String text, {String? subject}) async {
    final t = _nonEmpty(text);
    if (t == null) return false;
    if (_busy) return true;
    _busy = true;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: t,
          subject: _nonEmpty(subject),
          sharePositionOrigin: defaultShareOrigin(),
        ),
      );
      return true;
    } finally {
      _busy = false;
    }
  }

  /// A copy of [path] named [name] in a folder of its own, for apps that open
  /// a file and then show or re-share its name. The folder is fixed per [key]
  /// (for example the document id), so opening the same document again
  /// overwrites one copy instead of piling up a new one every time.
  static Future<String> namedCopy(
    String path,
    String name, {
    required String key,
  }) async {
    try {
      final tmp = await getTemporaryDirectory();
      final dir = Directory(
        '${tmp.path}/share_open_${key.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_')}',
      );
      if (await dir.exists()) await dir.delete(recursive: true);
      await dir.create(recursive: true);
      return (await File(path).copy('${dir.path}/$name')).path;
    } catch (_) {
      return path;
    }
  }

  /// Removes `share_` folders (not `share_open_`) older than an hour, so large
  /// PDFs do not pile up between app starts.
  static Future<void> _removeOldFolders() async {
    try {
      final tmp = await getTemporaryDirectory();
      final cutoff = DateTime.now().subtract(const Duration(hours: 1));
      await for (final e in tmp.list()) {
        final n = e.path.split(Platform.pathSeparator).last;
        if (!n.startsWith('share_') || n.startsWith('share_open_')) continue;
        try {
          if ((await e.stat()).modified.isBefore(cutoff)) {
            await e.delete(recursive: true);
          }
        } catch (_) {}
      }
    } catch (_) {}
  }

  static String? _nonEmpty(String? s) {
    final t = s?.trim();
    return (t == null || t.isEmpty) ? null : s;
  }

  static String _truncateBytes(String s, int maxBytes) {
    if (utf8.encode(s).length <= maxBytes) return s;
    final out = StringBuffer();
    var bytes = 0;
    for (final r in s.runes) {
      final c = String.fromCharCode(r);
      final b = utf8.encode(c).length;
      if (bytes + b > maxBytes) break;
      out.write(c);
      bytes += b;
    }
    return out.toString();
  }

  static String _unique(String name, Set<String> used) {
    var candidate = name;
    final dot = name.lastIndexOf('.');
    final stem = dot <= 0 ? name : name.substring(0, dot);
    final ext = dot <= 0 ? '' : name.substring(dot);
    var n = 2;
    while (!used.add(candidate.toLowerCase())) {
      candidate = '$stem ($n)$ext';
      n++;
    }
    return candidate;
  }
}
