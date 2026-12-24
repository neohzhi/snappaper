import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

void main() {
  // The phone cuts the page from the full photo and Dart only works out how big
  // the page is; it must agree with what warpImage has always produced.
  group('warpSize', () {
    final quads = <String, List<double>>{
      'upright page': [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9],
      'tilted page': [0.15, 0.08, 0.92, 0.18, 0.85, 0.93, 0.07, 0.8],
      'trapezoid (shot from the side)': [
        0.2,
        0.1,
        0.8,
        0.15,
        0.95,
        0.9,
        0.05,
        0.85,
      ],
      'almost the whole photo': [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0],
    };
    final photos = <(int, int)>[(400, 300), (300, 400), (3000, 2000)];

    for (final photo in photos) {
      quads.forEach((name, q) {
        test('$name, photo ${photo.$1} x ${photo.$2}', () {
          final src = img.Image(width: photo.$1, height: photo.$2);
          final real = PerspectiveCrop.warpImage(src, q);
          final size = PerspectiveCrop.warpSize(q, photo.$1, photo.$2);
          expect((size.width, size.height), (real.width, real.height));
        });
      });
    }

    test('a page is never bigger than 2600 px on the long side', () {
      final size = PerspectiveCrop.warpSize(
        [0, 0, 1, 0, 1, 1, 0, 1].map((e) => e.toDouble()).toList(),
        6000,
        4000,
      );
      expect(size.width, 2600);
      expect(size.height, 1733);
    });

    test('a tiny area is refused as warpImage refuses it', () {
      const tiny = [0.5, 0.5, 0.501, 0.5, 0.501, 0.501, 0.5, 0.501];
      expect(
        () => PerspectiveCrop.warpSize(tiny, 400, 300),
        throwsA(isA<FormatException>()),
      );
    });

    test('the size follows the photo it is given, not a smaller copy', () {
      const q = [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9];
      final full = PerspectiveCrop.warpSize(q, 2000, 1500);
      final half = PerspectiveCrop.warpSize(q, 1000, 750);
      expect(full.width, 2 * half.width);
      expect(full.height, 2 * half.height);
    });
  });
}
