import 'package:snappaper/core/utils/friendly_error.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/app_snack.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:snappaper/features/signature/data/signature_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// One pen stroke: smoothed points plus a width per point (thinner when the
/// pen moves fast, like a real pen).
class _Stroke {
  final List<Offset> points = [];
  final List<double> widths = [];
}

/// Screen for drawing a signature once. Saves it through [SignatureStore] and
/// pops with the [SavedSignature].
class SignaturePadScreen extends ConsumerStatefulWidget {
  const SignaturePadScreen({super.key});

  @override
  ConsumerState<SignaturePadScreen> createState() => _SignaturePadScreenState();
}

class _SignaturePadScreenState extends ConsumerState<SignaturePadScreen> {
  static const _inks = <(String, Color)>[
    ('Black', Color(0xFF111111)),
    ('Blue', Color(0xFF1B3FA0)),
    ('Red', Color(0xFFB3261E)),
  ];
  static const double _maxWidth = 3.4, _minWidth = 1.3;

  late final SignatureStore _store = ref.read(signatureStoreProvider);
  final List<_Stroke> _strokes = [];
  Color _ink = _inks.first.$2;
  int _revision = 0;
  int? _pointer;
  Duration? _lastTime;
  bool _saving = false;

  bool get _hasInk => _strokes.isNotEmpty;

  void _down(PointerDownEvent e) {
    if (_pointer != null) return; // one finger at a time
    _pointer = e.pointer;
    _lastTime = e.timeStamp;
    final s = _Stroke()
      ..points.add(e.localPosition)
      ..widths.add(2.4);
    setState(() {
      _strokes.add(s);
      _revision++;
    });
  }

  void _move(PointerMoveEvent e) {
    if (e.pointer != _pointer || _strokes.isEmpty) return;
    final s = _strokes.last;
    final last = s.points.last;
    final dist = (e.localPosition - last).distance;
    if (dist < 1.2) return; // ignore sensor jitter
    final dt = math.max(
      1,
      (e.timeStamp - (_lastTime ?? e.timeStamp)).inMilliseconds,
    );
    _lastTime = e.timeStamp;
    final speed = dist / dt; // logical px per ms
    final target = ui.lerpDouble(
      _maxWidth,
      _minWidth,
      (speed / 2.2).clamp(0.0, 1.0),
    )!;
    final w = s.widths.last * 0.75 + target * 0.25;
    setState(() {
      s.points.add(e.localPosition);
      s.widths.add(w);
      _revision++;
    });
  }

  void _up(PointerEvent e) {
    if (e.pointer == _pointer) _pointer = null;
  }

  void _undo() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.removeLast();
      _revision++;
    });
  }

  void _clear() {
    if (_strokes.isEmpty) return;
    setState(() {
      _strokes.clear();
      _revision++;
    });
  }

  Future<void> _save() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final png = await _renderPng();
      if (png == null) {
        if (!mounted) return;
        setState(() => _saving = false);
        AppSnack.show(context, AppLocalizations.of(context).sigDrawFirstSnack);
        return;
      }
      final saved = await _store.save(png);
      if (mounted) Navigator.pop(context, saved);
    } catch (e) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      setState(() => _saving = false);
      AppSnack.show(
        context,
        l10n.sigSaveFailed(friendlyErrorFor(e, l10n: l10n)),
      );
    }
  }

  /// The ink only, cropped to its bounds, on a transparent background, at 4x
  /// so it stays sharp when placed on a full page.
  Future<Uint8List?> _renderPng() async {
    Rect? bounds;
    for (final s in _strokes) {
      for (final p in s.points) {
        final r = Rect.fromPoints(p, p);
        bounds = bounds == null ? r : bounds.expandToInclude(r);
      }
    }
    if (bounds == null || bounds.width < 24 && bounds.height < 24) return null;
    final box = bounds.inflate(_maxWidth + 8);
    const scale = 4.0;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    canvas.scale(scale);
    canvas.translate(-box.left, -box.top);
    _InkPainter.paintStrokes(canvas, _strokes, _ink);
    final picture = recorder.endRecording();
    final image = await picture.toImage(
      (box.width * scale).ceil(),
      (box.height * scale).ceil(),
    );
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    image.dispose();
    picture.dispose();
    return data?.buffer.asUint8List();
  }

  String _inkName(AppLocalizations l10n, String key) => switch (key) {
    'Blue' => l10n.sigInkBlue,
    'Red' => l10n.sigInkRed,
    _ => l10n.sigInkBlack,
  };

  @override
  Widget build(BuildContext context) => DiscardGuard(
    dirty: _hasInk,
    busy: _saving,
    message: AppLocalizations.of(context).sigDiscardDrawMsg,
    child: _buildScreen(context),
  );

  Widget _buildScreen(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: l10n.commonClose,
          onPressed: _saving ? null : () => Navigator.maybePop(context),
        ),
        title: Text(l10n.sigDrawTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.undo),
            tooltip: l10n.sigUndoStrokeTooltip,
            onPressed: _hasInk && !_saving ? _undo : null,
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: l10n.commonClear,
            onPressed: _hasInk && !_saving ? _clear : null,
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.sigDrawHint,
                style: text.bodyMedium?.copyWith(
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: _down,
                      onPointerMove: _move,
                      onPointerUp: _up,
                      onPointerCancel: _up,
                      child: Semantics(
                        label: l10n.sigDrawingAreaSemantics,
                        child: CustomPaint(
                          painter: _InkPainter(
                            strokes: _strokes,
                            color: _ink,
                            revision: _revision,
                            showGuide: !_hasInk,
                            guideText: l10n.sigSignHere,
                            textDirection: Directionality.of(context),
                          ),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Text(l10n.sigInkLabel, style: text.labelLarge),
                  const SizedBox(width: 12),
                  for (final (name, color) in _inks)
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 10),
                      child: Semantics(
                        label: l10n.sigInkColorSemantics(_inkName(l10n, name)),
                        selected: _ink == color,
                        button: true,
                        child: InkResponse(
                          onTap: () => setState(() {
                            _ink = color;
                            _revision++;
                          }),
                          radius: 26,
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Center(
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: _ink == color
                                        ? scheme.primary
                                        : scheme.outlineVariant,
                                    width: _ink == color ? 3 : 1,
                                  ),
                                ),
                                child: _ink == color
                                    ? const Icon(
                                        Icons.check,
                                        size: 18,
                                        color: Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: _hasInk && !_saving ? _save : null,
                icon: _saving
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.check),
                label: Text(l10n.sigSaveButton),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter({
    required this.strokes,
    required this.color,
    required this.revision,
    this.showGuide = false,
    required this.guideText,
    required this.textDirection,
  });

  final List<_Stroke> strokes;
  final Color color;
  final int revision;
  final bool showGuide;
  final String guideText;
  final TextDirection textDirection;

  /// Draws [strokes] as smooth curves: each point is a control point and the
  /// curve runs through the midpoints between neighbours.
  static void paintStrokes(Canvas canvas, List<_Stroke> strokes, Color color) {
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final dot = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (final s in strokes) {
      final n = s.points.length;
      if (n == 1) {
        canvas.drawCircle(s.points[0], s.widths[0] / 2 + 0.4, dot);
        continue;
      }
      for (var k = 0; k < n; k++) {
        final p = s.points[k];
        final start = k == 0 ? p : (s.points[k - 1] + p) / 2;
        final end = k == n - 1 ? p : (p + s.points[k + 1]) / 2;
        final path = Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(p.dx, p.dy, end.dx, end.dy);
        line.strokeWidth = s.widths[k];
        canvas.drawPath(path, line);
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    // Baseline and a faint "x" so it is obvious where to sign.
    final guide = Paint()
      ..color = const Color(0xFFBDBDBD)
      ..strokeWidth = 1.2;
    final y = size.height * 0.72;
    canvas.drawLine(Offset(24, y), Offset(size.width - 24, y), guide);
    final tp = TextPainter(
      text: TextSpan(
        text: showGuide ? guideText : '×',
        style: const TextStyle(
          color: Color(0xFFBDBDBD),
          fontSize: 18,
          fontWeight: FontWeight.w500,
        ),
      ),
      textDirection: textDirection,
    )..layout();
    tp.paint(canvas, Offset(24, y - tp.height - 6));

    paintStrokes(canvas, strokes, color);
  }

  @override
  bool shouldRepaint(_InkPainter old) =>
      old.revision != revision ||
      old.color != color ||
      old.showGuide != showGuide ||
      old.guideText != guideText ||
      old.textDirection != textDirection;
}
