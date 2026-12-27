import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';
import 'package:snappaper/features/tools/presentation/more_tools_screen.dart';
import 'package:snappaper/features/tools/presentation/tools_grid.dart';

Widget _host(Widget child, {double textScale = 1, Brightness? dark}) {
  return MaterialApp(
    locale: const Locale('en'),
    localizationsDelegates: kAppLocalizationsDelegates,
    supportedLocales: kSupportedLocales,
    localeListResolutionCallback: resolveAppLocaleList,
    theme: dark == Brightness.dark ? AppTheme.dark() : AppTheme.light(),
    builder: (context, c) => MediaQuery(
      data: MediaQuery.of(context)
          .copyWith(textScaler: TextScaler.linear(textScale)),
      child: c!,
    ),
    home: Scaffold(body: SingleChildScrollView(child: child)),
  );
}

void main() {
  testWidgets('shows the pinned tools plus More in one row', (t) async {
    await t.pumpWidget(
      _host(
        ToolsGrid(tools: AppTools.gridTools, onTool: (_) {}, onMore: () {}),
      ),
    );
    final tiles = find.byType(InkWell);
    expect(tiles, findsNWidgets(AppTools.gridTools.length + 1));
    expect(find.text('More tools'), findsOneWidget);
    // The default row is a single line.
    final tops = {
      for (final e in tiles.evaluate())
        (t.getTopLeft(find.byWidget(e.widget)).dy).round(),
    };
    expect(tops.length, 1);
  });

  testWidgets('seven shortcuts plus More fill two rows of four', (t) async {
    await t.pumpWidget(
      _host(
        ToolsGrid(
          tools: AppTools.all.take(AppTools.maxPinned).toList(),
          onTool: (_) {},
          onMore: () {},
        ),
      ),
    );
    final tiles = find.byType(InkWell);
    expect(tiles, findsNWidgets(8));
    final tops = {
      for (final e in tiles.evaluate())
        t.getTopLeft(find.byWidget(e.widget)).dy.round(),
    };
    expect(tops.length, 2);
    expect(find.text('More tools'), findsOneWidget);
  });

  testWidgets('extra tools never push More out or add a third row', (t) async {
    await t.pumpWidget(
      _host(
        ToolsGrid(
          tools: AppTools.all + AppTools.all,
          onTool: (_) {},
          onMore: () {},
        ),
      ),
    );
    expect(find.text('More tools'), findsOneWidget);
    expect(
      find.byType(InkWell),
      findsNWidgets(AppTools.gridColumns * AppTools.gridMaxRows),
    );
    expect(AppTools.maxPinned, 7);
  });

  testWidgets('does not overflow at 2x text size, in dark mode', (t) async {
    await t.pumpWidget(
      _host(
        ToolsGrid(tools: AppTools.gridTools, onTool: (_) {}, onMore: () {}),
        textScale: 2,
        dark: Brightness.dark,
      ),
    );
    expect(t.takeException(), isNull);
  });

  testWidgets('tapping a tile reports its id; disabled tiles ignore taps', (
    t,
  ) async {
    final tapped = <ToolId>[];
    var more = 0;
    Widget grid({required bool enabled}) => _host(
      ToolsGrid(
        tools: AppTools.gridTools,
        enabled: enabled,
        onTool: tapped.add,
        onMore: () => more++,
      ),
    );
    await t.pumpWidget(grid(enabled: true));
    await t.tap(find.text('Import file'));
    expect(tapped, [ToolId.importFile]);

    await t.pumpWidget(grid(enabled: false));
    await t.tap(find.text('Import file'));
    expect(tapped, [ToolId.importFile], reason: 'disabled tile still fired');
    // More stays usable while a job runs.
    await t.tap(find.text('More tools'));
    expect(more, 1);
  });

  testWidgets('tiles are announced as buttons with their label', (t) async {
    final handle = t.ensureSemantics();
    await t.pumpWidget(
      _host(
        ToolsGrid(tools: AppTools.gridTools, onTool: (_) {}, onMore: () {}),
      ),
    );
    expect(find.bySemanticsLabel('Quick tools'), findsOneWidget);
    expect(
      t.getSemantics(find.byKey(const ValueKey('tool-importFile'))),
      isSemantics(
        label: 'Import file',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
    );
    handle.dispose();
  });

  testWidgets('More tools lists every tool under a heading and returns it', (
    t,
  ) async {
    // Tall enough that the lazy list builds every row.
    t.view.physicalSize = const Size(800, 3000);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    ToolId? result;
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        theme: AppTheme.light(),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async =>
                  result = await MoreToolsScreen.open(context),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await t.tap(find.text('open'));
    await t.pumpAndSettle();

    for (final s in ToolSection.values) {
      // A section without tools (Edit, for now) is not drawn.
      expect(
        find.text(s.label),
        AppTools.inSection(s).isEmpty ? findsNothing : findsOneWidget,
      );
    }
    for (final tool in AppTools.all) {
      expect(find.text(tool.label), findsOneWidget, reason: tool.label);
    }
    await t.tap(find.text('Word to PDF'));
    await t.pumpAndSettle();
    expect(result, ToolId.wordToPdf);
  });
}
