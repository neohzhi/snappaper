import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/imaging/processing/signature_stamper.dart';
import 'package:snappaper/core/utils/swallow.dart';
import 'package:snappaper/features/documents/data/pdf_builder.dart';
import 'package:snappaper/features/documents/domain/page_edit.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';

/// (current, total) - 1-based, reported before each page is processed.
typedef ProgressCallback = void Function(int current, int total);

/// One page of a document: what's shown, plus its unfiltered source (if kept).
class _PageRef {
  const _PageRef(this.page, this.original, [this.source, this.edit]);
  final String page;
  final String? original;

  /// Enhance / signature / retouch record of this page (only meaningful when
  /// the page has a real original to rebuild from).
  final PageEdit? edit;

  /// Untouched photo this page was cut from (kept so it can be re-cropped).
  final PageSource? source;
}

class StorageService {
  static const String _metadataFileName = 'scanned_documents.json';

  /// All index writes in the app go through this queue, so two screens saving
  /// at once can never overwrite each other's changes (read-modify-write race).
  static Future<void> _queue = Future.value();

  Future<T> _serial<T>(Future<T> Function() action) {
    final done = Completer<T>();
    final previous = _queue;
    _queue = done.future.then((_) {}, onError: (_) {});
    previous.then((_) async {
      try {
        done.complete(await action());
      } catch (e, st) {
        done.completeError(e, st);
      }
    });
    return done.future;
  }

  Future<void> _mutateIndex(void Function(List<ScannedDocument> docs) change) {
    return _serial(() async {
      // Strict: a failed read must never be mistaken for an empty library,
      // otherwise saving would overwrite the whole index.
      final docs = await loadDocuments(strict: true);
      change(docs);
      await saveDocuments(docs);
    });
  }

  Future<Directory> _getAppDir() async {
    return await getApplicationDocumentsDirectory();
  }

  Future<File> _getMetadataFile() async {
    final dir = await _getAppDir();
    return File('${dir.path}/$_metadataFileName');
  }

  Future<Directory> _docFolder(String id) async {
    final appDir = await _getAppDir();
    return Directory('${appDir.path}/scans/$id');
  }

  /// ML Kit hands back plain paths, but be tolerant of `file://` URIs.
  String _toFilePath(String p) =>
      p.startsWith('file://') ? Uri.parse(p).toFilePath() : p;

  String _extensionOf(String path) {
    final dot = path.lastIndexOf('.');
    if (dot == -1) return 'jpg';
    final ext = path.substring(dot + 1).toLowerCase();
    return (ext == 'png' || ext == 'jpg' || ext == 'jpeg') ? ext : 'jpg';
  }

  Future<void> _tryDelete(String path) async {
    try {
      final f = File(path);
      if (await f.exists()) await f.delete();
    } catch (e, st) {
      swallow('StorageService.tryDelete', e, st);
    }
  }

  // ---- Metadata ----

  static bool _backedUp = false;

  Future<void> _backupIndex(File file) async {
    if (_backedUp) return;
    _backedUp = true;
    try {
      await file.copy(
        '${file.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}',
      );
    } catch (e, st) {
      swallow('StorageService.backupIndex', e, st);
    }
  }

  /// The next save writes the index without the entries that could not be
  /// read, and the one-per-launch backup above is easy to lose. So the raw JSON
  /// of every skipped entry is also kept in a file of its own, once, where it
  /// can be recovered later. Never throws: this must not make a read fail.
  Future<void> _keepSkipped(File indexFile, List<dynamic> raw) async {
    try {
      final side = File('${indexFile.path}.skipped.json');
      var kept = <dynamic>[];
      if (await side.exists()) {
        try {
          final old = jsonDecode(await side.readAsString());
          if (old is List) {
            kept = old;
          } else {
            throw const FormatException('Skipped sidecar is not a JSON list');
          }
        } catch (e, st) {
          swallow('StorageService.keepSkipped.read', e, st);
          // Preserve the unreadable sidecar before writing a fresh list.
          try {
            await side.rename(
              '${side.path}.corrupt-${DateTime.now().millisecondsSinceEpoch}',
            );
          } catch (backupErr, backupSt) {
            swallow('StorageService.keepSkipped.backup', backupErr, backupSt);
            return;
          }
        }
      }
      final known = {for (final e in kept) jsonEncode(e)};
      var added = false;
      for (final e in raw) {
        if (known.add(jsonEncode(e))) {
          kept.add(e);
          added = true;
        }
      }
      if (added) await side.writeAsString(jsonEncode(kept), flush: true);
    } catch (e, st) {
      swallow('StorageService.keepSkipped', e, st);
    }
  }

  /// Reads the library index. With [strict] (used before every write) any
  /// read or parse failure throws instead of returning an empty list, so a
  /// transient error can never wipe the saved library.
  Future<List<ScannedDocument>> loadDocuments({bool strict = false}) async {
    final file = await _getMetadataFile();
    if (!await file.exists()) return [];
    try {
      final content = await file.readAsString();
      if (content.trim().isEmpty) return [];
      final List<dynamic> jsonList = jsonDecode(content);
      final docs = <ScannedDocument>[];
      final skippedRaw = <dynamic>[];
      for (final item in jsonList) {
        try {
          docs.add(ScannedDocument.fromJson(item as Map<String, dynamic>));
        } catch (e) {
          // One damaged entry must not hide the rest of the library.
          skippedRaw.add(item);
          debugPrint('[StorageService] Skipped unreadable entry: $e');
        }
      }
      if (skippedRaw.isNotEmpty) {
        await _backupIndex(file);
        await _keepSkipped(file, skippedRaw);
      }
      return docs;
    } catch (e) {
      debugPrint('[StorageService] Could not read metadata: $e');
      await _backupIndex(file);
      if (strict) rethrow;
      return [];
    }
  }

  Future<void> saveDocuments(List<ScannedDocument> docs) async {
    final file = await _getMetadataFile();
    final tmp = File('${file.path}.tmp');
    // Write-then-rename so a crash mid-write can't leave truncated JSON.
    await tmp.writeAsString(
      jsonEncode(docs.map((doc) => doc.toJson()).toList()),
      flush: true,
    );
    await tmp.rename(file.path);
  }

  Future<ScannedDocument?> getDocument(String id) async {
    final docs = await loadDocuments();
    for (final d in docs) {
      if (d.id == id) return d;
    }
    return null;
  }

  /// Pages finish in the background, so an edit that rebuilds the whole
  /// document from an older copy could put unfinished pages back, and one that
  /// moves or deletes files could remove a photo that is being processed.
  /// Those edits wait until every page is done.
  static const String _stillProcessing =
      'Pages are still being enhanced. Try again in a moment.';

  void _requireSettled(ScannedDocument doc) {
    if (doc.isProcessing) throw StateError(_stillProcessing);
  }

  Future<void> _replaceInIndex(ScannedDocument updated) {
    return _mutateIndex((docs) {
      final index = docs.indexWhere((d) => d.id == updated.id);
      if (index == -1) return;
      // Backstop for the check above, on the copy that is really saved.
      if (docs[index].isProcessing) throw StateError(_stillProcessing);
      docs[index] = updated;
    });
  }

  // ---- Building blocks ----

  List<_PageRef> _refs(ScannedDocument d, [Iterable<int>? indices]) {
    final idx = indices ?? List<int>.generate(d.imagePaths.length, (i) => i);
    return [
      for (final i in idx)
        _PageRef(
          d.imagePaths[i],
          d.hasOriginals ? d.originalPaths[i] : null,
          _withPageFilter(d, i),
          d.hasOriginals ? d.editOf(i) : null,
        ),
    ];
  }

  /// A mixed-filter ('custom') document can't re-render a page's look from the
  /// document filter, so remember each page's own filter once it is merged.
  PageSource? _withPageFilter(ScannedDocument d, int i) {
    final src = d.sourceOf(i);
    if (src == null || d.filter == 'custom') return src;
    return src.copyWith(pageFilter: d.filter);
  }

  /// [doc]'s sources as a list aligned with its pages (nulls where missing).
  List<PageSource?> _alignedSources(ScannedDocument doc) => [
    for (var i = 0; i < doc.imagePaths.length; i++) doc.sourceOf(i),
  ];

  /// Stores nothing at all when no page has a source.
  List<PageSource?> _compact(List<PageSource?> s) =>
      s.every((e) => e == null) ? const [] : s;

  /// Filter to re-render page [src] with: the document's, or for mixed
  /// documents the one that page carried when it was merged.
  String _filterFor(ScannedDocument doc, PageSource? src) {
    if (doc.filter != 'custom') return doc.filter;
    final f = src?.pageFilter;
    return f != null && f != 'custom' ? f : ImageFilters.original;
  }

  /// Copies [refs] into [folder] under fresh unique names (so Flutter's image
  /// cache can never show a stale page). Originals are kept only if every page
  /// has one.
  Future<
    ({
      List<String> pages,
      List<String> originals,
      List<PageSource?> sources,
      List<PageEdit?> edits,
    })
  >
  _materialize(Directory folder, List<_PageRef> refs) async {
    final stamp = DateTime.now().microsecondsSinceEpoch;
    // Originals are kept when at least one page has one. A page without its
    // own (an older scan) stands in as its own original, so mixing it into a
    // merge no longer costs every other page its original.
    final keepOriginals = refs.any((r) => r.original != null);
    final pages = <String>[];
    final originals = <String>[];
    final sources = <PageSource?>[];
    final edits = <PageEdit?>[];
    for (var i = 0; i < refs.length; i++) {
      final r = refs[i];
      final pageDest =
          '${folder.path}/page_${stamp}_${i + 1}.${_extensionOf(r.page)}';
      await File(r.page).copy(pageDest);
      pages.add(pageDest);
      String? origDest;
      if (keepOriginals) {
        if (r.original == null || r.original == r.page) {
          origDest = pageDest;
        } else {
          origDest =
              '${folder.path}/orig_${stamp}_${i + 1}.${_extensionOf(r.original!)}';
          await File(r.original!).copy(origDest);
        }
        originals.add(origDest);
      }

      // The untouched photo travels with its page. It never changes, so a
      // file that already lives in [folder] is reused instead of copied.
      var src = r.source;
      if (src != null) {
        if (src.path == r.page) {
          src = src.copyWith(path: pageDest);
        } else if (origDest != null && src.path == r.original) {
          src = src.copyWith(path: origDest);
        } else if (!await File(src.path).exists()) {
          src = null;
        } else if (File(src.path).parent.path != folder.path) {
          final dest =
              '${folder.path}/src_${stamp}_${i + 1}.${_extensionOf(src.path)}';
          await File(src.path).copy(dest);
          src = src.copyWith(path: dest);
        }
      }
      sources.add(src);
      // Edits can only be undone from a real original, so a stand-in page
      // never carries one.
      edits.add(keepOriginals && r.original != null ? r.edit : null);
    }
    return (pages: pages, originals: originals, sources: sources, edits: edits);
  }

  /// Renders [filter] for each original, up to three pages at a time (each
  /// page runs in its own isolate, so this uses several CPU cores). If a page
  /// can't be filtered it falls back to its original rather than failing the
  /// whole document.
  Future<List<String>> _applyFilter(
    Directory folder,
    List<String> originals,
    String filter, {
    ProgressCallback? onProgress,
  }) async {
    if (filter == ImageFilters.original) return List<String>.of(originals);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final out = List<String>.filled(originals.length, '');
    var next = 0, done = 0;

    Future<void> worker() async {
      while (true) {
        final i = next++;
        if (i >= originals.length) return;
        final dest = '${folder.path}/page_${stamp}_${i + 1}.jpg';
        try {
          await ImageFilters.apply(originals[i], dest, filter);
          out[i] = dest;
        } catch (e) {
          debugPrint('[StorageService] Filter failed for page ${i + 1}: $e');
          out[i] = originals[i];
        }
        onProgress?.call(++done, originals.length);
      }
    }

    final workers = math.min(3, originals.length);
    await Future.wait([for (var k = 0; k < workers; k++) worker()]);
    return out;
  }

  /// Builds document.pdf from [pages]. Returns its path, or null on failure
  /// (e.g. an image format the PDF library can't embed).
  Future<String?> _buildPdf(
    Directory folder,
    List<String> pages, {
    String? title,
    bool deleteOnFail = true,
  }) async {
    final pdfPath = '${folder.path}/document.pdf';
    try {
      // A build that never ends must not leave a spinner on screen for ever.
      await PdfBuilder.buildFromImages(
        pages,
        pdfPath,
        title: title,
      ).timeout(const Duration(minutes: 4));
      return pdfPath;
    } catch (e) {
      debugPrint('[StorageService] PDF build failed: $e');
      if (deleteOnFail) await _tryDelete(pdfPath);
      return null;
    }
  }

  /// Edits no longer rebuild the PDF (slow for long documents, and often never
  /// needed). The stale file is dropped and [ensurePdf] makes a fresh one the
  /// first time somebody opens, shares or exports it.
  Future<String?> _dropPdf(Directory folder) async {
    await _tryDelete('${folder.path}/document.pdf');
    return null;
  }

  final Map<String, Future<ScannedDocument>> _pdfJobs = {};

  /// [doc] with an up-to-date PDF, building it from the pages if needed.
  Future<ScannedDocument> ensurePdf(ScannedDocument doc) {
    // A PDF of unfinished pages would be a PDF of the raw photos.
    if (doc.isProcessing) return Future.error(StateError(_stillProcessing));
    final path = doc.pdfPath;
    if (path != null && File(path).existsSync()) return Future.value(doc);
    // NOTE: the callback needs a block body. `() => _pdfJobs.remove(id)` returns
    // the very future being completed, and whenComplete waits for a future the
    // callback returns: the job then waited for itself and never finished (the
    // spinner never ended). Reproduced in a plain Dart test.
    return _pdfJobs[doc.id] ??= _buildMissingPdf(doc).whenComplete(() {
      _pdfJobs.remove(doc.id);
    });
  }

  Future<ScannedDocument> _buildMissingPdf(ScannedDocument doc) async {
    final folder = await _docFolder(doc.id);
    final pdf = await _buildPdf(folder, doc.imagePaths, title: doc.title);
    if (pdf == null) return doc;
    ScannedDocument? saved;
    await _mutateIndex((docs) {
      final i = docs.indexWhere((d) => d.id == doc.id);
      if (i == -1) return;
      final d = docs[i];
      saved = d;
      // Only attach the PDF if the pages did not change while it was built.
      final same =
          d.imagePaths.length == doc.imagePaths.length &&
          [
            for (var k = 0; k < d.imagePaths.length; k++)
              d.imagePaths[k] == doc.imagePaths[k],
          ].every((e) => e);
      if (same) {
        saved = d.copyWith(pdfPath: pdf);
        docs[i] = saved!;
      }
    });
    return saved ?? doc;
  }

  // ---- Creating documents ----

  /// Copies scanner output into permanent app storage and records it.
  ///
  /// With [autoEnhance] the pages are run through the auto filter (shadow
  /// removal / whitening) and the untouched originals are kept so the filter
  /// can be changed later. Throws if no usable file could be stored.
  Future<ScannedDocument> persistNewScan({
    required List<String> tempImagePaths,
    String? tempPdfPath,
    bool buildPdfIfMissing = false,
    bool autoEnhance = false,
    String? title,
    ProgressCallback? onProgress,
  }) async {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);

    try {
      final stamp = now.microsecondsSinceEpoch;
      final List<String> copied = [];
      for (final tempPath in tempImagePaths) {
        final source = File(_toFilePath(tempPath));
        if (!await source.exists()) {
          debugPrint('[StorageService] Scanner image missing: $tempPath');
          continue;
        }
        final dest =
            '${folder.path}/orig_${stamp}_${copied.length + 1}'
            '.${_extensionOf(source.path)}';
        await source.copy(dest);
        copied.add(dest);
      }

      final docTitle =
          title ?? 'Scan ${DateFormat('yyyy-MM-dd HH:mm').format(now)}';

      String? pdfPath;
      if (tempPdfPath != null) {
        final sourcePdf = File(_toFilePath(tempPdfPath));
        if (await sourcePdf.exists()) {
          pdfPath = '${folder.path}/document.pdf';
          await sourcePdf.copy(pdfPath);
        } else {
          debugPrint('[StorageService] Scanner PDF missing: $tempPdfPath');
        }
      }

      var pages = copied;
      var filter = ImageFilters.original;
      if (autoEnhance && copied.isNotEmpty) {
        pages = await _applyFilter(
          folder,
          copied,
          ImageFilters.auto,
          onProgress: onProgress,
        );
        if (pages.any((p) => !copied.contains(p))) {
          filter = ImageFilters.auto;
          // ML Kit's own PDF shows the unfiltered pages: rebuild from filtered
          // ones, keeping the ML Kit PDF only if the rebuild fails.
          final rebuilt = await _buildPdf(
            folder,
            pages,
            title: docTitle,
            deleteOnFail: false,
          );
          pdfPath = rebuilt ?? pdfPath;
        }
      }
      if (pdfPath == null && buildPdfIfMissing && pages.isNotEmpty) {
        pdfPath = await _buildPdf(folder, pages, title: docTitle);
      }

      if (pages.isEmpty && pdfPath == null) {
        throw const FileSystemException(
          'The scanner reported success, but its output files could not be '
          'found on disk.',
        );
      }

      final doc = ScannedDocument(
        id: id,
        title: docTitle,
        createdAt: now,
        imagePaths: pages,
        originalPaths: pages.isEmpty ? const [] : copied,
        pdfPath: pdfPath,
        filter: filter,
      );

      await _mutateIndex((docs) => docs.insert(0, doc));
      return doc;
    } catch (_) {
      // Don't leave orphaned half-written folders behind.
      try {
        if (await folder.exists()) {
          await folder.delete(recursive: true);
        }
      } catch (_) {}
      rethrow;
    }
  }

  /// Copies one scanned page (cropped original, enhanced page and the full
  /// source photo) into the document folder.
  Future<({String original, String page, PageSource? source})>
  _persistScannedPage(
    Directory folder,
    int stamp,
    int n,
    ProcessedPage p,
  ) async {
    final destOriginal = '${folder.path}/orig_${stamp}_$n.jpg';
    final destPage = '${folder.path}/page_${stamp}_$n.jpg';
    final raw = p.source, quad = p.quad;
    final keepSource = raw != null && quad != null && await File(raw).exists();
    final destSource = keepSource
        ? '${folder.path}/src_${stamp}_$n.${_extensionOf(raw)}'
        : null;
    await Future.wait([
      File(p.original).copy(destOriginal),
      if (p.page != p.original) File(p.page).copy(destPage),
      // Keep the full, uncropped photo next to the cropped page, so the crop
      // can be reopened on the whole picture later.
      if (keepSource) File(raw).copy(destSource!),
    ]);
    return (
      original: destOriginal,
      page: p.page == p.original ? destOriginal : destPage,
      source: keepSource ? PageSource.fromQuad(destSource!, quad) : null,
    );
  }

  /// Creates a document at once from untouched photos, so it can be opened
  /// while its pages are still being found, cut and enhanced in the background
  /// ([completePendingPage]). Every photo is copied into the document folder:
  /// the copy is the page for now, and later the "uncropped photo" its crop can
  /// be reopened on. Throws if no photo could be copied.
  Future<ScannedDocument> createPendingScan({
    required List<String> rawPaths,
    String filter = ImageFilters.auto,
    String? title,
  }) async {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);
    try {
      final stamp = now.microsecondsSinceEpoch;
      final live = <String>[
        for (final p in rawPaths)
          if (await File(_toFilePath(p)).exists()) _toFilePath(p),
      ];
      final copies = await Future.wait([
        for (var i = 0; i < live.length; i++)
          File(live[i])
              .copy(
                '${folder.path}/src_${stamp}_${i + 1}.${_extensionOf(live[i])}',
              )
              .then((f) => f.path),
      ]);
      if (copies.isEmpty) {
        throw StateError('The photos could not be read.');
      }
      final doc = ScannedDocument(
        id: id,
        title: title ?? 'Scan ${DateFormat('yyyy-MM-dd HH:mm').format(now)}',
        createdAt: now,
        imagePaths: copies,
        originalPaths: copies,
        pdfPath: null,
        filter: filter,
        pendingPages: copies,
      );
      await _mutateIndex((docs) => docs.insert(0, doc));
      return doc;
    } catch (_) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } catch (_) {}
      rethrow;
    }
  }

  static int _completionCounter = 0;

  /// Puts the finished version of one pending page in place. [pending] is the
  /// page's path in the document (see [ScannedDocument.pendingPages]).
  /// [processed] is null when processing failed: the untouched photo then stays
  /// as the page, as it always did. Returns false when the page or document is
  /// gone (deleted meanwhile); the result files are then discarded.
  ///
  /// Works on the freshly read document, never on a caller's copy, so it
  /// cannot overwrite changes made elsewhere.
  Future<bool> completePendingPage({
    required String docId,
    required String pending,
    ProcessedPage? processed,
  }) async {
    final folder = await _docFolder(docId);
    if (!await folder.exists()) return false;

    String? destOriginal, destPage;
    if (processed != null && await File(processed.original).exists()) {
      final tag =
          '${DateTime.now().microsecondsSinceEpoch}_${_completionCounter++}';
      destOriginal = '${folder.path}/orig_$tag.jpg';
      destPage = '${folder.path}/page_$tag.jpg';
      try {
        await Future.wait([
          File(processed.original).copy(destOriginal),
          File(processed.page).copy(destPage),
        ]);
      } catch (_) {
        await _tryDelete(destOriginal);
        await _tryDelete(destPage);
        destOriginal = destPage = null; // keep the photo as the page
      }
    }

    // Plain copies: a closure cannot rely on what it checked in a variable that
    // other code assigned.
    final newOriginal = destOriginal, newPage = destPage;
    var accepted = false;
    await _mutateIndex((docs) {
      final i = docs.indexWhere((d) => d.id == docId);
      if (i == -1) return;
      final d = docs[i];
      final at = d.imagePaths.indexOf(pending);
      if (at == -1 || !d.pendingPages.contains(pending)) return;
      accepted = true;

      final left = [
        for (final p in d.pendingPages)
          if (p != pending) p,
      ];
      if (newOriginal == null || newPage == null) {
        docs[i] = d.copyWith(pendingPages: left);
        return;
      }
      final pages = List<String>.of(d.imagePaths)..[at] = newPage;
      final originals = List<String>.of(d.originalPaths)..[at] = newOriginal;
      final sources = _alignedSources(d);
      final quad = processed!.quad;
      if (quad != null) sources[at] = PageSource.fromQuad(pending, quad);
      docs[i] = d.copyWith(
        imagePaths: pages,
        originalPaths: originals,
        sources: _compact(sources),
        pdfPath: null, // built again from the finished pages when needed
        pendingPages: left,
        updatedAt: DateTime.now(),
      );
    });

    if (!accepted) {
      if (destOriginal != null) await _tryDelete(destOriginal);
      if (destPage != null) await _tryDelete(destPage);
      return false;
    }
    await _tryDelete('${folder.path}/document.pdf');
    return true;
  }

  /// Documents with pages that still need processing (after a restart).
  Future<List<ScannedDocument>> pendingDocuments() async => [
    for (final d in await loadDocuments())
      if (d.isProcessing) d,
  ];

  /// Saves pages that [ScanPipeline] already cropped and enhanced (camera and
  /// gallery imports). Originals are kept so the filter can be changed later.
  Future<ScannedDocument> persistProcessedScan({
    required List<ProcessedPage> pages,
    String filter = ImageFilters.auto,
    String? title,
  }) async {
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);
    try {
      final stamp = now.microsecondsSinceEpoch;
      // Pages whose cropped original is missing are skipped (as before); the
      // rest are copied side by side instead of one after the other (a 10-page
      // import copies about 30 files).
      final live = <ProcessedPage>[
        for (final p in pages)
          if (await File(p.original).exists()) p,
      ];
      final saved = await Future.wait([
        for (var i = 0; i < live.length; i++)
          _persistScannedPage(folder, stamp, i + 1, live[i]),
      ]);
      final originals = [for (final s in saved) s.original];
      final pageFiles = [for (final s in saved) s.page];
      final sources = [for (final s in saved) s.source];
      if (pageFiles.isEmpty) {
        throw const FileSystemException('No scanned pages could be found.');
      }
      final docTitle =
          title ?? 'Scan ${DateFormat('yyyy-MM-dd HH:mm').format(now)}';
      // No PDF here: it is built the first time the document is shared or
      // exported ([ensurePdf]), like after any edit. Building it now made every
      // import wait for it (it reads all pages again and writes the whole file).
      final doc = ScannedDocument(
        id: id,
        title: docTitle,
        createdAt: now,
        imagePaths: pageFiles,
        originalPaths: originals,
        sources: _compact(sources),
        pdfPath: null,
        filter: filter,
      );
      await _mutateIndex((docs) => docs.insert(0, doc));
      for (final p in pages) {
        await _tryDelete(p.original);
        if (p.page != p.original) await _tryDelete(p.page);
      }
      return doc;
    } catch (_) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } catch (_) {}
      rethrow;
    }
  }

  Future<ScannedDocument> _createFromRefs(
    List<_PageRef> refs, {
    required String title,
    required String filter,
  }) async {
    if (refs.isEmpty) throw StateError('Nothing to add to the document.');
    final now = DateTime.now();
    final id = now.millisecondsSinceEpoch.toString();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);
    try {
      final mat = await _materialize(folder, refs);
      final pdf = await _buildPdf(folder, mat.pages, title: title);
      final carried = <String, PageEdit>{
        for (var i = 0; i < mat.pages.length; i++)
          if (mat.edits[i] != null) mat.pages[i]: mat.edits[i]!,
      };
      final doc = ScannedDocument(
        id: id,
        title: title,
        createdAt: now,
        imagePaths: mat.pages,
        originalPaths: mat.originals,
        sources: _compact(mat.sources),
        pdfPath: pdf,
        // Pages that carry edits no longer share one filter.
        filter: carried.isEmpty ? filter : 'custom',
        edits: carried,
      );
      await _mutateIndex((docs) => docs.insert(0, doc));
      return doc;
    } catch (_) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } catch (_) {}
      rethrow;
    }
  }

  // ---- Editing documents ----

  /// Changes the filter of every page, re-rendering from the originals.
  Future<ScannedDocument> setFilter(
    ScannedDocument doc,
    String filter, {
    ProgressCallback? onProgress,
  }) async {
    _requireSettled(doc);
    if (!doc.hasOriginals) {
      throw StateError('This document has no original pages to re-filter.');
    }
    final folder = await _docFolder(doc.id);
    final pages = await _applyFilter(
      folder,
      doc.originalPaths,
      filter,
      onProgress: onProgress,
    );
    final pdf = await _dropPdf(folder);

    final updated = doc.copyWith(
      imagePaths: pages,
      pdfPath: pdf,
      filter: filter,
      edits: const {}, // every page was re-rendered from its original
      updatedAt: DateTime.now(),
    );
    await _replaceInIndex(updated);

    // Old files go only after the index no longer points at them.
    final keep = {
      ...pages,
      ...doc.originalPaths,
      for (final s in doc.sources) ?s?.path,
    };
    for (final old in doc.imagePaths) {
      if (!keep.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  /// Rotates one page clockwise. The original is rotated too, so changing the
  /// filter later keeps the new orientation.
  Future<ScannedDocument> rotatePage(
    ScannedDocument doc,
    int index, {
    int quarterTurns = 1,
  }) async {
    _requireSettled(doc);
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final pages = List<String>.of(doc.imagePaths);
    final originals = List<String>.of(doc.originalPaths);
    final sources = _alignedSources(doc);
    final oldPage = pages[index];
    final oldOriginal = doc.hasOriginals ? originals[index] : null;

    final newPage = '${folder.path}/page_${stamp}_${index + 1}.jpg';
    if (oldOriginal == null) {
      await ImageTransforms.rotate(oldPage, newPage, quarterTurns);
    } else {
      final newOriginal = '${folder.path}/orig_${stamp}_${index + 1}.jpg';
      await ImageTransforms.rotate(oldOriginal, newOriginal, quarterTurns);
      originals[index] = newOriginal;
      if (oldPage == oldOriginal) {
        // Unfiltered page: it *is* the original.
        pages[index] = newOriginal;
      } else if (ImageFilters.isRenderable(doc.filter)) {
        try {
          await ImageFilters.apply(newOriginal, newPage, doc.filter);
          pages[index] = newPage;
        } catch (_) {
          await ImageTransforms.rotate(oldPage, newPage, quarterTurns);
          pages[index] = newPage;
        }
      } else {
        await ImageTransforms.rotate(oldPage, newPage, quarterTurns);
        pages[index] = newPage;
      }
    }
    if (oldOriginal == null) pages[index] = newPage;

    // The untouched photo stays as it is; only the recorded frame turns with
    // the page, so re-cropping later still starts from the same crop.
    sources[index] = sources[index]?.rotated(quarterTurns);

    final pdf = await _dropPdf(folder);

    final updated = doc.copyWith(
      imagePaths: pages,
      originalPaths: originals,
      sources: _compact(sources),
      pdfPath: pdf,
      edits: _movedEdit(doc.edits, oldPage, pages[index]),
      updatedAt: DateTime.now(),
    );
    await _replaceInIndex(updated);
    // Old files go only after the index no longer points at them.
    final keep = {...pages, ...originals, for (final s in sources) ?s?.path};
    for (final old in {oldPage, ?oldOriginal}) {
      if (!keep.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  /// Crops one page to a four-corner [quad] (normalised 0..1 coordinates on
  /// the picture the crop editor showed) and flattens it into a rectangle,
  /// like CamScanner.
  ///
  /// Non-destructive: the cut is always made on the page's untouched source
  /// photo, which is kept. A page that has none yet (scanned before this
  /// existed, or from the Google scanner) promotes its current picture to be
  /// its source, so the *next* crop starts from what it is now and nothing is
  /// ever thrown away. The cropped original and the filtered page are only
  /// derived results and are re-rendered from the source each time.
  Future<ScannedDocument> cropPage(
    ScannedDocument doc,
    int index,
    Quad quad,
  ) async {
    _requireSettled(doc);
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final pages = List<String>.of(doc.imagePaths);
    final originals = List<String>.of(doc.originalPaths);
    final sources = _alignedSources(doc);
    final oldPage = pages[index];
    final oldOriginal = doc.hasOriginals ? originals[index] : null;

    var oldSource = sources[index];
    if (oldSource != null && !await File(oldSource.path).exists()) {
      oldSource = null; // lost (e.g. storage cleaned): fall back to promotion
    }
    final sourcePath = oldSource?.path ?? oldOriginal ?? oldPage;
    final filter = _filterFor(doc, oldSource);

    final newPage = '${folder.path}/page_${stamp}_${index + 1}.jpg';
    final newOriginal = '${folder.path}/orig_${stamp}_${index + 1}.jpg';

    if (oldOriginal != null &&
        oldSource == null &&
        doc.filter == 'custom' &&
        oldPage != oldOriginal) {
      // Mixed filters and no source yet: the filter can't be re-rendered, so
      // cut the filtered page with the same shape. Filters keep the aspect
      // ratio, so the quad still fits. (The picture shown to the user was the
      // original, which is also what becomes the source below.)
      await PerspectiveCrop.apply(oldOriginal, newOriginal, quad);
      await PerspectiveCrop.apply(oldPage, newPage, quad);
      originals[index] = newOriginal;
      pages[index] = newPage;
    } else if (oldOriginal != null) {
      // One decode of the source: crop (and rotation) + re-filter in one pass.
      await ScanPipeline.process(
        rawPath: sourcePath,
        originalOut: newOriginal,
        pageOut: newPage,
        quad: quad,
        autoDetect: false,
        filter: filter,
      );
      originals[index] = newOriginal;
      pages[index] = ImageFilters.isRenderable(filter) ? newPage : newOriginal;
    } else if (oldSource == null) {
      // Legacy page without a kept original: cut the page itself.
      await PerspectiveCrop.apply(oldPage, newPage, quad);
      pages[index] = newPage;
    } else {
      // No cropped original is stored for this document, but the source is.
      final renderable = ImageFilters.isRenderable(filter);
      final scratch = '${folder.path}/tmp_${stamp}_${index + 1}.jpg';
      await ScanPipeline.process(
        rawPath: sourcePath,
        originalOut: renderable ? scratch : newPage,
        pageOut: newPage,
        quad: quad,
        autoDetect: false,
        filter: filter,
      );
      if (renderable) await _tryDelete(scratch);
      pages[index] = newPage;
    }

    sources[index] = PageSource.fromQuad(
      sourcePath,
      quad,
      pageFilter: oldSource?.pageFilter,
    );

    final pdf = await _dropPdf(folder);
    // Only derived files are removed. The source (which may be the very file
    // that used to be the original) is protected by [keep].
    final updated = doc.copyWith(
      imagePaths: pages,
      originalPaths: originals,
      sources: _compact(sources),
      pdfPath: pdf,
      updatedAt: DateTime.now(),
    );
    await _replaceInIndex(updated);
    // Old files go only after the index no longer points at them.
    final keep = {...pages, ...originals, for (final s in sources) ?s?.path};
    for (final old in {oldPage, ?oldOriginal}) {
      if (!keep.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  // ---- Page edits: Enhance and signatures ----

  /// [edits] with the record for page file [from] moved to [to].
  Map<String, PageEdit> _movedEdit(
    Map<String, PageEdit> edits,
    String from,
    String to,
  ) {
    final e = edits[from];
    if (e == null || from == to) return edits;
    return {...edits}
      ..remove(from)
      ..[to] = e;
  }

  /// Renders each page in [adjusts] again from its unfiltered original with the
  /// given Enhance settings (brightness, contrast, sharpness, shadow, glare,
  /// show-through removal).
  ///
  /// The document becomes a 'custom' (mixed) one: pages no longer share a
  /// single filter, so later rotations keep the finished look instead of
  /// re-rendering it from the original.
  Future<ScannedDocument> adjustPages(
    ScannedDocument doc,
    Map<int, PageAdjust> adjusts, {
    ProgressCallback? onProgress,
  }) async {
    if (adjusts.isEmpty) return doc;
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final indices = adjusts.keys.toList()..sort();
    final newPages = <int, String>{};
    final newEdits = <int, PageEdit>{};
    var next = 0, done = 0;

    Future<void> worker() async {
      while (true) {
        final n = next++;
        if (n >= indices.length) return;
        final i = indices[n];
        final adjust = adjusts[i]!;
        final from = doc.hasOriginals
            ? doc.originalPaths[i]
            : doc.imagePaths[i];
        final dest = '${folder.path}/page_${stamp}_${i + 1}.jpg';
        await PageAdjuster.renderFile(from, dest, adjust);
        newPages[i] = dest;
        // Without an original the page itself was the starting point, so
        // anything already burned into it (signatures) is still there.
        newEdits[i] = PageEdit(
          adjust: adjust,
          signatures: doc.hasOriginals ? 0 : (doc.editOf(i)?.signatures ?? 0),
          retouched: doc.hasOriginals
              ? false
              : (doc.editOf(i)?.retouched ?? false),
        );
        onProgress?.call(++done, indices.length);
      }
    }

    final workers = math.min(3, indices.length);
    await Future.wait([for (var k = 0; k < workers; k++) worker()]);
    return _commitPageEdits(doc, newPages, newEdits);
  }

  /// Burns one or more signatures into page [index].
  Future<ScannedDocument> signPage(
    ScannedDocument doc,
    int index,
    List<SignaturePlacement> placements,
  ) async {
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final dest = '${folder.path}/page_${stamp}_${index + 1}.jpg';
    await SignatureStamper.stampFile(doc.imagePaths[index], dest, placements);
    final before = doc.editOf(index) ?? const PageEdit();
    return _commitPageEdits(
      doc,
      {index: dest},
      {
        index: before.copyWith(
          signatures: before.signatures + placements.length,
        ),
      },
    );
  }

  /// Replaces page [index] with an edited/erased image at [newImagePath].
  Future<ScannedDocument> updatePageImage(
    ScannedDocument doc,
    int index,
    String newImagePath,
  ) async {
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final dest = '${folder.path}/page_${stamp}_${index + 1}.jpg';
    await File(newImagePath).copy(dest);
    // Remember the page was hand-edited (so a rebuild from the original can
    // warn first) and keep any signature record it already had.
    final before = doc.editOf(index) ?? const PageEdit();
    return _commitPageEdits(
      doc,
      {index: dest},
      {index: before.copyWith(retouched: true)},
      clearOcr: true, // erased content must not survive in the saved text
    );
  }

  /// Puts page [index] back to an earlier image (the Undo of an edit): the
  /// image at [imagePath], its earlier edit record ([edit], null = none) and,
  /// when given, the page text that the edit had cleared.
  Future<ScannedDocument> restorePageImage(
    ScannedDocument doc,
    int index,
    String imagePath,
    PageEdit? edit, {
    String? ocrText,
  }) async {
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final dest = '${folder.path}/page_${stamp}_${index + 1}.jpg';
    await File(imagePath).copy(dest);
    final restored = await _commitPageEdits(doc, {index: dest}, {index: ?edit});
    if (ocrText == null) return restored;
    return await saveOcrText(doc.id, ocrText) ?? restored;
  }

  /// Removes every signature from page [index] by re-rendering the page from
  /// its original (with its Enhance settings, if it had any).
  Future<ScannedDocument> clearSignatures(
    ScannedDocument doc,
    int index,
  ) async {
    final edit = doc.editOf(index);
    if (edit == null || !edit.isSigned) return doc;
    if (!doc.hasOriginals) {
      throw StateError('This page has no original to restore.');
    }
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final original = doc.originalPaths[index];
    final dest = '${folder.path}/page_${stamp}_${index + 1}.jpg';
    final adjust = edit.adjust;
    if (adjust != null) {
      await PageAdjuster.renderFile(original, dest, adjust);
    } else {
      final filter = _filterFor(doc, doc.sourceOf(index));
      if (ImageFilters.isRenderable(filter)) {
        await ImageFilters.apply(original, dest, filter);
      } else {
        await File(original).copy(dest);
      }
    }
    return _commitPageEdits(
      doc,
      {index: dest},
      {if (adjust != null) index: PageEdit(adjust: adjust)},
    );
  }

  /// Swaps in the re-rendered pages [newPages] (index -> file), records their
  /// [newEdits], rebuilds the PDF and saves.
  Future<ScannedDocument> _commitPageEdits(
    ScannedDocument doc,
    Map<int, String> newPages,
    Map<int, PageEdit> newEdits, {
    bool clearOcr = false,
  }) async {
    _requireSettled(doc);
    final folder = await _docFolder(doc.id);
    final pages = List<String>.of(doc.imagePaths);
    final replaced = <String>{};
    for (final e in newPages.entries) {
      replaced.add(pages[e.key]);
      pages[e.key] = e.value;
    }

    // From now on the pages don't share one filter, so each page's own look is
    // remembered for when it is re-cropped.
    final custom = doc.filter == 'custom';
    final sources = [
      for (var i = 0; i < doc.imagePaths.length; i++)
        custom ? doc.sourceOf(i) : _withPageFilter(doc, i),
    ];

    final edits = {...doc.edits};
    for (final old in replaced) {
      edits.remove(old);
    }
    for (final e in newEdits.entries) {
      edits[pages[e.key]] = e.value;
    }

    final pdf = await _dropPdf(folder);
    final updated = doc.copyWith(
      imagePaths: pages,
      sources: _compact(sources),
      pdfPath: pdf,
      filter: 'custom',
      edits: edits,
      ocrText: clearOcr ? null : doc.ocrText,
      updatedAt: DateTime.now(),
    );
    await _replaceInIndex(updated);

    // Old files go only after the index no longer points at them.
    final keep = {
      ...pages,
      ...doc.originalPaths,
      for (final s in sources) ?s?.path,
    };
    for (final old in replaced) {
      if (!keep.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  /// Adds new pages to the end of [doc], using the document's current filter
  /// (Magic colour when the document has no single filter).
  Future<ScannedDocument> appendPages(
    ScannedDocument doc,
    List<String> tempPaths, {
    ProgressCallback? onProgress,

    /// Optional, aligned with [tempPaths]: the untouched photo (and the crop
    /// made on it) behind each page, so the new pages can be re-cropped from
    /// the full picture later. Paths here are copied into the document.
    List<PageSource?>? tempSources,
  }) async {
    _requireSettled(doc);
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final added = <String>[];
    final addedSources = <PageSource?>[];
    for (var i = 0; i < tempPaths.length; i++) {
      final source = File(_toFilePath(tempPaths[i]));
      if (!await source.exists()) continue;
      final dest =
          '${folder.path}/orig_${stamp}_${added.length + 1}'
          '.${_extensionOf(source.path)}';
      await source.copy(dest);
      added.add(dest);

      PageSource? kept;
      final t = tempSources != null && i < tempSources.length
          ? tempSources[i]
          : null;
      if (t != null && await File(t.path).exists()) {
        final srcDest =
            '${folder.path}/src_${stamp}_${added.length}'
            '.${_extensionOf(t.path)}';
        await File(t.path).copy(srcDest);
        kept = t.copyWith(path: srcDest);
      }
      addedSources.add(kept);
    }
    if (added.isEmpty) throw StateError('No pages were captured.');

    // New pages follow the document's look; with no single look ('original' or mixed) they get
    // Magic colour and the document becomes mixed, each page remembering its own look.
    final docLook = ImageFilters.isRenderable(doc.filter) ? doc.filter : null;
    final newLook = docLook ?? ImageFilters.auto;
    final filterNew = doc.hasOriginals;
    final mixed = filterNew && docLook == null;

    var newPages = added;
    if (filterNew) {
      newPages = await _applyFilter(
        folder,
        added,
        newLook,
        onProgress: onProgress,
      );
    }
    final pages = [...doc.imagePaths, ...newPages];
    final originals = doc.hasOriginals
        ? [...doc.originalPaths, ...added]
        : <String>[];
    final List<PageSource?> oldSources;
    if (mixed && doc.filter != 'custom') {
      // Was one shared look: remember it for each existing page.
      oldSources = [
        for (var i = 0; i < doc.imagePaths.length; i++) _withPageFilter(doc, i),
      ];
    } else {
      oldSources = _alignedSources(doc);
    }
    final newSources = mixed
        ? [for (final s in addedSources) s?.copyWith(pageFilter: newLook)]
        : addedSources;
    final sources = _compact([...oldSources, ...newSources]);
    final pdf = await _dropPdf(folder);

    final updated = doc.copyWith(
      imagePaths: pages,
      originalPaths: originals,
      sources: sources,
      pdfPath: pdf,
      filter: mixed ? 'custom' : doc.filter,
      ocrText: null, // text no longer matches the pages
      updatedAt: DateTime.now(),
    );
    await _replaceInIndex(updated);
    return updated;
  }

  /// Rewrites [doc] so its pages are the ones at [order] (original indices, in
  /// the new order). Used for reordering and for deleting pages.
  Future<ScannedDocument> replacePages(
    ScannedDocument doc,
    List<int> order,
  ) async {
    _requireSettled(doc);
    if (order.isEmpty) {
      throw StateError('A document needs at least one page.');
    }
    final folder = await _docFolder(doc.id);
    final mat = await _materialize(folder, _refs(doc, order));
    final pdf = await _dropPdf(folder);

    final updated = doc.copyWith(
      imagePaths: mat.pages,
      originalPaths: mat.originals,
      sources: _compact(mat.sources),
      pdfPath: pdf,
      ocrText: null, // page order / content changed
      edits: {
        for (var n = 0; n < order.length; n++)
          if (doc.edits[doc.imagePaths[order[n]]] != null)
            mat.pages[n]: doc.edits[doc.imagePaths[order[n]]]!,
      },
      updatedAt: DateTime.now(),
    );
    await _replaceInIndex(updated);

    // Old files go only after the index no longer points at them.
    // Sources that stay in this folder were reused in place: don't delete them.
    final reused = {for (final s in mat.sources) ?s?.path};
    final oldFiles = {
      ...doc.imagePaths,
      ...doc.originalPaths,
      for (final s in doc.sources) ?s?.path,
    };
    for (final old in oldFiles) {
      if (!reused.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  /// Combines the pages of [docs] (in the order given) into one new document.
  Future<ScannedDocument> mergeDocuments(
    List<ScannedDocument> docs, {
    bool deleteOriginals = false,
  }) async {
    for (final d in docs) {
      _requireSettled(d);
    }
    final refs = [for (final d in docs) ..._refs(d)];
    if (refs.isEmpty) throw StateError('Nothing to merge.');
    final filters = docs.map((d) => d.filter).toSet();
    final stamp = DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now());
    final merged = await _createFromRefs(
      refs,
      title: 'Merged $stamp',
      filter: filters.length == 1 ? filters.first : 'custom',
    );
    if (deleteOriginals) {
      for (final d in docs) {
        await deleteDocument(d);
      }
    }
    return merged;
  }

  /// Moves the pages at [indices] out of [doc] into a new document.
  Future<ScannedDocument> splitPages(
    ScannedDocument doc,
    Set<int> indices,
  ) async {
    _requireSettled(doc);
    final sorted = indices.toList()..sort();
    final remaining = [
      for (var i = 0; i < doc.imagePaths.length; i++)
        if (!indices.contains(i)) i,
    ];
    if (sorted.isEmpty || remaining.isEmpty) {
      throw StateError('Select some, but not all, pages to split.');
    }
    final newDoc = await _createFromRefs(
      _refs(doc, sorted),
      title: '${doc.title} (split)',
      filter: doc.filter,
    );
    await replacePages(doc, remaining);
    return newDoc;
  }

  Future<void> deletePages(ScannedDocument doc, Set<int> indices) async {
    final remaining = [
      for (var i = 0; i < doc.imagePaths.length; i++)
        if (!indices.contains(i)) i,
    ];
    if (remaining.isEmpty) {
      throw StateError('Delete the whole document instead.');
    }
    await replacePages(doc, remaining);
  }

  // ---- Undo support ----

  /// Copies a document's folder aside so a destructive edit (deleting a page)
  /// can be undone. Returns null when there is nothing on disk to protect.
  Future<Directory?> backupDocument(ScannedDocument doc) async {
    final folder = await _docFolder(doc.id);
    if (!await folder.exists()) return null;
    final tmp = await getTemporaryDirectory();
    final backup = Directory(
      '${tmp.path}/undo_${doc.id}_${DateTime.now().microsecondsSinceEpoch}',
    );
    await _copyDirectory(folder, backup);
    return backup;
  }

  /// Puts the backed-up folder and the document's index entry back as they
  /// were in [doc], then removes the backup.
  Future<void> restoreDocument(ScannedDocument doc, Directory backup) async {
    final folder = await _docFolder(doc.id);
    if (await folder.exists()) await folder.delete(recursive: true);
    await _copyDirectory(backup, folder);
    await _mutateIndex((docs) {
      final i = docs.indexWhere((d) => d.id == doc.id);
      if (i == -1) {
        docs.insert(0, doc);
      } else {
        docs[i] = doc;
      }
    });
    await discardBackup(backup);
  }

  /// The Undo window closed: the backup is no longer needed.
  Future<void> discardBackup(Directory? backup) async {
    try {
      if (backup != null && await backup.exists()) {
        await backup.delete(recursive: true);
      }
    } catch (_) {}
  }

  Future<void> _copyDirectory(Directory from, Directory to) async {
    await to.create(recursive: true);
    await for (final entity in from.list(followLinks: false)) {
      final name = entity.uri.pathSegments.where((s) => s.isNotEmpty).last;
      if (entity is File) {
        await entity.copy('${to.path}/$name');
      } else if (entity is Directory) {
        await _copyDirectory(entity, Directory('${to.path}/$name'));
      }
    }
  }

  Future<void> deleteDocument(ScannedDocument doc) async {
    await _mutateIndex((docs) => docs.removeWhere((d) => d.id == doc.id));

    // Delete the whole per-document folder (works for PDF-only documents too).
    final folder = await _docFolder(doc.id);
    if (await folder.exists()) {
      await folder.delete(recursive: true);
    }
  }

  // ---- Small metadata updates ----

  Future<ScannedDocument?> updateDocumentTitle(String docId, String newTitle) {
    return _patch(docId, (d) => d.copyWith(title: newTitle));
  }

  Future<ScannedDocument?> setFavorite(String docId, bool favorite) {
    return _patch(docId, (d) => d.copyWith(favorite: favorite));
  }

  Future<ScannedDocument?> saveOcrText(String docId, String text) {
    return _patch(docId, (d) => d.copyWith(ocrText: text));
  }

  Future<ScannedDocument?> _patch(
    String docId,
    ScannedDocument Function(ScannedDocument) change,
  ) async {
    ScannedDocument? result;
    await _mutateIndex((docs) {
      final index = docs.indexWhere((d) => d.id == docId);
      if (index == -1) return;
      result = change(docs[index]).copyWith(updatedAt: DateTime.now());
      docs[index] = result!;
    });
    return result;
  }
}
