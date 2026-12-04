/// Counts taps on the hidden version label: taps must land close together
/// (scrolling past now and then must not add up to seven), then a countdown,
/// then the unlock.
///
/// Plain Dart (no Flutter), so it is unit tested without a device; [tap] takes
/// the time so tests need no real clock.
class UnlockTapCounter {
  UnlockTapCounter({
    this.steps = 7,
    this.hintFrom = 4,
    this.window = const Duration(seconds: 2),
  }) : assert(steps > 0);

  /// Taps needed to unlock.
  final int steps;

  /// From this tap on, the screen tells how many taps are left (a normal tap
  /// does not advertise developer mode).
  final int hintFrom;

  /// A gap longer than this between two taps restarts the count.
  final Duration window;

  int _taps = 0;
  DateTime? _last;

  /// Taps counted so far.
  int get taps => _taps;

  /// Counts one tap and returns the taps still needed; 0 means unlocked (the
  /// counter starts again from zero).
  int tap({DateTime? now}) {
    final t = now ?? DateTime.now();
    final last = _last;
    if (last != null && t.difference(last) > window) _taps = 0;
    _last = t;
    _taps++;
    if (_taps >= steps) {
      reset();
      return 0;
    }
    return steps - _taps;
  }

  /// True when [remaining] (from [tap]) should be announced.
  bool shouldHint(int remaining) =>
      remaining > 0 && steps - remaining >= hintFrom;

  void reset() {
    _taps = 0;
    _last = null;
  }
}
