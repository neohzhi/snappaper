import 'dart:ui' show Tristate;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/providers/shared_preferences_provider.dart';
import 'package:snappaper/features/documents/application/documents_controller.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/application/home_providers.dart';
import 'package:snappaper/features/home/application/library_view_controller.dart';
import 'package:snappaper/features/home/presentation/home_screen.dart';
import 'package:snappaper/features/home/presentation/widgets/document_card.dart';
import 'package:snappaper/features/home/presentation/widgets/library_skeleton.dart';
import 'package:snappaper/features/tools/presentation/tools_grid.dart';
import 'package:snappaper/features/widgets/application/widget_providers.dart';
import 'package:snappaper/features/widgets/data/widget_bridge.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

class _FakeBridge extends HomeWidgetBridge {
  @override
  Future<bool> canPin() async => true;

  @override
  Future<Set<HomeWidgetKind>?> placedKinds() async => <HomeWidgetKind>{};

  @override
  Future<void> sync(
    WidgetSnapshot snapshot, {
    bool force = false,
    Set<HomeWidgetKind>? placed,
  }) async {}
}

class _FakeDocumentsController extends DocumentsController {
  _FakeDocumentsController(this._docs);
  final List<ScannedDocument> _docs;

  @override
  Future<List<ScannedDocument>> build() async => _docs;

  void setDocs(List<ScannedDocument> docs) => state = AsyncData(docs);
}

final List<ScannedDocument> _sampleDocs = [
  ScannedDocument(
    id: 'doc-1',
    title: 'Quarterly Report',
    createdAt: DateTime(2026, 12, 27, 14, 30),
    imagePaths: const ['/missing/p1.jpg'],
  ),
  ScannedDocument(
    id: 'doc-2',
    title: 'Receipt',
    createdAt: DateTime(2026, 12, 20, 9, 15),
    imagePaths: const ['/missing/p2.jpg'],
  ),
];

void main() {
  testWidgets(
    'HomeScreen hides empty chrome and exposes Select mode + semantics',
    (tester) async {
      final handle = tester.ensureSemantics();
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            homeWidgetBridgeProvider.overrideWithValue(_FakeBridge()),
            widgetSyncProvider.overrideWithValue(null),
            documentsProvider.overrideWith(
              () => _FakeDocumentsController(const []),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: kAppLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            localeListResolutionCallback: resolveAppLocaleList,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ToolsGrid), findsNothing);
      expect(find.byTooltip('List view'), findsNothing);
      expect(find.byTooltip('Grid view'), findsNothing);
      expect(find.byTooltip('Sort'), findsNothing);

      await tester.pumpWidget(
        ProviderScope(
          key: const ValueKey('populated-scope'),
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            homeWidgetBridgeProvider.overrideWithValue(_FakeBridge()),
            widgetSyncProvider.overrideWithValue(null),
            documentsProvider.overrideWith(
              () => _FakeDocumentsController(_sampleDocs),
            ),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            locale: const Locale('en'),
            localizationsDelegates: kAppLocalizationsDelegates,
            supportedLocales: kSupportedLocales,
            localeListResolutionCallback: resolveAppLocaleList,
            home: const HomeScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ToolsGrid), findsOneWidget);
      expect(find.text('Select'), findsOneWidget);

      await tester.tap(find.text('Select'));
      await tester.pumpAndSettle();
      expect(find.text('0 selected'), findsOneWidget);

      await tester.tap(find.text('Quarterly Report'));
      await tester.pumpAndSettle();
      expect(find.text('1 selected'), findsOneWidget);
      final selectedNode = tester.getSemantics(
        find.ancestor(
          of: find.text('Quarterly Report'),
          matching: find.byType(Card),
        ),
      );
      expect(
        selectedNode.getSemanticsData().flagsCollection.isSelected,
        Tristate.isTrue,
      );
      handle.dispose();
    },
  );

  testWidgets('libraryGridDelegate switches to 1 column at 2x text on 360dp', (
    tester,
  ) async {
    late SliverGridDelegate delegate;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        locale: const Locale('en'),
        localizationsDelegates: kAppLocalizationsDelegates,
        supportedLocales: kSupportedLocales,
        localeListResolutionCallback: resolveAppLocaleList,
        builder: (context, home) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: const TextScaler.linear(2.0),
            size: const Size(360, 800),
          ),
          child: home!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) {
              delegate = libraryGridDelegate(context);
              return const LibrarySkeleton(grid: true);
            },
          ),
        ),
      ),
    );
    expect(delegate, isA<SliverGridDelegateWithFixedCrossAxisCount>());
    expect(
      (delegate as SliverGridDelegateWithFixedCrossAxisCount).crossAxisCount,
      1,
    );
  });

  test(
    'documentSearchIndexProvider skips rebuild on favorite toggle and rebuilds on title/OCR change',
    () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final doc1 = ScannedDocument(
        id: 'doc-1',
        title: 'Alpha',
        createdAt: DateTime(2026, 12, 27),
        imagePaths: const ['/missing/p1.jpg'],
        ocrText: 'quarterly invoice total',
      );
      final doc2 = ScannedDocument(
        id: 'doc-2',
        title: 'Beta',
        createdAt: DateTime(2026, 12, 20),
        imagePaths: const ['/missing/p2.jpg'],
        ocrText: 'invoice receipt',
      );
      final controller = _FakeDocumentsController([doc1, doc2]);
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          documentsProvider.overrideWith(() => controller),
        ],
      );
      addTearDown(container.dispose);

      // Keep providers alive for identity comparison across state updates.
      container.listen(documentSearchIndexProvider, (_, _) {});
      container.listen(visibleDocumentsProvider, (_, _) {});

      await container.read(documentsProvider.future);
      container.read(libraryViewProvider.notifier).setQuery('invoice');

      final index1 = container.read(documentSearchIndexProvider);
      expect(
        container.read(visibleDocumentsProvider).map((d) => d.id),
        ['doc-1', 'doc-2'],
      );

      // Toggling favorite must NOT rebuild the OCR search index.
      controller.setDocs([doc1.copyWith(favorite: true), doc2]);
      final index2 = container.read(documentSearchIndexProvider);
      expect(identical(index2, index1), isTrue);

      final visibleAfterStar = container.read(visibleDocumentsProvider);
      expect(visibleAfterStar.first.favorite, isTrue);

      container.read(libraryViewProvider.notifier).setFavoritesOnly(true);
      expect(
        container.read(visibleDocumentsProvider).map((d) => d.id),
        ['doc-1'],
      );

      // Changing title or OCR text MUST rebuild the index.
      controller.setDocs([
        doc1.copyWith(favorite: true, ocrText: 'annual summary'),
        doc2,
      ]);
      final index3 = container.read(documentSearchIndexProvider);
      expect(identical(index3, index1), isFalse);
      expect(container.read(visibleDocumentsProvider), isEmpty);

      container.read(libraryViewProvider.notifier).setQuery('annual');
      expect(
        container.read(visibleDocumentsProvider).map((d) => d.id),
        ['doc-1'],
      );
    },
  );

  testWidgets('HomeScreen places search result count below filter chips', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          homeWidgetBridgeProvider.overrideWithValue(_FakeBridge()),
          widgetSyncProvider.overrideWithValue(null),
          documentsProvider.overrideWith(
            () => _FakeDocumentsController(_sampleDocs),
          ),
        ],
        child: MaterialApp(
          theme: AppTheme.light(),
          locale: const Locale('en'),
          localizationsDelegates: kAppLocalizationsDelegates,
          supportedLocales: kSupportedLocales,
          localeListResolutionCallback: resolveAppLocaleList,
          home: const HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'Receipt');
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    final chipRect = tester.getRect(find.byType(FilterChip).first);
    final countRect = tester.getRect(find.text('1 result'));
    expect(countRect.top, greaterThanOrEqualTo(chipRect.bottom - 1));
  });
}
