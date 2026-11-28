import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/worker_pool.dart';

void main() {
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
    // The second began only after the first ended.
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
}
