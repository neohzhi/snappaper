import 'dart:math' as math;

import 'package:snappaper/features/id_card/domain/id_card.dart';
import 'package:material_ui/material_ui.dart';

/// Live preview of the anti-theft stamp. Paints the same band the PDF gets
/// (see [IdWatermark]): one bold diagonal line of text between two thin rules,
/// placed at the top-left of the box it is given and sized from that box's width.
///
/// The band is a little longer than the card, so place this in a parent that
/// does not clip if you want to see the part that runs onto the page.
class WatermarkBandPainter extends CustomPainter {
  const WatermarkBandPainter({required this.text});

  final String text;

  static const double _fontSize = 100;
  static const double _capRatio = 0.711; // cap height / font size

  @override
  void paint(Canvas canvas, Size size) {
    final label = IdWatermark.normalise(text);
    if (label.isEmpty || size.isEmpty) return;

    // Same see-through ink for the text, the rules and the exported page.
    final inkColor = Color.fromARGB(
      (IdWatermark.opacity * 255).round(),
      IdWatermark.inkR,
      IdWatermark.inkG,
      IdWatermark.inkB,
    );

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          fontSize: _fontSize,
          fontWeight: FontWeight.w800,
          color: inkColor,
        ),
      ),
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout();

    final scale = (size.width * IdWatermark.textWidthFactor / tp.width)
        .clamp(0.05, 4.0)
        .toDouble();
    final capH = _fontSize * _capRatio * scale;
    final textW = tp.width * scale;
    final ruleLen = textW * (1 + 2 * IdWatermark.ruleOverhang);
    final gap = capH * IdWatermark.ruleGap;
    final thick = math.max(1.0, capH * IdWatermark.ruleThickness);

    final ink = Paint()
      ..color = inkColor
      ..strokeWidth = thick
      ..isAntiAlias = true;

    canvas.save();
    canvas.translate(
      size.width / 2 + IdWatermark.offsetX * size.width,
      size.height / 2 + IdWatermark.offsetY * size.height,
    );
    // Negative = counter-clockwise on screen, so the text rises to the right.
    canvas.rotate(-IdWatermark.angleDeg * math.pi / 180);

    canvas.drawLine(Offset(-ruleLen / 2, -gap), Offset(ruleLen / 2, -gap), ink);
    canvas.drawLine(Offset(-ruleLen / 2, gap), Offset(ruleLen / 2, gap), ink);

    // Centre the capital letters (not the whole line box) on the band.
    final baseline = tp.computeDistanceToActualBaseline(
      TextBaseline.alphabetic,
    );
    final capCentre = baseline - _fontSize * _capRatio / 2;
    canvas.scale(scale);
    tp.paint(canvas, Offset(-tp.width / 2, -capCentre));
    canvas.restore();
  }

  @override
  bool shouldRepaint(WatermarkBandPainter old) => old.text != text;
}

/// Convenience wrapper: lays the stamp over [child] without clipping, so the
/// band can run past the edges like it does on the printed page.
class WatermarkOverlay extends StatelessWidget {
  const WatermarkOverlay({
    super.key,
    required this.child,
    required this.text,
    this.enabled = true,
  });

  final Widget child;
  final String text;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      fit: StackFit.expand,
      children: [
        child,
        if (enabled && text.trim().isNotEmpty)
          IgnorePointer(
            child: CustomPaint(painter: WatermarkBandPainter(text: text)),
          ),
      ],
    );
  }
}
