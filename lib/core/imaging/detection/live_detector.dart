import 'dart:async';
import 'dart:isolate';

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/frame_luma.dart';
import 'package:snappaper/core/imaging/detection/live_model.dart';
import 'package:snappaper/core/imaging/detection/live_plan.dart';
import 'package:snappaper/core/imaging/detection/live_step.dart';
import 'package:snappaper/core/imaging/detection/quad_evidence.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:flutter/foundation.dart';

/// Finds the page in live camera frames on a background isolate.
///
/// Why a dedicated worker instead of `Isolate.run` in the screen: a closure
/// created inside a `State` method shares its context with the other closures
/// of that method, so handing it to `Isolate.run` drags the whole `State`
/// (camera controller, ports, ...) into the message. Dart then refuses with
/// "Illegal argument in isolate message" and the live outline never appears.
/// This worker is started from a top-level entry point and only ever receives
/// plain numbers and bytes.
///
/// One request is processed at a time (the caller drops frames while busy).
/// It never throws: a frame that cannot be analysed simply yields `null`, and
/// after repeated worker failures [unavailable] turns true so the UI can say
/// that automatic detection is off instead of waiting forever.
class LiveDocumentDetector {
  Isolate? _isolate;
  SendPort? _worker;
  ReceivePort? _inbox;
  Future<void>? _starting;
  final Map<int, Completer<Quad?>> _pending = {};
  int _nextId = 0;
  int _failures = 0;
  DateTime _retryAt = DateTime.fromMillisecondsSinceEpoch(0);
  bool _disposed = false;

  String? lastError;

  /// Confidence (0..1, see [QuadEvidence.confidence]) of the outline returned
  /// by the most recent [detect] call; null when it found no page or could not
  /// measure it. Valid right after the awaited call completes.
  double? lastConfidence;

  /// True when the last result was only the previous outline re-checked on the
  /// new frame (see [LiveStep]), not a fresh detection.
  bool lastVerified = false;

  /// Sharpness (Laplacian variance) of the frame given to the last
  /// [detectFrame] call; null if that call produced none.
  double? lastSharpness;

  /// Size of the detection plane built by the last [detectFrame] call.
  int lastPlaneWidth = 0, lastPlaneHeight = 0;

  /// True while the worker keeps failing (3 times in a row). It is retried
  /// automatically after a few seconds, so a one-off problem is not permanent.
  bool get unavailable => _failures >= 3;

  Future<void> _start() async {
    final inbox = ReceivePort();
    _inbox = inbox;
    final ready = Completer<SendPort>();
    inbox.listen((Object? m) {
      if (_disposed || !identical(_inbox, inbox)) return;
      if (m is SendPort) {
        if (!ready.isCompleted) ready.complete(m);
      } else if (m is List && m.length >= 3) {
        // [id, flat quad or null, error or null, confidence or null]
        final c = _pending.remove(m[0]);
        if (m[2] != null) _fail('${m[2]}');
        final flat = m[1];
        if (c == null || c.isCompleted) return;
        lastConfidence = m.length > 3 && m[3] is num
            ? (m[3] as num).toDouble()
            : null;
        lastVerified = m.length > 4 && m[4] == true;
        lastSharpness = m.length > 5 && m[5] is num
            ? (m[5] as num).toDouble()
            : null;
        lastPlaneWidth = m.length > 6 && m[6] is int ? m[6] as int : 0;
        lastPlaneHeight = m.length > 7 && m[7] is int ? m[7] as int : 0;
        if (flat is List && flat.length == 8) {
          final v = [for (final n in flat) (n as num).toDouble()];
          c.complete([for (var i = 0; i < 8; i += 2) (x: v[i], y: v[i + 1])]);
          _failures = 0;
        } else {
          if (m[2] == null) _failures = 0; // a clean "no page here"
          c.complete(null);
        }
      } else if (m is List && m.length == 2) {
        _fail('worker error: ${m[0]}'); // uncaught error in the isolate
        _completeAll();
      } else if (m == null) {
        _fail('worker exited');
        _completeAll();
        _reset();
      }
    });
    try {
      _isolate = await Isolate.spawn<SendPort>(
        _liveDetectorMain,
        inbox.sendPort,
        errorsAreFatal: false,
        onError: inbox.sendPort,
        onExit: inbox.sendPort,
      );
      _worker = await ready.future.timeout(const Duration(seconds: 5));
      if (_disposed) {
        _shutdownWorker();
      }
    } catch (e) {
      if (identical(_inbox, inbox)) _inbox = null;
      inbox.close();
      _isolate?.kill(priority: Isolate.immediate);
      _isolate = null;
      _starting = null;
      _fail('could not start: $e');
    }
  }

  void _fail(String message) {
    _failures++;
    if (_failures >= 3) {
      _retryAt = DateTime.now().add(const Duration(seconds: 8));
    }
    lastError = message;
    debugPrint('[LiveDocumentDetector] $message');
  }

  void _completeAll() {
    for (final c in _pending.values) {
      if (!c.isCompleted) c.complete(null);
    }
    _pending.clear();
  }

  void _reset() {
    _worker = null;
    _starting = null;
    _inbox?.close();
    _inbox = null;
    _isolate = null;
  }

  static const int _shutdownId = -1;

  void _shutdownWorker() {
    final isolate = _isolate;
    final worker = _worker;
    final inbox = _inbox;
    _worker = null;
    _starting = null;
    _inbox = null;
    _isolate = null;
    if (worker == null || isolate == null) {
      inbox?.close();
      isolate?.kill(priority: Isolate.immediate);
      return;
    }
    final ack = ReceivePort();
    var closed = false;
    void finish() {
      if (closed) return;
      closed = true;
      ack.close();
      inbox?.close();
      isolate.kill(priority: Isolate.immediate);
    }

    ack.first
        .timeout(const Duration(milliseconds: 300), onTimeout: () => null)
        .then((_) => finish(), onError: (_) => finish());
    try {
      worker.send([_shutdownId, ack.sendPort]);
    } catch (_) {
      finish();
    }
  }

  /// Page corners (normalised to the frame) found in a luminance plane, or
  /// null when there is none.
  Future<Quad?> detect(
    Uint8List luma,
    int width,
    int height, {
    bool isCard = false,
    double? expectedAspect,
    List<double>? previous,
  }) async {
    if (_disposed) return null;
    if (unavailable) {
      if (DateTime.now().isBefore(_retryAt)) return null;
      _failures = 0; // cool-down over: give the worker another chance
    }
    try {
      await (_starting ??= _start());
      final worker = _worker;
      if (worker == null) return null;
      final id = _nextId++;
      final done = Completer<Quad?>();
      _pending[id] = done;
      worker.send([
        id,
        TransferableTypedData.fromList([luma]),
        width,
        height,
        isCard,
        expectedAspect,
        previous,
      ]);
      return await done.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          _pending.remove(id);
          _fail('detection timed out');
          _completeAll();
          _shutdownWorker();
          return null;
        },
      );
    } catch (e) {
      _fail('$e');
      return null;
    }
  }

  /// Like [detect], but takes the raw first plane of a camera frame: the worker
  /// builds the detection plane ([target] px long side) and the sharpness
  /// itself, so the UI isolate only copies the bytes. After the awaited call,
  /// [lastSharpness], [lastPlaneWidth] and [lastPlaneHeight] describe the frame.
  Future<Quad?> detectFrame(
    Uint8List plane,
    int srcWidth,
    int srcHeight,
    int stride,
    int bytesPerPixel, {
    required int target,
    bool isCard = false,
    double? expectedAspect,
    List<double>? previous,
    LiveModelRequest? model,
  }) async {
    if (_disposed) return null;
    if (unavailable) {
      if (DateTime.now().isBefore(_retryAt)) return null;
      _failures = 0;
    }
    lastSharpness = null;
    try {
      await (_starting ??= _start());
      final worker = _worker;
      if (worker == null) return null;
      final id = _nextId++;
      final done = Completer<Quad?>();
      _pending[id] = done;
      worker.send([
        id,
        TransferableTypedData.fromList([plane]),
        srcWidth,
        srcHeight,
        isCard,
        expectedAspect,
        previous,
        stride,
        bytesPerPixel,
        target,
        model?.u == null ? null : TransferableTypedData.fromList([model!.u!]),
        model?.v == null ? null : TransferableTypedData.fromList([model!.v!]),
        model?.uvRowStride ?? 0,
        model?.uvPixelStride ?? 1,
        model?.rotation ?? 0,
        model?.modelPath,
        model?.threads ?? 2,
      ]);
      return await done.future.timeout(
        const Duration(seconds: 3),
        onTimeout: () {
          _pending.remove(id);
          _fail('detection timed out');
          _completeAll();
          _shutdownWorker();
          return null;
        },
      );
    } catch (e) {
      _fail('$e');
      return null;
    }
  }

  void dispose() {
    _disposed = true;
    _completeAll();
    _shutdownWorker();
  }
}

/// What the live worker needs to run the page model on a frame (see [LiveModel]).
/// [u] / [v] are the chroma planes of a 4:2:0 frame (null: grey picture, or a
/// BGRA frame whose first plane already holds the colours).
class LiveModelRequest {
  const LiveModelRequest({
    required this.modelPath,
    required this.threads,
    required this.rotation,
    required this.u,
    required this.v,
    required this.uvRowStride,
    required this.uvPixelStride,
  });

  final String modelPath;
  final int threads;

  /// Turn from the frame to the upright screen (0, 90, 180, 270).
  final int rotation;
  final Uint8List? u, v;
  final int uvRowStride, uvPixelStride;
}

/// Entry point of the worker isolate (top level on purpose: no captured state).
void _liveDetectorMain(SendPort toMain) {
  final inbox = ReceivePort();
  toMain.send(inbox.sendPort);
  // Anytime detection state (candidate pool, recipe rotation) lives in this isolate.
  LivePlan? plan;
  inbox.listen((Object? m) {
    final msg = m as List;
    final id = msg[0] as int;
    if (id == LiveDocumentDetector._shutdownId) {
      PageModelRuntime.close();
      inbox.close();
      if (msg.length > 1 && msg[1] is SendPort) {
        (msg[1] as SendPort).send(null);
      }
      return;
    }
    try {
      final luma = (msg[1] as TransferableTypedData)
          .materialize()
          .asUint8List();
      final w = msg[2] as int;
      final h = msg[3] as int;
      final isCard = msg.length > 4 ? (msg[4] as bool? ?? false) : false;
      final expectedAspect = msg.length > 5
          ? (msg[5] as num?)?.toDouble()
          : null;
      final previous = msg.length > 6
          ? (msg[6] as List?)?.cast<double>()
          : null;
      double? sharpness;
      var pw = w, ph = h;
      var plane = luma;
      if (msg.length > 9) {
        // Raw camera plane: build the detection plane and sharpness here.
        final f = FrameLuma.frame(
          luma,
          w,
          h,
          msg[7] as int,
          msg[8] as int,
          target: msg[9] as int,
        );
        if (f == null) {
          toMain.send([id, null, null, null, false, null, 0, 0]);
          return;
        }
        plane = f.bytes;
        pw = f.width;
        ph = f.height;
        sharpness = f.sharpness;
      }
      var p = plan;
      if (p == null ||
          p.isCard != isCard ||
          p.expectedAspect != expectedAspect) {
        p = plan = LivePlan(isCard: isCard, expectedAspect: expectedAspect);
      }
      LiveStepResult? r;
      // Model first (documents, raw camera frames only), as in the final scan:
      // the previous outline is kept while it still fits the frame (cheap);
      // otherwise the model finds the page; the classical live plan below is the
      // fallback when there is no model or it finds nothing.
      final modelPath = msg.length > 15 && msg[15] is String
          ? msg[15] as String
          : null;
      if (modelPath != null && !isCard && msg.length > 9) {
        try {
          if (previous != null && previous.length == 8) {
            final ev = QuadEvidence.measure(plane, pw, ph, previous);
            if (ev != null && ev.confidence >= LiveStep.verifyMin) {
              r = LiveStepResult(previous, ev.confidence, verified: true);
            }
          }
          if (r == null) {
            PageModelRuntime.modelPath = modelPath;
            PageModelRuntime.threads = msg.length > 16
                ? (msg[16] as int? ?? 2)
                : 2;
            final u = msg[10] == null
                ? null
                : (msg[10] as TransferableTypedData)
                      .materialize()
                      .asUint8List();
            final v = msg[11] == null
                ? null
                : (msg[11] as TransferableTypedData)
                      .materialize()
                      .asUint8List();
            final flat = LiveModel.outline(
              y: luma,
              width: w,
              height: h,
              yStride: msg[7] as int,
              u: u == null || u.isEmpty ? null : u,
              v: v == null || v.isEmpty ? null : v,
              uvRowStride: msg[12] as int,
              uvPixelStride: msg[13] as int,
              bgra: (msg[8] as int) == 4,
              rotation: msg[14] as int,
              plane: plane,
              planeWidth: pw,
              planeHeight: ph,
            );
            if (flat != null) {
              r = LiveStepResult(
                flat,
                QuadEvidence.measure(plane, pw, ph, flat)?.confidence ?? 0.5,
              );
            }
          }
        } catch (_) {
          r = null; // any model trouble: the classical plan takes over
        }
      }
      r ??= p.step(plane, pw, ph, previous: previous);
      toMain.send([
        id,
        r.flat,
        null,
        r.confidence,
        r.verified,
        sharpness,
        pw,
        ph,
      ]);
    } catch (e) {
      toMain.send([id, null, '$e']);
    }
  });
}
