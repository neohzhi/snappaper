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
import 'package:snappaper/l10n/app_localizations.dart';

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
  AppLocalizations get _l10n => AppLocalizations.of(_host.context);

  Future<void> crop() async {
    if (_doc.imagePaths.isEmpty) return;
    final l10n = _l10n;
    final index = _page();
    final edit = _doc.editOf(index);
    if (edit != null &&
        (edit.losesOnRebuild || !(edit.adjust?.isDefault ?? true))) {
      final ok = await _confirm(
        l10n.docCropConfirmTitle,
        edit.isSigned
            ? l10n.docCropConfirmSignature
            : edit.retouched
            ? l10n.docCropConfirmRetouched
            : l10n.docCropConfirmFilter,
        l10n.docCropAnyway,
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
    final t = _l10n;
    await _run(
      () => _storage.cropPage(_doc, index, quad),
      t.docCroppingBusy,
      t.docCropFailedPrefix,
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
            child: Text(AppLocalizations.of(ctx).commonCancel),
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
      _snack(_l10n.docFilterNeedsOriginal);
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
    final l10n = _l10n;
    final signed = hasOriginal
        ? affected.where((i) => _doc.editOf(i)?.losesOnRebuild ?? false).length
        : 0;
    if (signed > 0) {
      final ok = await _confirm(
        l10n.docDiscardEditsTitle,
        l10n.docDiscardEditsBody(signed),
        l10n.docApplyAnyway,
      );
      if (!ok || !_host.mounted) return;
    }

    final t = _l10n;
    void progress(int p, int total) {
      _setBusy(t.docApplyingPage(p, total));
    }

    if (asDocumentFilter) {
      await _run(
        () => _storage.setFilter(_doc, firstLook, onProgress: progress),
        t.commonApplying,
        t.docFilterFailedPrefix,
      );
      return;
    }
    await _run(
      () => _storage.adjustPages(_doc, changed, onProgress: progress),
      t.commonApplying,
      t.docAdjustFailedPrefix,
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
    final l10n = _l10n;
    final ok = await _run(
      () => _storage.signPage(_doc, index, placements),
      l10n.docAddingSigBusy,
      l10n.docAddSigFailedPrefix,
    );
    if (!ok || !_host.mounted) return;
    final t = _l10n;
    AppSnack.show(
      _host.context,
      t.docSigAddedCount(placements.length),
      actionLabel: _doc.hasOriginals ? t.commonRemove : null,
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
      final l10n = _l10n;
      final ok = await showDialog<bool>(
        context: _host.context,
        builder: (ctx) => AlertDialog(
          icon: const Icon(Icons.gesture),
          title: Text(l10n.docRemoveSigTitle),
          content: Text(
            (_doc.editOf(index)?.retouched ?? false)
                ? l10n.docRemoveSigRetouched(index + 1)
                : l10n.docRemoveSigPlain(index + 1),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(l10n.commonCancel),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(l10n.commonRemove),
            ),
          ],
        ),
      );
      if (ok != true || !_host.mounted) return;
      final t = _l10n;
      await _run(
        () => _storage.clearSignatures(_doc, index),
        t.docRemovingSigBusy,
        t.docRemoveSigFailedPrefix,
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
    final undoLabel = _l10n.commonUndo;
    unawaited(HapticFeedback.mediumImpact());
    unawaited(
      AppSnack.show(
        _host.context,
        done,
        duration: const Duration(seconds: 6),
        actionLabel: undoLabel,
        protect: true,
      ).closed.then((reason) async {
        if (reason == SnackBarClosedReason.action) {
          // Only while the page is still the one this edit produced.
          if (!_host.mounted ||
              index >= _doc.imagePaths.length ||
              _doc.imagePaths[index] != applied) {
            if (_host.mounted) _snack(_l10n.docUndoPageChanged);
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
              if (_host.mounted) _snack(_l10n.docEditUndone);
            } catch (e) {
              if (_host.mounted) {
                final t = _l10n;
                _snack(t.docUndoFailed(friendlyErrorFor(e, l10n: t)));
              }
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
    final t = _l10n;
    await _applyPageEdit(
      index,
      editedPath,
      busy: t.docApplyingEraserBusy,
      error: t.docApplyEraserFailedPrefix,
      done: t.docPageErased,
    );
  }

  Future<void> removeFingers() async {
    if (_doc.imagePaths.isEmpty) return;
    final index = _page();
    _setBusy(_l10n.docScanningFingersBusy);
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
      final t = _l10n;
      if (res.detected) {
        _setBusy(null);
        // Colour alone cannot tell a finger from every skin-coloured thing on a
        // page, so the person checks the result before the page is changed.
        final apply = await showEditReview(
          _host.context,
          title: t.docFingerRemovedTitle(res.fingerCount),
          beforePath: _doc.imagePaths[index],
          afterPath: dest,
        );
        if (!apply || !_host.mounted) {
          if (_host.mounted) _snack(t.docKeptPageAsWas);
          return;
        }
        await _applyPageEdit(
          index,
          dest,
          busy: t.docRemovingFingersBusy,
          error: t.docRemoveFingersFailedPrefix,
          done: t.eraserRemovedFingers(res.fingerCount),
        );
      } else {
        _snack(t.eraserNoFingersDetected);
      }
    } catch (e) {
      if (_host.mounted) {
        final t = _l10n;
        _snack(t.eraserRemoveFingersFailed(friendlyErrorFor(e, l10n: t)));
      }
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
    _setBusy(_l10n.docRemovingInkBusy);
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
      final t = _l10n;
      if (!res.detected) {
        _snack(coloured ? t.docNoColoredInk : t.docNoDarkInk);
        return;
      }
      _setBusy(null);
      final apply = await showEditReview(
        _host.context,
        title: t.docInkRemoved,
        beforePath: _doc.imagePaths[index],
        afterPath: dest,
      );
      if (!apply || !_host.mounted) {
        if (_host.mounted) _snack(t.docKeptPageAsWas);
        return;
      }
      await _applyPageEdit(
        index,
        dest,
        busy: t.docRemovingInkBusy,
        error: t.docRemoveInkFailedPrefix,
        done: t.docInkRemoved,
      );
    } catch (e) {
      if (_host.mounted) {
        final t = _l10n;
        _snack(t.docRemoveInkFailed(friendlyErrorFor(e, l10n: t)));
      }
    } finally {
      _setBusy(null);
    }
  }
}
