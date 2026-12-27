import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/widgets/skeleton.dart';
import 'package:snappaper/features/home/presentation/widgets/library_skeleton.dart';

Widget _app(Widget child, {bool reduceMotion = false}) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: kAppLocalizationsDelegates,
  supportedLocales: kSupportedLocales,
  localeListResolutionCallback: resolveAppLocaleList,
  builder: (context, home) => MediaQuery(
    data: MediaQuery.of(context).copyWith(disableAnimations: reduceMotion),
    child: home!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

double _opacityOf(WidgetTester tester) => tester
    .widget<AnimatedOpacity>(
      find
          .descendant(
            of: find.byType(SkeletonGroup),
            matching: find.byType(AnimatedOpacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets('nothing is shown until the delay has passed', (tester) async {
    await tester.pumpWidget(
      _app(const SkeletonGroup(child: SkeletonBox(height: 20))),
    );
    expect(_opacityOf(tester), 0);
    await tester.pump(const Duration(milliseconds: 200));
    expect(_opacityOf(tester), 1);
  });

  testWidgets('no delay shows it at once', (tester) async {
    await tester.pumpWidget(
      _app(
        const SkeletonGroup(
          delay: Duration.zero,
          child: SkeletonBox(height: 20),
        ),
      ),
    );
    expect(_opacityOf(tester), 1);
  });

  testWidgets('with reduced motion nothing keeps animating', (tester) async {
    await tester.pumpWidget(
      _app(
        const SkeletonGroup(delay: Duration.zero, child: SkeletonLines()),
        reduceMotion: true,
      ),
    );
    await tester.pumpAndSettle(); // would never return if it kept pulsing
    expect(find.byType(SkeletonBox), findsNWidgets(6));
  });

  testWidgets('the library placeholder lays out as a list and as a grid', (
    tester,
  ) async {
    for (final grid in [false, true]) {
      await tester.pumpWidget(_app(LibrarySkeleton(grid: grid)));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull, reason: 'grid: $grid');
      expect(find.byType(Card), findsNWidgets(6));
    }
  });
}
