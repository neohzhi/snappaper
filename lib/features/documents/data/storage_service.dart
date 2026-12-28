import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' show Locale;

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/imaging/processing/signature_stamper.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/utils/format.dart';
import 'package:snappaper/core/utils/swallow.dart';
import 'package:snappaper/features/documents/data/db/library_database.dart';
import 'package:snappaper/features/documents/data/db/library_store.dart';
import 'package:snappaper/features/documents/data/pdf_builder.dart';
import 'package:snappaper/features/documents/domain/page_edit.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/l10n/app_localizations.dart';
import 'package:drift/native.dart';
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

/// One saved change: [doc] is null when the document [id] was deleted.
typedef LibraryChange = ({String id, ScannedDocument? doc});

/// The document files on disk, and the database that lists them.
class StorageService {
  StorageService({this.localeResolver});

  final Locale Function()? localeResolver;

  Locale get _locale => localeResolver?.call() ?? const Locale('en');
  AppLocalizations get _l10n => lookupSafeAppLocalizations(_locale);
  String _stampNow([DateTime? when]) => DateFormat(
    'yyyy-MM-dd HH:mm',
    safeDateLocale(_locale),
  ).format(when ?? DateTime.now());

  static const String _databaseName = 'library.db';

  /// One open database per documents folder, shared by every instance.
  static final Map<String, LibraryStore> _stores = {};

  static int _lastId = 0;

  final Set<void Function(LibraryChange)> _listeners = {};

  /// Told about every saved change. Returns the call that stops listening.
  void Function() addChangeListener(void Function(LibraryChange) listener) {
    _listeners.add(listener);
    return () => _listeners.remove(listener);
  }

  Future<LibraryStore> _store() async {
    final root = (await _getAppDir()).path;
    return _stores[root] ??= LibraryStore(
      LibraryDatabase(
        // Queries run on their own isolate, never on the screen's.
        NativeDatabase.createInBackground(File('$root/$_databaseName')),
      ),
      root,
    );
  }

  /// Closes every open database (tests).
  static Future<void> closeAll() async {
    final open = List.of(_stores.values);
    _stores.clear();
    for (final store in open) {
      await store.db.close();
    }
  }

  /// Unique even when two documents are made in the same instant.
  static String _newId() {
    final now = DateTime.now().microsecondsSinceEpoch;
    _lastId = now > _lastId ? now : _lastId + 1;
    return '$_lastId';
  }

  void _notify(String id, ScannedDocument? doc) {
    for (final listener in List.of(_listeners)) {
      try {
        listener((id: id, doc: doc));
      } catch (e, st) {
        // The save already succeeded: a listener must not turn it into a
        // failure.
        swallow('StorageService.listener', e, st);
      }
    }
  }

  Future<void> _insert(ScannedDocument doc) async {
    await (await _store()).save(doc);
    _notify(doc.id, doc);
  }

  Future<ScannedDocument?> _update(
    String id,
    ScannedDocument Function(ScannedDocument current) change,
  ) async {
    final saved = await (await _store()).update(id, change);
    if (saved != null) _notify(id, saved);
    return saved;
  }

  Future<Directory> _getAppDir() async {
    return await getApplicationDocumentsDirectory();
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

  /// Every document, newest first. Throws when the database cannot be read,
  /// so a failure is never mistaken for an empty library.
  Future<List<ScannedDocument>> loadDocuments() async =>
      (await _store()).loadAll();

  Future<ScannedDocument?> getDocument(String id) async =>
      (await _store()).find(id);

  /// Forgets every document. The files are the caller's to delete.
  Future<void> clearLibrary() async {
    _pdfJobs.clear();
    await (await _store()).clear();
    _notify('__cleared__', null);
  }

  /// Pages finish in the background, so an edit that rebuilds the whole
  /// document from an older copy could put unfinished pages back, and one that
  /// moves or deletes files could remove a photo that is being processed.
  /// Those edits wait until every page is done.
  void _requireSettled(ScannedDocument doc) {
    if (doc.isProcessing) throw StateError(_l10n.serviceStillProcessing);
  }

  /// Runs [change] on the latest stored row for [id], throwing if missing or
  /// still processing, and cleaning up [createdFiles] if the save cannot land.
  Future<ScannedDocument> _replaceLatest(
    String id,
    ScannedDocument Function(ScannedDocument current) change, {
    Iterable<String> createdFiles = const [],
  }) async {
    try {
      final saved = await _update(id, (current) {
        if (current.isProcessing) {
          throw StateError(_l10n.serviceStillProcessing);
        }
        return change(current);
      });
      if (saved == null) {
        for (final path in createdFiles) {
          await _tryDelete(path);
        }
        throw StateError(_l10n.serviceDocNotFound);
      }
      return saved;
    } catch (_) {
      for (final path in createdFiles) {
        await _tryDelete(path);
      }
      rethrow;
    }
  }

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
    // A page without its own original (an older scan) stands in as its own
    // original, so mixing it into a merge does not cost the other pages theirs.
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
      await _tryDelete(pdfPath);
      return null;
    }
  }

  /// Edits do not rebuild the PDF (slow for long documents, and often never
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
    if (doc.isProcessing) {
      return Future.error(StateError(_l10n.serviceStillProcessing));
    }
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
    final saved = await _update(doc.id, (d) {
      // Only attach the PDF if the pages did not change while it was built.
      return listEquals(d.imagePaths, doc.imagePaths)
          ? d.copyWith(pdfPath: pdf)
          : d;
    });
    if (saved == null || saved.pdfPath != pdf) {
      await _tryDelete(pdf);
    }
    return saved ?? doc;
  }

  /// Copies scanner output into permanent app storage and records it.
  ///
  /// With [autoEnhance] the pages are run through the auto filter (shadow
  /// removal / whitening) and the untouched originals are kept so the filter
  /// can be changed later. Throws if no usable file could be stored.
  Future<ScannedDocument> persistNewScan({
    required List<String> tempImagePaths,
    String? tempPdfPath,
    bool autoEnhance = false,
    String? title,
    ProgressCallback? onProgress,
  }) async {
    final now = DateTime.now();
    final id = _newId();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);

    try {
      final stamp = now.microsecondsSinceEpoch;
      final sources = <String>[];
      for (final tempPath in tempImagePaths) {
        final path = _toFilePath(tempPath);
        if (await File(path).exists()) {
          sources.add(path);
        } else {
          debugPrint('[StorageService] Scanner image missing: $tempPath');
        }
      }
      final copied = [
        for (var i = 0; i < sources.length; i++)
          '${folder.path}/orig_${stamp}_${i + 1}.${_extensionOf(sources[i])}',
      ];
      // A few at a time: quicker than one by one, without opening 150 files.
      for (var from = 0; from < sources.length; from += 8) {
        await Future.wait([
          for (var i = from; i < math.min(from + 8, sources.length); i++)
            File(sources[i]).copy(copied[i]),
        ]);
      }

      final docTitle = title ?? _l10n.serviceDefaultScanTitle(_stampNow(now));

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
          // A PDF handed in with the pages shows them unfiltered.
          if (pdfPath != null) await _tryDelete(pdfPath);
          pdfPath = null;
        }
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

      await _insert(doc);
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
    final id = _newId();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);
    try {
      final stamp = now.microsecondsSinceEpoch;
      final live = <String>[
        for (final p in rawPaths)
          if (await File(_toFilePath(p)).exists()) _toFilePath(p),
      ];
      final copies = <String>[];
      const batchSize = 8;
      for (var start = 0; start < live.length; start += batchSize) {
        final end = math.min(start + batchSize, live.length);
        final chunk = await Future.wait([
          for (var i = start; i < end; i++)
            File(live[i])
                .copy(
                  '${folder.path}/src_${stamp}_${i + 1}.${_extensionOf(live[i])}',
                )
                .then((f) => f.path),
        ]);
        copies.addAll(chunk);
      }
      if (copies.isEmpty) {
        throw StateError(_l10n.servicePhotosUnreadable);
      }
      final doc = ScannedDocument(
        id: id,
        title: title ?? _l10n.serviceDefaultScanTitle(_stampNow(now)),
        createdAt: now,
        imagePaths: copies,
        originalPaths: copies,
        pdfPath: null,
        filter: filter,
        pendingPages: copies,
      );
      await _insert(doc);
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
  /// as the page. Returns false when the page or document is gone (deleted
  /// meanwhile); the result files are then discarded.
  ///
  /// Works on the freshly read document, never on a caller's copy, so it cannot
  /// overwrite changes made elsewhere.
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
      final sameFile = processed.page == processed.original;
      destOriginal = '${folder.path}/orig_$tag.jpg';
      destPage = sameFile ? destOriginal : '${folder.path}/page_$tag.jpg';
      try {
        if (sameFile) {
          await File(processed.original).copy(destOriginal);
        } else {
          await Future.wait([
            File(processed.original).copy(destOriginal),
            File(processed.page).copy(destPage),
          ]);
        }
      } catch (_) {
        await _tryDelete(destOriginal);
        if (!sameFile) await _tryDelete(destPage);
        destOriginal = destPage = null; // keep the photo as the page
      }
    }

    // Plain copies: a closure cannot rely on what it checked in a variable that
    // other code assigned.
    final newOriginal = destOriginal, newPage = destPage;
    var accepted = false;
    var dropPending = false;
    await _update(docId, (d) {
      final at = d.imagePaths.indexOf(pending);
      if (at == -1 || !d.pendingPages.contains(pending)) return d;
      accepted = true;

      final left = [
        for (final p in d.pendingPages)
          if (p != pending) p,
      ];
      if (newOriginal == null || newPage == null) {
        return d.copyWith(pendingPages: left);
      }
      final pages = List<String>.of(d.imagePaths)..[at] = newPage;
      final originals = List<String>.of(d.originalPaths)..[at] = newOriginal;
      final sources = _alignedSources(d);
      final quad = processed!.quad;
      if (quad != null) {
        sources[at] = PageSource.fromQuad(pending, quad);
      } else {
        dropPending = true;
      }
      return d.copyWith(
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
      if (destPage != null && destPage != destOriginal) {
        await _tryDelete(destPage);
      }
      return false;
    }
    if (dropPending) await _tryDelete(pending);
    await _tryDelete('${folder.path}/document.pdf');
    return true;
  }

  /// Documents with pages that still need processing (after a restart).
  Future<List<ScannedDocument>> pendingDocuments() async =>
      (await _store()).pending();

  /// Saves pages that [ScanPipeline] already cropped and enhanced (camera and
  /// gallery imports). Originals are kept so the filter can be changed later.
  Future<ScannedDocument> persistProcessedScan({
    required List<ProcessedPage> pages,
    String filter = ImageFilters.auto,
    String? title,
  }) async {
    final now = DateTime.now();
    final id = _newId();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);
    try {
      final stamp = now.microsecondsSinceEpoch;
      // Pages whose cropped original is missing are skipped; the rest are
      // copied side by side instead of one after the other (a 10-page import
      // copies about 30 files).
      final live = <ProcessedPage>[
        for (final p in pages)
          if (await File(p.original).exists()) p,
      ];
      final saved = <({String original, String page, PageSource? source})>[];
      const batchSize = 8;
      for (var start = 0; start < live.length; start += batchSize) {
        final end = math.min(start + batchSize, live.length);
        final chunk = await Future.wait([
          for (var i = start; i < end; i++)
            _persistScannedPage(folder, stamp, i + 1, live[i]),
        ]);
        saved.addAll(chunk);
      }
      final originals = [for (final s in saved) s.original];
      final pageFiles = [for (final s in saved) s.page];
      final sources = [for (final s in saved) s.source];
      if (pageFiles.isEmpty) {
        throw const FileSystemException('No scanned pages could be found.');
      }
      final docTitle = title ?? _l10n.serviceDefaultScanTitle(_stampNow(now));
      // No PDF here: it is built the first time the document is shared or
      // exported ([ensurePdf]), like after any edit. Building it now would make
      // every import wait for it (it reads all pages again and writes the whole
      // file).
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
      await _insert(doc);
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
    if (refs.isEmpty) throw StateError(_l10n.serviceNothingToAdd);
    final now = DateTime.now();
    final id = _newId();
    final folder = await _docFolder(id);
    await folder.create(recursive: true);
    try {
      final mat = await _materialize(folder, refs);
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
        // Pages that carry edits do not share one filter.
        filter: carried.isEmpty ? filter : 'custom',
        edits: carried,
      );
      await _insert(doc);
      return doc;
    } catch (_) {
      try {
        if (await folder.exists()) await folder.delete(recursive: true);
      } catch (_) {}
      rethrow;
    }
  }

  /// Changes the filter of every page, re-rendering from the originals.
  Future<ScannedDocument> setFilter(
    ScannedDocument doc,
    String filter, {
    ProgressCallback? onProgress,
  }) async {
    _requireSettled(doc);
    if (!doc.hasOriginals) {
      throw StateError(_l10n.serviceNoOriginalsToFilter);
    }
    final folder = await _docFolder(doc.id);
    final pages = await _applyFilter(
      folder,
      doc.originalPaths,
      filter,
      onProgress: onProgress,
    );
    final pdf = await _dropPdf(folder);

    final created = {
      for (final p in pages)
        if (!doc.originalPaths.contains(p)) p,
    };
    final updated = await _replaceLatest(
      doc.id,
      (current) => current.copyWith(
        imagePaths: pages,
        pdfPath: pdf,
        filter: filter,
        edits: const {}, // every page was re-rendered from its original
        updatedAt: DateTime.now(),
      ),
      createdFiles: created,
    );

    // Old files go only after the index no longer points at them.
    final keep = {
      ...pages,
      ...updated.originalPaths,
      for (final s in updated.sources) ?s?.path,
    };
    for (final old in doc.imagePaths) {
      if (!keep.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  /// Crops one page to a four-corner [quad] (normalised 0..1 coordinates on the
  /// picture the crop editor showed) and flattens it into a rectangle.
  ///
  /// Non-destructive: the cut is always made on the page's untouched source
  /// photo, which is kept. A page without one yet (scanned before sources
  /// existed, or from the Google scanner) promotes its current picture to be
  /// its source, so the next crop starts from what it is now and nothing is
  /// thrown away. The cropped original and the filtered page are derived
  /// results, re-rendered from the source each time.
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
      // Page without a kept original: cut the page itself.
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
    final created = {
      if (pages[index] != oldPage) pages[index],
      if (oldOriginal != null && originals[index] != oldOriginal)
        originals[index],
    };
    final updated = await _replaceLatest(
      doc.id,
      (current) => current.copyWith(
        imagePaths: pages,
        originalPaths: originals,
        sources: _compact(sources),
        pdfPath: pdf,
        ocrText: null, // crop changes visible text
        edits: Map<String, PageEdit>.of(current.edits)..remove(oldPage),
        updatedAt: DateTime.now(),
      ),
      createdFiles: created,
    );
    // Old files go only after the index no longer points at them.
    final keep = {...pages, ...originals, for (final s in sources) ?s?.path};
    for (final old in {oldPage, ?oldOriginal}) {
      if (!keep.contains(old)) await _tryDelete(old);
    }
    return updated;
  }

  /// Renders each page in [adjusts] again from its unfiltered original with the
  /// given Enhance settings (brightness, contrast, sharpness, shadow, glare,
  /// show-through removal).
  ///
  /// The document becomes a 'custom' (mixed) one: pages no longer share a
  /// single filter.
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
      throw StateError(_l10n.serviceNoOriginalToRestore);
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
    final created = {
      for (final p in pages)
        if (!doc.imagePaths.contains(p) && !doc.originalPaths.contains(p)) p,
    };
    final updated = await _replaceLatest(
      doc.id,
      (current) => current.copyWith(
        imagePaths: pages,
        sources: _compact(sources),
        pdfPath: pdf,
        filter: 'custom',
        edits: edits,
        ocrText: clearOcr ? null : current.ocrText,
        updatedAt: DateTime.now(),
      ),
      createdFiles: created,
    );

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
    if (added.isEmpty) throw StateError(_l10n.serviceNoPagesCaptured);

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

    final created = {
      for (final p in pages)
        if (!doc.imagePaths.contains(p)) p,
      for (final p in originals)
        if (!doc.originalPaths.contains(p)) p,
    };
    final updated = await _replaceLatest(
      doc.id,
      (current) => current.copyWith(
        imagePaths: pages,
        originalPaths: originals,
        sources: sources,
        pdfPath: pdf,
        filter: mixed ? 'custom' : current.filter,
        ocrText: null, // text no longer matches the pages
        updatedAt: DateTime.now(),
      ),
      createdFiles: created,
    );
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
      throw StateError(_l10n.serviceNeedAtLeastOnePage);
    }
    final folder = await _docFolder(doc.id);
    final mat = await _materialize(folder, _refs(doc, order));
    final pdf = await _dropPdf(folder);

    final created = {
      for (final p in mat.pages)
        if (!doc.imagePaths.contains(p)) p,
      for (final p in mat.originals)
        if (!doc.originalPaths.contains(p)) p,
    };
    final updated = await _replaceLatest(
      doc.id,
      (current) => current.copyWith(
        imagePaths: mat.pages,
        originalPaths: mat.originals,
        sources: _compact(mat.sources),
        pdfPath: pdf,
        ocrText: null, // page order / content changed
        edits: {
          for (var n = 0; n < order.length; n++)
            if (current.edits[doc.imagePaths[order[n]]] != null)
              mat.pages[n]: current.edits[doc.imagePaths[order[n]]]!,
        },
        updatedAt: DateTime.now(),
      ),
      createdFiles: created,
    );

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
    if (refs.isEmpty) throw StateError(_l10n.serviceNothingToMerge);
    final filters = docs.map((d) => d.filter).toSet();
    final merged = await _createFromRefs(
      refs,
      title: _l10n.serviceDefaultMergedTitle(_stampNow()),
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
      throw StateError(_l10n.serviceSplitSelectionInvalid);
    }
    final newDoc = await _createFromRefs(
      _refs(doc, sorted),
      title: _l10n.serviceDefaultSplitTitle(doc.title),
      filter: doc.filter,
    );
    try {
      await replacePages(doc, remaining);
    } catch (_) {
      try {
        await deleteDocument(newDoc);
      } catch (_) {}
      rethrow;
    }
    return newDoc;
  }

  Future<void> deletePages(ScannedDocument doc, Set<int> indices) async {
    final remaining = [
      for (var i = 0; i < doc.imagePaths.length; i++)
        if (!indices.contains(i)) i,
    ];
    if (remaining.isEmpty) {
      throw StateError(_l10n.serviceDeleteWholeDocInstead);
    }
    await replacePages(doc, remaining);
  }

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
  /// were in [doc], then removes the backup. Swaps directories atomically so
  /// a missing backup or failed copy never destroys the live folder.
  Future<void> restoreDocument(ScannedDocument doc, Directory backup) async {
    if (!await backup.exists()) {
      throw StateError(_l10n.serviceBackupUnavailable);
    }
    final folder = await _docFolder(doc.id);
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final staging = Directory('${folder.path}.restore_$stamp');
    final previous = Directory('${folder.path}.old_$stamp');
    var movedLive = false;
    var swappedIn = false;
    try {
      await _copyDirectory(backup, staging);
      if (await folder.exists()) {
        await folder.rename(previous.path);
        movedLive = true;
      }
      await staging.rename(folder.path);
      swappedIn = true;
      await _insert(doc);
    } catch (_) {
      if (swappedIn) {
        await discardBackup(folder);
      } else {
        await discardBackup(staging);
      }
      if (movedLive && await previous.exists()) {
        try {
          await previous.rename(folder.path);
        } catch (_) {}
      }
      rethrow;
    }
    if (movedLive) await discardBackup(previous);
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
    await (await _store()).delete(doc.id);
    _notify(doc.id, null);

    // Delete the whole per-document folder (works for PDF-only documents too).
    final folder = await _docFolder(doc.id);
    if (await folder.exists()) {
      await folder.delete(recursive: true);
    }
  }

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
  ) => _update(docId, (d) => change(d).copyWith(updatedAt: DateTime.now()));
}
