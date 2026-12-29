import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/utils/device_saver.dart';
import 'package:snappaper/core/utils/file_share.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/features/documents/data/export/export_service.dart';
import 'package:snappaper/features/documents/data/export/zip_images.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/documents/presentation/widgets/sheet_tile.dart';
import 'package:snappaper/l10n/app_localizations.dart';

enum DocumentExport { wordText, wordPictures, excel, text }

/// What to do with a file once its type is chosen.
enum _Delivery { share, save, gallery }

/// Sharing, saving and converting one document, on behalf of the screen that
/// shows it.
class DocumentShareFlow {
  DocumentShareFlow({
    required this._host,
    required this._document,
    required this._exporter,
    required this._storage,
    required this._ensurePdf,
    required this._setBusy,
    required this._snack,
  });

  final State _host;
  final ScannedDocument Function() _document;
  final ExportService _exporter;
  final StorageService _storage;
  final Future<bool> Function() _ensurePdf;

  /// Shows the screen as busy with [label]; null ends it. Safe after dispose.
  final void Function(String? label) _setBusy;
  final void Function(String message) _snack;

  ScannedDocument get _doc => _document();
  BuildContext get context => _host.context;
  bool get mounted => _host.mounted;
  AppLocalizations get _l10n => AppLocalizations.of(context);

  String _safeName(String name) =>
      FileShare.safeBaseName(name, fallback: _l10n.defaultDocumentFileName);

  static String _extOf(String path) {
    final dot = path.lastIndexOf('.');
    return dot == -1 ? 'jpg' : path.substring(dot + 1).toLowerCase();
  }

  static String _mimeOf(String path) => switch (_extOf(path)) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    _ => 'image/jpeg',
  };

  /// Second step after choosing a file type: hand it to another app, or keep a
  /// copy on this device. Null when dismissed.
  Future<_Delivery?> _askDelivery(String what, {bool gallery = false}) {
    final theme = Theme.of(context);
    final l10n = _l10n;
    return showModalBottomSheet<_Delivery>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    what,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
              SheetTile(
                icon: Icons.ios_share_rounded,
                title: l10n.commonShare,
                onTap: () => Navigator.pop(ctx, _Delivery.share),
              ),
              // Pictures go to the gallery instead of a file on the device.
              if (!gallery)
                SheetTile(
                  icon: Icons.save_alt_rounded,
                  title: l10n.commonSaveToDevice,
                  onTap: () => Navigator.pop(ctx, _Delivery.save),
                ),
              // Pictures only: straight into the phone's photo gallery.
              if (gallery)
                SheetTile(
                  icon: Icons.photo_library_outlined,
                  title: l10n.shareSaveToGallery,
                  onTap: () => Navigator.pop(ctx, _Delivery.gallery),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Opens the system "save as" screen so the user picks where the file goes.
  /// Give the file's [path] when there is one (streamed, never held in
  /// memory), or [bytes] for data built in memory.
  Future<void> _saveToDevice(
    String name,
    String mime, {
    String? path,
    Uint8List? bytes,
  }) async {
    if (DeviceSaver.busy) return;
    final l10n = _l10n;
    try {
      final outcome = await DeviceSaver.save(
        path: path,
        bytes: bytes,
        name: name,
        mime: mime,
        l10n: l10n,
      );
      if (outcome == SaveOutcome.saved && mounted) {
        _snack(_l10n.shareSavedFile(name));
      }
    } catch (e) {
      if (mounted) {
        final t = _l10n;
        _snack(t.shareSaveFailed(friendlyErrorFor(e, l10n: t)));
      }
    }
  }

  Future<void> _deliverFile(
    String path,
    String name,
    String mime,
    _Delivery how,
  ) async {
    if (how == _Delivery.share) {
      try {
        await FileShare.share([ShareItem(path, name, mime)], text: _doc.title);
      } catch (e) {
        if (mounted) {
          final t = _l10n;
          _snack(t.shareFileFailed(friendlyErrorFor(e, l10n: t)));
        }
      }
      return;
    }
    await _saveToDevice(name, mime, path: path);
  }

  Future<void> _sharePdf() async {
    final l10n = _l10n;
    final how = await _askDelivery(l10n.sharePdfLabel);
    if (how == null || !mounted) return;
    final ok = await _ensurePdf();
    if (!mounted) return;
    final path = _doc.pdfPath;
    if (ok && path != null && await File(path).exists()) {
      await _deliverFile(
        path,
        '${_safeName(_doc.title)}.pdf',
        'application/pdf',
        how,
      );
    } else {
      _snack(_l10n.sharePdfPrepareRetry);
    }
  }

  Future<void> shareImages() async {
    if (_doc.imagePaths.isEmpty) return;
    final how = await _askDelivery(_l10n.shareImagesLabel, gallery: true);
    if (how == null || !mounted) return;
    await _deliverImages(how);
  }

  /// Puts every page into the photo gallery as its own picture (no zip). Each
  /// page is copied to a temporary file with a readable name first, because the
  /// gallery keeps the file's name.
  Future<void> _saveToGallery(List<String> paths) async {
    _setBusy(_l10n.commonSaving);
    Directory? temp;
    try {
      if (!await Gal.hasPermission() && !await Gal.requestPermission()) {
        if (mounted) _snack(_l10n.sharePhotoPermission);
        return;
      }
      temp = await Directory.systemTemp.createTemp('gallery_');
      final base = _safeName(_doc.title);
      for (var i = 0; i < paths.length; i++) {
        final name = FileShare.pageName(
          base,
          i,
          paths.length,
          _extOf(paths[i]),
        );
        final copy = await File(paths[i]).copy('${temp.path}/$name');
        await Gal.putImage(copy.path);
      }
      if (mounted) _snack(_l10n.shareSavedToGallery(paths.length));
    } on GalException catch (e) {
      if (mounted) {
        final t = _l10n;
        _snack(switch (e.type) {
          GalExceptionType.permissionDenied => t.sharePhotoPermission,
          GalExceptionType.notEnoughSpace => t.shareGalleryFailed(
            t.errorNotEnoughSpace,
          ),
          GalExceptionType.notSupportedFormat => t.shareGalleryFailed(
            t.errorUnsupportedFormat,
          ),
          GalExceptionType.unexpected => t.shareGalleryFailed(
            t.errorUnexpected,
          ),
        });
      }
    } catch (e) {
      if (mounted) {
        final t = _l10n;
        _snack(t.shareGalleryFailed(friendlyErrorFor(e, l10n: t)));
      }
    } finally {
      try {
        await temp?.delete(recursive: true);
      } catch (_) {}
      _setBusy(null);
    }
  }

  Future<void> _deliverImages(_Delivery how) async {
    final paths = _doc.imagePaths;
    if (paths.isEmpty) return;
    if (how == _Delivery.gallery) {
      await _saveToGallery(List<String>.of(paths));
      return;
    }
    if (how == _Delivery.share) {
      try {
        await FileShare.share([
          for (var i = 0; i < paths.length; i++)
            ShareItem(
              paths[i],
              FileShare.pageName(
                _doc.title,
                i,
                paths.length,
                _extOf(paths[i]),
                fallback: _l10n.defaultDocumentFileName,
              ),
              _mimeOf(paths[i]),
            ),
        ], text: _doc.title);
      } catch (e) {
        if (mounted) {
          final t = _l10n;
          _snack(t.sharePicturesFailed(friendlyErrorFor(e, l10n: t)));
        }
      }
      return;
    }
    // The system save screen writes one file per visit, so several pages go
    // into a single zip instead of asking for a location per page.
    final base = _safeName(_doc.title);
    if (paths.length == 1) {
      final first = paths.first;
      await _saveToDevice(
        '$base.${_extOf(first)}',
        _mimeOf(first),
        path: first,
      );
      return;
    }
    _setBusy(_l10n.commonPreparing);
    File? tempZip;
    try {
      final tmp = await getTemporaryDirectory();
      tempZip = File(
        '${tmp.path}/share_zip_${DateTime.now().microsecondsSinceEpoch}.zip',
      );
      await writeZipImagesInBackground(
        List<String>.of(paths),
        base,
        tempZip.path,
      );
      if (!mounted) return;
      _setBusy(null);
      await _saveToDevice('$base.zip', 'application/zip', path: tempZip.path);
    } catch (e) {
      if (mounted) {
        final t = _l10n;
        _snack(t.sharePrepareImagesFailed(friendlyErrorFor(e, l10n: t)));
      }
    } finally {
      _setBusy(null);
      try {
        if (tempZip != null && await tempZip.exists()) await tempZip.delete();
      } catch (_) {}
    }
  }

  /// Converts the document (OCR where needed), then shares or saves the file.
  Future<void> export(DocumentExport kind) async {
    final l10n = _l10n;
    final how = await _askDelivery(switch (kind) {
      DocumentExport.wordText => l10n.shareWordDoc,
      DocumentExport.wordPictures => l10n.shareWordPictures,
      DocumentExport.excel => l10n.shareExcelTable,
      DocumentExport.text => l10n.shareTextFile,
    });
    if (how == null || !mounted) return;
    final t = _l10n;
    _setBusy(t.commonPreparing);
    try {
      void progress(int page, int total) {
        _setBusy(t.shareReadingPage(page, total));
      }

      final ExportResult result = switch (kind) {
        DocumentExport.wordText => await _exporter.toWord(
          _doc,
          onProgress: progress,
        ),
        DocumentExport.wordPictures => await _exporter.toWord(
          _doc,
          asPictures: true,
        ),
        DocumentExport.excel => await _exporter.toExcel(
          _doc,
          onProgress: progress,
        ),
        DocumentExport.text => await _exporter.toText(
          _doc,
          onProgress: progress,
        ),
      };

      if (result.newOcrText != null) {
        await _storage.saveOcrText(_doc.id, result.newOcrText!);
      }
      if (!mounted) return;
      await _deliverFile(
        result.file.path,
        result.file.uri.pathSegments.last,
        result.mime,
        how,
      );
    } catch (e) {
      if (mounted) {
        final errL10n = _l10n;
        _snack(errL10n.shareExportFailed(friendlyErrorFor(e, l10n: errL10n)));
      }
    } finally {
      _setBusy(null);
    }
  }

  void showSheet() {
    final theme = Theme.of(context);
    final l10n = _l10n;
    Widget label(String text) => Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 16, 4),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          text,
          style: theme.textTheme.labelLarge?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsetsDirectional.fromSTEB(12, 0, 12, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              label(l10n.commonShare),
              if (_doc.pageCount > 0)
                SheetTile(
                  icon: Icons.picture_as_pdf_rounded,
                  title: l10n.sharePdfLabel,
                  onTap: () {
                    Navigator.pop(ctx);
                    _sharePdf();
                  },
                ),
              SheetTile(
                icon: Icons.image_outlined,
                title: l10n.shareImagesLabel,
                onTap: () {
                  Navigator.pop(ctx);
                  shareImages();
                },
              ),
              label(l10n.shareConvertToHeader),
              SheetTile(
                icon: Icons.description_outlined,
                title: l10n.shareWordEditableRow,
                onTap: () {
                  Navigator.pop(ctx);
                  export(DocumentExport.wordText);
                },
              ),
              SheetTile(
                icon: Icons.image_search_outlined,
                title: l10n.shareWordPicturesRow,
                onTap: () {
                  Navigator.pop(ctx);
                  export(DocumentExport.wordPictures);
                },
              ),
              SheetTile(
                icon: Icons.table_chart_outlined,
                title: l10n.shareExcelRow,
                onTap: () {
                  Navigator.pop(ctx);
                  export(DocumentExport.excel);
                },
              ),
              SheetTile(
                icon: Icons.text_snippet_outlined,
                title: l10n.shareTextRow,
                onTap: () {
                  Navigator.pop(ctx);
                  export(DocumentExport.text);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
