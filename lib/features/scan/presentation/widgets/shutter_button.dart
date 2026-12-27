import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The round shutter button. While auto-capture is holding a steady page, a
/// ring fills around it and the inner disc shrinks a little, so the person
/// sees the shot coming and can still tap at any time.
class ShutterButton extends StatelessWidget {
  const ShutterButton({
    super.key,
    required this.progress,
    required this.capturing,
    required this.ringColor,
    required this.onTap,
  });

  final ValueListenable<double> progress;
  final bool capturing;
  final Color ringColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).cameraTakePhoto,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 76,
          height: 76,
          child: ValueListenableBuilder<double>(
            valueListenable: progress,
            builder: (context, p, _) => CustomPaint(
              painter: _ShutterRingPainter(progress: p, color: ringColor),
              child: Padding(
                padding: EdgeInsets.all(9 + 4 * p),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: capturing ? Colors.white54 : Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ShutterRingPainter extends CustomPainter {
  const _ShutterRingPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    final rect = (Offset.zero & size).deflate(stroke / 2 + 1);
    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke
        ..color = Colors.white,
    );
    if (progress > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        2 * math.pi * progress,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round
          ..color = color,
      );
    }
  }

  @override
  bool shouldRepaint(_ShutterRingPainter old) =>
      old.progress != progress || old.color != color;
}
