import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/detection/outline_review.dart';

void main() {
  test('flags unsure, missing and unmeasured outlines', () {
    expect(OutlineReview.needsReview(found: true, confidence: 0.08), isTrue);
    expect(OutlineReview.needsReview(found: true, confidence: 0.199), isTrue);
    expect(OutlineReview.needsReview(found: true, confidence: null), isTrue);
    expect(
      OutlineReview.needsReview(found: true, confidence: double.nan),
      isTrue,
    );
    expect(OutlineReview.needsReview(found: false, confidence: 0.9), isTrue);
  });

  test('trusts outlines at or above the threshold', () {
    expect(
      OutlineReview.needsReview(
        found: true,
        confidence: OutlineReview.threshold,
      ),
      isFalse,
    );
    expect(OutlineReview.needsReview(found: true, confidence: 0.45), isFalse);
    expect(OutlineReview.needsReview(found: true, confidence: 1.0), isFalse);
  });

  test('messages differ for found and not found', () {
    expect(
      OutlineReview.message(found: true),
      isNot(OutlineReview.message(found: false)),
    );
  });
}
