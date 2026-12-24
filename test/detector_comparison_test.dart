import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/benchmark/data/benchmark_store.dart';
import 'package:snappaper/features/benchmark/data/detector_comparison.dart';

const _quad = [
  (x: 0.1, y: 0.1),
  (x: 0.9, y: 0.1),
  (x: 0.9, y: 0.9),
  (x: 0.1, y: 0.9),
];

BenchmarkCase _case({bool labelled = true, bool card = false}) =>
    BenchmarkCase(path: 'p.jpg', truth: labelled ? _quad : null, isCard: card);

DetectorOutcome _o(double? error) =>
    DetectorOutcome(found: error != null, micros: 1, error: error);

Map<String, DetectorOutcome> _pair(double? before, double? after) => {
  'before': _o(before),
  'after': _o(after),
};

void main() {
  test('counts photos the step helped, hurt and left alone', () {
    final cases = [for (var i = 0; i < 4; i++) _case()];
    final outcomes = {
      cases[0]: _pair(0.020, 0.005), // helped, rescued (bad -> good)
      cases[1]: _pair(0.010, 0.030), // worse, lost (good -> bad)
      cases[2]: _pair(0.004, 0.0045), // within noise: same
      cases[3]: _pair(0.040, 0.020), // helped, still bad
    };
    final r = DetectorComparison.compare(cases, outcomes, 'before', 'after')!;
    expect(r.compared, 4);
    expect((r.helped, r.worse, r.same), (2, 1, 1));
    expect((r.rescued, r.lost), (1, 1));
    expect((r.passedBefore, r.passedAfter), (2, 2));
    expect(r.meanBefore, closeTo(0.0185, 1e-9));
    expect(r.meanAfter, closeTo(0.014875, 1e-9));
    expect(r.meanChange, closeTo(-0.003625, 1e-9));
    expect(r.worst.map((w) => w.number), [2]);
    expect(r.worst.single.change, closeTo(0.02, 1e-9));
    expect(r.best.map((b) => b.number), [4, 1]); // 2.0 % better, then 1.5 %
  });

  test('photo numbers are positions in the case list, as on the screen', () {
    final cases = [_case(labelled: false), _case(), _case()];
    final outcomes = {cases[1]: _pair(0.01, 0.01), cases[2]: _pair(0.01, 0.05)};
    final r = DetectorComparison.compare(cases, outcomes, 'before', 'after')!;
    expect(r.worst.single.number, 3);
  });

  test('skips photos without corners, cards, and photos either missed', () {
    final cases = [_case(labelled: false), _case(card: true), _case(), _case()];
    final outcomes = {
      cases[0]: _pair(0.01, 0.02),
      cases[1]: _pair(0.01, 0.02),
      cases[2]: _pair(null, 0.02), // the first found nothing
      cases[3]: _pair(0.01, 0.01),
    };
    final r = DetectorComparison.compare(cases, outcomes, 'before', 'after')!;
    expect(r.compared, 1);
    expect(r.same, 1);
  });

  test('nothing to compare gives null', () {
    expect(
      DetectorComparison.compare([_case()], {}, 'before', 'after'),
      isNull,
    );
  });

  test('the verdict follows the mean error and the photos lost', () {
    DetectorComparison make(double before, double after) {
      final cases = [_case()];
      return DetectorComparison.compare(
        cases,
        {cases.first: _pair(before, after)},
        'before',
        'after',
      )!;
    }

    expect(make(0.020, 0.010).verdict, 'It helps');
    expect(make(0.010, 0.030).verdict, 'It makes things worse');
    expect(make(0.010, 0.0102).verdict, 'It makes little difference');
    // Better on average but a good photo turned bad and none was rescued.
    final cases = [_case(), _case()];
    final mixed = DetectorComparison.compare(
      cases,
      {cases[0]: _pair(0.010, 0.020), cases[1]: _pair(0.30, 0.10)},
      'before',
      'after',
    )!;
    expect(mixed.verdict, 'It makes things worse');
  });
}
