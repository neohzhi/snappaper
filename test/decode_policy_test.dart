import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/photo_decode.dart';

DecodedPhoto _photo(int scale) => DecodedPhoto(
  image: img.Image(width: 1, height: 1),
  scale: scale,
  fullWidth: 4000,
  fullHeight: 3000,
);

void main() {
  group('DecodePolicy.accurate', () {
    test(
      'a 12 MP photo is decoded in full, 50 MP and up at a smaller size',
      () {
        expect(DecodePolicy.accurate.scaleFor(4000, 3000), 1);
        expect(DecodePolicy.accurate.scaleFor(8160, 6120), 2);
        expect(DecodePolicy.accurate.scaleFor(15000, 10000), 4);
        expect(PhotoDecode.scaleFor(4000, 3000), 1);
      },
    );

    test('a page found small at the decoded size is redone at full size', () {
      expect(DecodePolicy.accurate.needsFullSize(_photo(2), 1900), isTrue);
      expect(DecodePolicy.accurate.needsFullSize(_photo(2), 2300), isFalse);
      // A photo decoded in full is never redone.
      expect(DecodePolicy.accurate.needsFullSize(_photo(1), 100), isFalse);
      expect(PhotoDecode.needsFullSize(_photo(2), 2100), isTrue);
    });
  });

  group('DecodePolicy.preview', () {
    test('12 MP photos get a half-size preview, smaller ones are whole', () {
      expect(DecodePolicy.preview.scaleFor(4000, 3000), 2);
      expect(DecodePolicy.preview.scaleFor(3599, 2000), 1);
      expect(DecodePolicy.preview.scaleFor(15000, 10000), 4);
    });

    test('a page that is small in the preview is looked for again', () {
      expect(DecodePolicy.preview.needsFullSize(_photo(2), 1900), isFalse);
      expect(DecodePolicy.preview.needsFullSize(_photo(2), 900), isTrue);
      expect(DecodePolicy.preview.needsFullSize(_photo(1), 100), isFalse);
    });
  });
}
