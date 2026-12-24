import 'package:material_ui/material_ui.dart';

/// Magnifier so the finger never hides the point being placed.
class CropLoupe extends StatelessWidget {
  const CropLoupe({
    super.key,
    required this.provider,
    required this.point,
    required this.imageRect,
    required this.box,
    required this.turns,
  });

  final int turns;
  final ImageProvider provider;
  final ({double x, double y}) point; // normalised
  final Rect imageRect;
  final Size box;

  @override
  Widget build(BuildContext context) {
    const size = 110.0, zoom = 2.5;
    final px = imageRect.left + point.x * imageRect.width;
    // Show the loupe in the opposite top corner from the finger.
    final left = px < box.width / 2 ? box.width - size - 12 : 12.0;
    return Positioned(
      left: left,
      top: 12,
      width: size,
      height: size,
      child: IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.black,
            border: Border.all(color: Colors.white, width: 2),
          ),
          child: ClipOval(
            child: Stack(
              fit: StackFit.expand,
              children: [
                OverflowBox(
                  alignment: Alignment.topLeft,
                  minWidth: 0,
                  minHeight: 0,
                  maxWidth: double.infinity,
                  maxHeight: double.infinity,
                  child: Transform.translate(
                    offset: Offset(
                      size / 2 - point.x * imageRect.width * zoom,
                      size / 2 - point.y * imageRect.height * zoom,
                    ),
                    child: SizedBox(
                      width: imageRect.width * zoom,
                      height: imageRect.height * zoom,
                      child: RotatedBox(
                        quarterTurns: turns,
                        child: Image(image: provider, fit: BoxFit.fill),
                      ),
                    ),
                  ),
                ),
                const CustomPaint(painter: CropCrossPainter()),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class CropCrossPainter extends CustomPainter {
  const CropCrossPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final p = Paint()
      ..color = Colors.redAccent
      ..strokeWidth = 1.5;
    canvas.drawLine(c - const Offset(10, 0), c + const Offset(10, 0), p);
    canvas.drawLine(c - const Offset(0, 10), c + const Offset(0, 10), p);
  }

  @override
  bool shouldRepaint(CropCrossPainter old) => false;
}
