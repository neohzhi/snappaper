import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/tools/domain/document_choice.dart';
import 'package:snappaper/features/tools/presentation/choose_document_screen.dart';
import 'package:snappaper/features/tools/presentation/more_tools_screen.dart';

ScannedDocument _doc(String id, String title, {int pages = 1, String? text}) =>
    ScannedDocument(
      id: id,
      title: title,
      createdAt: DateTime(2026, 12, 1 + id.codeUnits.last % 27),
      imagePaths: [for (var i = 0; i < pages; i++) 'p$i.jpg'],
      ocrText: text,
    );

/// Opens the page from a button and records what it returns.
Future<({DocumentChoice? Function() result})> _open(
  WidgetTester t,
  List<ScannedDocument> docs, {
  int minPages = 1,
  ChooseMode mode = ChooseMode.single,
}) async {
  DocumentChoice? result;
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
            onPressed: () async {
              result = await Navigator.of(context).push<DocumentChoice>(
                MaterialPageRoute(
                  builder: (_) => ChooseDocumentView(
                    title: 'Crop',
                    documents: docs,
                    minPages: minPages,
                    mode: mode,
                  ),
                ),
              );
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return (result: () => result);
}

void main() {
  testWidgets('lists documents; tapping one returns it', (t) async {
    final docs = [_doc('d1', 'Invoice'), _doc('d2', 'Passport')];
    final r = await _open(t, docs);
    expect(find.text('Crop'), findsOneWidget);
    expect(find.text('Invoice'), findsOneWidget);
    expect(find.text('Choose file from device'), findsOneWidget);
    await t.tap(find.text('Passport'));
    await t.pumpAndSettle();
    final result = r.result();
    expect(result, isA<LibraryDocument>());
    expect((result! as LibraryDocument).document.id, 'd2');
  });

  testWidgets('the device button returns DeviceFile', (t) async {
    final r = await _open(t, [_doc('d1', 'Invoice')]);
    await t.tap(find.byKey(const ValueKey('choose-device')));
    await t.pumpAndSettle();
    expect(r.result(), isA<DeviceFile>());
  });

  testWidgets('search narrows the list and says how many results', (t) async {
    final docs = [
      _doc('d1', 'Tax return'),
      _doc('d2', 'Passport'),
      _doc('d3', 'Lease', text: 'monthly tax statement attached'),
    ];
    await _open(t, docs);
    await t.enterText(find.byType(TextField), 'tax');
    await t.pumpAndSettle();
    expect(find.text('Passport'), findsNothing);
    expect(find.text('Tax return'), findsOneWidget);
    expect(find.text('Lease'), findsOneWidget, reason: 'matches scanned text');
    expect(find.text('2 results'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('No matching documents'), findsOneWidget);
  });

  testWidgets('tools that need pages only offer documents that have them', (
    t,
  ) async {
    final docs = [_doc('d1', 'One page'), _doc('d2', 'Three pages', pages: 3)];
    await _open(t, docs, minPages: 2);
    expect(find.text('One page'), findsNothing);
    expect(find.text('Three pages'), findsOneWidget);
  });

  testWidgets('empty states explain themselves; device button stays', (
    t,
  ) async {
    await _open(t, const []);
    expect(find.text('No documents yet'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Choose file from device'), findsOneWidget);
  });

  testWidgets('no document has enough pages', (t) async {
    await _open(t, [_doc('d1', 'One page')], minPages: 2);
    expect(find.text('No documents with 2 or more pages'), findsOneWidget);
  });

  testWidgets('merge mode numbers the picks and needs two', (t) async {
    final docs = [_doc('d1', 'A'), _doc('d2', 'B'), _doc('d3', 'C')];
    final r = await _open(t, docs, mode: ChooseMode.merge);
    expect(find.text('Pick two or more'), findsOneWidget);
    expect(find.text('Choose file from device'), findsNothing);
    await t.tap(find.text('C'));
    await t.pump();
    expect(find.text('Pick two or more'), findsOneWidget);
    await t.tap(find.text('A'));
    await t.pump();
    expect(find.text('Merge 2 documents'), findsOneWidget);
    await t.tap(find.byKey(const ValueKey('choose-merge')));
    await t.pumpAndSettle();
    expect((r.result()! as MergeDocuments).ids, ['d3', 'd1']);
  });

  test('columns shrink for large text and narrow screens', () {
    expect(MoreToolsScreen.columnsFor(400, 1), 4);
    expect(MoreToolsScreen.columnsFor(320, 1), 3);
    expect(MoreToolsScreen.columnsFor(400, 1.5), 3);
    expect(MoreToolsScreen.columnsFor(400, 2.0), 2);
  });
}
