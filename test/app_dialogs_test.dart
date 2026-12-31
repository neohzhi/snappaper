import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/widgets/app_dialogs.dart';
import 'package:snappaper/features/documents/presentation/widgets/rename_dialog.dart';

Widget _app(
  Widget child, {
  TargetPlatform platform = TargetPlatform.android,
  double textScale = 1.0,
}) => MaterialApp(
  theme: AppTheme.light().copyWith(platform: platform),
  locale: const Locale('en'),
  localizationsDelegates: kAppLocalizationsDelegates,
  supportedLocales: kSupportedLocales,
  localeListResolutionCallback: resolveAppLocaleList,
  builder: (context, home) => MediaQuery(
    data: MediaQuery.of(context)
        .copyWith(textScaler: TextScaler.linear(textScale)),
    child: home!,
  ),
  home: Scaffold(body: child),
);

void main() {
  testWidgets('Delete and Rename dialogs adapt to Cupertino on iOS', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        Builder(
          builder: (context) => Column(
            children: [
              TextButton(
                onPressed: () => showConfirmDeleteDialog(
                  context,
                  title: 'Delete?',
                  message: 'Gone soon.',
                  preview: const DeletePreview(
                    thumbnail: SizedBox.shrink(),
                    title: 'Doc',
                    subtitle: '1 page',
                  ),
                ),
                child: const Text('Open delete'),
              ),
              TextButton(
                onPressed: () => showAdaptiveDialog<String>(
                  context: context,
                  builder: (_) => const RenameDialog(initial: 'Doc'),
                ),
                child: const Text('Open rename'),
              ),
            ],
          ),
        ),
        platform: TargetPlatform.iOS,
      ),
    );

    await tester.tap(find.text('Open delete'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open rename'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoAlertDialog), findsOneWidget);
    expect(find.byType(CupertinoTextField), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'showConfirmDeleteDialog stacks actions at 2.5x text on Android',
    (tester) async {
      await tester.pumpWidget(
        _app(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showConfirmDeleteDialog(
                context,
                title: 'Delete document?',
                message: 'You can undo right after.',
              ),
              child: const Text('Open'),
            ),
          ),
          platform: TargetPlatform.android,
          textScale: 2.5,
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    },
  );
}
