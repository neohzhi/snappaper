import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/detection/corner_refiner.dart';

/// [LumaField] over a decoded photo, with the same colour-aware brightness the
/// page detector uses (chroma pulled out of the brightness so white paper
/// stands out from tinted floors and wood), so the refiner snaps to the edge
/// the detector was looking at.
class ImageLumaField implements LumaField {
  ImageLumaField(this.image, {this.chromaWeight = 0.65});

  final img.Image image;
  final double chromaWeight;

  @override
  int get width => image.width;

  @override
  int get height => image.height;

  double _l(int x, int y) {
    final p = image.getPixel(x, y);
    // Grey photos have no colour channels to take chroma from.
    if (image.numChannels < 3) return p.r.toDouble();
    final r = p.r.toDouble(), g = p.g.toDouble(), b = p.b.toDouble();
    final y0 = 0.299 * r + 0.587 * g + 0.114 * b;
    final maxC = r > g ? (r > b ? r : b) : (g > b ? g : b);
    final minC = r < g ? (r < b ? r : b) : (g < b ? g : b);
    final v = y0 - chromaWeight * (maxC - minC);
    return v < 0 ? 0 : (v > 255 ? 255 : v);
  }

  @override
  double at(double x, double y) {
    final fx = x - 0.5, fy = y - 0.5;
    final w = image.width, h = image.height;
    if (!(fx >= 0 && fy >= 0 && fx <= w - 1 && fy <= h - 1)) return double.nan;
    final x0 = fx.floor(), y0 = fy.floor();
    final x1 = x0 + 1 < w ? x0 + 1 : w - 1;
    final y1 = y0 + 1 < h ? y0 + 1 : h - 1;
    final tx = fx - x0, ty = fy - y0;
    final top = _l(x0, y0) * (1 - tx) + _l(x1, y0) * tx;
    final bottom = _l(x0, y1) * (1 - tx) + _l(x1, y1) * tx;
    return top * (1 - ty) + bottom * ty;
  }
}
