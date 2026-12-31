import 'package:snappaper/core/widgets/editor_components.dart';

import 'dart:io';
import 'dart:math' as math;

import 'package:snappaper/core/geometry/crop_geometry.dart';
import 'package:snappaper/core/geometry/quad.dart';
import 'package:snappaper/core/imaging/detection/outline_review.dart';
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';
import 'package:snappaper/features/crop/presentation/widgets/crop_loupe.dart';
import 'package:snappaper/features/crop/presentation/widgets/crop_painter.dart';
import 'package:flutter/gestures.dart' show DragStartBehavior;
import 'package:flutter/semantics.dart' show CustomSemanticsAction;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:snappaper/l10n/app_localizations.dart';

class _NudgeCornerIntent extends Intent {
  const _NudgeCornerIntent(this.dx, this.dy);
  final double dx;
  final double dy;
}

/// Full-screen "crop to paper" editor: 4 corner handles + 4 edge handles,
/// magnifier while dragging, auto-detect. Pops with the chosen [Quad]
/// (normalised coordinates) or null on cancel.
///
/// [imagePath] must be the UNCROPPED photo. When the page was cropped before,
/// pass the frame that was used as [initialQuad] (in that photo's frame): the
/// editor then opens on the whole original with the previous crop pre-selected
/// instead of running auto-detect, so nothing that was cut off is out of reach.
class CropScreen extends StatefulWidget {
  const CropScreen({
    super.key,
    required this.imagePath,
    this.initialQuad,
    this.isCard = false,
    this.expectedAspect,
  });

  final String imagePath;
  final Quad? initialQuad;

  /// The picture is an ID / bank card: "Auto" outlines the card, not a sheet of
  /// paper under it. [expectedAspect] is the card's width / height.
  final bool isCard;
  final double? expectedAspect;

  @override
  State<CropScreen> createState() => _CropScreenState();
}

class _CropScreenState extends State<CropScreen> {
  late final ImageProvider _provider = ResizeImage(
    FileImage(File(widget.imagePath)),
    width: 2000,
  );

  Size? _imageSize;
  bool _loadError = false;
  ImageStream? _imageStream;
  ImageStreamListener? _imageListener;
  Quad _q = PerspectiveCrop.full(); // in the DISPLAY frame (after [_turns])
  int _turns = 0; // clockwise quarter turns the picture is shown with
  bool _detecting = true;

  // Auto detect was unsure (or found nothing): a hint asks the person to check
  // the outline. It goes away with the first touch, rotation or edit.
  bool _review = false;
  bool _found = true;

  // The crop the editor opened with (null for a first crop): "Reset" returns
  // to it, and leaving without changes needs no confirmation.
  ({Quad quad, int turns})? _saved;
  bool _touched = false;

  CropHandle? _active;
  int? _focusedCorner;
  Offset _startFinger = Offset.zero;
  Offset _lastFinger = Offset.zero;
  ({double x, double y}) _startPoint = (x: 0, y: 0);

  static const double _cornerHit = 40; // touch radius (logical px)
  static const double _edgeHit = 34;
  static const double _keyStep = 0.02;
  static const double _coarseStep = 0.06;

  @override
  void initState() {
    super.initState();
    _loadImage();

    final initial = widget.initialQuad;
    if (initial != null && PerspectiveCrop.isUsable(initial)) {
      final e = CropGeometry.toEditorFrame(initial);
      _q = e.quad;
      _turns = e.turns;
      _saved = e;
      _detecting = false;
    } else {
      _autoDetect();
    }
  }

  void _loadImage() {
    final prevListener = _imageListener;
    if (prevListener != null) {
      _imageStream?.removeListener(prevListener);
      _imageListener = null;
    }
    final stream = _provider.resolve(const ImageConfiguration());
    _imageStream = stream;
    late final ImageStreamListener listener;
    listener = ImageStreamListener(
      (info, _) {
        if (mounted) {
          setState(
            () => _imageSize = Size(
              info.image.width.toDouble(),
              info.image.height.toDouble(),
            ),
          );
        }
        stream.removeListener(listener);
        _imageListener = null;
      },
      onError: (_, _) {
        if (mounted) {
          setState(() {
            _loadError = true;
            _detecting = false;
          });
        }
        stream.removeListener(listener);
        _imageListener = null;
      },
    );
    _imageListener = listener;
    stream.addListener(listener);
  }

  Future<void> _retryLoad() async {
    final prevListener = _imageListener;
    if (prevListener != null) {
      _imageStream?.removeListener(prevListener);
      _imageListener = null;
    }
    await _provider.evict();
    if (!mounted) return;
    setState(() {
      _loadError = false;
      _imageSize = null;
    });
    _loadImage();
    if (_saved == null) await _autoDetect();
  }

  void _nudgeCorner(int index, double dx, double dy) {
    final p = _q[index];
    final next = CropGeometry.moveCorner(_q, index, p.x + dx, p.y + dy);
    if (identical(next, _q)) return;
    HapticFeedback.selectionClick();
    setState(() {
      _q = next;
      _touched = true;
      _review = false;
    });
  }

  String _cornerName(AppLocalizations l10n, int index) => switch (index) {
    0 => l10n.cropCornerTopLeft,
    1 => l10n.cropCornerTopRight,
    2 => l10n.cropCornerBottomRight,
    _ => l10n.cropCornerBottomLeft,
  };

  @override
  void dispose() {
    final listener = _imageListener;
    if (listener != null) {
      _imageStream?.removeListener(listener);
      _imageListener = null;
    }
    super.dispose();
  }

  Future<void> _autoDetect() async {
    setState(() => _detecting = true);
    try {
      final r = await PerspectiveCrop.detectChecked(
        widget.imagePath,
        isCard: widget.isCard,
        expectedAspect: widget.isCard ? widget.expectedAspect : null,
      );
      if (!mounted) return;
      setState(() {
        _q = CropGeometry.toDisplayFrame(r.quad, _turns);
        _found = r.found;
        // Documents only: the threshold was measured on documents.
        _review =
            !widget.isCard &&
            OutlineReview.needsReview(found: r.found, confidence: r.confidence);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _q = PerspectiveCrop.full();
        _found = false;
        _review = !widget.isCard;
      });
    } finally {
      if (mounted) setState(() => _detecting = false);
    }
  }

  void _resetToSaved() {
    final saved = _saved;
    if (saved == null) return;
    HapticFeedback.selectionClick();
    setState(() {
      _q = saved.quad;
      _turns = saved.turns;
      _active = null;
      _touched = false;
      _review = false;
    });
  }

  void _rotate({required bool clockwise}) {
    HapticFeedback.selectionClick();
    setState(() {
      _q = clockwise ? CropGeometry.rotateCw(_q) : CropGeometry.rotateCcw(_q);
      _turns = (_turns + (clockwise ? 1 : 3)) % 4;
      _active = null;
      _touched = true;
      _review = false;
    });
  }

  Rect _imageRect(Size box) {
    final raw = _imageSize!;
    final s = _turns.isOdd ? Size(raw.height, raw.width) : raw;
    final scale = math.min(box.width / s.width, box.height / s.height);
    final w = s.width * scale, h = s.height * scale;
    return Rect.fromLTWH((box.width - w) / 2, (box.height - h) / 2, w, h);
  }

  Offset _px(({double x, double y}) p, Rect r) =>
      Offset(r.left + p.x * r.width, r.top + p.y * r.height);

  ({double x, double y}) _mid(int edge) {
    final a = _q[edge], b = _q[(edge + 1) % 4];
    return (x: (a.x + b.x) / 2, y: (a.y + b.y) / 2);
  }

  /// Corners win over edge handles when both are in reach.
  CropHandle? _hitTest(Offset local, Rect r) {
    int? bestCorner;
    var bestD = _cornerHit;
    for (var i = 0; i < 4; i++) {
      final d = (_px(_q[i], r) - local).distance;
      if (d < bestD) {
        bestD = d;
        bestCorner = i;
      }
    }
    if (bestCorner != null) return (corner: true, index: bestCorner);

    int? bestEdge;
    bestD = _edgeHit;
    for (var i = 0; i < 4; i++) {
      final d = (_px(_mid(i), r) - local).distance;
      if (d < bestD) {
        bestD = d;
        bestEdge = i;
      }
    }
    if (bestEdge != null) return (corner: false, index: bestEdge);
    return null;
  }

  void _onDown(Offset local, Rect r) {
    final hit = _hitTest(local, r);
    if (hit != null) {
      HapticFeedback.selectionClick();
      _startFinger = local;
      _lastFinger = local;
      if (hit.corner) _startPoint = _q[hit.index];
    }
    setState(() {
      _active = hit;
      if (hit != null) {
        _touched = true;
        _review = false;
      }
    });
  }

  void _onMove(Offset local, Rect r) {
    final h = _active;
    if (h == null || r.width <= 0 || r.height <= 0) return;
    if (h.corner) {
      // Absolute, relative to where the drag began, so the handle never jumps.
      final d = local - _startFinger;
      setState(
        () => _q = CropGeometry.moveCorner(
          _q,
          h.index,
          _startPoint.x + d.dx / r.width,
          _startPoint.y + d.dy / r.height,
        ),
      );
    } else {
      // Edges slide along their own normal, which works for tilted pages too.
      final d = local - _lastFinger;
      _lastFinger = local;
      setState(
        () => _q = CropGeometry.moveEdge(
          _q,
          h.index,
          d.dx / r.width,
          d.dy / r.height,
          r.width / r.height,
        ),
      );
    }
  }

  void _endDrag() => setState(() => _active = null);

  /// Quiet margins left and right of the editing area, in the app's own
  /// surface colour (so nothing looks cut off or boxed in). Touches there
  /// never reach the crop handles, so a back/home swipe from the screen edge
  /// cannot grab a corner by accident, and a handle dragged to the edge of the
  /// photo stays clear of the system gesture zone.
  Widget _withSideMargins(Widget child) {
    final gestures = MediaQuery.systemGestureInsetsOf(context);
    double width(double inset) => math.min(48.0, math.max(28.0, inset + 8));
    return Padding(
      padding: EdgeInsets.only(
        left: width(gestures.left),
        right: width(gestures.right),
      ),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final ok = PerspectiveCrop.isUsable(_q);
    return EditorScaffold(
      title: l10n.commonCrop,
      // Crop handles sit at the photo's edge, so the pills keep their own row.
      overlapStage: false,
      // Backing out after edits asks first, so a stray tap can't throw away a
      // carefully placed frame. The photo itself is never modified.
      dirty: _touched,
      discardMessage: l10n.cropDiscardMessage,
      onConfirm: !ok || _detecting || _loadError
          ? null
          : () =>
                Navigator.pop(context, CropGeometry.toSourceFrame(_q, _turns)),
      leading: [
        EditorPillGroup(
          children: [
            EditorGroupButton(
              icon: Icons.rotate_left_rounded,
              tooltip: l10n.commonRotateLeft,
              onPressed: () => _rotate(clockwise: false),
            ),
            EditorGroupButton(
              icon: Icons.rotate_right_rounded,
              tooltip: l10n.commonRotateRight,
              onPressed: () => _rotate(clockwise: true),
            ),
          ],
        ),
      ],
      trailing: [
        if (_saved != null)
          EditorActionPill(
            icon: Icons.restart_alt,
            label: l10n.commonReset,
            onTap: _resetToSaved,
          ),
      ],
      stage: _loadError
          ? Center(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.broken_image_outlined,
                      size: 48,
                      color: scheme.error,
                    ),
                    const SizedBox(height: 12),
                    Text(l10n.cropLoadError, textAlign: TextAlign.center),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: _retryLoad,
                      icon: const Icon(Icons.refresh_rounded),
                      label: Text(l10n.commonTryAgain),
                    ),
                  ],
                ),
              ),
            )
          : _imageSize == null
          ? const Center(child: CircularProgressIndicator())
          : _withSideMargins(
              Padding(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
                child: LayoutBuilder(
                  builder: (context, c) {
                    final box = Size(c.maxWidth, c.maxHeight);
                    final r = _imageRect(box);
                    final a = _active;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      // Start tracking at the touch-down point (no touch-slop lag).
                      dragStartBehavior: DragStartBehavior.down,
                      onPanDown: (d) => _onDown(d.localPosition, r),
                      onPanUpdate: (d) => _onMove(d.localPosition, r),
                      onPanEnd: (_) => _endDrag(),
                      onPanCancel: _endDrag,
                      child: Stack(
                        children: [
                          Positioned.fromRect(
                            rect: r,
                            child: RotatedBox(
                              quarterTurns: _turns,
                              child: Image(image: _provider, fit: BoxFit.fill),
                            ),
                          ),
                          Positioned.fill(
                            child: CustomPaint(
                              painter: CropPainter(
                                corners: [for (final p in _q) _px(p, r)],
                                mids: [
                                  for (var i = 0; i < 4; i++) _px(_mid(i), r),
                                ],
                                rect: r,
                                color: scheme.primary,
                                active: a,
                              ),
                            ),
                          ),
                          if (!_detecting)
                            for (var i = 0; i < 4; i++)
                              Builder(
                                builder: (context) {
                                  final pt = _px(_q[i], r);
                                  final cornerName = _cornerName(l10n, i);
                                  final focused = _focusedCorner == i;
                                  return Positioned(
                                    left: pt.dx - 24,
                                    top: pt.dy - 24,
                                    width: 48,
                                    height: 48,
                                    child: Semantics(
                                      label: l10n.cropCornerSemantics(
                                        cornerName,
                                        (_q[i].x * 100).round(),
                                        (_q[i].y * 100).round(),
                                      ),
                                      customSemanticsActions: {
                                        CustomSemanticsAction(
                                          label: l10n.cropMoveLeft,
                                        ): () =>
                                            _nudgeCorner(i, -_keyStep, 0),
                                        CustomSemanticsAction(
                                          label: l10n.cropMoveRight,
                                        ): () =>
                                            _nudgeCorner(i, _keyStep, 0),
                                        CustomSemanticsAction(
                                          label: l10n.cropMoveUp,
                                        ): () =>
                                            _nudgeCorner(i, 0, -_keyStep),
                                        CustomSemanticsAction(
                                          label: l10n.cropMoveDown,
                                        ): () =>
                                            _nudgeCorner(i, 0, _keyStep),
                                      },
                                      child: FocusableActionDetector(
                                        shortcuts: const {
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowLeft,
                                          ): _NudgeCornerIntent(
                                            -_keyStep,
                                            0,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowRight,
                                          ): _NudgeCornerIntent(
                                            _keyStep,
                                            0,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowUp,
                                          ): _NudgeCornerIntent(
                                            0,
                                            -_keyStep,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowDown,
                                          ): _NudgeCornerIntent(
                                            0,
                                            _keyStep,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowLeft,
                                            shift: true,
                                          ): _NudgeCornerIntent(
                                            -_coarseStep,
                                            0,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowRight,
                                            shift: true,
                                          ): _NudgeCornerIntent(
                                            _coarseStep,
                                            0,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowUp,
                                            shift: true,
                                          ): _NudgeCornerIntent(
                                            0,
                                            -_coarseStep,
                                          ),
                                          SingleActivator(
                                            LogicalKeyboardKey.arrowDown,
                                            shift: true,
                                          ): _NudgeCornerIntent(
                                            0,
                                            _coarseStep,
                                          ),
                                        },
                                        actions: {
                                          _NudgeCornerIntent:
                                              CallbackAction<
                                                _NudgeCornerIntent
                                              >(
                                                onInvoke: (intent) {
                                                  _nudgeCorner(
                                                    i,
                                                    intent.dx,
                                                    intent.dy,
                                                  );
                                                  return null;
                                                },
                                              ),
                                        },
                                        onShowFocusHighlight: (v) {
                                          if (v && _focusedCorner != i) {
                                            setState(() => _focusedCorner = i);
                                          } else if (!v &&
                                              _focusedCorner == i) {
                                            setState(
                                              () => _focusedCorner = null,
                                            );
                                          }
                                        },
                                        child: Center(
                                          child: AnimatedContainer(
                                            duration:
                                                MediaQuery.disableAnimationsOf(
                                                  context,
                                                )
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 120,
                                                  ),
                                            width: 40,
                                            height: 40,
                                            decoration: focused
                                                ? BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    border: Border.all(
                                                      color: Colors.white,
                                                      width: 2,
                                                    ),
                                                    boxShadow: [
                                                      BoxShadow(
                                                        color: scheme.primary,
                                                        spreadRadius: 2.5,
                                                      ),
                                                    ],
                                                  )
                                                : null,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                },
                              ),
                          if (_review && !_detecting)
                            Positioned(
                              left: 8,
                              right: 8,
                              top: 8,
                              // Never in the way of the handles: it ignores touches.
                              child: IgnorePointer(
                                child: _ReviewHint(found: _found),
                              ),
                            ),
                          if (_detecting)
                            const Positioned.fill(
                              child: Center(child: CircularProgressIndicator()),
                            ),
                          if (a != null)
                            CropLoupe(
                              provider: _provider,
                              point: a.corner ? _q[a.index] : _mid(a.index),
                              imageRect: r,
                              box: box,
                              turns: _turns,
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
      sheet: [
        EditorToolRow(
          children: [
            EditorToolAction(
              icon: Icons.auto_awesome,
              label: l10n.cropAutoDetect,
              onTap: _detecting
                  ? null
                  : () async {
                      await _autoDetect();
                      if (mounted) setState(() => _touched = true);
                    },
            ),
            EditorToolAction(
              icon: Icons.crop_free,
              label: l10n.cropFullImage,
              onTap: () => setState(() {
                _q = PerspectiveCrop.full();
                _touched = true;
                _review = false;
              }),
            ),
          ],
        ),
      ],
    );
  }
}

/// "Check the outline" hint over the top of the photo (see [OutlineReview]).
class _ReviewHint extends StatelessWidget {
  const _ReviewHint({required this.found});

  final bool found;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: scheme.inverseSurface.withValues(alpha: 0.92),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                size: 18,
                color: scheme.onInverseSurface,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  OutlineReview.localizedMessage(
                    AppLocalizations.of(context),
                    found: found,
                  ),
                  style: TextStyle(
                    fontSize: 13,
                    color: scheme.onInverseSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
