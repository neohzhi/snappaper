import 'dart:ui' show Tristate;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:snappaper/app/theme/app_theme.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/features/scan/application/captured_shots.dart';
import 'package:snappaper/features/scan/presentation/widgets/camera_controls.dart';
import 'package:snappaper/features/scan/presentation/widgets/camera_error_view.dart';
import 'package:snappaper/features/scan/presentation/widgets/shutter_button.dart';

Widget _app(Widget child, {double textScale = 1.0}) => MaterialApp(
  theme: AppTheme.light(),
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
  testWidgets('ShutterButton is keyboard-activatable and exposes enabled', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    var taps = 0;

    await tester.pumpWidget(
      _app(
        Center(
          child: ShutterButton(
            progress: progress,
            capturing: false,
            ringColor: Colors.teal,
            onTap: () => taps++,
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(taps, 1);

    final enabledNode = tester.getSemantics(find.byType(ShutterButton));
    expect(
      enabledNode.getSemanticsData().flagsCollection.isEnabled,
      Tristate.isTrue,
    );

    await tester.pumpWidget(
      _app(
        Center(
          child: ShutterButton(
            progress: progress,
            capturing: true,
            ringColor: Colors.teal,
            onTap: null,
          ),
        ),
      ),
    );
    final disabledNode = tester.getSemantics(find.byType(ShutterButton));
    expect(
      disabledNode.getSemanticsData().flagsCollection.isEnabled,
      Tristate.isFalse,
    );
    handle.dispose();
  });

  testWidgets('CameraStatusChip uses high-contrast green, liveRegion, no cap', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    const longMessage =
        'Line one guidance for scanning the full page accurately.\n'
        'Line two guidance to hold steady right now.\n'
        'Line three guidance should not be truncated.';
    await tester.pumpWidget(
      _app(
        const Center(child: CameraStatusChip(text: longMessage, found: true)),
      ),
    );
    final container = tester.widget<AnimatedContainer>(
      find.byType(AnimatedContainer),
    );
    final decoration = container.decoration! as BoxDecoration;
    expect(decoration.color, CameraStatusChip.lockedColor);

    final node = tester.getSemantics(find.bySemanticsLabel(longMessage));
    expect(node.getSemanticsData().flagsCollection.isLiveRegion, isTrue);

    final text = tester.widget<Text>(find.text(longMessage));
    expect(text.maxLines, isNull);
    handle.dispose();
  });

  testWidgets('CameraBottomBar thumb exposes tap action and scales badge', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final progress = ValueNotifier<double>(0);
    addTearDown(progress.dispose);
    var reviewed = 0;

    final shots = [for (var i = 0; i < 12; i++) Shot('/missing/$i.jpg')];
    await tester.pumpWidget(
      _app(
        CameraBottomBar(
          shots: shots,
          autoProgress: progress,
          capturing: false,
          finishing: false,
          onReview: () => reviewed++,
          onCapture: () {},
          onDone: () {},
        ),
        textScale: 2.5,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(CircleAvatar), findsNothing);

    final thumbFinder = find.semantics.byLabel('Review 12 captured pages');
    tester.semantics.tap(thumbFinder);
    await tester.pump();
    expect(reviewed, 1);
    handle.dispose();
  });

  testWidgets('CameraErrorView scrolls instead of overflowing at 3x text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 480);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      _app(
        CameraErrorView(
          message:
              'Camera permission is turned off. Open Settings to allow it.',
          canOpenSettings: true,
          allowGallery: true,
          onOpenSettings: () {},
          onRetry: () {},
          onGallery: () {},
          onClose: () {},
        ),
        textScale: 3.0,
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.byType(SingleChildScrollView), findsOneWidget);
  });
}
