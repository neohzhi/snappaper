import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/widgets/editor_components.dart';
import 'package:snappaper/core/widgets/sheet_tile.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_edit_tabs.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_thumb_strip.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_toolbar.dart';
import 'package:snappaper/features/documents/presentation/widgets/tool_button.dart';
import 'package:snappaper/features/home/presentation/widgets/info_badge.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/features/scan/presentation/widgets/shot_review_sheet.dart';

Widget _app(Widget child) => MaterialApp(
  locale: const Locale('en'),
  localizationsDelegates: kAppLocalizationsDelegates,
  supportedLocales: kSupportedLocales,
  localeListResolutionCallback: resolveAppLocaleList,
  home: Scaffold(body: child),
);

void main() {
  Widget toolbar(List<String> taps, {bool enabled = true, bool pages = true}) {
    return DocumentToolbar(
      enabled: enabled,
      hasPages: pages,
      edited: false,
      signed: false,
      onAdd: () => taps.add('add'),
      onEdit: () => taps.add('edit'),
      onShare: () => taps.add('share'),
      onOpenPdf: () => taps.add('pdf'),
      onSign: () => taps.add('sign'),
    );
  }

  Future<void> tapAll(WidgetTester tester) async {
    for (final label in ['Add', 'Edit', 'Share', 'Open PDF', 'Sign']) {
      await tester.tap(find.text(label), warnIfMissed: false);
    }
  }

  testWidgets('toolbar runs each action', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(toolbar(taps)));
    await tapAll(tester);
    expect(taps, ['add', 'edit', 'share', 'pdf', 'sign']);
  });

  testWidgets('a busy toolbar does nothing', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(toolbar(taps, enabled: false)));
    await tapAll(tester);
    expect(taps, isEmpty);
  });

  testWidgets('without pages there is nothing to edit, open or sign', (
    tester,
  ) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(toolbar(taps, pages: false)));
    await tapAll(tester);
    expect(taps, ['add', 'share']);
  });

  testWidgets('edit tabs report the chosen tab', (tester) async {
    int? chosen;
    await tester.pumpWidget(
      _app(DocumentEditTabs(selected: 0, onSelected: (i) => chosen = i)),
    );
    await tester.tap(find.text('Page'));
    expect(chosen, 2);
  });

  testWidgets(
    'DocumentThumbStrip, ToolButton, and EditorToolAction expose tap & active label',
    (tester) async {
      final handle = tester.ensureSemantics();
      var thumbTapped = -1;
      var toolTapped = 0;
      var editorTapped = 0;

      await tester.pumpWidget(
        _app(
          Column(
            children: [
              DocumentThumbStrip(
                paths: const ['/missing/1.jpg', '/missing/2.jpg'],
                pending: const {},
                currentPage: 0,
                onSelected: (i) => thumbTapped = i,
              ),
              Row(
                children: [
                  ToolButton(
                    icon: Icons.edit_outlined,
                    label: 'Edit',
                    dot: true,
                    onTap: () => toolTapped++,
                  ),
                ],
              ),
              Row(
                children: [
                  EditorToolAction(
                    icon: Icons.tune_rounded,
                    label: 'Adjust',
                    dot: true,
                    onTap: () => editorTapped++,
                  ),
                ],
              ),
            ],
          ),
        ),
      );

      final thumbNode = tester.getSemantics(
        find.bySemanticsLabel('Page 2 of 2'),
      );
      expect(
        thumbNode.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      tester.semantics.tap(find.semantics.byLabel('Page 2 of 2'));
      expect(thumbTapped, 1);

      final toolNode = tester.getSemantics(
        find.bySemanticsLabel('Edit, active'),
      );
      expect(
        toolNode.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      tester.semantics.tap(find.semantics.byLabel('Edit, active'));
      expect(toolTapped, 1);

      final editorNode = tester.getSemantics(
        find.bySemanticsLabel('Adjust, active'),
      );
      expect(
        editorNode.getSemanticsData().hasAction(SemanticsAction.tap),
        isTrue,
      );
      tester.semantics.tap(find.semantics.byLabel('Adjust, active'));
      expect(editorTapped, 1);
      handle.dispose();
    },
  );

  testWidgets(
    'SheetTile uses plain leading icon and InfoBadge uses labelSmall',
    (tester) async {
      late TextTheme themeText;
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) {
              themeText = Theme.of(context).textTheme;
              return const Column(
                children: [
                  SheetTile(icon: Icons.picture_as_pdf_rounded, title: 'PDF'),
                  InfoBadge(label: '3 pages', tonal: true),
                ],
              );
            },
          ),
        ),
      );

      final tile = tester.widget<ListTile>(find.byType(ListTile));
      expect(tile.leading, isA<Icon>());

      final badgeText = tester.widget<Text>(find.text('3 pages'));
      expect(badgeText.style?.fontSize, themeText.labelSmall?.fontSize);
    },
  );

  testWidgets('ShotReviewSheet marks Page removed banner as liveRegion', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final shots = CapturedShots(
      (raw, {quad, required manual, required quadIsLive}) async =>
          throw UnimplementedError(),
    );
    addTearDown(shots.dispose);
    shots.add('/missing/shot1.jpg');

    await tester.pumpWidget(
      _app(ShotReviewSheet(shots: shots, onCrop: (_) {})),
    );
    await tester.pump();

    await tester.tap(find.byTooltip('Delete page 1'));
    await tester.pump();

    final node = tester.getSemantics(find.text('Page removed'));
    expect(node.getSemanticsData().flagsCollection.isLiveRegion, isTrue);
    handle.dispose();
  });
}
