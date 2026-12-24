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
  int _spawnToken = 0;
  Timer? _idleTimer;
  bool _closed = false;

  bool get isRunning => _workers.isNotEmpty && _starting == null;

  /// Starts the workers (a no-op when they already run for the same
  /// [generation]). [onStart] runs once inside every worker before it takes
  /// jobs; [onStop] (optional) runs once inside every worker before it exits.
  /// Both must only capture sendable values. A different [generation]
  /// (for example another model file) replaces the running workers.
  ///
  /// Throws when no worker could be started; [run] then must not be used.
  Future<void> start(
    void Function() onStart, {
    void Function()? onStop,
    Object? generation,
  }) {
    if (_closed) return Future.error(StateError('pool closed'));
    _idleTimer?.cancel();
    final sameGen = _generation == generation;
    if (!sameGen && _workers.isNotEmpty) {
      final old = List<_Worker>.of(_workers);
      _workers.clear();
      _starting = null;
      for (final w in old) {
        w.stopWhenIdle();
      }
    }
    if (sameGen && _workers.isNotEmpty && _starting == null) {
      return Future.value();
    }
    final pending = _starting;
    if (pending != null && sameGen) return pending;
    _generation = generation;
    final token = ++_spawnToken;
    final f = _spawnAll(onStart, onStop, token, generation);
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

  Future<void> _spawnAll(
    void Function() onStart,
    void Function()? onStop,
    int token,
    Object? generation,
  ) async {
    final spawned = await Future.wait([
      for (var i = 0; i < size; i++)
        _Worker.spawn(
          onStart,
          onStop,
        ).then<_Worker?>((w) => w, onError: (Object _) => null),
    ]);
    final ok = [for (final w in spawned) ?w];
    // Pool was closed or superseded by a newer generation while spawning.
    if (_closed || token != _spawnToken || generation != _generation) {
      await Future.wait([for (final w in ok) w.stopWhenIdle()]);
      return;
    }
    if (ok.isEmpty) throw StateError('no worker isolate could be started');
    _workers
      ..clear()
      ..addAll(ok);
  }

  /// Runs [job] in the least busy worker. Call [start] first.
  Future<R> run<R>(FutureOr<R> Function() job) async {
    final pending = _starting;
    if (pending != null) await pending;
    _workers.removeWhere((w) => w.isDead);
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
    _spawnToken++;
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
  _Worker._(this._isolate, this._port, this._errors, this._exitPort) {
    _exitPort.listen((_) => _onExited());
  }

  final Isolate _isolate;
  final SendPort _port;
  final ReceivePort _errors;
  final ReceivePort _exitPort;
  final Set<Completer<(bool, Object?, String)>> _inFlight = {};
  Completer<void>? _exited;
  int pending = 0;
  bool _stopping = false;
  bool _dead = false;
  Completer<void>? _drained;

  bool get isDead => _dead;

  void _onExited() {
    if (_dead) return;
    _dead = true;
    final waiting = List<Completer<(bool, Object?, String)>>.of(_inFlight);
    _inFlight.clear();
    for (final c in waiting) {
      if (!c.isCompleted) {
        c.completeError(StateError('Worker isolate exited unexpectedly'));
      }
    }
    _drained?.complete();
    _drained = null;
    _exited?.complete();
    _closePorts();
  }

  void _closePorts() {
    _errors.close();
    _exitPort.close();
  }

  static Future<_Worker> spawn(
    void Function() onStart,
    void Function()? onStop,
  ) async {
    final ready = ReceivePort();
    final errors = ReceivePort();
    final exitPort = ReceivePort();
    errors.listen((_) {}); // an uncaught error must not kill the worker
    Isolate? isolate;
    try {
      isolate =
          await Isolate.spawn<(SendPort, void Function(), void Function()?)>(
            _entry,
            (ready.sendPort, onStart, onStop),
            onError: errors.sendPort,
            onExit: exitPort.sendPort,
            errorsAreFatal: false,
          );
      final first = await ready.first.timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          isolate?.kill(priority: Isolate.immediate);
          throw TimeoutException('worker did not start');
        },
      );
      if (first is! SendPort) {
        isolate.kill(priority: Isolate.immediate);
        errors.close();
        exitPort.close();
        throw StateError('worker start failed: $first');
      }
      return _Worker._(isolate, first, errors, exitPort);
    } catch (_) {
      isolate?.kill(priority: Isolate.immediate);
      errors.close();
      exitPort.close();
      rethrow;
    } finally {
      ready.close();
    }
  }

  static void _entry((SendPort, void Function(), void Function()?) init) {
    final (reply, onStart, onStop) = init;
    final inbox = ReceivePort();
    try {
      onStart();
    } catch (e) {
      inbox.close();
      reply.send('onStart failed: $e');
      return;
    }
    reply.send(inbox.sendPort);
    // A job may wait on something (a platform call); the next one only starts
    // when it is done.
    var queue = Future<void>.value();
    inbox.listen((Object? m) {
      if (m == null || m is SendPort) {
        inbox.close();
        queue = queue.whenComplete(() {
          try {
            onStop?.call();
          } catch (_) {}
          if (m is SendPort) m.send(null);
        });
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
    if (_dead || _stopping) {
      throw StateError('Worker isolate is no longer running');
    }
    pending++;
    final reply = ReceivePort();
    final completer = Completer<(bool, Object?, String)>();
    _inFlight.add(completer);
    reply.listen((Object? message) {
      if (!completer.isCompleted) {
        completer.complete(message as (bool, Object?, String));
      }
    });
    try {
      _port.send(_Job(job, reply.sendPort));
      final r = await completer.future;
      if (!r.$1) throw WorkerJobError('${r.$2}', r.$3);
      return r.$2 as R;
    } finally {
      _inFlight.remove(completer);
      reply.close();
      pending--;
      if (pending == 0) {
        _drained?.complete();
        _drained = null;
      }
    }
  }

  Future<void> stopWhenIdle() async {
    if (_stopping) return;
    _stopping = true;
    if (_dead) {
      _closePorts();
      return;
    }
    if (pending > 0) {
      _drained = Completer<void>();
      await _drained!.future;
    }
    if (_dead) {
      _closePorts();
      return;
    }
    final ack = ReceivePort();
    try {
      _exited = Completer<void>();
      _port.send(ack.sendPort);
      await ack.first.timeout(
        const Duration(milliseconds: 500),
        onTimeout: () => null,
      );
      if (!_dead) {
        await _exited!.future.timeout(
          const Duration(milliseconds: 200),
          onTimeout: () {
            _isolate.kill(priority: Isolate.immediate);
          },
        );
      }
    } catch (_) {
      if (!_dead) _isolate.kill(priority: Isolate.immediate);
    } finally {
      ack.close();
      _exited = null;
      _closePorts();
    }
  }
}
