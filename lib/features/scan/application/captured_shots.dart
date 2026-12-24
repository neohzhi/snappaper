import 'package:flutter/foundation.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/processing/scan_pipeline.dart';
import 'package:snappaper/core/utils/swallow.dart';

/// What processing one photo gives back.
typedef ShotResult = ({ProcessedPage page, Quad? quad, bool detected});

typedef ShotProcessor = Future<ShotResult> Function(
  String raw, {
  Quad? quad,
  required bool manual,
  required bool quadIsLive,
});

/// One captured photo and its (background) processing state.
class Shot {
  Shot(this.raw);

  final String raw;
  bool processing = true;
  bool detected = false;
  Quad? quad;
  ProcessedPage? result;

  /// The work in progress for this shot, so others can wait for it.
  Future<void>? job;

  /// The picture to show: the finished page once there is one.
  String get preview => result?.page ?? raw;
}

/// The photos taken in one camera session, in order. Lives as long as the
/// camera screen.
class CapturedShots extends ChangeNotifier {
  CapturedShots(this._processor);

  final ShotProcessor _processor;
  final List<Shot> _items = [];
  bool _disposed = false;

  List<Shot> get items => List.unmodifiable(_items);
  int get length => _items.length;
  bool get isEmpty => _items.isEmpty;

  Shot add(String raw) {
    final shot = Shot(raw);
    _items.add(shot);
    _changed();
    return shot;
  }

  /// Returns where the shot was, for [restore].
  int remove(Shot shot) {
    final index = _items.indexOf(shot);
    if (index >= 0) {
      _items.removeAt(index);
      _changed();
    }
    return index;
  }

  void restore(Shot shot, int index) {
    if (_items.contains(shot)) return;
    _items.insert(index.clamp(0, _items.length), shot);
    _changed();
  }

  /// Never throws: when processing fails the raw photo is kept, so a shot is
  /// not lost.
  Future<void> process(
    Shot shot, {
    Quad? quad,
    bool manual = false,
    bool quadIsLive = false,
  }) async {
    shot.processing = true;
    _changed();
    try {
      final r = await _processor(
        shot.raw,
        quad: quad,
        manual: manual,
        quadIsLive: quadIsLive,
      );
      shot.quad = r.quad;
      shot.detected = r.detected;
      shot.result = r.page;
    } catch (e, st) {
      swallow('CapturedShots.process', e, st);
      shot.result = ProcessedPage(original: shot.raw, page: shot.raw);
      shot.detected = false;
    } finally {
      shot.processing = false;
      _changed();
    }
  }

  /// Waits for every shot still being worked on, then returns the pages.
  Future<List<ProcessedPage>> finish() async {
    for (final shot in List.of(_items)) {
      await shot.job;
    }
    return [for (final shot in _items) ?shot.result];
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
