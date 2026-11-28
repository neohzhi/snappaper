import 'dart:async';
import 'dart:isolate';

/// A small pool of LONG-LIVED worker isolates.
///
/// `Isolate.run` starts a fresh isolate for every job, so everything a job
/// needs (here: the TFLite model) is loaded again each time. A worker of this
/// pool starts once, runs [start]'s initialiser once, and then serves jobs one
/// after the other, so the model stays loaded and ten photos pay the start-up
/// cost twice (once per worker) instead of ten times.
///
/// Jobs are closures, as with `Isolate.run`: they may only capture values that
/// can be sent to another isolate, and their result must be sendable too. A job
/// that throws makes [run] throw a [WorkerJobError]; the worker stays alive.
///
/// Idle workers are stopped after [idleAfter] to give their memory back, and
/// started again on the next [start].
class WorkerPool {
  WorkerPool({
    required this.size,
    this.idleAfter = const Duration(seconds: 45),
  });

  /// Number of workers (jobs of different workers run in parallel).
  final int size;
  final Duration idleAfter;

  final List<_Worker> _workers = [];
  Future<void>? _starting;
  Object? _generation;
  Timer? _idleTimer;
  bool _closed = false;

  /// True once the workers are up.
  bool get isRunning => _workers.isNotEmpty && _starting == null;

  /// Starts the workers (a no-op when they already run for the same
  /// [generation]). [onStart] runs once inside every worker before it takes
  /// jobs; it must only capture sendable values. A different [generation]
  /// (for example another model file) replaces the running workers.
  ///
  /// Throws when no worker could be started; [run] then must not be used.
  Future<void> start(void Function() onStart, {Object? generation}) {
    if (_closed) return Future.error(StateError('pool closed'));
    _idleTimer?.cancel();
    if (_generation != generation && _workers.isNotEmpty) {
      final old = List<_Worker>.of(_workers);
      _workers.clear();
      _starting = null;
      for (final w in old) {
        w.stopWhenIdle();
      }
    }
    if (_workers.isNotEmpty && _starting == null) return Future.value();
    final pending = _starting;
    if (pending != null) return pending;
    _generation = generation;
    final f = _spawnAll(onStart);
    _starting = f;
    // Clear the marker when the start ends, either way. The error itself is
    // reported to the caller through [f]; this chain must not raise it again.
    f.then<void>(
      (_) {
        if (identical(_starting, f)) _starting = null;
      },
      onError: (Object _) {
        if (identical(_starting, f)) _starting = null;
      },
    );
    return f;
  }

  Future<void> _spawnAll(void Function() onStart) async {
    final spawned = await Future.wait([
      for (var i = 0; i < size; i++)
        _Worker.spawn(onStart)
            .then<_Worker?>((w) => w, onError: (Object _) => null),
    ]);
    final ok = [for (final w in spawned) ?w];
    if (ok.isEmpty) throw StateError('no worker isolate could be started');
    _workers
      ..clear()
      ..addAll(ok);
  }

  /// Runs [job] in the least busy worker. Call [start] first.
  Future<R> run<R>(FutureOr<R> Function() job) async {
    final pending = _starting;
    if (pending != null) await pending;
    if (_workers.isEmpty) throw StateError('worker pool not started');
    _idleTimer?.cancel();
    var best = _workers.first;
    for (final w in _workers) {
      if (w.pending < best.pending) best = w;
    }
    try {
      return await best.run<R>(job);
    } finally {
      _scheduleIdle();
    }
  }

  void _scheduleIdle() {
    _idleTimer?.cancel();
    if (_closed || _workers.any((w) => w.pending > 0)) return;
    _idleTimer = Timer(idleAfter, () {
      if (_workers.any((w) => w.pending > 0)) return;
      final old = List<_Worker>.of(_workers);
      _workers.clear();
      _generation = null;
      for (final w in old) {
        w.stopWhenIdle();
      }
    });
  }

  /// Stops all workers (jobs already running finish first).
  Future<void> close() async {
    _closed = true;
    _idleTimer?.cancel();
    final old = List<_Worker>.of(_workers);
    _workers.clear();
    await Future.wait([for (final w in old) w.stopWhenIdle()]);
  }
}

/// A job failed inside a worker (the original exception type does not cross
/// isolates, only its text does).
class WorkerJobError implements Exception {
  WorkerJobError(this.message, this.stack);
  final String message;
  final String stack;
  @override
  String toString() => 'WorkerJobError: $message';
}

class _Job {
  _Job(this.fn, this.reply);
  final FutureOr<Object?> Function() fn;
  final SendPort reply;
}

class _Worker {
  _Worker._(this._isolate, this._port);

  final Isolate _isolate;
  final SendPort _port;
  int pending = 0;
  bool _stopping = false;
  Completer<void>? _drained;

  static Future<_Worker> spawn(void Function() onStart) async {
    final ready = ReceivePort();
    final errors = ReceivePort();
    final isolate = await Isolate.spawn<(SendPort, void Function())>(
      _entry,
      (ready.sendPort, onStart),
      onError: errors.sendPort,
      errorsAreFatal: false,
    );
    errors.listen((_) {}); // an uncaught error must not kill the worker
    final first = await ready.first.timeout(
      const Duration(seconds: 15),
      onTimeout: () {
        isolate.kill(priority: Isolate.immediate);
        throw TimeoutException('worker did not start');
      },
    );
    ready.close();
    if (first is! SendPort) {
      isolate.kill(priority: Isolate.immediate);
      throw StateError('worker start failed: $first');
    }
    return _Worker._(isolate, first);
  }

  static void _entry((SendPort, void Function()) init) {
    final (reply, onStart) = init;
    final inbox = ReceivePort();
    try {
      onStart();
    } catch (e) {
      reply.send('onStart failed: $e');
      return;
    }
    reply.send(inbox.sendPort);
    // A job may wait on something (a platform call); the next one still only
    // starts when it is done, as when jobs were plain functions.
    var queue = Future<void>.value();
    inbox.listen((Object? m) {
      if (m == null) {
        inbox.close();
        return;
      }
      final job = m as _Job;
      queue = queue.then((_) async {
        try {
          final value = await job.fn();
          job.reply.send((true, value, ''));
        } catch (e, s) {
          job.reply.send((false, e.toString(), s.toString()));
        }
      });
    });
  }

  Future<R> run<R>(FutureOr<R> Function() job) async {
    pending++;
    final reply = ReceivePort();
    try {
      _port.send(_Job(job, reply.sendPort));
      final r = await reply.first as (bool, Object?, String);
      if (!r.$1) throw WorkerJobError('${r.$2}', r.$3);
      return r.$2 as R;
    } finally {
      reply.close();
      pending--;
      if (pending == 0) _drained?.complete();
    }
  }

  Future<void> stopWhenIdle() async {
    if (_stopping) return;
    _stopping = true;
    if (pending > 0) {
      _drained = Completer<void>();
      await _drained!.future;
    }
    _port.send(null);
    _isolate.kill(priority: Isolate.beforeNextEvent);
  }
}
