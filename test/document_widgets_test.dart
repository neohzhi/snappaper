import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_edit_tabs.dart';
import 'package:snappaper/features/documents/presentation/widgets/document_toolbar.dart';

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
      onWord: () => taps.add('word'),
      onSign: () => taps.add('sign'),
    );
  }

  Future<void> tapAll(WidgetTester tester) async {
    for (final label in ['Add', 'Edit', 'Share', 'To Word', 'Sign']) {
      await tester.tap(find.text(label), warnIfMissed: false);
    }
  }

  testWidgets('toolbar runs each action', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(toolbar(taps)));
    await tapAll(tester);
    expect(taps, ['add', 'edit', 'share', 'word', 'sign']);
  });

  testWidgets('a busy toolbar does nothing', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(toolbar(taps, enabled: false)));
    await tapAll(tester);
    expect(taps, isEmpty);
  });

  testWidgets('without pages there is nothing to edit or sign', (tester) async {
    final taps = <String>[];
    await tester.pumpWidget(_app(toolbar(taps, pages: false)));
    await tapAll(tester);
    expect(taps, ['add', 'share', 'word']);
  });

  testWidgets('edit tabs report the chosen tab', (tester) async {
    int? chosen;
    await tester.pumpWidget(
      _app(DocumentEditTabs(selected: 0, onSelected: (i) => chosen = i)),
    );
    await tester.tap(find.text('Page'));
    expect(chosen, 2);
  });
}
