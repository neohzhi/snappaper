import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/page_model_post.dart';

void main() {
  test('the zoom pass is skipped only for a confident fused outline the model agrees with', () {
    bool skips(double? conf, double iou) =>
        !PageModelGate.shouldUseModel(conf) && iou >= PageModelGate.zoomSkipIou;
    expect(skips(0.9, 0.95), isTrue);
    expect(
      skips(0.9, 0.85),
      isFalse,
    ); // disagrees: the zoomed outline may overrule it
    expect(
      skips(0.3, 0.99),
      isFalse,
    ); // doubtful fused outline: the model decides
    expect(skips(null, 0.99), isFalse); // no measurable fused outline
    // whenever the pass is skipped, the full rule keeps the fused outline too
    expect(PageModelGate.modelWins(0.9, PageModelGate.zoomSkipIou), isFalse);
  });
}
