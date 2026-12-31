import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/tools/application/tool_pins_controller.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/manage_shortcuts_screen.dart';

Future<SharedPreferences> _prefs([Map<String, Object> initial = const {}]) {
  SharedPreferences.setMockInitialValues(initial);
  return SharedPreferences.getInstance();
}

ProviderContainer _container(SharedPreferences prefs) {
  final c = ProviderContainer(
    overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
  );
  addTearDown(c.dispose);
  return c;
}

void main() {
  group('ToolPinsController.sanitize', () {
    test('nothing saved gives the default row', () {
      expect(ToolPinsController.sanitize(null), AppTools.defaultPinned);
    });

    test('a saved empty row stays empty', () {
      expect(ToolPinsController.sanitize(const []), isEmpty);
    });

    test('drops unknown tools and repeats, keeps order', () {
      expect(ToolPinsController.sanitize(['crop', 'gone', 'crop', 'sign']), [
        ToolId.crop,
        ToolId.sign,
      ]);
    });

    test('never more than the row holds', () {
      final all = [for (final t in AppTools.all) t.id.name];
      expect(ToolPinsController.sanitize(all).length, AppTools.maxPinned);
    });
  });

  group('ToolPinsController', () {
    test('starts with the default row', () async {
      final c = _container(await _prefs());
      expect(c.read(toolPinsProvider), AppTools.defaultPinned);
      expect(c.read(toolPinsProvider.notifier).isDefault, isTrue);
    });

    test('add / remove respect the limit and repeats', () async {
      final c = _container(await _prefs());
      final pins = c.read(toolPinsProvider.notifier);
      expect(c.read(toolPinsProvider).length, 3, reason: 'default is 3 + More');
      // Fill the row: 7 shortcuts, then More tools makes 8.
      for (final id in [
        ToolId.sign,
        ToolId.eraser,
        ToolId.crop,
        ToolId.filter,
      ]) {
        expect(pins.add(id), isTrue);
      }
      expect(c.read(toolPinsProvider).length, AppTools.maxPinned);
      expect(pins.isFull, isTrue);
      expect(pins.add(ToolId.adjust), isFalse, reason: 'row is full');
      expect(pins.add(ToolId.crop), isFalse, reason: 'already there');

      pins.remove(ToolId.idCard);
      expect(pins.isFull, isFalse);
      expect(pins.add(ToolId.adjust), isTrue);
      expect(c.read(toolPinsProvider).last, ToolId.adjust);
      expect(pins.isDefault, isFalse);
    });

    test(
      'reorder follows onReorderItem (newIndex is the final position)',
      () async {
        final c = _container(await _prefs());
        final pins = c.read(toolPinsProvider.notifier);
        // [importFile, imagesToPdf, idCard]: move the first to second place.
        pins.reorder(0, 1);
        expect(c.read(toolPinsProvider), [
          ToolId.imagesToPdf,
          ToolId.importFile,
          ToolId.idCard,
        ]);
        // Drag the last to the start.
        pins.reorder(2, 0);
        expect(c.read(toolPinsProvider).first, ToolId.idCard);
        // Out-of-range source is ignored; an oversized target goes to the end.
        pins.reorder(9, 0);
        expect(c.read(toolPinsProvider).length, 3);
        pins.reorder(0, 99);
        expect(c.read(toolPinsProvider).last, ToolId.idCard);
      },
    );

    test('is remembered, and reset restores the default', () async {
      final prefs = await _prefs();
      final first = _container(prefs);
      first.read(toolPinsProvider.notifier)
        ..remove(ToolId.idCard)
        ..add(ToolId.sign);

      final second = _container(prefs);
      expect(second.read(toolPinsProvider), [
        ToolId.importFile,
        ToolId.imagesToPdf,
        ToolId.sign,
      ]);
      second.read(toolPinsProvider.notifier).reset();
      expect(second.read(toolPinsProvider), AppTools.defaultPinned);
      expect(_container(prefs).read(toolPinsProvider), AppTools.defaultPinned);
    });
  });

  group('ManageShortcutsScreen', () {
    Future<ProviderContainer> pump(WidgetTester t) async {
      t.view.physicalSize = const Size(800, 3000);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final prefs = await _prefs();
      final container = _container(prefs);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: kAppLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            localeListResolutionCallback: resolveAppLocaleList,
            theme: AppTheme.light(),
            home: const ManageShortcutsScreen(),
          ),
        ),
      );
      return container;
    }

    testWidgets('full row: adding says so; removing frees a slot', (t) async {
      final c = await pump(t);
      expect(find.text('In Quick tools (3 of 7)'), findsOneWidget);
      final pins = c.read(toolPinsProvider.notifier);
      for (final id in [
        ToolId.sign,
        ToolId.eraser,
        ToolId.crop,
        ToolId.filter,
      ]) {
        pins.add(id);
      }
      await t.pumpAndSettle();
      expect(find.text('In Quick tools (7 of 7)'), findsOneWidget);
      expect(
        find.text('Quick tools is full. Remove one to add another.'),
        findsOneWidget,
      );

      await t.tap(find.byTooltip('Add Adjust to Quick tools'));
      await t.pump();
      expect(c.read(toolPinsProvider).length, 7);
      expect(
        find.text('Quick tools is full. Remove one first.'),
        findsOneWidget,
      );

      await t.tap(find.byTooltip('Remove Import file from Quick tools'));
      await t.pumpAndSettle();
      expect(find.text('In Quick tools (6 of 7)'), findsOneWidget);
      expect(find.byKey(const ValueKey('add-importFile')), findsOneWidget);

      await t.tap(find.byTooltip('Add Adjust to Quick tools'));
      await t.pumpAndSettle();
      expect(c.read(toolPinsProvider), contains(ToolId.adjust));
      // Let the AppSnack auto-dismiss and watchdog timers finish before teardown.
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    });

    testWidgets('Reset is off until something changed, then restores', (
      t,
    ) async {
      final c = await pump(t);
      TextButton reset() =>
          t.widget<TextButton>(find.widgetWithText(TextButton, 'Reset'));
      expect(reset().onPressed, isNull);

      await t.tap(find.byTooltip('Remove ID card from Quick tools'));
      await t.pumpAndSettle();
      expect(reset().onPressed, isNotNull);

      await t.tap(find.widgetWithText(TextButton, 'Reset'));
      await t.pumpAndSettle();
      expect(c.read(toolPinsProvider), AppTools.defaultPinned);
      expect(reset().onPressed, isNull);
      // Let the AppSnack auto-dismiss and watchdog timers finish before teardown.
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
    });

    testWidgets('an empty row says only More tools is shown', (t) async {
      final c = await pump(t);
      for (final id in [...c.read(toolPinsProvider)]) {
        c.read(toolPinsProvider.notifier).remove(id);
      }
      await t.pumpAndSettle();
      expect(find.text('Only More tools is shown.'), findsOneWidget);
    });

    testWidgets('preview strip scrolls horizontally without triggering taps', (
      t,
    ) async {
      t.view.physicalSize = const Size(360, 800);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final prefs = await _prefs();
      final c = _container(prefs);
      final pins = c.read(toolPinsProvider.notifier);
      for (final id in [
        ToolId.sign,
        ToolId.eraser,
        ToolId.crop,
        ToolId.filter,
      ]) {
        pins.add(id);
      }
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: MaterialApp(
            locale: const Locale('en'),
            localizationsDelegates: kAppLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            localeListResolutionCallback: resolveAppLocaleList,
            theme: AppTheme.light(),
            home: const ManageShortcutsScreen(),
          ),
        ),
      );
      await t.pumpAndSettle();

      final previewScroll = find.byType(SingleChildScrollView);
      final scrollableState = t.state<ScrollableState>(
        find.descendant(of: previewScroll, matching: find.byType(Scrollable)),
      );
      expect(scrollableState.position.maxScrollExtent, greaterThan(0));
      expect(scrollableState.position.pixels, 0);

      await t.drag(previewScroll, const Offset(-200, 0));
      await t.pumpAndSettle();
      expect(scrollableState.position.pixels, greaterThan(0));
    });
  });
}
