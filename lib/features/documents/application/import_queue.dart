import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:snappaper/core/imaging/processing/image_filters.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/perf/import_tuning.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// Timing summary of a finished background import (developer option).
/// A new object per summary, so listeners are told every time.
class ImportSummary {
  const ImportSummary(this.text);
  final String text;
}

final importQueueProvider = NotifierProvider<ImportQueue, ImportSummary?>(
  ImportQueue.new,
);

class _Job {
  _Job(this.docId, this.path, this.filter);
  final String docId;

  /// The page's path in its document: the untouched photo (see
  /// [ScannedDocument.pendingPages]).
  final String path;
  final String filter;
}

class _Batch {
  int total = 0;
  int done = 0;
  int measured = 0;
  int? firstStartMs; // how long the first page waited to begin
  final Stopwatch clock = Stopwatch()..start();
  final Map<String, int> stages = {};
}

/// Finds, cuts and enhances the pages of documents that were created from
/// untouched photos ([StorageService.createPendingScan]), a few at a time in
/// the background, and puts each finished page into its document.
///
/// What is left to do is saved with the document itself, not kept here, so
/// [resume] finishes an import that was cut short by closing the app.
class ImportQueue extends Notifier<ImportSummary?> {
  final List<_Job> _waiting = [];
  final Set<String> _known = {}; // pending paths queued or running
  final Map<String, _Batch> _batches = {};
  int _active = 0;
  int _seq = 0;
  int _epoch = 0;

  StorageService get _storage => ref.read(storageServiceProvider);

  @override
  ImportSummary? build() => null;

  int get _limit => math.max(1, ImportTuning.workers);

  /// Drops queued jobs and invalidates in-flight batch tracking (used when
  /// erasing all app data).
  void cancelAll() {
    _epoch++;
    _waiting.clear();
    _known.clear();
    _batches.clear();
  }

  /// Queues every pending page of [doc] that is not queued already, first
  /// pages first.
  void enqueue(ScannedDocument doc) {
    if (!doc.isProcessing) return;
    var added = 0;
    final batch = _batches.putIfAbsent(doc.id, _Batch.new);
    final filter =
        ImageFilters.isRenderable(doc.filter) ||
            doc.filter == ImageFilters.original
        ? doc.filter
        : ImageFilters.auto;
    for (final path in doc.pendingPages) {
      if (_known.add(path)) {
        _waiting.add(_Job(doc.id, path, filter));
        batch.total++;
        added++;
      }
    }
    if (added == 0) return;
    unawaited(ScanPipeline.prewarm());
    _pump();
  }

  Future<void> resume() async {
    try {
      final epoch = _epoch;
      final docs = await _storage.pendingDocuments();
      if (!ref.mounted || epoch != _epoch) return;
      for (final d in docs) {
        enqueue(d);
      }
    } catch (e) {
      debugPrint('[ImportQueue] resume failed: $e');
    }
  }

  void _pump() {
    while (_active < _limit && _waiting.isNotEmpty) {
      final job = _waiting.removeAt(0);
      final epoch = _epoch;
      _active++;
      unawaited(
        _run(job, epoch).whenComplete(() {
          _active--;
          _pump();
        }),
      );
    }
  }

  Future<void> _run(_Job job, int epoch) async {
    final batch = _batches[job.docId];
    batch?.firstStartMs ??= batch.clock.elapsedMilliseconds;
    ProcessedPage? result;
    var stages = const <String, int>{};
    var procMs = 0, saveMs = 0;
    String? tmpOriginal, tmpPage;
    final renderable = ImageFilters.isRenderable(job.filter);
    try {
      if (epoch == _epoch && await File(job.path).exists()) {
        final tmp = await getTemporaryDirectory();
        final tag = '${DateTime.now().microsecondsSinceEpoch}_${_seq++}';
        tmpOriginal = '${tmp.path}/imp_${tag}_o.jpg';
        tmpPage = '${tmp.path}/imp_${tag}_p.jpg';
        final proc = Stopwatch()..start();
        final r = await ScanPipeline.process(
          rawPath: job.path,
          originalOut: tmpOriginal,
          pageOut: tmpPage,
          filter: job.filter,
        );
        procMs = proc.elapsedMilliseconds; // includes waiting for a worker
        stages = r.stageMillis;
        result = ProcessedPage(
          original: tmpOriginal,
          page: renderable ? tmpPage : tmpOriginal,
          source: job.path,
          quad: r.quad,
        );
      }
    } catch (e) {
      // The untouched photo stays as the page rather than being lost.
      debugPrint('[ImportQueue] page failed: $e');
      result = null;
    }

    final save = Stopwatch()..start();
    try {
      if (epoch == _epoch && ref.mounted) {
        await _storage.completePendingPage(
          docId: job.docId,
          pending: job.path,
          processed: result,
        );
        saveMs = save.elapsedMilliseconds;
      }
    } catch (e) {
      // Still pending in the document: the next start tries again.
      debugPrint('[ImportQueue] could not save a page: $e');
    } finally {
      for (final f in [tmpOriginal, tmpPage]) {
        if (f == null) continue;
        try {
          final file = File(f);
          if (await file.exists()) await file.delete();
        } catch (_) {}
      }
      _known.remove(job.path);
    }

    if (epoch != _epoch || !ref.mounted) return;
    _finishOne(
      job.docId,
      result != null ? {...stages, 'proc': procMs, 'save': saveMs} : null,
    );
  }

  void _finishOne(String docId, Map<String, int>? stages) {
    if (!ref.mounted) return;
    final b = _batches[docId];
    if (b == null) return;
    b.done++;
    if (stages != null) {
      b.measured++;
      stages.forEach((k, v) => b.stages[k] = (b.stages[k] ?? 0) + v);
    }
    if (b.done < b.total || _waiting.any((j) => j.docId == docId)) return;
    _batches.remove(docId);
    if (ImportTuning.perfLog && b.measured > 0) {
      final avg = b.stages.entries
          .map((e) => '${e.key} ${(e.value / b.measured).round()}')
          .join(' | ');
      state = ImportSummary(
        '${b.total} pages: ${b.clock.elapsed.inSeconds}s in the background, '
        '${ImportTuning.workers} workers, first page started after '
        '${b.firstStartMs ?? 0} ms. Per page (ms): $avg',
      );
    }
  }
}
