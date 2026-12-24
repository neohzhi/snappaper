import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/platform/keyboard_focus.dart';

void main() {
  late List<String> calls;

  setUp(() => calls = <String>[]);

  void mockKeyboardChannel(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.textInput,
      (call) async {
        calls.add(call.method);
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.textInput,
        null,
      ),
    );
    addTearDown(tester.view.resetViewInsets);
  }

  Future<void> pumpField(WidgetTester tester, FocusNode node) async {
    mockKeyboardChannel(tester);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TextField(focusNode: node)),
      ),
    );
  }

  Future<void> runFocus(
    WidgetTester tester,
    FocusNode node, {
    bool Function()? isActive,
  }) async {
    final done = focusWithKeyboard(node, isActive: isActive ?? () => true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await done;
    await tester.pump();
  }

  group('focusWithKeyboard', () {
    testWidgets('focuses the field and asks for the keyboard', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpField(tester, node);

      await runFocus(tester, node);

      expect(node.hasFocus, isTrue);
      expect(calls, contains('TextInput.show'));
    });

    testWidgets('asks for the keyboard again when focused without one', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpField(tester, node);
      node.requestFocus();
      await tester.pump();
      calls.clear();

      await runFocus(tester, node);

      expect(node.hasFocus, isTrue);
      expect(calls, contains('TextInput.show'));
    });

    testWidgets('leaves a focused field with a visible keyboard alone', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpField(tester, node);
      node.requestFocus();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      calls.clear();

      await runFocus(tester, node);

      expect(node.hasFocus, isTrue);
      expect(calls, isNot(contains('TextInput.show')));
    });

    testWidgets('does nothing once the screen is gone', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpField(tester, node);

      await runFocus(tester, node, isActive: () => false);

      expect(node.hasFocus, isFalse);
      expect(calls, isNot(contains('TextInput.show')));
    });
  });

  group('FocusBackScope', () {
    final navKey = GlobalKey<NavigatorState>();

    Future<void> pumpScreen(WidgetTester tester, FocusNode node) async {
      mockKeyboardChannel(tester);
      await tester.pumpWidget(
        MaterialApp(navigatorKey: navKey, home: const SizedBox()),
      );
      navKey.currentState!.push(
        MaterialPageRoute<void>(
          builder: (_) => FocusBackScope(
            focusNode: node,
            child: Scaffold(body: TextField(focusNode: node)),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    testWidgets('Back unfocuses the field first, then leaves the screen', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpScreen(tester, node);
      node.requestFocus();
      await tester.pump();
      await tester.pump();
      expect(node.hasFocus, isTrue);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(node.hasFocus, isFalse);
      expect(find.byType(TextField), findsOneWidget);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('Back leaves at once when the field is not focused', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpScreen(tester, node);

      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('hiding the keyboard releases focus', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpScreen(tester, node);
      node.requestFocus();
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      expect(node.hasFocus, isTrue);

      tester.view.resetViewInsets();
      await tester.pump();

      expect(node.hasFocus, isFalse);
    });

    testWidgets('a field focused without a keyboard keeps its focus', (
      tester,
    ) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await pumpScreen(tester, node);

      node.requestFocus();
      await tester.pump();

      expect(node.hasFocus, isTrue);
    });
  });
}
