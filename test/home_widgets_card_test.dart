import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/features/widgets/presentation/home_widgets_card.dart';

class _FakeBridge extends HomeWidgetBridge {
  _FakeBridge({this.pinAnswer = true, Set<HomeWidgetKind>? placed})
    : placed = placed ?? {};

  bool pinAnswer;
  Set<HomeWidgetKind>? placed;
  final List<HomeWidgetKind> requests = [];

  @override
  Future<bool> canPin() async => true;

  @override
  Future<bool> requestPin(HomeWidgetKind kind) async {
    requests.add(kind);
    return pinAnswer;
  }

  @override
  Future<Set<HomeWidgetKind>?> placedKinds() async => placed;
}

Future<void> _pump(WidgetTester tester, _FakeBridge bridge) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [homeWidgetBridgeProvider.overrideWithValue(bridge)],
      child: const MaterialApp(
        locale: Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        home: Scaffold(body: SingleChildScrollView(child: HomeWidgetsCard())),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  tearDown(() => HomeWidgetsCard.giveUpAfter = const Duration(seconds: 30));

  testWidgets('rows show only titles, no description lines', (tester) async {
    await _pump(tester, _FakeBridge());
    expect(find.text('Quick scan'), findsOneWidget);
    expect(find.text('Library'), findsOneWidget);
    expect(find.text('Recent scans'), findsOneWidget);
    expect(find.textContaining('Document count'), findsNothing);
  });

  testWidgets('a placed widget shows Added and ignores taps', (tester) async {
    final bridge = _FakeBridge(placed: {HomeWidgetKind.library});
    await _pump(tester, bridge);
    expect(find.text('Added'), findsOneWidget);

    await tester.tap(find.text('Library'));
    await tester.pump();
    expect(bridge.requests, isEmpty);
  });

  testWidgets('a second tap while confirming sends no second request', (
    tester,
  ) async {
    final bridge = _FakeBridge();
    await _pump(tester, bridge);

    await tester.tap(find.text('Quick scan'));
    await tester.pump();
    expect(find.byType(CircularProgressIndicator), findsOneWidget);

    await tester.tap(find.text('Quick scan'));
    await tester.pump();
    expect(bridge.requests, [HomeWidgetKind.quick]);
    await tester.pump(HomeWidgetsCard.giveUpAfter);
  });

  testWidgets('a declined prompt frees the row without a message', (
    tester,
  ) async {
    HomeWidgetsCard.giveUpAfter = const Duration(milliseconds: 100);
    await _pump(tester, _FakeBridge());

    await tester.tap(find.text('Recent scans'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsNothing);
    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.byIcon(Icons.add_circle_outline), findsNWidgets(3));
  });

  testWidgets('a launcher that refuses frees the row', (tester) async {
    await _pump(tester, _FakeBridge(pinAnswer: false));

    await tester.tap(find.text('Library'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    // Let the AppSnack auto-dismiss and watchdog timers finish before teardown.
    await tester.pump(const Duration(seconds: 6));
    await tester.pumpAndSettle();
  });
}
