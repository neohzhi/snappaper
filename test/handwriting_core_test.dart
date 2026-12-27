import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/image_eraser.dart';
import 'package:snappaper/core/imaging/processing/handwriting_core.dart';

const _w = 420, _h = 600;
const _paper = [236, 232, 226];
const _rule = [196, 204, 226]; // light blue ruled line
const _black = [24, 24, 30];
const _blue = [30, 60, 190];

/// A ruled notebook page (grain included), deterministic.
Uint8List _page({bool vertical = false}) {
  final px = Uint8List(_w * _h * 3);
  var seed = 12345;
  int noise() {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return (seed >> 16) % 5 - 2;
  }

  for (var y = 0; y < _h; y++) {
    for (var x = 0; x < _w; x++) {
      final isRule = vertical ? x % 30 == 0 : y % 30 == 0;
      final c = isRule ? _rule : _paper;
      final o = (y * _w + x) * 3;
      final n = noise();
      for (var k = 0; k < 3; k++) {
        px[o + k] = (c[k] + n).clamp(0, 255);
      }
    }
  }
  return px;
}

void _dot(Uint8List px, int cx, int cy, int r, List<int> c) {
  for (var y = cy - r; y <= cy + r; y++) {
    for (var x = cx - r; x <= cx + r; x++) {
      if (x < 0 || y < 0 || x >= _w || y >= _h) continue;
      if ((x - cx) * (x - cx) + (y - cy) * (y - cy) > r * r + r) continue;
      final o = (y * _w + x) * 3;
      px[o] = c[0];
      px[o + 1] = c[1];
      px[o + 2] = c[2];
    }
  }
}

/// A wavy pen line from ([x0], [y]) to [x1], 3 px thick, crossing ruled lines.
void _scribble(Uint8List px, int x0, int x1, int y, List<int> c) {
  for (var x = x0; x <= x1; x++) {
    final yy = y + (8 * math.sin(x / 9.0)).round();
    _dot(px, x, yy, 1, c);
  }
}

double _meanAbsDiff(Uint8List a, Uint8List b, int x0, int y0, int x1, int y1) {
  var s = 0.0;
  var n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final o = (y * _w + x) * 3;
      for (var k = 0; k < 3; k++) {
        s += (a[o + k] - b[o + k]).abs();
        n++;
      }
    }
  }
  return s / n;
}

void main() {
  group('HandwritingCore dark ink', () {
    test('removes black pen, keeps the ruled lines and a thick dark block', () {
      final clean = _page();
      final page = Uint8List.fromList(clean);
      _scribble(page, 40, 300, 96, _black);
      _scribble(page, 40, 260, 156, _black);
      // a thick dark block, like a finger or a photo
      for (var y = 400; y < 450; y++) {
        for (var x = 300; x < 360; x++) {
          final o = (y * _w + x) * 3;
          page[o] = 70;
          page[o + 1] = 55;
          page[o + 2] = 50;
        }
      }
      final withBlock = Uint8List.fromList(page);

      final share = HandwritingCore.clean(page, _w, _h, coloured: false);
      expect(share > 0.003, isTrue);
      expect(share < 0.25, isTrue);

      // the scribble area is back to the clean page (paper and rules), within grain
      expect(_meanAbsDiff(page, clean, 40, 80, 300, 112) < 6.0, isTrue);
      // the dark block is exactly as it was
      expect(_meanAbsDiff(page, withBlock, 300, 400, 360, 450), 0.0);
      // a ruled line crossed by the pen is joined up again
      const o = (90 * _w + 150) * 3;
      expect((page[o] - _rule[0]).abs() < 14, isTrue);
    });

    test('leaves a clean page alone', () {
      final page = _page();
      final copy = Uint8List.fromList(page);
      expect(HandwritingCore.clean(page, _w, _h, coloured: false), 0.0);
      expect(_meanAbsDiff(page, copy, 0, 0, _w, _h), 0.0);
    });

    test('leaves a dark picture alone', () {
      final page = Uint8List(_w * _h * 3);
      for (var i = 0; i < page.length; i++) {
        page[i] = 30;
      }
      final copy = Uint8List.fromList(page);
      expect(HandwritingCore.clean(page, _w, _h, coloured: false), 0.0);
      expect(_meanAbsDiff(page, copy, 0, 0, _w, _h), 0.0);
    });
  });

  group('HandwritingCore coloured ink', () {
    test('removes blue pen and leaves black pen', () {
      final clean = _page();
      final page = Uint8List.fromList(clean);
      _scribble(page, 40, 300, 96, _blue);
      _scribble(page, 40, 300, 216, _black);
      final black = Uint8List.fromList(page);

      final share = HandwritingCore.clean(page, _w, _h, coloured: true);
      expect(share > 0.002, isTrue);
      expect(_meanAbsDiff(page, clean, 40, 80, 300, 112) < 6.0, isTrue);
      // the black scribble is untouched
      expect(_meanAbsDiff(page, black, 40, 200, 300, 232), 0.0);
    });

    test(
      'removes a thin, soft-edged blue stroke, leaves a black one next to it',
      () {
        final clean = _page();
        final page = Uint8List.fromList(clean);
        void soft(int y, List<int> c) {
          for (var x = 40; x <= 300; x++) {
            final yy = y + (8 * math.sin(x / 9.0)).round();
            for (var dy = -2; dy <= 2; dy++) {
              final cover = dy.abs() == 2 ? 0.25 : (dy.abs() == 1 ? 0.6 : 0.85);
              final o = ((yy + dy) * _w + x) * 3;
              for (var k = 0; k < 3; k++) {
                page[o + k] = (page[o + k] * (1 - cover) + c[k] * cover)
                    .round();
              }
            }
          }
        }

        soft(96, _blue);
        soft(216, _black);
        final black = Uint8List.fromList(page);
        HandwritingCore.clean(page, _w, _h, coloured: true);
        expect(_meanAbsDiff(page, clean, 40, 80, 300, 112) < 6.0, isTrue);
        expect(_meanAbsDiff(page, black, 40, 200, 300, 232), 0.0);
      },
    );

    test('finds nothing on a page with black ink only', () {
      final page = _page();
      _scribble(page, 40, 300, 96, _black);
      final copy = Uint8List.fromList(page);
      expect(HandwritingCore.clean(page, _w, _h, coloured: true), 0.0);
      expect(_meanAbsDiff(page, copy, 0, 0, _w, _h), 0.0);
    });
  });

  group('HandwritingCore brushed area', () {
    test('removes pen only inside the brushed area', () {
      final clean = _page();
      final page = Uint8List.fromList(clean);
      _scribble(page, 40, 300, 96, _black); // inside the brush
      _scribble(page, 40, 300, 216, _black); // outside it
      final outside = Uint8List.fromList(page);

      final region = Uint8List(_w * _h);
      for (var y = 70; y < 125; y++) {
        for (var x = 20; x < 330; x++) {
          region[y * _w + x] = 1;
        }
      }
      final share = HandwritingCore.clean(
        page,
        _w,
        _h,
        coloured: false,
        region: region,
      );
      expect(share > 0.001, isTrue);
      expect(_meanAbsDiff(page, clean, 40, 80, 300, 112) < 6.0, isTrue);
      // the scribble outside the brush is exactly as it was
      expect(_meanAbsDiff(page, outside, 0, 150, _w, _h), 0.0);
    });

    test('takes coloured and black pen alike, but not a solid block', () {
      final page = _page();
      _scribble(page, 40, 200, 96, _blue);
      _scribble(page, 40, 200, 156, _black);
      for (var y = 100; y < 150; y++) {
        for (var x = 300; x < 360; x++) {
          final o = (y * _w + x) * 3;
          page[o] = 70;
          page[o + 1] = 55;
          page[o + 2] = 50;
        }
      }
      final block = Uint8List.fromList(page);
      final region = Uint8List(_w * _h);
      for (var y = 60; y < 200; y++) {
        for (var x = 20; x < 400; x++) {
          region[y * _w + x] = 1;
        }
      }
      HandwritingCore.clean(page, _w, _h, coloured: false, region: region);
      final clean = _page();
      expect(_meanAbsDiff(page, clean, 40, 80, 200, 112) < 6.0, isTrue);
      expect(_meanAbsDiff(page, clean, 40, 140, 200, 172) < 6.0, isTrue);
      expect(_meanAbsDiff(page, block, 300, 100, 360, 150), 0.0);
    });

    test(
      'keeps printed table lines, even a slightly tilted one, under the brush',
      () {
        final clean = _page();
        final page = Uint8List.fromList(clean);
        void px(int x, int y, List<int> c) {
          final o = (y * _w + x) * 3;
          page[o] = c[0];
          page[o + 1] = c[1];
          page[o + 2] = c[2];
        }

        const grey = [70, 70, 75];
        for (var y = 40; y < 560; y++) {
          px(200, y, grey);
          px(201, y, grey);
        }
        for (var x = 20; x < 400; x++) {
          final y = 300 + (0.02 * x).round();
          px(x, y, grey);
          px(x, y + 1, grey);
        }
        final withLines = Uint8List.fromList(page);
        _scribble(
          page,
          40,
          190,
          270,
          _black,
        ); // handwriting in a cell, left of the vertical line

        final region = Uint8List(_w * _h);
        for (var y = 240; y < 330; y++) {
          for (var x = 25; x < 380; x++) {
            region[y * _w + x] = 1;
          }
        }
        HandwritingCore.clean(page, _w, _h, coloured: false, region: region);
        // the vertical line and the tilted line are exactly as printed
        expect(_meanAbsDiff(page, withLines, 200, 240, 202, 330) < 1.0, isTrue);
        expect(_meanAbsDiff(page, withLines, 60, 300, 360, 314) < 1.0, isTrue);
        // the handwriting is gone: the cell is back to paper
        expect(_meanAbsDiff(page, withLines, 40, 255, 190, 285) < 6.0, isTrue);
      },
    );

    test('keeps vertical ruled lines on a sideways page', () {
      final clean = _page(vertical: true);
      final page = Uint8List.fromList(clean);
      // vertical wavy pen stroke crossing the ruled lines
      for (var y = 40; y <= 300; y++) {
        _dot(page, 100 + (8 * math.sin(y / 9.0)).round(), y, 1, _black);
      }
      final region = Uint8List(_w * _h);
      for (var y = 30; y < 320; y++) {
        for (var x = 70; x < 140; x++) {
          region[y * _w + x] = 1;
        }
      }
      HandwritingCore.clean(page, _w, _h, coloured: false, region: region);
      expect(_meanAbsDiff(page, clean, 70, 40, 140, 300) < 6.0, isTrue);
      // the ruled line at x = 90 runs on through the patch
      const o = (150 * _w + 90) * 3;
      expect((page[o] - _rule[0]).abs() < 14, isTrue);
    });

    test('removes dense writing on a shadow gradient', () {
      void shade(Uint8List px) {
        for (var y = 0; y < _h; y++) {
          for (var x = 0; x < _w; x++) {
            final m = 0.55 + 0.45 * x / _w;
            final o = (y * _w + x) * 3;
            for (var k = 0; k < 3; k++) {
              px[o + k] = (px[o + k] * m).round();
            }
          }
        }
      }

      final clean = _page();
      shade(clean);
      final page = _page();
      // dense, curly dark writing near the dark side (most of each patch is ink),
      // then the same shading
      for (var x = 30; x < 200; x++) {
        for (var y0 = 250; y0 <= 260; y0 += 5) {
          _dot(page, x, y0 + (2.5 * math.sin(x / 3.0 + y0)).round(), 1, _black);
        }
      }
      shade(page);
      final region = Uint8List(_w * _h);
      for (var y = 220; y < 290; y++) {
        for (var x = 20; x < 220; x++) {
          region[y * _w + x] = 1;
        }
      }
      HandwritingCore.clean(page, _w, _h, coloured: false, region: region);
      expect(_meanAbsDiff(page, clean, 30, 245, 200, 265) < 6.0, isTrue);
    });

    test('takes an underline drawn inside the brush but keeps a printed line that carries on', () {
      final clean = _page();
      final page = Uint8List.fromList(clean);
      void line(int x0, int x1, int y, List<int> c) {
        for (var x = x0; x <= x1; x++) {
          for (var dy = 0; dy < 3; dy++) {
            final o = ((y + dy) * _w + x) * 3;
            page[o] = c[0];
            page[o + 1] = c[1];
            page[o + 2] = c[2];
          }
        }
      }

      line(20, 400, 301, [
        70,
        70,
        75,
      ]); // printed: runs past the brush on both sides
      line(
        60,
        250,
        201,
        _black,
      ); // handwritten underline, starts and ends inside
      final printed = Uint8List.fromList(page);
      final region = Uint8List(_w * _h);
      for (var y = 180; y < 320; y++) {
        for (var x = 40; x < 330; x++) {
          region[y * _w + x] = 1;
        }
      }
      HandwritingCore.clean(page, _w, _h, coloured: false, region: region);
      expect(_meanAbsDiff(page, printed, 60, 300, 320, 305), 0.0);
      expect(_meanAbsDiff(page, clean, 60, 198, 250, 206) < 6.0, isTrue);
    });

    test('a brush over clean paper changes nothing', () {
      final page = _page();
      final copy = Uint8List.fromList(page);
      final region = Uint8List(_w * _h);
      for (var y = 60; y < 200; y++) {
        for (var x = 20; x < 400; x++) {
          region[y * _w + x] = 1;
        }
      }
      expect(
        HandwritingCore.clean(page, _w, _h, coloured: false, region: region),
        0.0,
      );
      expect(_meanAbsDiff(page, copy, 0, 0, _w, _h), 0.0);
    });
  });

  group('ImageEraser pen only brush', () {
    test('removes pen under the brush and reports it, leaves the rest', () {
      final clean = _page();
      final bytes = Uint8List.fromList(clean);
      _scribble(bytes, 40, 300, 96, _black);
      _scribble(bytes, 40, 300, 216, _black);
      final image = img.Image.fromBytes(
        width: _w,
        height: _h,
        bytes: bytes.buffer,
        numChannels: 3,
      );
      final outside = Uint8List.fromList(bytes);

      final share = ImageEraser.applyStrokesInPlace(image, [
        const EraseStroke(
          points: [(x: 20 / _w, y: 96 / _h), (x: 330 / _w, y: 96 / _h)],
          strokeWidth: 60 / _w,
          inkOnly: true,
        ),
      ]);
      final after = image.buffer.asUint8List(
        image.data!.toUint8List().offsetInBytes,
        _w * _h * 3,
      );
      expect(share > 0.001, isTrue);
      expect(_meanAbsDiff(after, clean, 40, 80, 300, 112) < 6.0, isTrue);
      expect(_meanAbsDiff(after, outside, 0, 150, _w, _h), 0.0);
    });

    test('a brush over clean paper reports nothing', () {
      final bytes = _page();
      final image = img.Image.fromBytes(
        width: _w,
        height: _h,
        bytes: bytes.buffer,
        numChannels: 3,
      );
      final share = ImageEraser.applyStrokesInPlace(image, [
        const EraseStroke(
          points: [(x: 0.5, y: 0.5)],
          strokeWidth: 0.2,
          inkOnly: true,
        ),
      ]);
      expect(share, 0.0);
    });
  });
}
