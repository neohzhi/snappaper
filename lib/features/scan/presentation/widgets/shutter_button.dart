import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The round shutter button. While auto-capture is holding a steady page, a
/// ring fills around it and the inner disc shrinks a little, so the person
/// sees the shot coming and can still tap at any time.
class ShutterButton extends StatefulWidget {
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
  State<ShutterButton> createState() => _ShutterButtonState();
}

class _ShutterButtonState extends State<ShutterButton> {
  bool _focused = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final focused = _focused && enabled;
    final pressed = _pressed && enabled;
    return Semantics(
      button: true,
      enabled: enabled,
      label: AppLocalizations.of(context).cameraTakePhoto,
      excludeSemantics: true,
      onTap: widget.onTap,
      child: Material(
        type: MaterialType.transparency,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: widget.onTap,
          onFocusChange: (v) {
            if (_focused != v) setState(() => _focused = v);
          },
          onHighlightChanged: (v) {
            if (_pressed != v) setState(() => _pressed = v);
          },
          splashColor: Colors.white24,
          highlightColor: Colors.white12,
          child: SizedBox(
            width: 76,
            height: 76,
            child: ValueListenableBuilder<double>(
              valueListenable: widget.progress,
              builder: (context, p, _) => CustomPaint(
                painter: _ShutterRingPainter(
                  progress: p,
                  color: widget.ringColor,
                  focused: focused,
                ),
                child: Padding(
                  padding: EdgeInsets.all(9 + 4 * p + (pressed ? 3 : 0)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.capturing
                          ? Colors.white54
                          : (pressed ? Colors.white70 : Colors.white),
                    ),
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
  const _ShutterRingPainter({
    required this.progress,
    required this.color,
    this.focused = false,
  });

  final double progress;
  final Color color;
  final bool focused;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 4.0;
    if (focused) {
      final focusRect = (Offset.zero & size).deflate(1.5);
      canvas.drawOval(
        focusRect,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3
          ..color = color,
      );
    }
    final rect = (Offset.zero & size).deflate(
      stroke / 2 + (focused ? 4.5 : 1),
    );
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
      old.progress != progress || old.color != color || old.focused != focused;
}
