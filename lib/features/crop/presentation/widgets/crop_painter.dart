import 'package:material_ui/material_ui.dart';

class CropPainter extends CustomPainter {
  CropPainter({
    required this.corners,
    required this.mids,
    required this.rect,
    required this.color,
    required this.active,
  });

  final List<Offset> corners; // TL, TR, BR, BL in canvas px
  final List<Offset> mids; // edge midpoints: top, right, bottom, left
  final Rect rect;
  final Color color;
  final CropHandle? active;

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()..addPolygon(corners, true);

    // Dim everything outside the selection.
    final dim = Path()
      ..addRect(rect)
      ..addPath(path, Offset.zero)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(dim, Paint()..color = Colors.black.withValues(alpha: 0.55));

    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..strokeJoin = StrokeJoin.round,
    );

    final grid = Paint()
      ..color = Colors.white.withValues(alpha: 0.35)
      ..strokeWidth = 1;
    for (final t in [1 / 3, 2 / 3]) {
      canvas.drawLine(
        Offset.lerp(corners[0], corners[1], t)!,
        Offset.lerp(corners[3], corners[2], t)!,
        grid,
      );
      canvas.drawLine(
        Offset.lerp(corners[0], corners[3], t)!,
        Offset.lerp(corners[1], corners[2], t)!,
        grid,
      );
    }

    // Edge handles (smaller), then corner handles on top.
    for (var i = 0; i < 4; i++) {
      final on = active != null && !active!.corner && active!.index == i;
      _dot(canvas, mids[i], on ? 9 : 7, on);
    }
    for (var i = 0; i < 4; i++) {
      final on = active != null && active!.corner && active!.index == i;
      canvas.drawCircle(
        corners[i],
        on ? 18 : 14,
        Paint()..color = color.withValues(alpha: 0.30),
      );
      _dot(canvas, corners[i], 8, on);
    }
  }

  void _dot(Canvas canvas, Offset c, double radius, bool on) {
    canvas.drawCircle(c, radius, Paint()..color = Colors.white);
    canvas.drawCircle(
      c,
      radius,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = on ? 3.5 : 2.5,
    );
  }

  @override
  bool shouldRepaint(CropPainter old) => true;
}

/// Which handle is being dragged.
typedef CropHandle = ({bool corner, int index});
