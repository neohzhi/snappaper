import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show ValueNotifier, kDebugMode;
import 'package:flutter/services.dart' show rootBundle;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';

class ModelLoadResult {
  const ModelLoadResult({
    required this.source,
    required this.bytes,
    required this.changed,
    this.error,
    this.millis = 0,
  });

  /// 'override' or 'bundled' (empty when [error] is set).
  final String source;
  final int bytes;

  /// True when the model in use is now a different one than before.
  final bool changed;
  final String? error;

  /// How long choosing and installing the model took. A forced reload always
  /// does the full read-and-hash, so it shows the worst case of a first launch
  /// after an update.
  final int millis;

  String get summary {
    if (error != null) return 'Could not load the model: $error';
    final mb = (bytes / (1024 * 1024)).toStringAsFixed(1);
    final took = millis > 0 ? ' Took $millis ms.' : '';
    return changed
        ? 'Loaded the $source model ($mb MB). Scans, the live preview and the benchmark use it from now on.$took'
        : 'The $source model ($mb MB) is already the one in use.$took';
  }
}

/// Main isolate: picks the model file for [PageModelRuntime], at start
/// ([prepare]) and on demand (the developer option "Reload model").
///
/// Source order: `<app support>/page_model/override.tflite` (put a file there
/// to try a new model without rebuilding the app), then the bundled
/// [PageModelRuntime.assetPath].
///
/// The chosen model is installed as `model_<fingerprint>.tflite`, named after
/// its CONTENT. That is what makes a new model take effect everywhere: the
/// worker pools and the live camera worker are keyed by the model path and
/// open a new interpreter when it changes, so a changed file must have a
/// changed path (overwriting one fixed file would leave them running the old
/// model). On any problem at start no model is set and the classical detector
/// is used alone.
class PageModelSetup {
  PageModelSetup._();

  /// Counts successful installs; the developer screen listens to it.
  static final ValueNotifier<int> revision = ValueNotifier<int>(0);

  static Future<ModelLoadResult>? _inFlight;

  /// Waits for an in-progress [prepare] call so cold-start scan workers do not
  /// launch with `modelPath == null` and immediately recycle.
  static Future<void> ensureReady() async {
    final pending = _inFlight;
    if (pending != null) await pending;
  }

  /// A name-safe fingerprint of [bytes]: length plus a 32-bit FNV-1a hash.
  /// Not cryptographic; it only has to tell two model files apart.
  static String fingerprint(Uint8List bytes) {
    var h = 0x811c9dc5;
    for (var i = 0; i < bytes.length; i++) {
      h = ((h ^ bytes[i]) * 0x01000193) & 0xffffffff;
    }
    return '${bytes.length}_${h.toRadixString(16).padLeft(8, '0')}';
  }

  /// Identifies this installation: version, build number and, when the
  /// platform reports it, when the app was last updated. Installing a new
  /// build over the old one without bumping the version still changes it.
  static Future<String?> _buildId() async {
    try {
      final info = await PackageInfo.fromPlatform();
      final updated = info.updateTime?.millisecondsSinceEpoch ?? 0;
      return '${info.version}+${info.buildNumber}@$updated';
    } catch (_) {
      return null;
    }
  }

  /// Marker lines: build id, installed file name, source.
  static Future<({String build, String name, String source})?> _readMarker(
    File f,
  ) async {
    try {
      final l = await f.readAsLines();
      if (l.length < 3) return null;
      return (build: l[0], name: l[1], source: l[2]);
    } catch (_) {
      return null;
    }
  }

  /// Chooses and installs the model. [force] skips the shortcut that trusts
  /// the marker of this installation and re-reads the sources (the developer
  /// "Reload model" button); it also keeps the current model when something
  /// fails, instead of switching to none.
  static Future<ModelLoadResult> prepare({bool force = false}) {
    final f = _prepareImpl(force: force);
    if (!force) _inFlight = f;
    f.whenComplete(() {
      if (identical(_inFlight, f)) _inFlight = null;
    });
    return f;
  }

  static Future<ModelLoadResult> _prepareImpl({required bool force}) async {
    final before = PageModelRuntime.modelPath;
    final clock = Stopwatch()..start();
    try {
      final base = await getApplicationSupportDirectory();
      final dir = Directory('${base.path}/page_model');
      await dir.create(recursive: true);
      final override = File('${dir.path}/override.tflite');
      final marker = File('${dir.path}/active.marker');
      final hasOverride =
          await override.exists() && await override.length() > 0;
      final build = await _buildId();

      // Shortcut for normal launches (release, bundled model, same
      // installation): skip reading and hashing 6 MB.
      if (!force && !hasOverride && !kDebugMode && build != null) {
        final m = await _readMarker(marker);
        if (m != null && m.build == build && m.source == 'bundled') {
          final f = File('${dir.path}/${m.name}');
          if (await f.exists()) {
            final len = await f.length();
            if (len > 0) {
              PageModelRuntime.modelPath = f.path;
              unawaited(_cleanup(dir, m.name));
              return ModelLoadResult(
                source: 'bundled',
                bytes: len,
                changed: before != f.path,
                millis: clock.elapsedMilliseconds,
              );
            }
          }
        }
      }

      final Uint8List bytes;
      final String source;
      if (hasOverride) {
        bytes = await override.readAsBytes();
        source = 'override';
      } else {
        final data = await rootBundle.load(PageModelRuntime.assetPath);
        bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        source = 'bundled';
      }
      final transferable = TransferableTypedData.fromList([bytes]);
      final dirPath = dir.path;
      final installed = await Isolate.run(() async {
        final raw = transferable.materialize().asUint8List();
        final name = 'model_${fingerprint(raw)}.tflite';
        final target = File('$dirPath/$name');
        final exists = await target.exists();
        if (!exists || await target.length() != raw.length) {
          // Written under a temporary name first: an interrupted write never
          // leaves a half-written model that would be trusted next time.
          final tmp = File('${target.path}.part');
          await tmp.writeAsBytes(raw, flush: true);
          await tmp.rename(target.path);
        }
        return (name: name, path: target.path, len: raw.length);
      });
      await marker.writeAsString(
        '${build ?? ''}\n${installed.name}\n$source',
        flush: true,
      );
      PageModelRuntime.modelPath = installed.path;
      // Old copies are only removed at start: right after a reload a worker
      // may still be finishing a job on the previous file.
      if (!force) unawaited(_cleanup(dir, installed.name));
      revision.value++;
      return ModelLoadResult(
        source: source,
        bytes: installed.len,
        changed: before != installed.path,
        millis: clock.elapsedMilliseconds,
      );
    } catch (e) {
      if (!force) PageModelRuntime.modelPath = null;
      return ModelLoadResult(
        source: '',
        bytes: 0,
        changed: false,
        error: '$e',
        millis: clock.elapsedMilliseconds,
      );
    }
  }

  /// Deletes installed models other than [keep], the files of the previous
  /// scheme and half-written leftovers. The override file is never touched.
  static Future<void> _cleanup(Directory dir, String keep) async {
    try {
      await for (final e in dir.list()) {
        if (e is! File) continue;
        final n = e.path.split(RegExp(r'[\\/]')).last;
        final old =
            (n.startsWith('model_') && n.endsWith('.tflite') && n != keep) ||
            n.endsWith('.part') ||
            n == 'bundled.tflite' ||
            n == 'bundled.version';
        if (old) {
          try {
            await e.delete();
          } catch (_) {}
        }
      }
    } catch (_) {}
  }
}
