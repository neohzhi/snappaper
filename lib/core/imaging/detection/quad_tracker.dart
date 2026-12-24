import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/quad_iou.dart';

/// Turns a noisy stream of per-frame detections into one calm outline.
///
/// Detection runs on every few preview frames and will occasionally return
/// nothing, a neighbouring object, or a quad that is a little off. Drawing those
/// raw results makes the outline flicker and jump. The tracker sits between the
/// detector and the screen and does four things:
///
///  * **Acquire** - a new outline appears only after [acquireFrames] frames
///    agree, so a single false positive never flashes on screen.
///  * **Gate** - once locked, a frame whose corners jump more than [jumpGate]
///    from the current outline, or whose overlap (IoU) with it is below
///    [iouGate], is held back as a *candidate*. It is adopted only
///    if [switchFrames] consecutive frames agree on it (the user really
///    re-aimed); otherwise it is ignored as an outlier.
///  * **Smooth** - small differences are damped (with a per-corner dead-band
///    against hand tremor); larger ones follow faster so the outline never lags.
///  * **Hold** - when detection fails the last good outline stays for
///    [holdFor] while its [stable] score decays, so the user sees the colour
///    change from "locked" to "searching" instead of an outline popping out.
///  * **Trust** - each frame may carry a confidence (0..1, from
///    QuadEvidence). The tracker keeps a smoothed [confidence] and an [unsure]
///    flag with hysteresis, and a frame the detector itself doubts needs
///    [lowConfidenceExtraFrames] more agreeing frames before it can take over
///    a locked outline, so a shaky outlier cannot steal a good lock.
///
/// Pure Dart with an injected clock: no Flutter, easy to unit test.
/// Coordinates are whatever the caller uses consistently (normalised 0..1).
class QuadTracker {
  QuadTracker({
    this.holdFor = const Duration(milliseconds: 600),
    this.acquireFrames = 2,
    this.switchFrames = 3,
    this.jumpGate = 0.10,
    this.agree = 0.05,
    this.deadBand = 0.0025,
    this.unsureBelow = 0.45,
    this.unsureRecoverAt = 0.55,
    this.lowConfidenceExtraFrames = 2,
    this.iouGate = 0.60,
  });

  /// How long the last good outline survives without a detection.
  final Duration holdFor;

  /// Agreeing frames needed before a first outline is shown.
  final int acquireFrames;

  /// Agreeing frames needed to accept a big move (re-aim) once locked.
  final int switchFrames;

  /// Largest corner move (in coordinate units) taken as ordinary motion.
  final double jumpGate;

  /// Two frames whose corners differ by less than this "agree".
  final double agree;

  /// Per-corner moves below this are ignored (tremor).
  final double deadBand;

  /// The smoothed confidence below which the outline is called [unsure]...
  final double unsureBelow;

  /// ...and the level it must climb back to before it is trusted again.
  final double unsureRecoverAt;

  /// Extra agreeing frames a low-confidence frame (below [unsureBelow]) needs
  /// to replace a locked outline after a big jump.
  final int lowConfidenceExtraFrames;

  /// Smallest overlap (IoU) between a new detection and the current outline for
  /// the move to count as ordinary motion, on top of [jumpGate] (corner distance)
  /// and the area ratio. IoU is scale-aware: for a small page or a card a corner
  /// move inside [jumpGate] can already be a different object; a same-border move
  /// keeps the overlap high. Set to 0 to disable.
  final double iouGate;

  Quad? _quad;
  Quad? _candidate;
  int _candidateCount = 0;
  Quad? _acquiring;
  int _acquireCount = 0;
  DateTime _lastSeen = DateTime.fromMillisecondsSinceEpoch(0);
  int _stable = 0;
  bool _holding = false;
  double _confidence = 1.0;
  double _acquiringConfidence = 1.0;
  bool _unsure = false;

  /// The outline to draw (smoothed, held), or null when nothing is locked.
  Quad? get quad => _quad;

  /// 0..10: how long the outline has been steady and sharp. Drives the colour
  /// and "ready to capture" state; decays while the outline is only held.
  int get stable => _stable;

  /// True while the outline is a held copy of an older detection.
  bool get holding => _holding;

  /// 0..1: smoothed confidence of the detections behind the outline (1 when
  /// callers never pass one).
  double get confidence => _confidence;

  /// True while the outline should be shown as doubtful: the smoothed
  /// [confidence] fell below [unsureBelow] and has not yet recovered to
  /// [unsureRecoverAt]. Not touched while the outline is only held.
  bool get unsure => _unsure;

  void reset() {
    _quad = null;
    _candidate = null;
    _candidateCount = 0;
    _acquiring = null;
    _acquireCount = 0;
    _stable = 0;
    _holding = false;
    _confidence = 1.0;
    _acquiringConfidence = 1.0;
    _unsure = false;
  }

  /// Feed one frame's result ([detected] null = nothing found). [sharpness] is
  /// the frame's focus measure; blurry frames do not raise [stable].
  ///
  /// [confidence] (0..1) is how far the detector trusts this frame's outline;
  /// leave it at 1 when unknown.
  void update(
    Quad? detected,
    DateTime now, {
    double sharpness = 255,
    double confidence = 1.0,
  }) {
    if (detected == null || !_valid(detected)) {
      _miss(now);
      return;
    }
    final cur = _quad;
    if (cur == null) {
      _acquire(detected, now, confidence);
      return;
    }

    final next = _align(cur, detected);
    final move = _maxMove(cur, next);
    if (move <= jumpGate && _areaRatioOk(cur, next) && _sameBorder(cur, next)) {
      _candidate = null;
      _candidateCount = 0;
      _accept(cur, next, move, sharpness, now);
      _trust(confidence);
      return;
    }

    // Far from the current outline: an outlier, or the user moving the phone.
    final c = _candidate;
    if (c != null) {
      final aligned = _align(c, next);
      if (_maxMove(c, aligned) <= agree) {
        _candidate = aligned;
        _candidateCount++;
      } else {
        _candidate = next;
        _candidateCount = 1;
      }
    } else {
      _candidate = next;
      _candidateCount = 1;
    }

    final needed = confidence < unsureBelow
        ? switchFrames + lowConfidenceExtraFrames
        : switchFrames;
    if (_candidateCount >= needed) {
      _quad = _candidate;
      _candidate = null;
      _candidateCount = 0;
      _stable = 0;
      _holding = false;
      _lastSeen = now;
      _confidence = confidence;
      _unsure = confidence < unsureBelow;
    } else {
      // Not adopted: counts as a frame without a (trusted) detection.
      _miss(now);
    }
  }

  void _acquire(Quad d, DateTime now, double confidence) {
    final a = _acquiring;
    if (a != null) {
      final aligned = _align(a, d);
      if (_maxMove(a, aligned) <= agree * 1.2) {
        _acquiring = [
          for (var i = 0; i < 4; i++)
            (x: (a[i].x + aligned[i].x) / 2, y: (a[i].y + aligned[i].y) / 2),
        ];
        _acquireCount++;
        _acquiringConfidence = (_acquiringConfidence + confidence) / 2;
      } else {
        _acquiring = d;
        _acquireCount = 1;
        _acquiringConfidence = confidence;
      }
    } else {
      _acquiring = d;
      _acquireCount = 1;
      _acquiringConfidence = confidence;
    }
    if (_acquireCount >= acquireFrames) {
      _quad = _acquiring;
      _acquiring = null;
      _acquireCount = 0;
      _stable = 0;
      _holding = false;
      _lastSeen = now;
      _confidence = _acquiringConfidence;
      _unsure = _confidence < unsureBelow;
    }
  }

  /// Smooths [confidence] into the running value and updates [unsure] with
  /// hysteresis.
  void _trust(double confidence) {
    _confidence = 0.6 * _confidence + 0.4 * confidence;
    if (_unsure) {
      if (_confidence >= unsureRecoverAt) _unsure = false;
    } else if (_confidence < unsureBelow) {
      _unsure = true;
    }
  }

  void _accept(
    Quad cur,
    Quad next,
    double move,
    double sharpness,
    DateTime now,
  ) {
    // Small moves are damped hard, big ones follow quickly.
    final alpha = move < 0.01 ? 0.25 : (move < 0.04 ? 0.5 : 0.75);
    _quad = [for (var i = 0; i < 4; i++) _corner(cur[i], next[i], alpha)];
    _lastSeen = now;
    _holding = false;

    final sharp = sharpness >= 15.0;
    if (move < 0.02 && sharp) {
      _stable = math.min(_stable + 1, 10);
    } else if (move > 0.05) {
      _stable = math.max(0, _stable - 1);
    }
  }

  ({double x, double y}) _corner(
    ({double x, double y}) a,
    ({double x, double y}) b,
    double alpha,
  ) {
    final dx = b.x - a.x, dy = b.y - a.y;
    if (math.sqrt(dx * dx + dy * dy) < deadBand) return a;
    return (x: a.x + dx * alpha, y: a.y + dy * alpha);
  }

  void _miss(DateTime now) {
    if (_quad == null) {
      _acquiring = null;
      _acquireCount = 0;
      return;
    }
    if (now.difference(_lastSeen) > holdFor) {
      reset();
      return;
    }
    _holding = true;
    // The outline is only remembered now: stop calling it "locked".
    _stable = math.max(0, _stable - 1);
  }

  static bool _valid(Quad q) {
    if (q.length != 4) return false;
    for (final p in q) {
      if (!p.x.isFinite || !p.y.isFinite) return false;
    }
    return true;
  }

  static double _maxMove(Quad a, Quad b) {
    var m = 0.0;
    for (var i = 0; i < 4; i++) {
      final dx = a[i].x - b[i].x, dy = a[i].y - b[i].y;
      final d = math.sqrt(dx * dx + dy * dy);
      if (d > m) m = d;
    }
    return m;
  }

  static double _area(Quad q) {
    var s = 0.0;
    for (var i = 0; i < 4; i++) {
      final a = q[i], b = q[(i + 1) % 4];
      s += a.x * b.y - b.x * a.y;
    }
    return s.abs() / 2;
  }

  bool _sameBorder(Quad a, Quad b) =>
      iouGate <= 0 || QuadIou.iou(a, b) >= iouGate;

  static bool _areaRatioOk(Quad a, Quad b) {
    final aa = _area(a), ab = _area(b);
    if (aa < 1e-6 || ab < 1e-6) return false;
    final r = ab / aa;
    return r > 0.6 && r < 1.67;
  }

  /// Re-orders [next] so corner i is the one closest to corner i of [prev].
  static Quad _align(Quad prev, Quad next) {
    var best = 0;
    var bestD = double.infinity;
    for (var shift = 0; shift < 4; shift++) {
      var d = 0.0;
      for (var i = 0; i < 4; i++) {
        final a = prev[i], b = next[(i + shift) % 4];
        d += (a.x - b.x) * (a.x - b.x) + (a.y - b.y) * (a.y - b.y);
      }
      if (d < bestD) {
        bestD = d;
        best = shift;
      }
    }
    return [for (var i = 0; i < 4; i++) next[(i + best) % 4]];
  }
}
