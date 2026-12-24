import 'dart:math' as math;

import 'package:snappaper/core/geometry/quad.dart';
import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';

/// Draws the page outline (documents) or the card frame (ID cards).
class OutlinePainter extends CustomPainter {
  OutlinePainter({
    required this.live,
    required this.stable,
    this.unsure = false,
    required this.color,
    required this.idGuide,
    required this.guideAspect,
  }) : super(repaint: live);

  /// The outline to draw. Listened to, so moving it repaints only this layer,
  /// not the whole screen.
  final ValueListenable<Quad?> live;
  final bool stable;

  /// The detector doubts this outline (low contrast, or part of it follows
  /// printed content): drawn amber instead of green/cyan so green always
  /// means "good and steady".
  final bool unsure;
  final Color color;
  final bool idGuide;
  final double guideAspect;

  @override
  void paint(Canvas canvas, Size size) {
    final liveQuad = live.value;
    if (idGuide) {
      // Card-shaped frame, landscape, centred.
      final w = size.width * 0.88;
      final h = w / guideAspect;
      final r = RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(size.width / 2, size.height / 2),
          width: w,
          height: h,
        ),
        const Radius.circular(16),
      );
      final dim = Path()
        ..addRect(Offset.zero & size)
        ..addRRect(r)
        ..fillType = PathFillType.evenOdd;
      canvas.drawPath(
        dim,
        Paint()..color = Colors.black.withValues(alpha: 0.52),
      );

      final guideColor = liveQuad != null
          ? const Color(0xFF00E676)
          : Colors.white70;
      canvas.drawRRect(
        r,
        Paint()
          ..color = guideColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );

      // Card corner registration accents
      final rect = r.outerRect;
      const cornerLen = 24.0;
      final paintCorner = Paint()
        ..color = liveQuad != null ? const Color(0xFF00E676) : Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;

      canvas.drawLine(
        rect.topLeft,
        rect.topLeft + const Offset(cornerLen, 0),
        paintCorner,
      );
      canvas.drawLine(
        rect.topLeft,
        rect.topLeft + const Offset(0, cornerLen),
        paintCorner,
      );
      canvas.drawLine(
        rect.topRight,
        rect.topRight + const Offset(-cornerLen, 0),
        paintCorner,
      );
      canvas.drawLine(
        rect.topRight,
        rect.topRight + const Offset(0, cornerLen),
        paintCorner,
      );
      canvas.drawLine(
        rect.bottomRight,
        rect.bottomRight + const Offset(-cornerLen, 0),
        paintCorner,
      );
      canvas.drawLine(
        rect.bottomRight,
        rect.bottomRight + const Offset(0, -cornerLen),
        paintCorner,
      );
      canvas.drawLine(
        rect.bottomLeft,
        rect.bottomLeft + const Offset(cornerLen, 0),
        paintCorner,
      );
      canvas.drawLine(
        rect.bottomLeft,
        rect.bottomLeft + const Offset(0, -cornerLen),
        paintCorner,
      );
    }

    final q = liveQuad;
    if (q == null) return;
    final pts = [
      for (final p in q) Offset(p.x * size.width, p.y * size.height),
    ];
    final path = Path()..addPolygon(pts, true);

    // CamScanner-style high-visibility neon accent:
    // Stable: Emerald Green (#00E676) / Detecting: Vivid Electric Cyan (#00E5FF)
    final mainColor = unsure
        ? const Color(0xFFFFB300)
        : (stable ? const Color(0xFF00E676) : const Color(0xFF00E5FF));

    canvas.drawPath(
      path,
      Paint()
        ..color = mainColor.withValues(alpha: stable && !unsure ? 0.22 : 0.12),
    );

    canvas.drawPath(
      path,
      Paint()
        ..color = mainColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeJoin = StrokeJoin.round,
    );

    // Corner brackets and circular targets.
    const bracketLen = 28.0;
    final bracketPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;

    for (var i = 0; i < 4; i++) {
      final p = pts[i];
      final prev = pts[(i + 3) % 4];
      final next = pts[(i + 1) % 4];

      // Unit vectors along adjacent edges
      final v1 = Offset(prev.dx - p.dx, prev.dy - p.dy);
      final len1 = math.sqrt(v1.dx * v1.dx + v1.dy * v1.dy);
      final u1 = len1 > 1e-4 ? Offset(v1.dx / len1, v1.dy / len1) : Offset.zero;

      final v2 = Offset(next.dx - p.dx, next.dy - p.dy);
      final len2 = math.sqrt(v2.dx * v2.dx + v2.dy * v2.dy);
      final u2 = len2 > 1e-4 ? Offset(v2.dx / len2, v2.dy / len2) : Offset.zero;

      final bLen1 = math.min(bracketLen, len1 * 0.35);
      final bLen2 = math.min(bracketLen, len2 * 0.35);
      canvas.drawLine(p, p + u1 * bLen1, bracketPaint);
      canvas.drawLine(p, p + u2 * bLen2, bracketPaint);

      canvas.drawCircle(p, 6.0, Paint()..color = Colors.white);
      canvas.drawCircle(
        p,
        6.0,
        Paint()
          ..color = mainColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(OutlinePainter old) => true;
}
