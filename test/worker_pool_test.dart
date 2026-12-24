import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/worker_pool.dart';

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

  group('async jobs', () {
    test('a job may wait on something and still return its value', () async {
      final pool = WorkerPool(size: 1);
      await pool.start(() {});
      final v = await pool.run(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
        return 42;
      });
      expect(v, 42);
      await pool.close();
    });

    test('a worker still runs one job at a time', () async {
      final pool = WorkerPool(size: 1);
      await pool.start(() {});
      Future<(int, int)> job() => pool.run(() async {
        final start = DateTime.now().microsecondsSinceEpoch;
        await Future<void>.delayed(const Duration(milliseconds: 60));
        return (start, DateTime.now().microsecondsSinceEpoch);
      });
      final both = await Future.wait([job(), job()]);
      expect(both[1].$1, greaterThanOrEqualTo(both[0].$2));
      await pool.close();
    });

    test(
      'an async job that throws is reported and the worker survives',
      () async {
        final pool = WorkerPool(size: 1);
        await pool.start(() {});
        await expectLater(
          pool.run<int>(() async {
            await Future<void>.delayed(const Duration(milliseconds: 5));
            throw StateError('no good');
          }),
          throwsA(isA<WorkerJobError>()),
        );
        expect(await pool.run(() => 7), 7);
        await pool.close();
      },
    );
  });

  group('lifecycle safety', () {
    test('close during start stops late-spawned workers cleanly', () async {
      final pool = WorkerPool(size: 2);
      final start = pool.start(() {});
      final close = pool.close();
      await Future.wait([start, close]);
      expect(pool.isRunning, isFalse);
      await expectLater(pool.run(() => 1), throwsStateError);
    });

    test('generation change during start supersedes previous start', () async {
      final pool = WorkerPool(size: 1);
      final f1 = pool.start(() => _counter = 1, generation: 'gen1');
      final f2 = pool.start(() => _counter = 2, generation: 'gen2');
      await Future.wait([f1, f2]);
      expect(await pool.run(() => _counter), 2);
      await pool.close();
    });

    test('onStop runs before worker exits on close', () async {
      final tmp = Directory.systemTemp.createTempSync('pool_stop_');
      addTearDown(() => tmp.deleteSync(recursive: true));
      final marker = '${tmp.path}/stopped.txt';
      final pool = WorkerPool(size: 1);
      await pool.start(
        () => _counter = 42,
        onStop: () => File(marker).writeAsStringSync('ok'),
      );
      expect(await pool.run(() => _counter), 42);
      await pool.close();
      expect(File(marker).existsSync(), isTrue);
    });
  });
}
