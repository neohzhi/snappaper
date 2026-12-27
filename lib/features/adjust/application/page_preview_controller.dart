import 'dart:async';
import 'dart:isolate';
import 'dart:ui' as ui;

import 'package:snappaper/core/utils/friendly_error.dart';

import 'package:snappaper/core/imaging/processing/page_adjust.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Family key: the base picture of every page, by page index. Compared by
/// value so two screens asking for the same pages share one preview.
@immutable
class PreviewPaths {
  const PreviewPaths(this.paths);
  final List<String> paths;

  @override
  bool operator ==(Object other) =>
      other is PreviewPaths && listEquals(other.paths, paths);

  @override
  int get hashCode => Object.hashAll(paths);
}

@immutable
class PagePreviewState {
  const PagePreviewState({
    this.preview,
    this.before,
    this.shownIndex = -1,
    this.wantIndex = -1,
    this.error,
    this.errorObject,
  });

  final ui.Image? preview;

  /// The page to flip back to on "hold to compare": untouched, or rendered
  /// with the baseline look the screen asked for (Adjust: the filtered page).
  final ui.Image? before;

  final int shownIndex;
  final int wantIndex;
  final String? error;
  final Object? errorObject;

  /// A different page than the one on screen is being prepared.
  bool get switching => shownIndex != wantIndex;

  PagePreviewState copyWith({
    ui.Image? preview,
    ui.Image? before,
    int? shownIndex,
    int? wantIndex,
    String? error,
    Object? errorObject,
    bool clearError = false,
  }) => PagePreviewState(
    preview: preview ?? this.preview,
    before: before ?? this.before,
    shownIndex: shownIndex ?? this.shownIndex,
    wantIndex: wantIndex ?? this.wantIndex,
    error: clearError ? null : (error ?? this.error),
    errorObject: clearError ? null : (errorObject ?? this.errorObject),
  );

  // Equality keeps `request()` on a slider drag from rebuilding the stage:
  // only a new image, a page switch or an error changes the state.
  @override
  bool operator ==(Object other) =>
      other is PagePreviewState &&
      identical(other.preview, preview) &&
      identical(other.before, before) &&
      other.shownIndex == shownIndex &&
      other.wantIndex == wantIndex &&
      other.error == error;

  @override
  int get hashCode => Object.hash(
    identityHashCode(preview),
    identityHashCode(before),
    shownIndex,
    wantIndex,
    error,
  );
}

/// Live preview shared by the Filter and Adjust screens.
///
/// Pages are rendered on a downscaled copy in a background isolate. Rendering
/// is "latest wins": at most one render runs at a time and, while it runs,
/// only the newest request is remembered, so dragging a slider or flipping
/// pages never queues up stale work. Decoded copies of the last few pages are
/// kept so flipping back and forth is instant.
///
/// auto-disposed: leaving the screen frees the decoded images.
final pagePreviewProvider = NotifierProvider.autoDispose
    .family<PagePreviewController, PagePreviewState, PreviewPaths>(
      PagePreviewController.new,
    );

class PagePreviewController extends Notifier<PagePreviewState> {
  PagePreviewController(this._source);

  final PreviewPaths _source;
  List<String> get paths => _source.paths;

  static const _keepBases = 4;

  final Map<int, PreviewBase> _bases = {};
  ui.Image? _preview;
  ui.Image? _before;
  int _wantIndex = -1;
  PageAdjust? _want;
  PageAdjust? _baseline;
  bool _pending = false;
  bool _running = false;

  @override
  PagePreviewState build() {
    ref.onDispose(() {
      _preview?.dispose();
      _before?.dispose();
      _preview = null;
      _before = null;
      _bases.clear();
    });
    return const PagePreviewState();
  }

  /// Show page [index] rendered with [adjust]. Cheap to call on every change.
  ///
  /// [baseline] is what Compare flips to. Null: the untouched page (Filter,
  /// where the filter itself is the change). Adjust passes the page's current
  /// look, so Compare shows the filtered page with and without the sliders.
  void request(int index, PageAdjust adjust, {PageAdjust? baseline}) {
    _wantIndex = index;
    _want = adjust;
    _baseline = baseline;
    _pending = true;
    // Lets the screen dim the old page right away. The very first request
    // also lands here, but the stage already shows its spinner then.
    state = state.copyWith(wantIndex: index);
    if (!_running) _drain();
  }

  Future<void> _drain() async {
    _running = true;
    try {
      while (_pending && ref.mounted) {
        _pending = false;
        final index = _wantIndex;
        final adjust = _want!;
        final baseline = _baseline;

        var base = _bases[index];
        if (base == null) {
          base = await PageAdjuster.loadPreviewBase(paths[index]);
          if (!ref.mounted) return;
          _bases[index] = base;
          _evict(except: index);
        }

        ui.Image? before;
        if (state.shownIndex != index) {
          final currentBase = base;
          before = await _toImage(
            baseline == null
                ? await Isolate.run(() => PageAdjuster.baseRgba(currentBase))
                : await PageAdjuster.previewRgba(currentBase, baseline),
            currentBase.width,
            currentBase.height,
          );
          if (!ref.mounted) {
            before.dispose();
            return;
          }
        }

        final rgba = await PageAdjuster.previewRgba(base, adjust);
        final image = await _toImage(rgba, base.width, base.height);
        if (!ref.mounted) {
          image.dispose();
          before?.dispose();
          return;
        }

        final oldPreview = _preview;
        final oldBefore = before == null ? null : _before;
        _preview = image;
        if (before != null) _before = before;
        state = PagePreviewState(
          preview: image,
          before: _before,
          shownIndex: index,
          wantIndex: _wantIndex,
        );
        _disposeLater(oldPreview);
        _disposeLater(oldBefore);
      }
    } catch (e) {
      if (ref.mounted) {
        state = state.copyWith(error: friendlyError(e), errorObject: e);
      }
    } finally {
      _running = false;
    }
  }

  void _evict({required int except}) {
    while (_bases.length > _keepBases) {
      final victim = _bases.keys.firstWhere((k) => k != except);
      _bases.remove(victim);
    }
  }

  // An image still in the last frame must not be disposed under the painter.
  void _disposeLater(ui.Image? image) {
    if (image == null) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => image.dispose());
  }

  static Future<ui.Image> _toImage(Uint8List rgba, int w, int h) {
    final c = Completer<ui.Image>();
    ui.decodeImageFromPixels(rgba, w, h, ui.PixelFormat.rgba8888, c.complete);
    return c.future;
  }
}
