import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/quad_detector.dart';
import 'package:snappaper/core/imaging/detection/quad_evidence.dart';
import 'package:snappaper/core/imaging/detection/quad_metrics.dart';
import 'package:snappaper/core/imaging/processing/box_resize.dart';
import 'package:snappaper/core/imaging/processing/image_bytes.dart';
import 'package:snappaper/core/imaging/processing/page_model_runtime.dart';
import 'package:snappaper/core/imaging/processing/photo_memo.dart';
import 'package:snappaper/core/imaging/processing/worker_pool.dart';
import 'package:path_provider/path_provider.dart';

/// One benchmark photo and the corners the user set by hand (null until set).
class BenchmarkCase {
  BenchmarkCase({required this.path, this.truth, this.isCard = false});

  final String path;
  Quad? truth;

  /// Scored with the ID/bank-card mode (as the app scans cards) when true.
  bool isCard;

  Map<String, Object?> toJson() => {
    'path': path,
    'isCard': isCard,
    'truth': truth == null
        ? null
        : [
            for (final p in truth!) ...[p.x, p.y],
          ],
  };

  static BenchmarkCase fromJson(Map<String, dynamic> j) {
    final t = j['truth'];
    return BenchmarkCase(
      path: j['path'] as String,
      isCard: j['isCard'] == true,
      truth: t is List && t.length == 8
          ? [
              for (var i = 0; i < 8; i += 2)
                (x: (t[i] as num).toDouble(), y: (t[i + 1] as num).toDouble()),
            ]
          : null,
    );
  }
}

/// What one detector did on one photo.
class DetectorOutcome {
  const DetectorOutcome({
    required this.found,
    required this.micros,
    this.error,
    this.iou,
    this.corners,
    this.confidence,
  });

  /// False when the detector returned nothing.
  final bool found;
  final int micros;

  /// Mean corner error as a fraction of the image diagonal (null: no result).
  final double? error;
  final double? iou;

  /// The corners the detector returned (TL, TR, BR, BL, normalised, 8 numbers),
  /// or null when it found nothing.
  final List<double>? corners;

  /// Confidence 0..1 of the returned corners (QuadEvidence.confidence); high
  /// is >= 0.75, mid >= 0.45, low below. Null when nothing was found.
  final double? confidence;

  /// A detection counts as good when its corners are within this fraction of
  /// the image diagonal of the hand-set ones (1.5 % is about 55 px on a
  /// 3000 x 4000 photo).
  static const double passError = 0.015;

  bool get pass => error != null && error! <= passError;

  Map<String, Object?> toJson() => {
    'found': found,
    'micros': micros,
    'error': error,
    'iou': iou,
    'corners': corners,
    'confidence': confidence,
  };

  static DetectorOutcome fromJson(Map<String, dynamic> j) => DetectorOutcome(
    found: j['found'] == true,
    micros: (j['micros'] as num?)?.toInt() ?? 0,
    error: (j['error'] as num?)?.toDouble(),
    iou: (j['iou'] as num?)?.toDouble(),
    corners: (j['corners'] as List?)
        ?.map((e) => (e as num).toDouble())
        .toList(),
    confidence: (j['confidence'] as num?)?.toDouble(),
  );
}

/// What goes into the exported zip.
enum ExportMode {
  /// Photos shrunk to 1600 px (JPEG, upright) + corners + results: a few MB,
  /// all the offline lab needs (it never looks at more than that).
  thumbnails,

  /// Corners and results only: tens of KB.
  resultsOnly,

  /// The original camera files: very large (about 5 MB per photo).
  originals,
}

/// Per-detector totals over all labelled photos.
class DetectorSummary {
  const DetectorSummary({
    required this.id,
    required this.label,
    required this.cases,
    required this.passed,
    required this.missed,
    required this.meanError,
    required this.medianError,
    required this.meanIou,
    required this.meanMillis,
  });

  final String id;
  final String label;
  final int cases;
  final int passed;
  final int missed;
  final double? meanError; // over photos where a quad was found
  final double? medianError;
  final double meanIou; // misses count as 0
  final double meanMillis;
}

/// Stores benchmark photos and hand-corrected corners, and runs detectors.
class BenchmarkStore {
  BenchmarkStore._(this._dir, this.cases, this._cache);

  final Directory _dir;
  final List<BenchmarkCase> cases;

  /// Last results per photo (key: see [cacheKey]); a photo is only run again
  /// when its file, corners, card flag or the detector version changed.
  final Map<String, Map<String, DetectorOutcome>> _cache;

  /// Fast mode (the default): detectors run on the 1600 px upright copies the
  /// export already makes (decoded once, kept in `export_cache`) instead of
  /// the 12 MP originals. Each photo then needs ~10 MB instead of ~400 MB and
  /// decodes in a fraction of the time, which is what made long runs crash
  /// the phone. Corners are fractions of the photo, so the scores are
  /// comparable; milliseconds are not those of a real 12 MP scan (use the
  /// import timing line for that). Off = the originals, exactly as scanned.
  bool fast = true;

  File get _index => File('${_dir.path}/cases.json');

  static Future<BenchmarkStore> open() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/detector_benchmark');
    await dir.create(recursive: true);
    final cases = <BenchmarkCase>[];
    final idx = File('${dir.path}/cases.json');
    if (await idx.exists()) {
      try {
        final list = jsonDecode(await idx.readAsString()) as List;
        for (final e in list) {
          final c = BenchmarkCase.fromJson(e as Map<String, dynamic>);
          if (await File(c.path).exists()) cases.add(c);
        }
      } catch (_) {
        // A damaged index only loses labels, never the photos.
      }
    }
    final cache = <String, Map<String, DetectorOutcome>>{};
    final cacheFile = File('${dir.path}/results_cache.json');
    if (await cacheFile.exists()) {
      try {
        final m =
            jsonDecode(await cacheFile.readAsString()) as Map<String, dynamic>;
        for (final e in m.entries) {
          cache[e.key] = {
            for (final d in (e.value as Map<String, dynamic>).entries)
              d.key: DetectorOutcome.fromJson(d.value as Map<String, dynamic>),
          };
        }
      } catch (_) {
        cache.clear(); // a damaged cache only costs a re-run
      }
    }
    return BenchmarkStore._(dir, cases, cache);
  }

  static String _name(String path) => path.split(RegExp(r'[\\/]')).last;

  /// Identifies one result: the photo (name and size), the card flag, the exact
  /// corners and the detector version.
  String cacheKey(BenchmarkCase c) {
    final t = c.truth;
    final corners = t == null
        ? ''
        : [
            for (final p in t)
              '${p.x.toStringAsFixed(5)},${p.y.toStringAsFixed(5)}',
          ].join(';');
    return '${_name(c.path)}|${File(c.path).lengthSync()}|${c.isCard}|$corners|${QuadDetectors.version}|${PageModelRuntime.modelId}|${fast ? 'f$_thumbSide' : 'full'}';
  }

  /// Saved results for [c], or null.
  Map<String, DetectorOutcome>? cachedOutcome(BenchmarkCase c) =>
      _cache[cacheKey(c)];

  bool _saving = false;

  Future<void> _saveCacheSoon() async {
    if (_saving) return; // one write at a time
    _saving = true;
    try {
      await saveCache();
    } catch (_) {
      // best effort: the final save at the end of the run still happens
    } finally {
      _saving = false;
    }
  }

  Future<void> saveCache() async {
    final live = {for (final c in cases) cacheKey(c)};
    _cache.removeWhere((k, _) => !live.contains(k));
    await File('${_dir.path}/results_cache.json').writeAsString(
      jsonEncode({
        for (final e in _cache.entries)
          e.key: {for (final d in e.value.entries) d.key: d.value.toJson()},
      }),
    );
  }

  Future<void> save() =>
      _index.writeAsString(jsonEncode([for (final c in cases) c.toJson()]));

  /// Copies [sources] into the benchmark folder so they survive the picker's
  /// cache being cleared.
  Future<void> addPhotos(List<String> sources) async {
    for (final s in sources) {
      final name =
          '${DateTime.now().microsecondsSinceEpoch}_${s.split(RegExp(r'[\\/]')).last}';
      final dest = '${_dir.path}/$name';
      await File(s).copy(dest);
      cases.add(BenchmarkCase(path: dest));
    }
    await save();
  }

  /// Restores the photos and hand-set corners from a zip made by [exportZip]
  /// (`ground_truth.json` + `photos/`), so a benchmark that was cleared or
  /// moved to another phone can be re-run. Returns how many photos were added;
  /// 0 when the zip has no photos (a results-only export) or nothing usable.
  /// Photos already in the benchmark (same size and same corners) are skipped,
  /// so importing the same zip twice adds nothing. The zip is read as a stream
  /// and unpacked one photo at a time, off the UI thread, so a large export
  /// never has to fit in memory.
  Future<int> importZip(String zipPath) async {
    final dir = _dir.path;
    final stamp = DateTime.now().microsecondsSinceEpoch;
    final found = await Isolate.run(
      () => _extractBenchmarkZip(zipPath, dir, stamp),
    );
    // One pass over what is already here: photo size -> the corner sets that
    // go with it, so the duplicate test is a map lookup per incoming photo.
    final known = <int, List<Quad>>{};
    for (final c in cases) {
      final t = c.truth;
      if (t != null) (known[_safeLength(c.path)] ??= []).add(t);
    }
    var added = 0;
    for (final e in found) {
      final path = e.path;
      final truth = [
        for (var i = 0; i < 8; i += 2) (x: e.corners[i], y: e.corners[i + 1]),
      ];
      final size = _safeLength(path);
      final sets = known[size] ??= [];
      if (sets.any((t) => _sameCorners(t, truth))) {
        try {
          await File(path).delete();
        } catch (_) {}
        continue;
      }
      sets.add(truth);
      cases.add(BenchmarkCase(path: path, truth: truth, isCard: e.isCard));
      added++;
    }
    if (added > 0) await save();
    return added;
  }

  static bool _sameCorners(Quad a, Quad b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if ((a[i].x - b[i].x).abs() > 1e-6 || (a[i].y - b[i].y).abs() > 1e-6) {
        return false;
      }
    }
    return true;
  }

  Future<void> remove(BenchmarkCase c) async {
    await _deleteFiles(
      c,
    ); // before the list changes: the thumbnail name needs the file size
    cases.remove(c);
    await save();
  }

  /// Removes the first [count] photos (the oldest: the ones the model was
  /// trained on) with their results and shrunk copies. Returns how many went.
  Future<int> removeFirst(int count) async {
    final n = math.min(math.max(0, count), cases.length);
    final gone = cases.sublist(0, n);
    for (final c in gone) {
      await _deleteFiles(c);
    }
    cases.removeRange(0, n);
    await save();
    await saveCache();
    return n;
  }

  /// Removes every photo, label and result.
  Future<int> removeAll() => removeFirst(cases.length);

  Future<void> _deleteFiles(BenchmarkCase c) async {
    final thumb = File(
      '${_dir.path}/export_cache/${_name(c.path)}.${_safeLength(c.path)}.$_thumbSide.jpg',
    );
    for (final f in [File(c.path), thumb]) {
      try {
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
  }

  static int _safeLength(String p) {
    try {
      return File(p).lengthSync();
    } catch (_) {
      return -1;
    }
  }

  /// Builds a zip with `ground_truth.json` (your hand-set corners and, for
  /// photos in [outcomes], what each detector returned) and, depending on
  /// [mode], the photos: shrunk copies by default (see [ExportMode]). The
  /// corners are fractions of the upright photo, so they hold for any size.
  /// Shrunk copies are made once per photo and kept in `export_cache`.
  Future<File> exportZip(
    Map<BenchmarkCase, Map<String, DetectorOutcome>> outcomes, {
    ExportMode mode = ExportMode.thumbnails,
    String? runNote,
    void Function(int done, int total)? onProgress,
  }) async {
    final labelled = [
      for (final c in cases)
        if (c.truth != null) c,
    ];
    final names = <String>[];
    final entries = <Map<String, Object?>>[];
    for (var i = 0; i < labelled.length; i++) {
      final c = labelled[i];
      final dot = c.path.lastIndexOf('.');
      final ext = mode == ExportMode.thumbnails
          ? '.jpg'
          : (dot > c.path.lastIndexOf('/') && dot >= 0
                ? c.path.substring(dot).toLowerCase()
                : '.jpg');
      final name = 'photos/${(i + 1).toString().padLeft(3, '0')}$ext';
      names.add(name);
      final out = outcomes[c];
      entries.add({
        'file': name,
        'is_card': c.isCard,
        'corners': [
          for (final p in c.truth!) ...[p.x, p.y],
        ],
        if (out != null)
          'detectors': {
            for (final e in out.entries)
              e.key: {
                'found': e.value.found,
                'corners': e.value.corners,
                'error_fraction_of_diagonal': e.value.error,
                'iou': e.value.iou,
                'confidence': e.value.confidence,
                'millis': e.value.micros / 1000,
              },
          },
      });
    }
    final json = const JsonEncoder.withIndent('  ').convert({
      'about': 'Hand-set page corners for detector benchmarking.',
      'corner_order': 'top-left, top-right, bottom-right, bottom-left',
      'coordinates':
          'x and y as a fraction (0..1) of the upright photo, '
          'i.e. after applying the EXIF orientation',
      'export': {
        'mode': mode.name,
        'photos_included': mode != ExportMode.resultsOnly,
        if (mode == ExportMode.thumbnails) 'photo_long_side_px': _thumbSide,
        'detectors_version': QuadDetectors.version,
        'run': ?runNote,
      },
      'pass_threshold': DetectorOutcome.passError,
      'detectors': [for (final d in QuadDetectors.all) d.id],
      'cases': entries,
    });
    final List<String> paths;
    switch (mode) {
      case ExportMode.resultsOnly:
        paths = const [];
      case ExportMode.originals:
        paths = [for (final c in labelled) c.path];
      case ExportMode.thumbnails:
        paths = List<String>.filled(labelled.length, '');
        var next = 0, done = 0;
        Future<void> worker() async {
          while (true) {
            final i = next++;
            if (i >= labelled.length) return;
            paths[i] = await _thumbnail(labelled[i].path);
            onProgress?.call(++done, labelled.length);
          }
        }

        await Future.wait([
          for (var k = 0; k < math.min(3, math.max(1, labelled.length)); k++)
            worker(),
        ]);
    }
    final zipNames = mode == ExportMode.resultsOnly ? const <String>[] : names;
    final bytes = await _zipOffThread(paths, zipNames, json);
    final tmp = await getTemporaryDirectory();
    final file = File('${tmp.path}/detector_benchmark.zip');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }

  /// Longest side of the shrunk copies in the export.
  static const int _thumbSide = 1600;

  /// The shrunk, upright JPEG copy of [src], made once and kept.
  Future<String> _thumbnail(String src) async {
    final dir = Directory('${_dir.path}/export_cache');
    await dir.create(recursive: true);
    final dest =
        '${dir.path}/${_name(src)}.${File(src).lengthSync()}.$_thumbSide.jpg';
    if (await File(dest).exists()) return dest;
    await _thumbnailOffThread(src, dest, _thumbSide);
    return dest;
  }

  /// Runs every detector in [QuadDetectors.all] on [c] (decoding the photo
  /// once, off the UI thread) and scores the results against [c.truth].
  ///
  /// With [useCache] a photo whose file, corners, card flag and detector
  /// version are unchanged returns its saved result instantly.
  Future<Map<String, DetectorOutcome>> run(
    BenchmarkCase c, {
    bool useCache = true,
    WorkerPool? pool,
  }) async {
    final key = cacheKey(c);
    if (useCache) {
      final hit = _cache[key];
      if (hit != null) return hit;
    }
    final truth = c.truth;
    // Fast mode reads the 1600 px copy (made once, shared with the export).
    final path = fast ? await _thumbnail(c.path) : c.path;
    final isCard = c.isCard;
    // A pool of long-lived workers keeps the model loaded and the memory
    // reused; without one (a single photo) a fresh isolate does the job.
    final raw = pool != null
        ? await pool.run(() => _runSync(path, isCard))
        : await PageModelRuntime.inIsolate(() => _runSync(path, isCard));
    final out = <String, DetectorOutcome>{};
    for (final entry in raw.results.entries) {
      final flat = entry.value.flat;
      final quad = flat == null
          ? null
          : [for (var i = 0; i < 8; i += 2) (x: flat[i], y: flat[i + 1])];
      double? err, iou;
      if (quad != null && truth != null) {
        err = QuadMetrics.cornerError(truth, quad, raw.width, raw.height);
        iou = QuadMetrics.iou(truth, quad);
      }
      out[entry.key] = DetectorOutcome(
        found: quad != null,
        micros: entry.value.micros,
        error: err,
        iou: iou,
        corners: flat,
        confidence: entry.value.conf,
      );
    }
    _cache[key] = out;
    return out;
  }

  /// Runs [todo] with up to [concurrency] photos at a time and reports each
  /// result as soon as it is ready. Parallel runs share the phone's cores, so
  /// the per-detector milliseconds are only indicative; use `concurrency: 1`
  /// for clean timings. Returns how many results came from the saved ones.
  Future<int> runAll(
    List<BenchmarkCase> todo, {
    required int concurrency,
    bool useCache = true,
    required void Function(
      BenchmarkCase c,
      Map<String, DetectorOutcome> out,
      int done,
    )
    onResult,
    bool Function()? cancelled,
  }) async {
    var next = 0, done = 0, reused = 0;
    final workers = math.max(1, concurrency);
    final pool = _newPool(workers);
    Future<void> worker() async {
      while (true) {
        if (cancelled?.call() ?? false) return;
        final i = next++;
        if (i >= todo.length) return;
        final c = todo[i];
        final wasCached = useCache && _cache.containsKey(cacheKey(c));
        try {
          final out = await run(
            c,
            useCache: useCache,
            pool: wasCached ? null : pool,
          );
          if (wasCached) reused++;
          onResult(c, out, ++done);
          // Save as we go: if the system ends the app mid-run, the next Run
          // picks up from the saved results instead of starting over.
          if (done % 20 == 0) unawaited(_saveCacheSoon());
        } catch (_) {
          ++done; // an unreadable photo is skipped; the rest still run
        }
      }
    }

    try {
      await Future.wait([for (var k = 0; k < workers; k++) worker()]);
    } finally {
      await pool.close(); // gives the workers' memory back
    }
    await saveCache();
    return reused;
  }

  /// A pool whose workers know the model (top level of a static method on
  /// purpose: nothing but plain values is captured).
  static WorkerPool _newPool(int size) {
    final pool = WorkerPool(size: size, idleAfter: const Duration(minutes: 10));
    final path = PageModelRuntime.modelPath;
    final threads = PageModelRuntime.threads;
    // start() is awaited lazily by the first run (see WorkerPool.run): the
    // caller only needs the object.
    pool
        .start(
          () {
            PageModelRuntime.modelPath = path;
            PageModelRuntime.threads = threads;
            PageModelRuntime.warmUp();
          },
          onStop: PageModelRuntime.close,
          generation: '$path|$threads',
        )
        .ignore();
    return pool;
  }

  static ({
    int width,
    int height,
    Map<String, ({List<double>? flat, int micros, double? conf})> results,
  })
  _runSync(String path, bool isCard) {
    final decoded = img.decodeImage(File(path).readAsBytesSync());
    if (decoded == null) throw const FormatException('Unsupported image');
    final upright = img.bakeOrientation(decoded);
    // Share the expensive steps between the detectors (see PhotoMemo).
    PhotoMemo.begin(upright);
    try {
      return _runDetectors(upright, isCard);
    } finally {
      PhotoMemo.end();
    }
  }

  static ({
    int width,
    int height,
    Map<String, ({List<double>? flat, int micros, double? conf})> results,
  })
  _runDetectors(img.Image upright, bool isCard) {
    // One 512 px plane per photo serves the confidence of every detector. For
    // cards the saturation plane counts too, as in the fused detector.
    final rgb = packedRgb8View(ensurePackedRgb8(upright));
    final box = BoxResize.toWidths(
      rgb,
      upright.width,
      upright.height,
      3,
      const [512],
    ).first;
    final plane = BoxResize.luma(box, chroma: !isCard);
    final satPlane = isCard ? BoxResize.saturation(box) : null;
    final results =
        <String, ({List<double>? flat, int micros, double? conf})>{};
    for (final d in QuadDetectors.all) {
      final sw = Stopwatch()..start();
      List<double>? flat;
      try {
        final q = d.detect(upright, isCard: isCard);
        if (q != null) {
          flat = [
            for (final p in q) ...[p.x, p.y],
          ];
        }
      } catch (_) {
        flat = null;
      }
      sw.stop();
      double? conf;
      if (flat != null) {
        try {
          final a = QuadEvidence.measure(
            plane,
            box.width,
            box.height,
            flat,
          )?.confidence;
          final b = satPlane == null
              ? null
              : QuadEvidence.measure(
                  satPlane,
                  box.width,
                  box.height,
                  flat,
                )?.confidence;
          conf = a == null ? b : (b == null ? a : math.max(a, b));
        } catch (_) {
          conf = null;
        }
      }
      results[d.id] = (flat: flat, micros: sw.elapsedMicroseconds, conf: conf);
    }
    return (width: upright.width, height: upright.height, results: results);
  }

  /// Totals per detector over the labelled photos in [outcomes].
  static List<DetectorSummary> summarise(
    Map<BenchmarkCase, Map<String, DetectorOutcome>> outcomes,
  ) {
    final summaries = <DetectorSummary>[];
    for (final d in QuadDetectors.all) {
      final rows = [
        for (final e in outcomes.entries)
          if (e.key.truth != null && e.value[d.id] != null) e.value[d.id]!,
      ];
      if (rows.isEmpty) continue;
      final errs = [
        for (final r in rows)
          if (r.error != null) r.error!,
      ]..sort();
      summaries.add(
        DetectorSummary(
          id: d.id,
          label: d.label,
          cases: rows.length,
          passed: rows.where((r) => r.pass).length,
          missed: rows.where((r) => !r.found).length,
          meanError: errs.isEmpty
              ? null
              : errs.reduce((a, b) => a + b) / errs.length,
          medianError: errs.isEmpty ? null : errs[errs.length ~/ 2],
          meanIou:
              rows.map((r) => r.iou ?? 0).reduce((a, b) => a + b) / rows.length,
          meanMillis:
              rows.map((r) => r.micros / 1000).reduce((a, b) => a + b) /
              rows.length,
        ),
      );
    }
    return summaries;
  }
}

// The isolate closures live in these top-level functions on purpose. A closure
// sent to an isolate carries the whole scope it was written in; written inside
// a method that also has other closures (a progress callback, a worker) it
// would drag the screen's State and the widget tree along, and the send fails
// with "object is unsendable". Here the only thing they can capture is the
// plain data passed in.
Future<Uint8List> _zipOffThread(
  List<String> paths,
  List<String> names,
  String json,
) {
  final p = List<String>.of(paths);
  final n = List<String>.of(names);
  return Isolate.run(() => _zipCases(p, n, json));
}

Future<void> _thumbnailOffThread(String src, String dest, int side) =>
    Isolate.run(() => _makeThumbnail(src, dest, side));

/// Top level on purpose: a closure made inside a method could drag the whole
/// object into the isolate message.
Uint8List _zipCases(List<String> paths, List<String> names, String json) {
  final archive = Archive();
  for (var i = 0; i < paths.length; i++) {
    archive.addFile(
      ArchiveFile.bytes(names[i], File(paths[i]).readAsBytesSync()),
    );
  }
  final text = Uint8List.fromList(utf8.encode(json));
  archive.addFile(ArchiveFile.bytes('ground_truth.json', text));
  return Uint8List.fromList(ZipEncoder().encodeBytes(archive));
}

/// Top level for the same reason. Decodes [src], applies its orientation,
/// shrinks it so the longest side is [side] pixels (never enlarges) and writes
/// a JPEG to [dest] (written to a temporary name first, so an interrupted run
/// never leaves a half-written file that would be reused).
void _makeThumbnail(String src, String dest, int side) {
  final decoded = img.decodeImage(File(src).readAsBytesSync());
  if (decoded == null) throw const FormatException('Unsupported image');
  var im = img.bakeOrientation(decoded);
  final longest = math.max(im.width, im.height);
  if (longest > side) {
    im = im.width >= im.height
        ? img.copyResize(
            im,
            width: side,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            im,
            height: side,
            interpolation: img.Interpolation.average,
          );
  }
  final tmp = File('$dest.part')
    ..writeAsBytesSync(img.encodeJpg(im, quality: 88), flush: true);
  tmp.renameSync(dest);
}

/// One photo of an exported benchmark zip: its file inside the zip, the card
/// flag and the 8 corner numbers (TL, TR, BR, BL; fractions of the upright photo).
class BenchmarkManifestEntry {
  const BenchmarkManifestEntry(this.file, this.isCard, this.corners);

  final String file;
  final bool isCard;
  final List<double> corners;
}

/// The labelled photos listed in the `ground_truth.json` text [json] of an
/// export. Entries without a file name or without 8 finite corner numbers are
/// left out; text that is not an export gives an empty list (never throws).
List<BenchmarkManifestEntry> parseBenchmarkManifest(String json) {
  try {
    final root = jsonDecode(json);
    final cases = root is Map ? root['cases'] : null;
    if (cases is! List) return const [];
    final out = <BenchmarkManifestEntry>[];
    for (final c in cases) {
      if (c is! Map) continue;
      final file = c['file'];
      final corners = c['corners'];
      if (file is! String || file.isEmpty) continue;
      if (corners is! List || corners.length != 8) continue;
      final nums = <double>[];
      for (final v in corners) {
        if (v is! num || !v.isFinite) break;
        nums.add(v.toDouble());
      }
      if (nums.length != 8) continue;
      out.add(BenchmarkManifestEntry(file, c['is_card'] == true, nums));
    }
    return out;
  } catch (_) {
    return const [];
  }
}

/// An unpacked photo: where it was written, its card flag and corners.
class ExtractedBenchmarkPhoto {
  const ExtractedBenchmarkPhoto(this.path, this.isCard, this.corners);

  final String path;
  final bool isCard;
  final List<double> corners;
}

/// Top level for the isolate. Reads [zipPath] as a stream, unpacks each listed
/// photo into [destDir] (names start with [stamp] so they never clash) and
/// returns what it wrote. Only photos named in the manifest are touched, and
/// only by their base name, so a crafted entry name cannot write elsewhere.
List<ExtractedBenchmarkPhoto> _extractBenchmarkZip(
  String zipPath,
  String destDir,
  int stamp,
) {
  final input = InputFileStream(zipPath);
  try {
    final archive = ZipDecoder().decodeStream(input);
    ArchiveFile? manifestFile;
    final byName = <String, ArchiveFile>{};
    for (final f in archive) {
      if (!f.isFile) continue;
      if (f.name == 'ground_truth.json') manifestFile = f;
      byName[f.name] = f;
    }
    if (manifestFile == null) return const [];
    final manifest = parseBenchmarkManifest(
      utf8.decode(manifestFile.readBytes() ?? Uint8List(0)),
    );
    final out = <ExtractedBenchmarkPhoto>[];
    for (var i = 0; i < manifest.length; i++) {
      final m = manifest[i];
      final f = byName[m.file];
      if (f == null) continue;
      final bytes = f.readBytes();
      f.clear();
      if (bytes == null || bytes.isEmpty) continue;
      final base = m.file.split(RegExp(r'[\\/]')).last;
      final dest = '$destDir/${stamp}_${i}_$base';
      File(dest).writeAsBytesSync(bytes, flush: true);
      out.add(ExtractedBenchmarkPhoto(dest, m.isCard, m.corners));
    }
    return out;
  } finally {
    input.closeSync();
  }
}
