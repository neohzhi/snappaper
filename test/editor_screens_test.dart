import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/widgets/double_tap_zoom_viewer.dart';
import 'package:snappaper/core/widgets/editor_components.dart';

Future<void> _openGuarded(
  WidgetTester tester, {
  required bool dirty,
  bool busy = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => DiscardGuard(
                    dirty: dirty,
                    busy: busy,
                    child: const Scaffold(body: Text('editor')),
                  ),
                ),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
}

void main() {
  group('DiscardGuard', () {
    testWidgets('asks before throwing unsaved work away', (tester) async {
      await _openGuarded(tester, dirty: true);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Discard changes?'), findsOneWidget);

      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('editor'), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Discard'));
      await tester.pumpAndSettle();
      expect(find.text('editor'), findsNothing);
    });

    testWidgets('leaves at once when nothing changed', (tester) async {
      await _openGuarded(tester, dirty: false);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('editor'), findsNothing);
      expect(find.text('Discard changes?'), findsNothing);
    });

    testWidgets('ignores back while something is saving', (tester) async {
      await _openGuarded(tester, dirty: false, busy: true);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('editor'), findsOneWidget);
      expect(find.text('Discard changes?'), findsNothing);
    });
  });

  testWidgets('double-tap zooms in and a second double-tap resets', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Center(
          child: SizedBox(
            width: 400,
            height: 600,
            child: DoubleTapZoomViewer(
              child: SizedBox.expand(child: ColoredBox(color: Colors.grey)),
            ),
          ),
        ),
      ),
    );
    double scale() => tester
        .widget<InteractiveViewer>(find.byType(InteractiveViewer))
        .transformationController!
        .value
        .getMaxScaleOnAxis();

    const spot = Offset(400, 300);
    await tester.tapAt(spot);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(spot);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(2.5, 0.01));

    await tester.tapAt(spot);
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tapAt(spot);
    await tester.pumpAndSettle();
    expect(scale(), closeTo(1.0, 0.01));
  });
}
