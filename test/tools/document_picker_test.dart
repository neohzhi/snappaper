import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/tools/presentation/document_picker_sheet.dart';
import 'package:snappaper/features/tools/presentation/more_tools_screen.dart';

ScannedDocument _doc(String id, String title) => ScannedDocument(
  id: id,
  title: title,
  createdAt: DateTime(2026, 12, 1),
  imagePaths: const [],
);

Future<ScannedDocument?> _open(
  WidgetTester t,
  List<ScannedDocument> docs,
) async {
  ScannedDocument? result;
  await t.pumpWidget(
    MaterialApp(
      theme: AppTheme.light(),
      home: Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () async => result = await DocumentPickerSheet.show(
              context,
              docs,
              title: 'Crop',
            ),
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
  await t.tap(find.text('open'));
  await t.pumpAndSettle();
  return Future.value(result);
}

void main() {
  testWidgets('lists documents and returns the one tapped', (t) async {
    final docs = [_doc('a', 'Invoice'), _doc('b', 'Passport')];
    await _open(t, docs);
    expect(find.text('Crop'), findsOneWidget);
    expect(find.text('Invoice'), findsOneWidget);
    expect(find.byType(TextField), findsNothing, reason: 'short list');
    await t.tap(find.text('Passport'));
    await t.pumpAndSettle();
    expect(find.text('Passport'), findsNothing, reason: 'sheet closed');
  });

  testWidgets('long libraries get a filter field that narrows the list', (
    t,
  ) async {
    final docs = [
      for (var i = 0; i < DocumentPickerSheet.filterThreshold + 2; i++)
        _doc('d$i', 'Doc number $i'),
      _doc('x', 'Tax return'),
    ];
    await _open(t, docs);
    expect(find.byType(TextField), findsOneWidget);
    await t.enterText(find.byType(TextField), 'tax');
    await t.pumpAndSettle();
    expect(find.text('Tax return'), findsOneWidget);
    expect(find.text('Doc number 1'), findsNothing);
    await t.enterText(find.byType(TextField), 'zzz');
    await t.pumpAndSettle();
    expect(find.text('No matching documents'), findsOneWidget);
  });

  test('columns shrink for large text and narrow screens', () {
    expect(MoreToolsScreen.columnsFor(400, 1), 4);
    expect(MoreToolsScreen.columnsFor(320, 1), 3);
    expect(MoreToolsScreen.columnsFor(400, 1.5), 3);
    expect(MoreToolsScreen.columnsFor(400, 2.0), 2);
  });
}
