import 'package:snappaper/core/imaging/processing/page_adjust.dart';

/// The tone sliders of the Adjust screen.
enum AdjustTool { brightness, contrast, sharpness, shadow, glare, showThrough }

/// Only the sliders the user actually moved. Applying it to several pages
/// changes those values and leaves everything else (each page's own look and
/// untouched sliders) as it was.
class AdjustChange {
  const AdjustChange([this.values = const {}]);

  final Map<AdjustTool, double> values;

  bool get isEmpty => values.isEmpty;

  PageAdjust applyTo(PageAdjust a) => a.copyWith(
    brightness: values[AdjustTool.brightness],
    contrast: values[AdjustTool.contrast],
    sharpness: values[AdjustTool.sharpness],
    shadow: values[AdjustTool.shadow],
    glare: values[AdjustTool.glare],
    showThrough: values[AdjustTool.showThrough],
  );

  static double read(PageAdjust a, AdjustTool t) => switch (t) {
    AdjustTool.brightness => a.brightness,
    AdjustTool.contrast => a.contrast,
    AdjustTool.sharpness => a.sharpness,
    AdjustTool.shadow => a.shadow,
    AdjustTool.glare => a.glare,
    AdjustTool.showThrough => a.showThrough,
  };
}
