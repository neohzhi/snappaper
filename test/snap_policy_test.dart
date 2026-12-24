import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:snappaper/core/imaging/processing/perspective_crop.dart';

void main() {
  tearDown(() => PerspectiveCrop.snapModelOutlines = false);

  final photo = img.Image(width: 64, height: 64);
  const model = <double>[0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9];

  test('the model outline is not snapped to edges by default', () {
    expect(PerspectiveCrop.snapModelOutlines, isFalse);
    // The very same list comes back: nothing was run on the photo.
    expect(
      identical(PerspectiveCrop.finishModelOutline(photo, model), model),
      isTrue,
    );
  });

  test('with the switch on the snap path runs and still gives 8 numbers', () {
    PerspectiveCrop.snapModelOutlines = true;
    final out = PerspectiveCrop.finishModelOutline(photo, model);
    expect(out.length, 8);
    expect(out.every((v) => v.isFinite), isTrue);
  });

  test('the measuring primitive is unchanged by the switch', () {
    // The benchmark pairs call snapModelOutline directly; it must work with
    // the app switch off, or "Does snapping help?" could not be measured.
    expect(PerspectiveCrop.snapModelOutlines, isFalse);
    expect(PerspectiveCrop.snapModelOutline(photo, model).length, 8);
  });
}
