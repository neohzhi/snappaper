import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_litert/flutter_litert.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/detection/page_model_post.dart';
import 'package:snappaper/core/imaging/processing/box_resize.dart';
import 'package:snappaper/core/imaging/processing/image_bytes.dart';
import 'package:snappaper/core/imaging/processing/photo_memo.dart';

/// Runs the learned page model (one TFLite file) on an upright photo.
///
/// Contract with the model file (what `export` / conversion must keep):
///  * input  1 x 256 x 256 x 3 (NHWC) or 1 x 3 x 256 x 256 (NCHW), float32,
///    RGB 0..1 (the model normalises inside), the photo letterboxed with grey
///    114/255 padding (see [PageModelPost.letterbox]);
///  * output one 256 x 256 map (any of 1x1x256x256, 1x256x256x1, 1x256x256) of
///    LOGITS (page > 0). The layouts are read from the model's tensor shapes.
/// So a retrained model (any backbone) replaces the file without code changes.
///
/// The model file is looked up in this order: `<support>/page_model/override.tflite`
/// (drop a file there to try a model without rebuilding), then the bundled
/// `assets/models/page.tflite`.
class PageModelRuntime {
  PageModelRuntime._();

  static const String assetPath = 'assets/models/page.tflite';

  /// Master switch of the capture path (the benchmark detector ignores it).
  /// Static fields are per isolate: use [inIsolate] to start worker isolates.
  static bool enabled = false;

  /// Run the model on live camera frames too (developer option "Learned model
  /// in live preview"). Read by the camera screen; the worker gets the model
  /// path with each frame.
  static bool liveEnabled = true;

  /// CPU threads of the TFLite interpreter (per isolate). Developer option
  /// "Model threads per worker"; it reaches the workers with the pool start.
  static int threads = 2;

  /// File of the model chosen by `PageModelSetup.prepare`; null = no model available.
  static String? modelPath;

  /// A page is only trusted when the model's blob is at least this share of
  /// the photo area, and the outline is a plausible page shape.
  static const double minPhotoArea = 0.05;

  /// Identity of the model file in use ('none' without one): part of the
  /// benchmark cache key, so replacing the model never serves stale results.
  static String get modelId {
    final p = modelPath;
    if (p == null) return 'none';
    try {
      final f = File(p);
      return '${f.lengthSync()}-${f.lastModifiedSync().millisecondsSinceEpoch}';
    } catch (_) {
      return 'none';
    }
  }

  /// Like `Isolate.run`, but hands this isolate's model path and switch to the
  /// worker (static fields are not shared between isolates) and closes any
  /// native interpreter opened inside the isolate before it exits.
  static Future<R> inIsolate<R>(FutureOr<R> Function() work) {
    final path = modelPath;
    final on = enabled;
    final th = threads;
    return Isolate.run(() async {
      modelPath = path;
      enabled = on;
      threads = th;
      try {
        return await work();
      } finally {
        close();
      }
    });
  }

  /// Releases the native TFLite interpreter held by this isolate, if any.
  static void close() {
    final it = _interp;
    _interp = null;
    _loadedFrom = null;
    _loadedThreads = 0;
    _inBuf = null;
    _outBuf = null;
    _inBufNchw = null;
    _outBufShape = null;
    try {
      it?.close();
    } catch (_) {}
  }

  static Interpreter? _interp;
  static String? _loadedFrom;
  static int _loadedThreads = 0;
  static bool _nchw = false;
  static List<int> _outShape = const [1, 1, 256, 256];

  static Interpreter? _open() {
    final path = modelPath;
    if (path == null) return null;
    if (_interp != null && _loadedFrom == path && _loadedThreads == threads) {
      return _interp;
    }
    _interp?.close();
    _interp = null;
    final options = InterpreterOptions()..threads = threads;
    try {
      final it = Interpreter.fromFile(File(path), options: options);
      final inShape = it.getInputTensor(0).shape;
      _nchw = inShape.length == 4 && inShape[1] == 3;
      _outShape = it.getOutputTensor(0).shape;
      _interp = it;
      _loadedFrom = path;
      _loadedThreads = threads;
      return it;
    } catch (_) {
      return null;
    } finally {
      options.delete();
    }
  }

  /// Second ("zoom") pass of [detectZoomed]: the crop is the first outline's
  /// bounding box plus this share of its size on each side. Larger margins find
  /// no more pages and make more large misses.
  static const double zoomMargin = 0.08;

  /// The zoomed outline is only kept when it overlaps the first one at least
  /// this much (a guard against a second pass that wanders off).
  static const double zoomMinIou = 0.5;

  /// [detectFlat], then once more on a crop around its own outline, so the page
  /// fills the 256 px input and the corners are found at a finer scale. Falls
  /// back to the first outline when the second pass finds nothing usable.
  /// Synchronous: call it from a worker isolate. About twice the time of
  /// [detectFlat] (the model runs twice on a 256 px input).
  static List<double>? detectZoomed(img.Image upright, {bool? lines}) {
    final rgb = rgbOf(upright);
    final first = detectFlat(upright, rgb: rgb);
    if (first == null) return null;
    return zoomFrom(upright, first, rgb: rgb, lines: lines);
  }

  /// The zoom pass fits the four sides to the mask boundary instead of taking
  /// the corners of its convex hull ([PageModelPost.maskToFlatLines]): the hull
  /// circumscribes the mask, so the outline sits outside the page edge.
  /// The first pass stays a hull (it only places the zoom window). The
  /// benchmark runs both (`photo-model-zoom` = hull, `photo-model-lines`).
  static const bool linesDefault = true;

  /// The photo as 8-bit RGB bytes (3 per pixel). Reading 12 MP through pixel
  /// objects costs a few hundred ms: do it once per photo and pass the bytes to
  /// [detectFlat] / [zoomFrom] / the fused detector.
  static Uint8List rgbOf(img.Image im) =>
      PhotoMemo.rgb(im, () => packedRgb8View(ensurePackedRgb8(im)));

  /// The second pass of [detectZoomed] for a first outline already in hand.
  /// With [rgb] (from [rgbOf]) the crop is cut out of the bytes directly: the
  /// same pixels as `copyCrop`, without building a second 12 MP-sized image.
  static List<double> zoomFrom(
    img.Image upright,
    List<double> first, {
    Uint8List? rgb,
    bool? lines,
  }) {
    final l = lines ?? linesDefault;
    return PhotoMemo.value(
      upright,
      'model-zoom|$l',
      () => _zoomFrom(upright, first, rgb, l),
    );
  }

  static List<double> _zoomFrom(
    img.Image upright,
    List<double> first,
    Uint8List? rgb,
    bool lines,
  ) {
    try {
      final w = upright.width, h = upright.height;
      final win = PageModelPost.zoomWindow(first, margin: zoomMargin);
      final x = (win.x0 * w).round(), y = (win.y0 * h).round();
      final cw = (win.x1 * w).round() - x, ch = (win.y1 * h).round() - y;
      if (cw < 32 || ch < 32) return first;
      final List<double>? inner;
      if (rgb != null) {
        final cropRgb = Uint8List(cw * ch * 3);
        for (var r = 0; r < ch; r++) {
          final from = ((y + r) * w + x) * 3;
          cropRgb.setRange(r * cw * 3, (r + 1) * cw * 3, rgb, from);
        }
        inner = detectFlatRgb(cropRgb, cw, ch, lines: lines);
      } else {
        final crop = img.copyCrop(upright, x: x, y: y, width: cw, height: ch);
        inner = detectFlatRgb(rgbOf(crop), cw, ch, lines: lines);
      }
      if (inner == null) return first;
      final back = PageModelPost.fromCrop(inner, x, y, cw, ch, w, h);
      return PageModelPost.quadIou(first, back) >= zoomMinIou ? back : first;
    } catch (_) {
      return first;
    }
  }

  /// Loads the model in this isolate now (so the first photo does not wait for
  /// it). False when there is no model file or it cannot be opened.
  static bool warmUp() => _open() != null;

  /// Corners (TL, TR, BR, BL normalised, 8 numbers) of the page the model sees
  /// in [upright], or null (no model, nothing convincing, implausible shape).
  /// Synchronous: call it from a worker isolate.
  static List<double>? detectFlat(img.Image upright, {Uint8List? rgb}) =>
      PhotoMemo.value(
        upright,
        'model-first-pass',
        () =>
            detectFlatRgb(rgb ?? rgbOf(upright), upright.width, upright.height),
      );

  /// [detectFlat] on a photo that is already 8-bit RGB bytes of [w] x [h].
  static List<double>? detectFlatRgb(
    Uint8List rgb,
    int w,
    int h, {
    bool lines = false,
  }) {
    // The letterbox places the photo as if it had been scaled UP to the 256
    // canvas, but the resize never enlarges: a picture under 256 px on its long
    // side would be mapped back at the wrong scale. No camera photo (and not the
    // 320 px live frame) is that small; the callers fall back (first pass:
    // classical detector, zoom pass: the first outline).
    if (math.max(w, h) < PageModelPost.size) return null;
    final it = _open();
    if (it == null) return null;
    try {
      final lb = PageModelPost.letterbox(w, h);
      const s = PageModelPost.size;
      final hwc = _lap('mResize', () {
        final small = BoxResize.toWidths(rgb, w, h, 3, [lb.w]).first;
        // Canvas CHW-agnostic: fill HWC floats first, grey padding.
        final f = Float32List(s * s * 3)..fillRange(0, s * s * 3, 114 / 255);
        for (var y = 0; y < small.height && lb.padY + y < s; y++) {
          for (var x = 0; x < small.width && lb.padX + x < s; x++) {
            final o = ((lb.padY + y) * s + lb.padX + x) * 3;
            final p = (y * small.width + x) * 3;
            f[o] = small.rgb[p] / 255;
            f[o + 1] = small.rgb[p + 1] / 255;
            f[o + 2] = small.rgb[p + 2] / 255;
          }
        }
        return f;
      });
      final flat = _lap('mRun', () => _infer(it, hwc, s));
      if (flat == null || flat.length != s * s) return null;
      final q = _lap('mPost', () {
        final prob = Float32List(s * s);
        for (var i = 0; i < prob.length; i++) {
          prob[i] = 1 / (1 + math.exp(-flat[i]));
        }
        return lines
            ? PageModelPost.maskToFlatLines(prob, w, h)
            : PageModelPost.maskToFlat(prob, w, h);
      });
      if (q == null) return null;
      // The blob must cover a real share of the photo (not a speck).
      final area = _polygonArea(q);
      if (area < minPhotoArea) return null;
      return q;
    } catch (_) {
      return null;
    }
  }

  /// Where [_lap] adds up milliseconds (the scan pipeline's stage map) while one
  /// photo is measured; null otherwise. An isolate runs one scan job at a time.
  static Map<String, int>? profile;

  static T _lap<T>(String name, T Function() work) {
    final sink = profile;
    if (sink == null) return work();
    final clock = Stopwatch()..start();
    final result = work();
    sink[name] = (sink[name] ?? 0) + clock.elapsedMilliseconds;
    return result;
  }

  /// Whether the model is fed and read as flat typed buffers (a single copy)
  /// instead of nested lists (hundreds of thousands of boxed numbers). Decided
  /// per isolate by [_infer]: the first photo is run both ways and the typed
  /// way is kept only if the masks agree.
  static bool _typedIo = true;
  static bool _typedVerified = false;

  /// The model's mask logits ([s] x [s], row by row) for [hwc], the letterboxed
  /// photo as HWC floats; null when the model cannot be run.
  static List<double>? _infer(Interpreter it, Float32List hwc, int s) {
    if (_typedIo) {
      final typed = _inferTyped(it, hwc, s);
      if (typed != null) {
        if (_typedVerified) return typed;
        final ref = _inferLists(it, hwc, s);
        if (ref != null && _sameMask(typed, ref)) {
          _typedVerified = true;
          return typed;
        }
        // This version of the library reads typed buffers differently.
        _typedIo = false;
        return ref;
      }
      _typedIo = false;
    }
    return _inferLists(it, hwc, s);
  }

  static List<double>? _inferTyped(Interpreter it, Float32List hwc, int s) {
    try {
      final Float32List input;
      if (_nchw) {
        input = Float32List(s * s * 3);
        for (var i = 0; i < s * s; i++) {
          for (var c = 0; c < 3; c++) {
            input[c * s * s + i] = hwc[i * 3 + c];
          }
        }
      } else {
        input = hwc;
      }
      final out = Float32List(s * s);
      it.run(input, out);
      return out;
    } catch (_) {
      return null;
    }
  }

  static bool _sameMask(List<double> a, List<double> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i] - b[i]).abs() > 1e-3) return false;
    }
    return true;
  }

  /// The nested-list way: the input and output lists are built once per model
  /// layout and refilled in place.
  static List<double>? _inferLists(Interpreter it, Float32List hwc, int s) {
    try {
      final input = _inputFor(s);
      if (_nchw) {
        final plane = (input as List)[0] as List;
        for (var c = 0; c < 3; c++) {
          final pc = plane[c] as List;
          for (var y = 0; y < s; y++) {
            final row = pc[y] as List<double>;
            for (var x = 0; x < s; x++) {
              row[x] = hwc[(y * s + x) * 3 + c];
            }
          }
        }
      } else {
        final img0 = (input as List)[0] as List;
        for (var y = 0; y < s; y++) {
          final row = img0[y] as List;
          for (var x = 0; x < s; x++) {
            final px = row[x] as List<double>;
            final o = (y * s + x) * 3;
            px[0] = hwc[o];
            px[1] = hwc[o + 1];
            px[2] = hwc[o + 2];
          }
        }
      }
      final Object output = _outputFor();
      it.run(input, output);
      final flat = <double>[];
      _flatten(output, flat);
      return flat;
    } catch (_) {
      return null;
    }
  }

  static Object? _inBuf, _outBuf;
  static bool? _inBufNchw;
  static List<int>? _outBufShape;

  static Object _inputFor(int s) {
    if (_inBuf != null && _inBufNchw == _nchw) return _inBuf!;
    _inBufNchw = _nchw;
    return _inBuf = _nchw
        ? [
            List.generate(
              3,
              (_) => List.generate(s, (_) => List<double>.filled(s, 0.0)),
            ),
          ]
        : [
            List.generate(
              s,
              (_) => List.generate(s, (_) => List<double>.filled(3, 0.0)),
            ),
          ];
  }

  static Object _outputFor() {
    final shape = _outShape;
    if (_outBuf != null &&
        _outBufShape != null &&
        _outBufShape!.length == shape.length) {
      var same = true;
      for (var i = 0; i < shape.length; i++) {
        if (_outBufShape![i] != shape[i]) same = false;
      }
      if (same) return _outBuf!;
    }
    _outBufShape = List<int>.of(shape);
    return _outBuf = _zeros(shape);
  }

  static Object _zeros(List<int> shape) {
    Object build(int d) => d == shape.length - 1
        ? List<double>.filled(shape[d], 0.0)
        : List.generate(shape[d], (_) => build(d + 1));
    return build(0);
  }

  static void _flatten(Object o, List<double> out) {
    if (o is List) {
      for (final e in o) {
        _flatten(e as Object, out);
      }
    } else if (o is num) {
      out.add(o.toDouble());
    }
  }

  static double _polygonArea(List<double> f) {
    var a = 0.0;
    for (var i = 0; i < 4; i++) {
      final j = (i + 1) % 4;
      a += f[2 * i] * f[2 * j + 1] - f[2 * j] * f[2 * i + 1];
    }
    return a.abs() / 2;
  }
}
