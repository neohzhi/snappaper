import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/worker_pool.dart';
import 'package:snappaper/core/perf/import_tuning.dart';

int _counter = 0;
int _counterJob() => ++_counter;
void _init() => _counter = 100;

void main() {
  test(
    'workers keep state between jobs and run the initialiser once',
    () async {
      final pool = WorkerPool(size: 2);
      await pool.start(_init, generation: 'a');
      final seen = <int>[
        for (var i = 0; i < 6; i++) await pool.run(_counterJob),
      ];
      expect(seen.every((v) => v > 100), isTrue);
      expect(seen.toSet().length, 6);
      await pool.close();
    },
  );

  test('two blocking jobs started together use two workers', () async {
    final pool = WorkerPool(size: 2);
    await pool.start(_init);
    final t = DateTime.now();
    await Future.wait([
      pool.run(() {
        sleep(const Duration(milliseconds: 250));
        return 1;
      }),
      pool.run(() {
        sleep(const Duration(milliseconds: 250));
        return 2;
      }),
    ]);
    expect(DateTime.now().difference(t).inMilliseconds, lessThan(420));
    await pool.close();
  });

  test('a failing job throws WorkerJobError and the worker survives', () async {
    final pool = WorkerPool(size: 1);
    await pool.start(_init);
    await expectLater(
      pool.run<int>(() => throw const FormatException('Unsupported image')),
      throwsA(
        isA<WorkerJobError>().having(
          (e) => e.message,
          'message',
          contains('Unsupported image'),
        ),
      ),
    );
    expect(await pool.run(() => 7), 7);
    await pool.close();
  });

  test('idle workers stop and start again; a failing initialiser makes start() throw', () async {
    final pool = WorkerPool(
      size: 1,
      idleAfter: const Duration(milliseconds: 200),
    );
    await pool.start(_init);
    expect(await pool.run(() => 1), 1);
    await Future<void>.delayed(const Duration(milliseconds: 600));
    expect(pool.isRunning, isFalse);
    await pool.start(_init);
    expect(await pool.run(() => 2), 2);
    await pool.close();

    final bad = WorkerPool(size: 1);
    await expectLater(
      bad.start(() => throw StateError('boom')),
      throwsA(anything),
    );
    await bad.close();
  });

  group('ImportTuning.secondsLeft', () {
    test('null until a page is done and after the last', () {
      expect(
        ImportTuning.secondsLeft(
          elapsed: const Duration(seconds: 4),
          done: 0,
          total: 10,
        ),
        isNull,
      );
      expect(
        ImportTuning.secondsLeft(
          elapsed: const Duration(seconds: 4),
          done: 10,
          total: 10,
        ),
        isNull,
      );
    });
    test('extrapolates the wall time per finished page', () {
      expect(
        ImportTuning.secondsLeft(
          elapsed: const Duration(seconds: 10),
          done: 2,
          total: 10,
        ),
        40,
      );
    });
  });
}
