import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/features/documents/application/import_queue.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/features/documents/data/import/incoming_plan.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/application/home_providers.dart';
import 'package:snappaper/features/id_card/presentation/id_card_screen.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/scan/presentation/camera_scan_screen.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Every way a document gets into the library (camera, gallery, files, ID
/// card, other apps), on behalf of the library screen.
class LibraryImporter {
  LibraryImporter({
    required this._host,
    required this._ref,
    required this._open,
    required this._showMessage,
    required this._returnToLibrary,
  });

  final State _host;
  final WidgetRef _ref;
  final Future<void> Function(ScannedDocument doc, {DocumentAction? action})
  _open;
  final void Function(String message) _showMessage;

  /// Closes the screens above the library; false when one stayed.
  final Future<bool> Function() _returnToLibrary;

  /// The camera screen is open (started from the Scan button, a widget or a
  /// launcher shortcut). A second tap on a widget must not open a second one.
  bool get cameraOpen => _cameraOpen;
  bool _cameraOpen = false;

  /// Files opened from other apps wait here while one is being imported.
  final List<IncomingBatch> _incomingQueue = [];
  bool _incomingRunning = false;

  StorageService get _storageService => _ref.read(storageServiceProvider);
  CaptureService get _captureService => _ref.read(captureServiceProvider);
  ImportService get _importService => _ref.read(importServiceProvider);
  LibraryJobController get _job => _ref.read(libraryJobProvider.notifier);
  bool get _isScanning => _ref.read(libraryJobProvider).running;
  AppLocalizations get _l10n => AppLocalizations.of(_host.context);

  void _setStatus(String? message, {double? progress}) {
    if (!_host.mounted) return;
    _job.report(message, progress: progress);
  }

  /// One batch at a time, in the order they arrived.
  Future<void> handleIncoming(IncomingBatch batch) async {
    if (!_host.mounted) return;
    _incomingQueue.add(batch);
    if (_incomingRunning) return;
    _incomingRunning = true;
    try {
      while (_incomingQueue.isNotEmpty && _host.mounted) {
        await _processIncoming(_incomingQueue.removeAt(0));
      }
    } finally {
      _incomingRunning = false;
    }
  }

  Future<void> _processIncoming(IncomingBatch batch) async {
    final plan = planIncoming(batch, l10n: _l10n);
    if (plan.problems.isNotEmpty) _showMessage(plan.problems.join('\n'));
    if (plan.jobCount == 0) return;

    // Another import or scan is running: wait for it rather than overlap.
    while (_isScanning && _host.mounted) {
      await Future<void>.delayed(const Duration(milliseconds: 300));
    }
    if (!_host.mounted) return;

    // Same as a widget tap: close screens above the library first (one that
    // asks about unsaved changes can still ask). If one stays, the file is
    // still imported, just not opened on top of it.
    final atLibrary = await _returnToLibrary();
    if (!_host.mounted) return;

    final open = atLibrary && plan.jobCount == 1;
    var imported = 0;
    for (final file in plan.documents) {
      if (!_host.mounted) return;
      if (await _importFromPath(file.path, file.name, open: open)) imported++;
      await _dropIncoming(file.path);
    }
    if (plan.pictures.isNotEmpty && _host.mounted) {
      final ok = await _importIncomingPictures([
        for (final f in plan.pictures) f.path,
      ], open: open);
      if (ok) imported++;
    }
    if (_host.mounted && imported > 0 && !open) {
      _showMessage(_l10n.homeImportedCount(imported));
    }
  }

  /// Several pictures shared together become one document (like the gallery
  /// import). The copies are left for the temp cleaner: the pending scan reads
  /// them while it is enhanced.
  Future<bool> _importIncomingPictures(
    List<String> paths, {
    required bool open,
  }) async {
    if (!_host.mounted) return false;
    _job.start();
    try {
      await _processAndSave(paths, open: open);
      return true;
    } catch (e) {
      _showMessage(_l10n.homeImportFailed(friendlyErrorFor(e, l10n: _l10n)));
      return false;
    } finally {
      if (_host.mounted) _job.finish();
    }
  }

  /// Removes the private copy of a shared file once it has been imported.
  /// Only ever deletes inside a folder this feature created.
  Future<void> _dropIncoming(String path) async {
    try {
      final dir = File(path).parent;
      if (dir.uri.pathSegments
          .where((s) => s.isNotEmpty)
          .last
          .startsWith('incoming_')) {
        await dir.delete(recursive: true);
      }
    } catch (_) {}
  }

  /// Our own camera with a live page outline. Every shot is
  /// auto-cropped to the page and given the magic colour filter.
  Future<void> scan() async {
    if (_isScanning || cameraOpen) return;
    unawaited(
      ScanPipeline.prewarm(),
    ); // workers + page model ready by the first shot
    _cameraOpen = true;
    final Object? result;
    try {
      result = await Navigator.of(_host.context).push<Object?>(
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => const CameraScanScreen(),
        ),
      );
    } finally {
      _cameraOpen = false;
    }
    if (!_host.mounted || result == null) return;
    if (result is List<ProcessedPage>) {
      _job.start();
      try {
        await _saveProcessed(result);
      } catch (e) {
        _showMessage(
          _l10n.homeSaveScanFailed(friendlyErrorFor(e, l10n: _l10n)),
        );
      } finally {
        if (_host.mounted) _job.finish();
      }
    } else if (result == CameraScanExit.gallery) {
      await fromGallery();
    }
  }

  /// Saves pages that were already cropped and enhanced, and opens them.
  Future<void> _saveProcessed(List<ProcessedPage> pages) async {
    if (pages.isEmpty) return;
    _setStatus(_l10n.commonSaving);
    try {
      final doc = await _storageService.persistProcessedScan(pages: pages);
      unawaited(HapticFeedback.mediumImpact());
      if (!_host.mounted) return;
      _setStatus(null);
      unawaited(_open(doc)); // not awaited: unlock the Scan button right away
    } finally {
      _setStatus(null);
    }
  }

  Future<void> fromGallery() async {
    if (_isScanning) return;
    _job.start();
    try {
      final paths = await _captureService.pickFromGallery();
      if (paths.isEmpty) return;
      await _processAndSave(paths);
    } catch (e) {
      _showMessage(_l10n.homeImportFailed(friendlyErrorFor(e, l10n: _l10n)));
    } finally {
      if (_host.mounted) _job.finish();
    }
  }

  /// Creates the document at once from the untouched photos and opens it. The
  /// pages are found, cut flat and enhanced in the background
  /// ([ImportQueue]) and replace the photos one by one as they finish, so
  /// nothing waits for the whole batch.
  Future<void> _processAndSave(
    List<String> rawPaths, {
    bool open = true,
  }) async {
    final total = rawPaths.length;
    _setStatus(_l10n.homeOpeningPhotos(total));
    try {
      final doc = await _storageService.createPendingScan(rawPaths: rawPaths);
      unawaited(HapticFeedback.mediumImpact());
      _ref.read(importQueueProvider.notifier).enqueue(doc);
      if (!_host.mounted) return;
      _setStatus(null);
      if (open) {
        unawaited(_open(doc)); // not awaited: unlock the buttons right away
      }
    } finally {
      _setStatus(null);
    }
  }

  bool _idCardOpen = false;
  bool _pickingFile = false;

  Future<void> idCards() async {
    if (_isScanning || _idCardOpen) return;
    _idCardOpen = true;
    try {
      final doc = await Navigator.of(_host.context).push<ScannedDocument>(
        MaterialPageRoute(builder: (_) => const IdCardScreen()),
      );
      if (doc == null) return;
      if (_host.mounted) unawaited(_open(doc));
    } finally {
      _idCardOpen = false;
    }
  }

  /// Pick a PDF / Word / text / image file and turn it into a document, so
  /// it can be filtered, read with OCR, and converted like any scan.
  ///
  /// [extensions] narrows what the picker offers (Word to PDF, Text to PDF);
  /// a file that still gets through with another type is refused.
  Future<void> file({
    List<String>? extensions,
    DocumentAction? thenAction,
  }) async {
    if (_isScanning || _pickingFile) return;
    _pickingFile = true;
    File? tempCopy;
    try {
      final allowed = extensions ?? ImportService.supported;
      PlatformFile? file;
      try {
        file = await FilePicker.pickFile(
          type: FileType.custom,
          allowedExtensions: allowed,
        );
      } catch (e) {
        _showMessage(
          _l10n.homeOpenFilePickerFailed(friendlyErrorFor(e, l10n: _l10n)),
        );
        return;
      }
      if (file == null || !_host.mounted) return;
      final ext = ImportService.extensionOf(file.name);
      if (ext == null || !allowed.contains(ext)) {
        _showMessage(
          extensions == null
              ? _l10n.homeFileTypeUnsupported
              : _l10n.homeFileTypeAllowed(allowed.join(' / .')),
        );
        return;
      }

      // Normally a real file path. If the picker only gave a content URI, copy
      // the bytes into a temp file with size check and safe filename.
      var path = file.path;
      if (path == null) {
        try {
          final size = await file.length();
          if (size != null && size == 0) {
            _showMessage(_l10n.homeFileEmpty(file.name));
            return;
          }
          if (size != null && size > 100 * 1024 * 1024) {
            _showMessage(_l10n.homeFileTooLarge);
            return;
          }
          final tmp = await getTemporaryDirectory();
          final safeName = file.name
              .replaceAll(RegExp(r'[/\\:\x00-\x1F*?"<>|]'), '_')
              .replaceAll('..', '_');
          final copy = File(
            '${tmp.path}/convert_${DateTime.now().microsecondsSinceEpoch}_$safeName',
          );
          tempCopy = copy;
          final out = copy.openWrite();
          var written = 0;
          try {
            await for (final chunk in file.readAsByteStream()) {
              written += chunk.length;
              if (written > 100 * 1024 * 1024) {
                throw StateError(_l10n.homeFileTooLarge);
              }
              out.add(chunk);
            }
            await out.flush();
          } finally {
            await out.close();
          }
          path = copy.path;
        } catch (e) {
          _showMessage(
            _l10n.homeCouldNotReadFile(friendlyErrorFor(e, l10n: _l10n)),
          );
          return;
        }
      }

      await _importFromPath(path, file.name, thenAction: thenAction);
    } finally {
      _pickingFile = false;
      if (tempCopy != null) {
        try {
          if (await tempCopy.exists()) await tempCopy.delete();
        } catch (_) {}
      }
    }
  }

  /// Imports a file that is already on disk (picked, or opened from another
  /// app) and, unless [open] is false, opens the new document. False when it
  /// could not be imported (the reason has been shown).
  Future<bool> _importFromPath(
    String path,
    String name, {
    DocumentAction? thenAction,
    bool open = true,
  }) async {
    // Not every picker version reports a size, so measure the file itself.
    try {
      if (await File(path).length() == 0) {
        _showMessage(_l10n.homeFileEmpty(name));
        return false;
      }
    } catch (e) {
      _showMessage(
        _l10n.homeCouldNotReadFile(friendlyErrorFor(e, l10n: _l10n)),
      );
      return false;
    }
    if (!_host.mounted) return false;

    var cancelled = false;
    _job.start(
      onCancel: () {
        cancelled = true;
        _setStatus(_l10n.commonCancelling);
      },
    );
    _setStatus(_l10n.homeImportingFile(name));
    try {
      final doc = await _importService.importFile(
        path,
        displayName: name,
        onStatus: _setStatus,
        isCancelled: () => cancelled,
      );
      if (cancelled) {
        if (_host.mounted) _showMessage(_l10n.homeImportCancelled);
        return false;
      }
      unawaited(HapticFeedback.mediumImpact());
      _setStatus(null);
      if (open && _host.mounted) unawaited(_open(doc, action: thenAction));
      return true;
    } on ImportCancelledException {
      if (_host.mounted) _showMessage(_l10n.homeImportCancelled);
      return false;
    } catch (e) {
      _showMessage(_l10n.homeImportFailed(friendlyErrorFor(e, l10n: _l10n)));
      return false;
    } finally {
      _setStatus(null);
      if (_host.mounted) _job.finish();
    }
  }
}
