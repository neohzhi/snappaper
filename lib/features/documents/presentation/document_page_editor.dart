import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/finger_remover.dart';
import 'package:snappaper/core/imaging/processing/handwriting_remover.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:snappaper/core/imaging/processing/signature_stamper.dart';
import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/core/widgets/edit_review_screen.dart';
import 'package:snappaper/features/adjust/domain/enhance_page.dart';
import 'package:snappaper/features/adjust/presentation/adjust_screen.dart';
import 'package:snappaper/features/adjust/presentation/filter_screen.dart';
import 'package:snappaper/features/crop/presentation/crop_screen.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/documents/presentation/widgets/ink_removal_sheet.dart';
import 'package:snappaper/features/eraser/presentation/eraser_screen.dart';
import 'package:snappaper/features/signature/presentation/sign_page_screen.dart';

/// Everything that changes the picture on a page: crop, filter, adjust,
/// signature, eraser and clean-up, on behalf of the screen showing it.
class DocumentPageEditor {
  DocumentPageEditor({
    required this._host,
    required this._document,
    required this._page,
    required this._storage,
    required this._run,
    required this._setBusy,
    required this._snack,
    required this._showPage,
  });

  final State _host;
  final ScannedDocument Function() _document;

  /// The page on screen.
  final int Function() _page;
  final StorageService _storage;

  /// Runs a save with the screen busy; false, with a notice, when it failed.
  final Future<bool> Function(
    Future<ScannedDocument> Function() op,
    String label,
    String errorPrefix,
  )
  _run;
  final void Function(String? label) _setBusy;
  final void Function(String message) _snack;
  final void Function(int page) _showPage;

  ScannedDocument get _doc => _document();
  Future<void> crop() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _page();
    final edit = _doc.editOf(index);
    if (edit != null &&
        (edit.losesOnRebuild || !(edit.adjust?.isDefault ?? true))) {
      final ok = await _confirm(
        'Crop this page?',
        'Cropping rebuilds the page from the original photo, so its '
            '${edit.isSigned
                ? 'signature'
                : edit.retouched
                ? 'erased or cleaned areas'
                : 'filter adjustments'} will be removed.',
        'Crop anyway',
      );
      if (!ok || !_host.mounted) return;
    }
    // Always reopen the crop on the UNTOUCHED photo with the previous frame
    // pre-selected, never on the already-cropped page, so nothing that was cut
    // off is lost. Pages without a kept photo (older scans, Google scanner)
    // fall back to their unfiltered original; cropping them keeps that picture
    // as the source for next time.
    var src = _doc.sourceOf(index);
    if (src != null && !await File(src.path).exists()) src = null;
    if (!_host.mounted) return;
    final source =
        src?.path ??
        (_doc.hasOriginals
            ? _doc.originalPaths[index]
            : _doc.imagePaths[index]);
    final quad = await Navigator.of(_host.context).push<Quad>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            CropScreen(imagePath: source, initialQuad: src?.cropQuad),
      ),
    );
    if (quad == null || !_host.mounted) return;
    await _run(
      () => _storage.cropPage(_doc, index, quad),
      'Cropping…',
      'Could not crop',
    );
  }

  /// The base look page [index] was last rendered with.
  String _lookOf(int index) {
    final f = _doc.filter == 'custom'
        ? (_doc.sourceOf(index)?.pageFilter ?? ImageFilters.original)
        : _doc.filter;
    return switch (f) {
      ImageFilters.original ||
      ImageFilters.auto ||
      ImageFilters.bw ||
      ImageFilters.gray => f,
      // ID card look has no Enhance equivalent: start from Magic colour.
      _ =>
        ImageFilters.isRenderable(f)
            ? ImageFilters.auto
            : ImageFilters.original,
    };
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: _host.context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok == true;
  }

  /// Look and sliders page [i] has right now. Without a kept original the page
  /// itself is the starting point and already contains earlier adjustments, so
  /// the sliders start neutral.
  PageAdjust _adjustOf(int i) {
    if (!_doc.hasOriginals) return PageAdjust.forLook(ImageFilters.original);
    return _doc.editOf(i)?.adjust ?? PageAdjust.forLook(_lookOf(i));
  }

  List<EnhancePage> _enhancePages() => [
    for (var i = 0; i < _doc.pageCount; i++)
      EnhancePage(
        basePath: _doc.hasOriginals
            ? _doc.originalPaths[i]
            : _doc.imagePaths[i],
        thumbPath: _doc.imagePaths[i],
        current: _adjustOf(i),
        signed: _doc.hasOriginals && (_doc.editOf(i)?.isSigned ?? false),
      ),
  ];

  /// Filter: Original, No shadow, B&W, Grayscale, for all pages or a chosen few.
  Future<void> filter() async {
    if (_doc.imagePaths.isEmpty) return;
    if (!_doc.hasOriginals) {
      _snack(
        'Filters need the original photo, which this document does not have. Use Adjust instead.',
      );
      return;
    }
    final result = await Navigator.of(_host.context).push<FilterResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            FilterScreen(pages: _enhancePages(), initialIndex: _page()),
      ),
    );
    if (result == null || !_host.mounted) return;
    await _commitAdjusts({
      for (final i in result.pages) i: _adjustOf(i).withLook(result.look),
    });
  }

  /// Adjust: brightness, contrast, sharpness, shadow / glare / show-through
  /// removal, for all pages or a chosen few. Each page keeps its own filter.
  Future<void> adjust() async {
    if (_doc.imagePaths.isEmpty) return;
    final result = await Navigator.of(_host.context).push<AdjustResult>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) =>
            AdjustScreen(pages: _enhancePages(), initialIndex: _page()),
      ),
    );
    if (result == null || !_host.mounted) return;
    await _commitAdjusts({
      for (final i in result.pages) i: result.change.applyTo(_adjustOf(i)),
    });
  }

  /// Renders [wanted] (page index to its new look and sliders) and saves it.
  Future<void> _commitAdjusts(Map<int, PageAdjust> wanted) async {
    final hasOriginal = _doc.hasOriginals;
    final changed = <int, PageAdjust>{
      for (final e in wanted.entries)
        if (e.value != _adjustOf(e.key)) e.key: e.value,
    };
    if (changed.isEmpty) return;

    // Every page given the same plain look is just a document filter: keep it
    // one (it also keeps the document out of the "mixed" state).
    final firstLook = wanted.values.first.look;
    final asDocumentFilter =
        hasOriginal &&
        wanted.length == _doc.pageCount &&
        wanted.values.every((a) => a.isDefault && a.look == firstLook);

    final affected = asDocumentFilter
        ? [for (var i = 0; i < _doc.pageCount; i++) i]
        : changed.keys.toList();
    final signed = hasOriginal
        ? affected.where((i) => _doc.editOf(i)?.losesOnRebuild ?? false).length
        : 0;
    if (signed > 0) {
      final ok = await _confirm(
        'Discard page edits?',
        signed == 1
            ? 'This rebuilds a page from its original, which removes its signature or erased areas.'
            : 'This rebuilds the pages from their originals, which removes the signatures or erased areas on $signed of them.',
        'Apply anyway',
      );
      if (!ok || !_host.mounted) return;
    }

    void progress(int p, int t) {
      _setBusy('Applying to page $p of $t…');
    }

    if (asDocumentFilter) {
      await _run(
        () => _storage.setFilter(_doc, firstLook, onProgress: progress),
        'Applying…',
        'Could not apply the filter',
      );
      return;
    }
    await _run(
      () => _storage.adjustPages(_doc, changed, onProgress: progress),
      'Applying…',
      'Could not apply the changes',
    );
  }

  /// Draw a signature once (kept on the phone), then place it on this page.
  Future<void> sign() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _page();
    final placements = await Navigator.of(_host.context)
        .push<List<SignaturePlacement>>(
          MaterialPageRoute(
            fullscreenDialog: true,
            builder: (_) => SignPageScreen(pagePath: _doc.imagePaths[index]),
          ),
        );
    if (placements == null || placements.isEmpty || !_host.mounted) return;
    final ok = await _run(
      () => _storage.signPage(_doc, index, placements),
      'Adding signature…',
      'Could not add the signature',
    );
    if (!ok || !_host.mounted) return;
    AppSnack.show(
      _host.context,
      placements.length == 1
          ? 'Signature added'
          : '${placements.length} signatures added',
      actionLabel: _doc.hasOriginals ? 'Remove' : null,
      onAction: () {
        if (!_host.mounted ||
            index < 0 ||
            index >= _doc.pageCount ||
            !(_doc.editOf(index)?.isSigned ?? false)) {
          return;
        }
        removeSignatures(index);
      },
    );
  }

  bool _removingSignatures = false;

  /// Asks first: removing re-renders the page from its original, which also
  /// drops every signature on it, not only the last one added.
  Future<void> removeSignatures(int index) async {
    if (!_host.mounted ||
        _removingSignatures ||
        index < 0 ||
        index >= _doc.pageCount ||
        !(_doc.editOf(index)?.isSigned ?? false)) {
      return;
    }
    _removingSignatures = true;
    try {
      final ok = await showDialog<bool>(
        context: _host.context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.gesture),
          title: const Text('Remove signatures?'),
          content: Text(
            (_doc.editOf(index)?.retouched ?? false)
                ? 'Every signature on page ${index + 1} will be removed. Areas '
                      'you erased or cleaned on this page will also come back.'
                : 'Every signature on page ${index + 1} will be removed. The '
                      'rest of the page stays as it is.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (ok != true || !_host.mounted) return;
      await _run(
        () => _storage.clearSignatures(_doc, index),
        'Removing signature…',
        'Could not remove the signature',
      );
    } finally {
      _removingSignatures = false;
    }
  }

  /// Applies an edited image to page [index] and offers Undo for a few seconds.
  /// The page as it was (picture, edit record, text) is kept aside in one small
  /// temp file, not as a copy of the whole document.
  Future<bool> _applyPageEdit(
    int index,
    String newPath, {
    required String busy,
    required String error,
    required String done,
  }) async {
    final before = _doc;
    String? backup;
    try {
      final tmp = await getTemporaryDirectory();
      backup =
          '${tmp.path}/undo_page_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File(before.imagePaths[index]).copy(backup);
    } catch (_) {
      backup = null; // no Undo, the edit itself still goes ahead
    }
    final ok = await _run(
      () => _storage.updatePageImage(_doc, index, newPath),
      busy,
      error,
    );
    final kept = backup;
    if (!ok || kept == null || !_host.mounted) {
      if (kept != null) {
        try {
          await File(kept).delete();
        } catch (_) {}
      }
      if (ok) _snack(done);
      return ok;
    }
    final applied = _doc.imagePaths[index];
    final storage = _storage;
    unawaited(HapticFeedback.mediumImpact());
    unawaited(
      AppSnack.show(
        _host.context,
        done,
        duration: const Duration(seconds: 6),
        actionLabel: 'Undo',
        protect: true,
      ).closed.then((reason) async {
        if (reason == SnackBarClosedReason.action) {
          // Only while the page is still the one this edit produced.
          if (!_host.mounted ||
              index >= _doc.imagePaths.length ||
              _doc.imagePaths[index] != applied) {
            _snack('The page has changed since, so this cannot be undone.');
          } else {
            try {
              await storage.restorePageImage(
                _doc,
                index,
                kept,
                before.editOf(index),
                ocrText: before.ocrText,
              );
              _showPage(index);
              _snack('Edit undone');
            } catch (e) {
              _snack('Could not undo: ${friendlyError(e)}');
            }
          }
        }
        try {
          await File(kept).delete();
        } catch (_) {}
      }),
    );
    return true;
  }

  Future<void> erase({bool inkOnly = false}) async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _page();
    final editedPath = await Navigator.of(_host.context).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => EraserScreen(
          imagePath: _doc.imagePaths[index],
          startInkOnly: inkOnly,
        ),
      ),
    );
    if (editedPath == null || !_host.mounted) return;
    await _applyPageEdit(
      index,
      editedPath,
      busy: 'Applying eraser…',
      error: 'Could not apply eraser',
      done: 'Page erased',
    );
  }

  Future<void> removeFingers() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _page();
    _setBusy('Scanning for fingers on borders…');
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/finger_clean_$stamp.jpg';
      // Look for fingers in the colour original (skin has no colour left on a
      // gray or black and white page); clean the page as it is shown.
      final res = await FingerRemover.processFile(
        _doc.imagePaths[index],
        dest,
        detectFrom: _doc.hasOriginals ? _doc.originalPaths[index] : null,
      );
      if (!_host.mounted) return;
      if (res.detected) {
        _setBusy(null);
        // Colour alone cannot tell a finger from every skin-coloured thing on a
        // page, so the person checks the result before the page is changed.
        final apply = await showEditReview(
          _host.context,
          title: res.fingerCount == 1
              ? 'Finger removed'
              : '${res.fingerCount} fingers removed',
          beforePath: _doc.imagePaths[index],
          afterPath: dest,
        );
        if (!apply || !_host.mounted) {
          _snack('Kept the page as it was');
          return;
        }
        await _applyPageEdit(
          index,
          dest,
          busy: 'Removing fingers…',
          error: 'Could not remove fingers',
          done: 'Removed ${res.fingerCount} finger(s)',
        );
      } else {
        _snack('No fingers detected on page borders');
      }
    } catch (e) {
      _snack('Could not remove fingers: ${friendlyError(e)}');
    } finally {
      _setBusy(null);
    }
  }

  /// Asks how to remove the writing: brush over it (the Eraser with Pen only
  /// on), colour pen on the whole page, or all dark ink on the whole page.
  /// The whole-page ways show a before / after the person confirms.
  Future<void> removeHandwriting() async {
    if (_doc.imagePaths.isEmpty) return;
    final choice = await showInkRemovalSheet(_host.context);
    if (choice == null || !_host.mounted) return;
    if (choice == InkRemoval.brush) {
      await erase(inkOnly: true);
      return;
    }
    final coloured = choice == InkRemoval.coloured;
    final index = _page();
    _setBusy('Removing ink…');
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/handwriting_clean_$stamp.jpg';
      final res = await HandwritingRemover.processFile(
        _doc.imagePaths[index],
        dest,
        coloured: coloured,
      );
      if (!_host.mounted) return;
      if (!res.detected) {
        _snack(
          coloured
              ? 'No coloured ink found on this page'
              : 'No dark ink found on this page',
        );
        return;
      }
      _setBusy(null);
      final apply = await showEditReview(
        _host.context,
        title: 'Ink removed',
        beforePath: _doc.imagePaths[index],
        afterPath: dest,
      );
      if (!apply || !_host.mounted) {
        _snack('Kept the page as it was');
        return;
      }
      await _applyPageEdit(
        index,
        dest,
        busy: 'Removing ink…',
        error: 'Could not remove ink',
        done: 'Ink removed',
      );
    } catch (e) {
      _snack('Could not remove ink: ${friendlyError(e)}');
    } finally {
      _setBusy(null);
    }
  }
}
