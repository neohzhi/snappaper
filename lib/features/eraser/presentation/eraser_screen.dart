import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/editor_components.dart';

import 'dart:async';
import 'dart:io';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/core/imaging/processing/finger_remover.dart';
import 'package:snappaper/core/imaging/processing/image_eraser.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/core/widgets/edit_review_screen.dart';
import 'package:path_provider/path_provider.dart';

/// Eraser and finger removal.
///
/// Layout (identical to the other edit screens):
///
///   page on a dark stage (draw to erase, pinch to zoom)
///   [undo redo]                     [Move]  [Compare]
///   Brush size                                  28 px
///   ───●──────────
///   [Match paper] [Remove fingers] [Clear all]
///   ✕            Eraser             ✓
///
/// Pops with the path of the edited image, or null when nothing changed.
class EraserScreen extends StatefulWidget {
  const EraserScreen({
    super.key,
    required this.imagePath,
    this.startInkOnly = false,
  });

  final String imagePath;

  /// Open with "Pen only" on: the brush marks where to look and only pen
  /// strokes under it are removed (see [EraseStroke.inkOnly]).
  final bool startInkOnly;

  @override
  State<EraserScreen> createState() => _EraserScreenState();
}

/// The picture and brush marks as they were just before "Remove pen" or
/// "Remove fingers" changed the picture, so Undo can step back over them.
class _Checkpoint {
  const _Checkpoint(this.path, this.strokes);
  final String path;
  final List<EraseStroke> strokes;
}

class _EraserScreenState extends State<EraserScreen> {
  late String _currentImagePath = widget.imagePath;
  late ImageProvider _provider = _providerFor(widget.imagePath);
  late final ImageProvider _original = _providerFor(widget.imagePath);

  /// Pixel size of the page. Strokes are stored relative to it, so the drawing
  /// surface must have exactly the page's aspect ratio.
  Size? _imageSize;

  final List<EraseStroke> _strokes = [];
  final List<EraseStroke> _redoStack = [];
  final List<_Checkpoint> _checkpoints = [];

  double _brushDiameter = 28.0; // Logical screen pixels, whatever the zoom
  bool _smartPaperMatch = true; // Match the paper colour, or pure white
  late bool _inkOnly =
      widget.startInkOnly; // Brush marks the area, pen only goes
  bool _panZoomMode = false; // Drag moves the page instead of erasing
  bool _showBefore = false; // Holding "Compare"
  bool _busy = false;
  String? _busyLabel;
  Offset? _cursor; // Brush ring while a finger is down (surface coordinates)

  final TransformationController _transformController =
      TransformationController();

  // Draw with raw pointer events: a pan recognizer wins on one finger and the page pinch never starts.
  final Set<int> _pointers = <int>{};
  int? _drawingPointer;
  bool _drawBlocked = false; // a 2nd finger came down: this touch is a pinch
  List<EraseStroke> _redoBeforeStroke = const [];

  bool get _canUndo => _strokes.isNotEmpty || _checkpoints.isNotEmpty;
  bool get _canRedo => _redoStack.isNotEmpty;
  bool get _dirty =>
      _strokes.isNotEmpty || _currentImagePath != widget.imagePath;

  static ImageProvider _providerFor(String path) =>
      ResizeImage(FileImage(File(path)), width: 1200);

  @override
  void initState() {
    super.initState();
    _resolveSize();
  }

  @override
  void dispose() {
    _transformController.dispose();
    super.dispose();
  }

  void _resolveSize() {
    final path = _currentImagePath;
    final stream = _provider.resolve(ImageConfiguration.empty);
    late ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        stream.removeListener(listener);
        if (!mounted || path != _currentImagePath) return;
        setState(
          () => _imageSize = Size(
            info.image.width.toDouble(),
            info.image.height.toDouble(),
          ),
        );
      },
      onError: (_, _) {
        stream.removeListener(listener);
        if (mounted && _imageSize == null) {
          setState(() => _imageSize = const Size(3, 4));
        }
      },
    );
    stream.addListener(listener);
  }

  void _undo() {
    if (!_canUndo) return;
    HapticFeedback.selectionClick();
    if (_strokes.isNotEmpty) {
      setState(() => _redoStack.add(_strokes.removeLast()));
      return;
    }
    // No brush marks left to take back: step back over a Remove pen or Remove
    // fingers that was already applied to the picture, marks included.
    final back = _checkpoints.removeLast();
    setState(() {
      _currentImagePath = back.path;
      _provider = _providerFor(back.path);
      _strokes
        ..clear()
        ..addAll(back.strokes);
      _redoStack.clear();
    });
  }

  void _redo() {
    if (!_canRedo) return;
    HapticFeedback.selectionClick();
    setState(() => _strokes.add(_redoStack.removeLast()));
  }

  Future<void> _clearAll() async {
    if (_strokes.isEmpty) return;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Clear all erasing?'),
        content: const Text(
          'Everything you have erased so far will be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Clear all'),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      unawaited(HapticFeedback.mediumImpact());
      setState(() {
        _strokes.clear();
        _redoStack.clear();
      });
    }
  }

  /// One tap: find and remove fingers along the page borders. Anything already
  /// erased is applied first so it is not lost.
  Future<void> _autoRemoveFingers() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _busyLabel = 'Looking for fingers…';
    });
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/finger_clean_$stamp.jpg';

      var source = _currentImagePath;
      if (_strokes.isNotEmpty) {
        final baked = '${tmp.path}/erased_pre_$stamp.jpg';
        await ImageEraser.eraseFile(source, baked, _strokes);
        source = baked;
      }

      final res = await FingerRemover.processFile(source, dest);
      if (!mounted) return;
      if (res.detected) {
        unawaited(HapticFeedback.mediumImpact());
        _checkpoints.add(_Checkpoint(_currentImagePath, List.of(_strokes)));
        setState(() {
          _currentImagePath = dest;
          _provider = _providerFor(dest);
          _strokes.clear();
          _redoStack.clear();
        });
        _resolveSize();
        AppSnack.show(context, 'Removed ${res.fingerCount} finger(s)');
      } else {
        AppSnack.show(context, 'No fingers found along the page borders');
      }
    } catch (e) {
      if (mounted) {
        AppSnack.show(context, 'Could not remove fingers: ${friendlyError(e)}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  /// Pen only: removes the pen under the brushed areas now, so the result is
  /// on screen at once (like the finger removal). Plain erasing done so far is
  /// applied in the same pass.
  Future<void> _applyInk() async {
    if (_busy || !_strokes.any((s) => s.inkOnly)) return;
    setState(() {
      _busy = true;
      _busyLabel = 'Removing pen…';
    });
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/pen_clean_$stamp.jpg';
      final share = await ImageEraser.eraseFile(
        _currentImagePath,
        dest,
        _strokes,
      );
      if (!mounted) return;
      if (share <= 0) {
        AppSnack.show(
          context,
          'No pen found under the brush. Brush right over the writing.',
        );
        return;
      }
      unawaited(HapticFeedback.mediumImpact());
      _checkpoints.add(_Checkpoint(_currentImagePath, List.of(_strokes)));
      setState(() {
        _currentImagePath = dest;
        _provider = _providerFor(dest);
        _strokes.clear();
        _redoStack.clear();
      });
      _resolveSize();
    } catch (e) {
      if (mounted) {
        AppSnack.show(context, 'Could not remove pen: ${friendlyError(e)}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  Future<void> _save() async {
    if (!_dirty) {
      Navigator.pop(context, null);
      return;
    }
    setState(() {
      _busy = true;
      _busyLabel = 'Applying…';
    });
    try {
      final tmp = await getTemporaryDirectory();
      final stamp = DateTime.now().microsecondsSinceEpoch;
      final dest = '${tmp.path}/erased_$stamp.jpg';

      await ImageEraser.eraseFile(_currentImagePath, dest, _strokes);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _busyLabel = null;
      });
      // The real result, not the brush overlay, before it touches the page.
      final apply = await showEditReview(
        context,
        title: 'Review',
        beforePath: widget.imagePath,
        afterPath: dest,
      );
      if (!mounted) return;
      if (apply) Navigator.pop(context, dest);
    } catch (e) {
      if (mounted) {
        AppSnack.show(context, 'Could not save: ${friendlyError(e)}');
      }
    } finally {
      if (mounted) {
        setState(() {
          _busy = false;
          _busyLabel = null;
        });
      }
    }
  }

  double get _zoom => _transformController.value.getMaxScaleOnAxis();

  /// A stroke this short is a finger that was about to pinch, not a mark.
  static const int _accidentalStrokePoints = 8;

  void _onPointerDown(PointerDownEvent e, Size canvas) {
    _pointers.add(e.pointer);
    if (_pointers.length >= 2) {
      _drawBlocked = true;
      _endStroke(secondFinger: true);
      return;
    }
    if (_drawBlocked || _panZoomMode || _busy) return;
    if (canvas.width <= 0 || canvas.height <= 0) return;
    final pos = e.localPosition;
    // Keep the brush the same size on screen when the page is zoomed in.
    final normWidth = (_brushDiameter / (canvas.width * _zoom)).clamp(
      0.002,
      0.25,
    );
    _redoBeforeStroke = List<EraseStroke>.of(_redoStack);
    _drawingPointer = e.pointer;
    setState(() {
      _redoStack.clear();
      _cursor = pos;
      _strokes.add(
        EraseStroke(
          points: [_norm(pos, canvas)],
          strokeWidth: normWidth,
          smartPaperMatch: _smartPaperMatch,
          inkOnly: _inkOnly,
        ),
      );
    });
  }

  void _onPointerMove(PointerMoveEvent e, Size canvas) {
    if (e.pointer != _drawingPointer) return;
    if (_strokes.isEmpty || canvas.width <= 0 || canvas.height <= 0) return;
    final pos = e.localPosition;
    setState(() {
      _cursor = pos;
      _strokes.last.points.add(_norm(pos, canvas));
    });
  }

  void _onPointerEnd(PointerEvent e) {
    _pointers.remove(e.pointer);
    if (e.pointer == _drawingPointer) {
      _endStroke();
      HapticFeedback.lightImpact();
    }
    if (_pointers.isEmpty) _drawBlocked = false;
  }

  /// Ends the current stroke. If a second finger landed (a pinch) and it is still tiny,
  /// drop it and restore Redo.
  void _endStroke({bool secondFinger = false}) {
    if (_drawingPointer == null) return;
    _drawingPointer = null;
    final discard =
        secondFinger &&
        _strokes.isNotEmpty &&
        _strokes.last.points.length <= _accidentalStrokePoints;
    setState(() {
      _cursor = null;
      if (discard) {
        _strokes.removeLast();
        _redoStack
          ..clear()
          ..addAll(_redoBeforeStroke);
      }
    });
  }

  ({double x, double y}) _norm(Offset p, Size canvas) => (
    x: (p.dx / canvas.width).clamp(0.0, 1.0),
    y: (p.dy / canvas.height).clamp(0.0, 1.0),
  );

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return EditorScaffold(
      title: 'Eraser',
      dirty: _dirty,
      busy: _busy,
      busyLabel: _busyLabel,
      onConfirm: _dirty && !_busy ? _save : null,
      stage: _buildStage(),
      leading: [
        EditorPillGroup(
          children: [
            EditorGroupButton(
              tooltip: 'Undo',
              icon: Icons.undo_rounded,
              onPressed: _canUndo && !_busy ? _undo : null,
            ),
            EditorGroupButton(
              tooltip: 'Redo',
              icon: Icons.redo_rounded,
              onPressed: _canRedo && !_busy ? _redo : null,
            ),
          ],
        ),
      ],
      trailing: [
        EditorTogglePill(
          tooltip: _panZoomMode
              ? 'Move and zoom is on. Tap to draw again'
              : 'Move and zoom the page',
          active: _panZoomMode,
          icon: _panZoomMode
              ? Icons.brush_rounded
              : Icons.pan_tool_alt_outlined,
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _panZoomMode = !_panZoomMode);
          },
        ),
        EditorCompareButton(
          active: _showBefore,
          onChanged: (v) => setState(() => _showBefore = v),
        ),
      ],
      sheet: [
        EditorSliderHeader(
          label: 'Brush size',
          value: '${_brushDiameter.round()} px',
          leading: Container(
            width: 24,
            height: 24,
            alignment: Alignment.center,
            child: Container(
              width: (_brushDiameter / 64 * 24).clamp(5.0, 24.0),
              height: (_brushDiameter / 64 * 24).clamp(5.0, 24.0),
              decoration: BoxDecoration(
                color: _inkOnly
                    ? const Color(0x99FFA000)
                    : (_smartPaperMatch
                          ? const Color(0xFFF7F7F7)
                          : Colors.white),
                shape: BoxShape.circle,
                border: Border.all(color: scheme.outline),
              ),
            ),
          ),
        ),
        Slider(
          value: _brushDiameter,
          min: 10,
          max: 64,
          semanticFormatterCallback: (v) => 'Brush size ${v.round()} pixels',
          onChanged: (v) => setState(() => _brushDiameter = v),
        ),
        if (_inkOnly)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 2),
            child: Text(
              'Paint over the writing, then tap Remove pen. Table lines and print outside the brush stay.',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
          ),
        EditorToolRow(
          children: [
            EditorToolAction(
              icon: Icons.edit_off_outlined,
              label: 'Pen only',
              selected: _inkOnly,
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() => _inkOnly = !_inkOnly);
              },
            ),
            if (_inkOnly)
              EditorToolAction(
                icon: Icons.auto_fix_high_rounded,
                label: 'Remove pen',
                onTap: !_busy && _strokes.any((s) => s.inkOnly)
                    ? _applyInk
                    : null,
              )
            else
              EditorToolAction(
                icon: _smartPaperMatch
                    ? Icons.palette_outlined
                    : Icons.format_color_reset_outlined,
                label: _smartPaperMatch ? 'Match paper' : 'Pure white',
                selected: _smartPaperMatch,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _smartPaperMatch = !_smartPaperMatch);
                },
              ),
            EditorToolAction(
              icon: Icons.back_hand_outlined,
              label: 'Remove fingers',
              onTap: _busy ? null : _autoRemoveFingers,
            ),
            EditorToolAction(
              icon: Icons.delete_sweep_outlined,
              label: 'Clear all',
              onTap: _strokes.isNotEmpty && !_busy ? _clearAll : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildStage() {
    final size = _imageSize;
    if (size == null) {
      return const Center(child: CircularProgressIndicator());
    }
    return Stack(
      children: [
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: LayoutBuilder(
              builder: (context, box) {
                // The page rests above the floating pill row; when zoomed it
                // can still be moved up so its bottom part is reachable.
                const bar = EditorScaffold.pillRowHeight;
                final availH = math.max(0.0, box.maxHeight - bar);
                if (availH <= 0 || box.maxWidth <= 0) {
                  return const SizedBox.shrink();
                }
                final k = math.min(
                  box.maxWidth / size.width,
                  availH / size.height,
                );
                final canvas = Size(size.width * k, size.height * k);
                return InteractiveViewer(
                  transformationController: _transformController,
                  panEnabled: _panZoomMode,
                  minScale: 1,
                  maxScale: 5,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: bar),
                    child: Center(child: _buildCanvas(canvas)),
                  ),
                );
              },
            ),
          ),
        ),
        if (_panZoomMode)
          const EditorStageHint(
            key: ValueKey('eraser-hint-move'),
            text: 'Drag to move · pinch to zoom',
          )
        else if (_strokes.isEmpty && _cursor == null)
          const EditorStageHint(
            key: ValueKey('eraser-hint-draw'),
            text: 'Draw over what you want to erase',
          ),
      ],
    );
  }

  Widget _buildCanvas(Size canvas) {
    return SizedBox(
      width: canvas.width,
      height: canvas.height,
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => _onPointerDown(e, canvas),
        onPointerMove: (e) => _onPointerMove(e, canvas),
        onPointerUp: _onPointerEnd,
        onPointerCancel: _onPointerEnd,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image(
              image: _showBefore ? _original : _provider,
              fit: BoxFit.fill,
              gaplessPlayback: true,
            ),
            if (!_showBefore)
              CustomPaint(
                painter: _EraserPainter(
                  strokes: _strokes,
                  canvasSize: canvas,
                  cursor: _cursor,
                  cursorRadius: _brushDiameter / 2 / _zoom,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _EraserPainter extends CustomPainter {
  _EraserPainter({
    required this.strokes,
    required this.canvasSize,
    this.cursor,
    this.cursorRadius = 0,
  });

  final List<EraseStroke> strokes;
  final Size canvasSize;
  final Offset? cursor;
  final double cursorRadius;

  @override
  void paint(Canvas canvas, Size size) {
    if (canvasSize.width <= 0 || canvasSize.height <= 0) return;

    for (final s in strokes) {
      if (s.points.isEmpty) continue;

      final strokePx = s.strokeWidth * canvasSize.width;
      final color = s.inkOnly
          ? const Color(0x66FFA000)
          : (s.smartPaperMatch ? const Color(0xFFF7F7F7) : Colors.white);
      final paint = Paint()
        ..color = color
        ..strokeWidth = strokePx
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..style = PaintingStyle.stroke;

      Offset at(int i) => Offset(
        s.points[i].x * canvasSize.width,
        s.points[i].y * canvasSize.height,
      );

      if (s.points.length == 1) {
        canvas.drawCircle(at(0), strokePx / 2, Paint()..color = color);
        continue;
      }

      final path = Path()..moveTo(at(0).dx, at(0).dy);
      for (var k = 1; k < s.points.length; k++) {
        path.lineTo(at(k).dx, at(k).dy);
      }
      canvas.drawPath(path, paint);
    }

    // Ring showing the brush while drawing.
    final c = cursor;
    if (c != null) {
      final r = cursorRadius;
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.12 + 0.5
          ..color = Colors.black.withValues(alpha: 0.45),
      );
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * 0.06 + 0.25
          ..color = Colors.white.withValues(alpha: 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(_EraserPainter old) => true;
}
