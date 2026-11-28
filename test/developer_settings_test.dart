import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/settings/application/developer_settings.dart';
import 'package:snappaper/features/settings/application/unlock_tap_counter.dart';

void main() {
  group('UnlockTapCounter', () {
    final t0 = DateTime(2026, 11, 10, 12);
    DateTime at(int ms) => t0.add(Duration(milliseconds: ms));

    test('unlocks on the 7th quick tap and starts again', () {
      final c = UnlockTapCounter();
      final left = [for (var i = 0; i < 7; i++) c.tap(now: at(i * 300))];
      expect(left, [6, 5, 4, 3, 2, 1, 0]);
      expect(c.taps, 0);
      expect(c.tap(now: at(3000)), 6);
    });

    test('a gap over 2 seconds restarts the count', () {
      final c = UnlockTapCounter();
      for (var i = 0; i < 5; i++) {
        c.tap(now: at(i * 300));
      }
      expect(c.tap(now: at(1200 + 2500)), 6); // back to the first tap
    });

    test(
      'announces the countdown from the 4th tap on, never the unlock itself',
      () {
        final c = UnlockTapCounter();
        final hints = <bool>[
          for (var i = 0; i < 7; i++) c.shouldHint(c.tap(now: at(i * 300))),
        ];
        expect(hints, [false, false, false, true, true, true, false]);
      },
    );

    test('reset forgets the taps', () {
      final c = UnlockTapCounter()
        ..tap(now: at(0))
        ..tap(now: at(100))
        ..reset();
      expect(c.tap(now: at(200)), 6);
    });
  });

  group('DeveloperSettings', () {
    test('defaults reproduce the old build-time defaults', () {
      const s = DeveloperSettings();
      expect(s.developerMode, isFalse);
      expect(
        s.pageModel,
        isTrue,
      ); // on by default since v20 (was PAGE_MODEL, unset)
      expect(s.importWorkers, 0); // IMPORT_WORKERS unset = auto
      expect(s.perfLog, isTrue); // PERF_LOG default true
      expect(s.liveModel, isTrue); // model in the live preview, on since v22
      expect(s.modelThreads, 2); // was fixed at 2
    });

    test('options only count with developer mode on', () {
      const s = DeveloperSettings(
        pageModel: false,
        importWorkers: 3,
        modelThreads: 1,
        perfLog: false,
      );
      expect(s.effective.pageModel, isTrue); // the default, not the stored off
      expect(s.effective.importWorkers, 0);
      expect(s.effective.modelThreads, 2);
      expect(s.effective.perfLog, isTrue);
      final on = s.copyWith(developerMode: true);
      expect(on.effective, on);
    });

    test('invalid stored numbers fall back to the defaults', () {
      expect(DeveloperSettings.normalizeWorkers(9), 0);
      expect(DeveloperSettings.normalizeWorkers(null), 0);
      expect(DeveloperSettings.normalizeWorkers(3), 3);
      expect(DeveloperSettings.normalizeThreads(3), 2);
      expect(DeveloperSettings.normalizeThreads(4), 4);
      expect(
        const DeveloperSettings().copyWith(importWorkers: 7).importWorkers,
        0,
      );
    });

    test('optionsReset keeps the unlock, drops the options', () {
      const s = DeveloperSettings(
        developerMode: true,
        warningAcknowledged: true,
        pageModel: false,
        importWorkers: 2,
      );
      final r = s.optionsReset;
      expect(r.developerMode, isTrue);
      expect(r.warningAcknowledged, isTrue);
      expect(r.pageModel, isTrue);
      expect(r.importWorkers, 0);
    });
  });
}
