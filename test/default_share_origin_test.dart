import 'dart:ui' show Offset, Size;

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/utils/default_share_origin.dart';

void main() {
  testWidgets('anchors the iPad share popover to the centre of the screen', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = const Size(1600, 1200);
    addTearDown(tester.view.reset);

    final rect = defaultShareOrigin(tester.view);

    expect(rect, isNotNull);
    expect(rect!.center, const Offset(400, 300));
    expect(rect.isEmpty, isFalse, reason: 'iPad rejects an empty rectangle');
  });

  testWidgets('has no anchor before there is a window size', (tester) async {
    tester.view.physicalSize = Size.zero;
    addTearDown(tester.view.reset);

    expect(defaultShareOrigin(tester.view), isNull);
  });
}
