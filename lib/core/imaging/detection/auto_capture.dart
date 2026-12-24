import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';

/// Decides when the camera should take the picture by itself.
///
/// It watches the tracked page outline (already smoothed by `QuadTracker`) and
/// fires once the page has been held **still, sharp and large enough** for
/// [holdFor]. Rules that make it behave like a person would:
///
///  * **Time, not frames.** Detection speed varies by phone, so the hold is a
///    duration. [progress] (0..1) drives the ring around the shutter.
///  * **Anchored hold.** Stillness is measured against where the page was when
///    the hold began, so a slow drift that never jumps between two frames still
///    restarts the countdown (a frame-to-frame check would let it through).
///  * **A brief glitch is forgiven.** A frame that fails to qualify keeps the
///    countdown for [grace]; after that it starts again.
///  * **One shot per page.** After a capture (automatic or manual) it disarms.
///    It re-arms only when the page has left the view for [rearmAfterLost] or
///    has moved by more than [rearmMove] (a different page was put in view), so
///    holding the same page never produces a burst of duplicates.
///  * **Cooldown.** Nothing fires within [cooldown] of a capture.
///
/// Pure Dart; time is passed in, so it is easy to test.
class AutoCapture {
  AutoCapture({
    this.holdFor = const Duration(milliseconds: 900),
    this.grace = const Duration(milliseconds: 300),
    this.cooldown = const Duration(milliseconds: 1500),
    this.rearmAfterLost = const Duration(milliseconds: 1200),
    this.minArea = 0.20,
    this.minStable = 3,
    this.drift = 0.02,
    this.rearmMove = 0.08,
    this.minConfidence = 0.45,
  });

  /// How long the page must stay steady before the shutter fires.
  final Duration holdFor;

  /// How long a non-qualifying frame is forgiven before the countdown restarts.
  final Duration grace;

  /// No capture can fire this soon after another.
  final Duration cooldown;

  /// The page must be out of view this long before the next page is accepted.
  final Duration rearmAfterLost;

  /// Smallest share of the frame (0..1) the page must cover. A far-away page
  /// gives a poor scan, so it is not captured automatically.
  final double minArea;

  /// Smallest tracker stability (0..10) accepted.
  final int minStable;

  /// Largest corner movement (frame fraction) from where the hold began.
  final double drift;

  /// Corner movement that tells a new page from the one just captured.
  final double rearmMove;

  /// Lowest outline confidence (0..1, QuadEvidence.confidence) accepted for
  /// automatic capture. 0.45 is the "mid" tier: outlines in the tier below it are
  /// mostly wrong. The shutter button always works regardless.
  final double minConfidence;

  // Frame spacing seen by [update] (smoothed, ms). The grace window below is
  // measured against it: on a phone that detects 3-4 times a second the gap between
  // two accepted frames can exceed a fixed grace, which would restart the hold on
  // every frame and stop auto-capture from ever firing.
  DateTime? _lastUpdate;
  double _intervalMs = 0;

  /// The grace window actually used: [grace], or 2.5 frame intervals when the
  /// detector is slow (at most one second).
  Duration get effectiveGrace {
    final adaptive = Duration(
      milliseconds: math.min(1000, (2.5 * _intervalMs).round()),
    );
    return adaptive > grace ? adaptive : grace;
  }

  bool _armed = true;
  Quad? _anchor;
  DateTime? _since;
  DateTime? _lastOk;
  DateTime _cooldownUntil = DateTime.fromMillisecondsSinceEpoch(0);
  Quad? _capturedAt;
  DateTime? _lostSince;
  double _progress = 0;

  /// 0..1 of the hold completed (0 when not holding).
  double get progress => _progress;

  /// True while waiting for the page to leave or change after a capture.
  bool get waitingForNextPage => !_armed;

  /// Feeds one tracked frame. Returns true exactly once per hold, when the
  /// shutter should fire. [quad] is the tracker's outline (null = none);
  /// [holding] is true when that outline is only a remembered one;
  /// [stable] is the tracker's 0..10 stability.
  bool update({
    required Quad? quad,
    required bool holding,
    required int stable,
    required DateTime now,
    double confidence = 1.0,
  }) {
    final prev = _lastUpdate;
    _lastUpdate = now;
    if (prev != null) {
      final dt = now.difference(prev).inMilliseconds;
      if (dt > 0 && dt < 2000) {
        _intervalMs = _intervalMs == 0
            ? dt.toDouble()
            : _intervalMs * 0.8 + dt * 0.2;
      }
    }
    final grace = effectiveGrace;
    if (!_armed) {
      _rearmCheck(quad, now);
      _progress = 0;
      return false;
    }
    if (now.isBefore(_cooldownUntil)) {
      _progress = 0;
      return false;
    }

    final ok =
        quad != null &&
        !holding &&
        stable >= minStable &&
        confidence >= minConfidence &&
        _usable(quad) &&
        _area(quad) >= minArea;

    if (!ok) {
      final last = _lastOk;
      if (last == null || now.difference(last) > grace) _clearHold();
      return false;
    }

    final anchor = _anchor;
    final last = _lastOk;
    final stale = last == null || now.difference(last) > grace;
    _lastOk = now;
    if (anchor == null || stale || _maxMove(anchor, quad) > drift) {
      // New hold: the page just appeared, moved, or we were not looking.
      _anchor = quad;
      _since = now;
      _progress = 0;
      return false;
    }

    final elapsed = now.difference(_since!);
    _progress = (elapsed.inMicroseconds / holdFor.inMicroseconds).clamp(
      0.0,
      1.0,
    );
    if (elapsed >= holdFor) {
      captured(now, quad: quad);
      return true;
    }
    return false;
  }

  /// Call for EVERY capture, automatic or manual: disarms until the page
  /// leaves or changes. [quad] is the outline at the time (null if none).
  void captured(DateTime now, {Quad? quad}) {
    _armed = false;
    _capturedAt = quad;
    _lostSince = null;
    _cooldownUntil = now.add(cooldown);
    _clearHold();
  }

  /// Forget everything (new camera session, feature switched on again).
  void reset() {
    _armed = true;
    _lastUpdate =
        null; // the frame spacing itself is a property of the detector: kept
    _capturedAt = null;
    _lostSince = null;
    _cooldownUntil = DateTime.fromMillisecondsSinceEpoch(0);
    _clearHold();
  }

  void _clearHold() {
    _anchor = null;
    _since = null;
    _lastOk = null;
    _progress = 0;
  }

  void _rearmCheck(Quad? quad, DateTime now) {
    // The cooldown only blocks firing; a page that leaves during it counts.
    if (quad == null) {
      _lostSince ??= now;
      if (now.difference(_lostSince!) >= rearmAfterLost) _arm();
      return;
    }
    _lostSince = null;
    final at = _capturedAt;
    // No outline at capture time: any page that appears now is a new one.
    if (at == null || _maxMove(at, quad) > rearmMove) _arm();
  }

  void _arm() {
    _armed = true;
    _capturedAt = null;
    _lostSince = null;
    _clearHold();
  }

  static bool _usable(Quad q) {
    if (q.length != 4) return false;
    double cross(int a, int b, int c) =>
        (q[b].x - q[a].x) * (q[c].y - q[b].y) -
        (q[b].y - q[a].y) * (q[c].x - q[b].x);
    return cross(0, 1, 2) > 0 &&
        cross(1, 2, 3) > 0 &&
        cross(2, 3, 0) > 0 &&
        cross(3, 0, 1) > 0;
  }

  static double _area(Quad q) {
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = q[i], b = q[(i + 1) % 4];
      s += a.x * b.y - b.x * a.y;
    }
    return s.abs() / 2;
  }

  static double _maxMove(Quad a, Quad b) {
    var m = 0.0;
    for (var i = 0; i < 4; i++) {
      final dx = a[i].x - b[i].x, dy = a[i].y - b[i].y;
      m = math.max(m, math.sqrt(dx * dx + dy * dy));
    }
    return m;
  }
}
