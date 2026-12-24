import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/features/scan/domain/camera_hint.dart';
import 'package:snappaper/features/scan/domain/detection_size_tuner.dart';
import 'package:snappaper/features/scan/domain/live_quad.dart';

ShotResult _result(String raw) => (
  page: ProcessedPage(original: '$raw.o', page: '$raw.p'),
  quad: null,
  detected: true,
);

void main() {
  group('CapturedShots', () {
    test('finish waits for work in progress and keeps the order', () async {
      final slow = Completer<ShotResult>();
      final shots = CapturedShots(
        (raw, {quad, required manual, required quadIsLive}) =>
            raw == 'a' ? slow.future : Future.value(_result(raw)),
      );
      final a = shots.add('a');
      a.job = shots.process(a);
      final b = shots.add('b');
      b.job = shots.process(b);

      final pages = shots.finish();
      slow.complete(_result('a'));

      expect((await pages).map((p) => p.page), ['a.p', 'b.p']);
    });

    test('a failed shot keeps the raw photo', () async {
      final shots = CapturedShots(
        (raw, {quad, required manual, required quadIsLive}) async =>
            throw StateError('no'),
      );
      final a = shots.add('a');
      await shots.process(a);

      expect(a.processing, isFalse);
      expect(a.detected, isFalse);
      expect(a.preview, 'a');
    });

    test('a removed shot can be put back once', () {
      final shots = CapturedShots(
        (raw, {quad, required manual, required quadIsLive}) async =>
            _result(raw),
      );
      final a = shots.add('a');
      shots.add('b');
      final index = shots.remove(a);
      shots.restore(a, index);
      shots.restore(a, index);

      expect(shots.items.map((s) => s.raw), ['a', 'b']);
    });
  });

  test('the detector size steps down only after slow frames', () {
    final tuner = DetectionSizeTuner();
    for (var i = 0; i < 4; i++) {
      tuner.add(900); // warm-up, ignored
    }
    expect(tuner.longSide, 640);
    tuner.add(900);
    expect(tuner.longSide, 480);
    tuner.add(900);
    expect(tuner.longSide, 384);
    tuner.add(900);
    expect(tuner.longSide, 384);
  });

  test('a rotated outline still starts at the top-left', () {
    const Quad frame = [
      (x: 0.1, y: 0.2),
      (x: 0.9, y: 0.2),
      (x: 0.9, y: 0.6),
      (x: 0.1, y: 0.6),
    ];
    final shown = toDisplayQuad(frame, 90);
    expect(shown.first.x, closeTo(0.4, 1e-9));
    expect(shown.first.y, closeTo(0.1, 1e-9));
    expect(glideQuad(shown, shown, 0.016), same(shown));
  });

  test('the hint names the side of an ID card', () {
    expect(
      cameraHint(
        isId: true,
        sideLabels: const ['Front', 'Back'],
        shotCount: 1,
        found: false,
        autoOn: true,
        lowConfidence: false,
        autoHolding: false,
        detectorUnavailable: false,
        misses: 0,
      ),
      'Back: place the card inside the frame',
    );
  });
}
