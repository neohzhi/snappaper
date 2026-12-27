import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/documents/presentation/widgets/zoomable_page.dart';

void main() {
  testWidgets('reports two fingers down so the pager can stop swiping', (
    tester,
  ) async {
    final multi = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        home: SizedBox(
          width: 400,
          height: 600,
          child: ZoomablePage(
            path: '/does/not/exist.jpg',
            onZoomChanged: (_) {},
            onMultiTouchChanged: multi.add,
          ),
        ),
      ),
    );

    final first = await tester.startGesture(const Offset(100, 200));
    expect(multi, isEmpty, reason: 'one finger is not a pinch');
    final second = await tester.startGesture(const Offset(220, 300));
    expect(multi, [true]);
    await second.up();
    expect(multi, [true, false]);
    await first.up();
    // Let the skeleton delay timer settle before teardown.
    await tester.pump(const Duration(milliseconds: 300));
  });
}
