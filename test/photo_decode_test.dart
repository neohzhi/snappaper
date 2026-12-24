import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/photo_decode.dart';

/// A flat-colour JPEG of [w] x [h] (cheap to make, even for a wide one).
Uint8List _jpeg(int w, int h, {int? orientation}) {
  final im = img.Image(width: w, height: h, numChannels: 3);
  img.fill(im, color: img.ColorRgb8(200, 190, 180));
  if (orientation != null) im.exif.imageIfd.orientation = orientation;
  return Uint8List.fromList(img.encodeJpg(im, quality: 85));
}

void main() {
  group('PhotoDecode.scaleFor', () {
    test('12 MP and 24 MP photos stay at full size', () {
      expect(PhotoDecode.scaleFor(4000, 3000), 1);
      expect(PhotoDecode.scaleFor(3000, 4000), 1);
      expect(PhotoDecode.scaleFor(5712, 4284), 1);
      expect(PhotoDecode.scaleFor(6999, 100), 1);
    });
    test('50 MP photos are decoded at half size, 200 MP at a quarter', () {
      expect(PhotoDecode.scaleFor(8160, 6120), 2);
      expect(PhotoDecode.scaleFor(6120, 8160), 2);
      expect(PhotoDecode.scaleFor(7000, 100), 2);
      expect(PhotoDecode.scaleFor(13999, 10), 2);
      expect(PhotoDecode.scaleFor(16000, 12000), 4);
    });
  });

  group('PhotoDecode.decode', () {
    test(
      'a very wide JPEG is decoded at half size and reports its real size',
      () {
        final p = PhotoDecode.decode(_jpeg(7000, 400))!;
        expect(p.scale, 2);
        expect(p.image.width, 3500);
        expect(p.image.height, 200);
        expect(p.fullWidth, 7000);
        expect(p.fullHeight, 400);
        expect(p.megapixels.round(), 3);
      },
    );

    test('a normal JPEG is decoded at full size', () {
      final p = PhotoDecode.decode(_jpeg(4000, 300))!;
      expect(p.scale, 1);
      expect(p.image.width, 4000);
      expect(p.fullWidth, 4000);
    });

    test('allowScale false always gives full size', () {
      final p = PhotoDecode.decode(_jpeg(7000, 400), allowScale: false)!;
      expect(p.scale, 1);
      expect(p.image.width, 7000);
    });

    test('EXIF orientation survives the half-size decode', () {
      final p = PhotoDecode.decode(_jpeg(7000, 400, orientation: 6))!;
      expect(p.scale, 2);
      final upright = img.bakeOrientation(p.image);
      expect(upright.width, 200);
      expect(upright.height, 3500);
    });

    test('other formats and bad data', () {
      final png = Uint8List.fromList(
        img.encodePng(img.Image(width: 50, height: 40)),
      );
      final p = PhotoDecode.decode(png)!;
      expect(p.scale, 1);
      expect(p.image.width, 50);
      expect(PhotoDecode.decode(Uint8List.fromList([1, 2, 3, 4, 5])), isNull);
    });
  });

  group('PhotoDecode page size', () {
    test('quadLongSide measures the page in pixels', () {
      final full = [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0];
      expect(PhotoDecode.quadLongSide(full, 1000, 500), 1000.0);
      final inner = [0.25, 0.25, 0.75, 0.25, 0.75, 0.75, 0.25, 0.75];
      expect(PhotoDecode.quadLongSide(inner, 1000, 500), 500.0);
    });

    test('only a half-size photo with a small page is redone', () {
      final half = PhotoDecode.decode(_jpeg(7000, 400))!;
      expect(PhotoDecode.needsFullSize(half, 2000), isTrue);
      expect(PhotoDecode.needsFullSize(half, 2400), isFalse);
      final full = PhotoDecode.decode(_jpeg(4000, 300))!;
      expect(PhotoDecode.needsFullSize(full, 100), isFalse);
    });
  });
}
