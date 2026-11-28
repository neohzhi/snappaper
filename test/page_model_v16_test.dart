import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';

void main() {
  const sq = [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0];

  group('PageModelPost.quadIou', () {
    test('identical quads overlap fully', () {
      expect(PageModelPost.quadIou(sq, sq), closeTo(1.0, 1e-9));
    });
    test('half of the square gives 0.5', () {
      expect(
        PageModelPost.quadIou(sq, const [
          0.0,
          0.0,
          0.5,
          0.0,
          0.5,
          1.0,
          0.0,
          1.0,
        ]),
        closeTo(0.5, 0.01),
      );
    });
    test('disjoint quads and bad input give 0', () {
      expect(
        PageModelPost.quadIou(sq, const [
          2.0,
          2.0,
          3.0,
          2.0,
          3.0,
          3.0,
          2.0,
          3.0,
        ]),
        0,
      );
      expect(PageModelPost.quadIou(sq, const [0.0, 0.0, 1.0]), 0);
    });
    test('the starting corner does not matter', () {
      expect(
        PageModelPost.quadIou(sq, const [
          1.0,
          0.0,
          1.0,
          1.0,
          0.0,
          1.0,
          0.0,
          0.0,
        ]),
        closeTo(1.0, 1e-9),
      );
    });
  });

  group('zoom window', () {
    test('widens the bounding box by the margin on each side', () {
      final w = PageModelPost.zoomWindow(const [
        0.2,
        0.2,
        0.6,
        0.2,
        0.6,
        0.8,
        0.2,
        0.8,
      ]);
      expect(w.x0, closeTo(0.168, 1e-9));
      expect(w.x1, closeTo(0.632, 1e-9));
      expect(w.y0, closeTo(0.152, 1e-9));
      expect(w.y1, closeTo(0.848, 1e-9));
    });
    test('is clamped to the photo', () {
      final w = PageModelPost.zoomWindow(sq);
      expect([w.x0, w.y0, w.x1, w.y1], [0.0, 0.0, 1.0, 1.0]);
    });
    test('fromCrop maps crop coordinates back to the photo', () {
      final b = PageModelPost.fromCrop(
        const [0.0, 0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0],
        100,
        50,
        200,
        100,
        1000,
        500,
      );
      expect(b[0], closeTo(0.1, 1e-9));
      expect(b[2], closeTo(0.3, 1e-9));
      expect(b[5], closeTo(0.3, 1e-9));
    });
  });

  group('PageModelGate.modelWins', () {
    test('doubtful or missing fused outline: the model wins', () {
      expect(PageModelGate.modelWins(0.2, 0.99), isTrue);
      expect(PageModelGate.modelWins(null, null), isTrue);
    });
    test('confident fused outline: only a clear disagreement overrules it', () {
      expect(PageModelGate.modelWins(0.9, 0.85), isFalse);
      expect(PageModelGate.modelWins(0.9, 0.79), isTrue);
    });
  });
}
