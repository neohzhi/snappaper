import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart' show IconData, Icons;
import 'package:image/image.dart' as img;
import 'package:snappaper/l10n/app_localizations.dart';

/// A card type: real-world size and which sides to capture.
class IdTemplate {
  const IdTemplate({
    required this.id,
    required this.name,
    required this.icon,
    required this.sides,
    required this.widthMm,
    required this.heightMm,
    this.cornerRadiusMm = 0,
  });

  final String id;
  final String name;
  final IconData icon;
  final List<String> sides;
  final double widthMm;
  final double heightMm;

  /// How rounded the card's corners are; 0 for square ones.
  final double cornerRadiusMm;

  /// How much the photo is enlarged inside its slot. A rounded card is trimmed
  /// by about half a millimetre per side, which hides the sliver of table a
  /// crop can keep along an edge.
  double get trim => cornerRadiusMm > 0 ? 1.012 : 1.0;

  String get hint =>
      '${widthMm.toStringAsFixed(widthMm % 1 == 0 ? 0 : 1)} × ${heightMm.toStringAsFixed(0)} mm'
      ' · ${sides.length == 1 ? 'one side' : 'front & back'}';

  String localizedName(AppLocalizations l10n) => switch (id) {
    'id_card' => l10n.idTemplateIdCard,
    'driver' => l10n.idTemplateDrivers,
    'passport' => l10n.idTemplatePassport,
    'bank' => l10n.idTemplateBankCard,
    'business' => l10n.idTemplateBusinessCard,
    _ => name,
  };

  List<String> localizedSides(AppLocalizations l10n) => switch (id) {
    'passport' => [l10n.idSidePhotoPage],
    _ => [l10n.idSideFront, l10n.idSideBack],
  };

  String localizedHint(AppLocalizations l10n) {
    final w = widthMm.round();
    final h = heightMm.round();
    return sides.length == 1
        ? l10n.idHintOneSide(w, h)
        : l10n.idHintTwoSides(w, h);
  }

  static const all = <IdTemplate>[
    IdTemplate(
      id: 'id_card',
      name: 'ID card',
      icon: Icons.badge_outlined,
      sides: ['Front', 'Back'],
      widthMm: 85.6,
      heightMm: 54,
      cornerRadiusMm: 3.18, // ISO/IEC 7810 ID-1
    ),
    IdTemplate(
      id: 'driver',
      name: "Driver's licence",
      icon: Icons.directions_car_outlined,
      sides: ['Front', 'Back'],
      widthMm: 85.6,
      heightMm: 54,
      cornerRadiusMm: 3.18, // ISO/IEC 7810 ID-1
    ),
    IdTemplate(
      id: 'passport',
      name: 'Passport',
      icon: Icons.menu_book_outlined,
      sides: ['Photo page'],
      widthMm: 125,
      heightMm: 88,
    ),
    IdTemplate(
      id: 'bank',
      name: 'Bank card',
      icon: Icons.credit_card_outlined,
      sides: ['Front', 'Back'],
      widthMm: 85.6,
      heightMm: 54,
      cornerRadiusMm: 3.18, // ISO/IEC 7810 ID-1
    ),
    IdTemplate(
      id: 'business',
      name: 'Business card',
      icon: Icons.contact_mail_outlined,
      sides: ['Front', 'Back'],
      widthMm: 90,
      heightMm: 55,
    ),
  ];
}

/// Where each side goes on the A4 page (pixels at 200 dpi). The preview in the
/// UI and the real composition both use this, so what you see is what you get.
///
/// Cards keep their real-world size and are centred horizontally. With two
/// sides the front sits in the upper part of the page and the back in the
/// lower part, like a photocopy; a single side sits in the upper third.
class IdLayout {
  static const int pageW = 1654; // A4 at 200 dpi
  static const int pageH = 2339;
  static const double dpi = 200;

  /// 1.0 = real card size. Raise it (e.g. 1.25) for bigger cards on the page.
  static const double cardScale = 1.0;

  /// Vertical centre of each card as a fraction of the page height.
  static const double _singleCenter = 0.30;
  static const double _firstCenter = 0.27;
  static const double _lastCenter = 0.73;

  /// [left, top, width, height] for each side.
  static List<List<double>> slots(IdTemplate t) {
    final w = t.widthMm / 25.4 * dpi * cardScale;
    final h = t.heightMm / 25.4 * dpi * cardScale;
    final left = (pageW - w) / 2;
    final n = t.sides.length;
    return [
      for (var i = 0; i < n; i++)
        [
          left,
          pageH *
                  (n == 1
                      ? _singleCenter
                      : _firstCenter +
                            i * (_lastCenter - _firstCenter) / (n - 1)) -
              h / 2,
          w,
          h,
        ],
    ];
  }
}

/// The look of the anti-theft stamp, shared by the real composition below and
/// the live previews in the UI so both always match.
///
/// One bold diagonal line of text sits across the middle of every card,
/// framed by two thin rules. The band is a little longer than the card, so it
/// also runs onto the white page, which makes the stamp hard to crop away.
/// Every size is relative to the card width, so it works for any template.
class IdWatermark {
  /// Text rises to the right by this many degrees.
  static const double angleDeg = 33;

  /// Where the band's centre sits relative to the card centre, as a fraction
  /// of the card width / height. Negative = left / up, so the stamp starts off
  /// the card's left edge and climbs out past its top, like a real photocopy
  /// stamp.
  static const double offsetX = -0.34;
  static const double offsetY = -0.28;

  /// Text width as a fraction of the card width.
  static const double textWidthFactor = 1.0;

  /// How far the rules run past each end of the text (fraction of text width).
  static const double ruleOverhang = 0.07;

  /// Distance from the text centre to each rule, in cap heights.
  static const double ruleGap = 1.0;

  /// Rule thickness, in cap heights.
  static const double ruleThickness = 0.10;

  /// Charcoal ink, see-through so the card stays readable underneath.
  /// Used by both the live preview and the exported page.
  static const int inkR = 28, inkG = 30, inkB = 34;
  static const double opacity = 0.6;

  static const int maxLength = 40;

  static const List<String> suggestions = [
    'FOR VERIFICATION PURPOSE',
    'FOR KYC PURPOSE ONLY',
    'FOR BANK USE ONLY',
    'COPY FOR APPLICATION ONLY',
  ];

  /// Upper-case, single-spaced, trimmed.
  static String normalise(String s) =>
      s.trim().replaceAll(RegExp(r'\s+'), ' ').toUpperCase();
}

/// The stamp as an alpha mask, rendered once and rotated onto each card.
class _WatermarkMask {
  _WatermarkMask._(this.alpha, this.w, this.h);

  final Uint8List alpha;
  final int w;
  final int h;

  static _WatermarkMask build(String text, {required double cardWidth}) {
    final white = img.ColorRgba8(255, 255, 255, 255);

    // Draw the text with the largest built-in font; four 1px-offset passes
    // give it a bold weight.
    final scratch = img.Image(width: 2600, height: 120, numChannels: 4);
    for (final o in const [
      [0, 0],
      [1, 0],
      [0, 1],
      [1, 1],
    ]) {
      img.drawString(
        scratch,
        text,
        font: img.arial48,
        x: 20 + o[0],
        y: 20 + o[1],
        color: white,
      );
    }
    var glyphs = img.trim(scratch, mode: img.TrimMode.transparent);

    // Cap height reference, so the rules sit the same distance from the text
    // whatever letters it contains (Q, J and commas hang below the line).
    final capScratch = img.Image(width: 120, height: 120, numChannels: 4);
    for (final o in const [
      [0, 0],
      [1, 0],
      [0, 1],
      [1, 1],
    ]) {
      img.drawString(
        capScratch,
        'H',
        font: img.arial48,
        x: 20 + o[0],
        y: 20 + o[1],
        color: white,
      );
    }
    final capRef = img.trim(capScratch, mode: img.TrimMode.transparent).height;

    final scale = ((cardWidth * IdWatermark.textWidthFactor) / glyphs.width)
        .clamp(0.25, 2.5)
        .toDouble();
    glyphs = img.copyResize(
      glyphs,
      width: (glyphs.width * scale).round(),
      interpolation: img.Interpolation.cubic,
    );
    final capH = capRef * scale;

    final textW = glyphs.width;
    final ruleLen = (textW * (1 + 2 * IdWatermark.ruleOverhang)).ceil();
    final gap = (capH * IdWatermark.ruleGap).round();
    final thick = math.max(2, (capH * IdWatermark.ruleThickness).round());
    final bw = ruleLen + 4;
    final bh = 2 * gap + thick + 8;
    final mask = Uint8List(bw * bh);

    // Rules.
    final rx0 = (bw - ruleLen) ~/ 2;
    for (final cy in [bh ~/ 2 - gap, bh ~/ 2 + gap]) {
      for (var y = cy - thick ~/ 2; y < cy - thick ~/ 2 + thick; y++) {
        for (var x = rx0; x < rx0 + ruleLen; x++) {
          mask[y * bw + x] = 255;
        }
      }
    }

    // Text, with its capital top on the band's centre line minus half a cap.
    final ox = (bw - textW) ~/ 2;
    final oy = (bh / 2 - capH / 2).round();
    for (var gy = 0; gy < glyphs.height; gy++) {
      final y = oy + gy;
      if (y < 0 || y >= bh) continue;
      for (var gx = 0; gx < glyphs.width; gx++) {
        final a = glyphs.getPixel(gx, gy).a.toInt();
        if (a > mask[y * bw + ox + gx]) mask[y * bw + ox + gx] = a;
      }
    }
    return _WatermarkMask._(mask, bw, bh);
  }

  double _at(int x, int y) =>
      (x < 0 || y < 0 || x >= w || y >= h) ? 0 : alpha[y * w + x].toDouble();

  double _sample(double u, double v) {
    final x0 = u.floor(), y0 = v.floor();
    final tx = u - x0, ty = v - y0;
    final top = _at(x0, y0) * (1 - tx) + _at(x0 + 1, y0) * tx;
    final bottom = _at(x0, y0 + 1) * (1 - tx) + _at(x0 + 1, y0 + 1) * tx;
    return top * (1 - ty) + bottom * ty;
  }

  /// Rotates the band by [IdWatermark.angleDeg] around ([cx], [cy]) and blends
  /// it onto [canvas]. Inverse-mapped, so the edges stay smooth.
  void stamp(img.Image canvas, double cx, double cy) {
    const th = IdWatermark.angleDeg * math.pi / 180;
    final c = math.cos(th), s = math.sin(th);
    final hw = w / 2, hh = h / 2;
    final ex = (hw * c + hh * s).ceil() + 2;
    final ey = (hw * s + hh * c).ceil() + 2;
    final x0 = math.max(0, (cx - ex).floor());
    final x1 = math.min(canvas.width - 1, (cx + ex).ceil());
    final y0 = math.max(0, (cy - ey).floor());
    final y1 = math.min(canvas.height - 1, (cy + ey).ceil());

    for (var y = y0; y <= y1; y++) {
      for (var x = x0; x <= x1; x++) {
        final dx = x + 0.5 - cx, dy = y + 0.5 - cy;
        // Screen -> band: text runs along (cos, -sin), so up-and-right.
        final u = dx * c - dy * s + hw;
        final v = dx * s + dy * c + hh;
        final a = _sample(u - 0.5, v - 0.5);
        if (a <= 0.5) continue;
        final k = (a / 255) * IdWatermark.opacity;
        final p = canvas.getPixel(x, y);
        canvas.setPixelRgb(
          x,
          y,
          (p.r + (IdWatermark.inkR - p.r) * k).round().clamp(0, 255),
          (p.g + (IdWatermark.inkG - p.g) * k).round().clamp(0, 255),
          (p.b + (IdWatermark.inkB - p.b) * k).round().clamp(0, 255),
        );
      }
    }
  }
}

class IdCardComposer {
  /// Paints what lies outside a card's rounded corners white: in a rectangular
  /// cut those four triangles show the table.
  static void whitenCorners(img.Image card, double radius) {
    final r = math.min(radius, math.min(card.width, card.height) / 2);
    if (r <= 0) return;
    for (var dy = 0; dy < r.ceil(); dy++) {
      for (var dx = 0; dx < r.ceil(); dx++) {
        final ex = r - dx - 0.5, ey = r - dy - 0.5;
        if (ex <= 0 || ey <= 0) continue;
        // 1 outside the arc, 0 inside, in between on it.
        final k = (math.sqrt(ex * ex + ey * ey) - r + 0.5).clamp(0.0, 1.0);
        if (k == 0) continue;
        for (final x in [dx, card.width - 1 - dx]) {
          for (final y in [dy, card.height - 1 - dy]) {
            final p = card.getPixel(x, y);
            card.setPixelRgb(
              x,
              y,
              (p.r + (255 - p.r) * k).round(),
              (p.g + (255 - p.g) * k).round(),
              (p.b + (255 - p.b) * k).round(),
            );
          }
        }
      }
    }
  }

  /// Places the scanned [sidePaths] on a white A4 page at the card's real
  /// size and writes it to [outPath] as a JPEG. Runs in a background isolate.
  /// If [watermarkText] is non-empty, stamps a bold diagonal anti-theft
  /// watermark (see [IdWatermark]) across the top-left of every card.
  static Future<String> compose({
    required List<String> sidePaths,
    required IdTemplate template,
    required String outPath,
    String? watermarkText,
  }) {
    final paths = List<String>.of(sidePaths);
    final slots = IdLayout.slots(template);
    final trim = template.trim;
    final radius = template.cornerRadiusMm / 25.4 * IdLayout.dpi;
    final wm = watermarkText == null
        ? null
        : IdWatermark.normalise(watermarkText);
    return Isolate.run(() {
      // Where each card actually landed: x, y, width, height.
      final placed = <List<int>>[];
      final canvas = img.Image(width: IdLayout.pageW, height: IdLayout.pageH);
      img.fill(canvas, color: img.ColorRgb8(255, 255, 255));

      for (var i = 0; i < paths.length; i++) {
        var src = img.decodeImage(File(paths[i]).readAsBytesSync());
        if (src == null) {
          throw FormatException('Side ${i + 1} is not a readable image.');
        }
        src = img.bakeOrientation(src);
        // Cards are landscape; turn a portrait photo of one.
        if (src.height > src.width) src = img.copyRotate(src, angle: 90);

        final slot = slots[i];
        // Fill the card slot and trim the overflow, exactly like the preview
        // (BoxFit.cover). Fitting the whole photo inside would show whatever
        // lies outside the crop as a margin.
        final w = slot[2].round();
        final h = slot[3].round();
        final scale = math.max(w / src.width, h / src.height) * trim;
        final scaled = img.copyResize(
          src,
          width: math.max(w, (src.width * scale).round()),
          height: math.max(h, (src.height * scale).round()),
          interpolation: img.Interpolation.cubic,
        );
        final resized = img.copyCrop(
          scaled,
          x: (scaled.width - w) ~/ 2,
          y: (scaled.height - h) ~/ 2,
          width: w,
          height: h,
        );
        final x = slot[0].round();
        final y = slot[1].round();
        whitenCorners(resized, radius);
        img.compositeImage(canvas, resized, dstX: x, dstY: y);
        placed.add([x, y, w, h]);
        img.drawRect(
          canvas,
          x1: x - 1,
          y1: y - 1,
          x2: x + w,
          y2: y + h,
          color: img.ColorRgb8(185, 185, 185),
          thickness: 2,
          radius: radius,
        );
      }

      // Anti-theft stamp: one band per card, centred on it and drawn last so
      // it sits on top of the card and the border.
      if (wm != null && wm.isNotEmpty) {
        for (final r in placed) {
          _WatermarkMask.build(wm, cardWidth: r[2].toDouble()).stamp(
            canvas,
            r[0] + r[2] / 2 + IdWatermark.offsetX * r[2],
            r[1] + r[3] / 2 + IdWatermark.offsetY * r[3],
          );
        }
      }

      File(outPath).writeAsBytesSync(img.encodeJpg(canvas, quality: 92));
      return outPath;
    });
  }
}
