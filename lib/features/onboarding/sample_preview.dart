import 'package:material_ui/material_ui.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Frame for the small static example screens on the intro slides.
///
/// It adds a "SAMPLE" tag, announces one short [label] and hides everything
/// inside from screen readers, ignores touches and focus, caps text scaling
/// inside the example only (the slide's own copy keeps the person's setting),
/// stays at most [maxWidth] wide and has no animation of its own.
class SamplePreview extends StatelessWidget {
  const SamplePreview({super.key, required this.label, required this.child});

  /// One short description for screen readers. Must not quote figures.
  final String label;
  final Widget child;

  static const double maxWidth = 340;
  static const double maxTextScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: maxWidth),
        child: Semantics(
          container: true,
          label: label,
          excludeSemantics: true,
          child: ExcludeFocus(
            child: IgnorePointer(
              child: MediaQuery.withClampedTextScaling(
                minScaleFactor: 1,
                maxScaleFactor: maxTextScale,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: scheme.outlineVariant),
                  ),
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
                        child: child,
                      ),
                      PositionedDirectional(
                        top: 10,
                        start: 12,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.tertiaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            child: Text(
                              AppLocalizations.of(context)
                                  .onboardingSampleBadge,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: text.labelSmall?.copyWith(
                                color: scheme.onTertiaryContainer,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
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

/// A sheet of paper drawn from theme colours: grey bars stand in for text.
///
/// With a [height] it draws only as many bars as fit inside it, so it can
/// never overflow whatever the font size. Without one it is as tall as its
/// bars.
class SamplePaper extends StatelessWidget {
  const SamplePaper({super.key, this.rows = 7, this.height});

  final int rows;
  final double? height;

  static const double _padding = 14;
  static const double _gap = 10;

  static double _rowHeight(int i) => (i == 0 ? 10 : 6) + _gap;

  /// How many of [rows] fit in [available] logical pixels.
  @visibleForTesting
  static int rowsThatFit(int rows, double available) {
    var used = 0.0;
    var count = 0;
    for (var i = 0; i < rows; i++) {
      final h = _rowHeight(i);
      if (used + h > available) break;
      used += h;
      count++;
    }
    return count;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final count = height == null
        ? rows
        : rowsThatFit(rows, height! - _padding * 2);
    return Container(
      height: height,
      width: double.infinity,
      padding: const EdgeInsets.all(_padding),
      clipBehavior: Clip.hardEdge,
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: _gap),
              child: FractionallySizedBox(
                widthFactor: i == 0 ? 0.5 : (i.isEven ? 0.85 : 1),
                child: Container(
                  height: i == 0 ? 10 : 6,
                  decoration: BoxDecoration(
                    color: scheme.onSurface.withValues(
                      alpha: i == 0 ? 0.30 : 0.16,
                    ),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The four-corner outline the scanner draws around a detected page.
class SampleOutlinePainter extends CustomPainter {
  const SampleOutlinePainter({required this.color, required this.fill});

  final Color color;
  final Color fill;

  @override
  void paint(Canvas canvas, Size size) {
    final pts = <Offset>[
      Offset(size.width * 0.06, size.height * 0.10),
      Offset(size.width * 0.94, size.height * 0.04),
      Offset(size.width * 0.97, size.height * 0.92),
      Offset(size.width * 0.03, size.height * 0.96),
    ];
    final path = Path()..addPolygon(pts, true);
    canvas.drawPath(path, Paint()..color = fill);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeJoin = StrokeJoin.round,
    );
    for (final p in pts) {
      canvas.drawCircle(p, 6, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(SampleOutlinePainter old) =>
      old.color != color || old.fill != fill;
}
