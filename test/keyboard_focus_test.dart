import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/platform/keyboard_focus.dart';

void main() {
  late List<String> calls;

  setUp(() => calls = <String>[]);

  Future<void> pumpField(WidgetTester tester, FocusNode node) async {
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
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: TextField(focusNode: node)),
      ),
    );
  }

  Future<void> run(
    WidgetTester tester,
    FocusNode node,
    bool Function() on,
  ) async {
    final done = focusWithKeyboard(node, isActive: on);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await done;
    await tester.pump();
  }

  testWidgets('focuses the field and asks for the keyboard', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await pumpField(tester, node);

    await run(tester, node, () => true);

    expect(node.hasFocus, isTrue);
    expect(calls, contains('TextInput.show'));
  });

  testWidgets('asks for the keyboard again when already focused', (
    tester,
  ) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await pumpField(tester, node);
    node.requestFocus();
    await tester.pump();
    calls.clear();

    await run(tester, node, () => true);

    expect(node.hasFocus, isTrue);
    expect(calls, contains('TextInput.show'));
  });

  testWidgets('does nothing once the screen is gone', (tester) async {
    final node = FocusNode();
    addTearDown(node.dispose);
    await pumpField(tester, node);

    await run(tester, node, () => false);

    expect(node.hasFocus, isFalse);
    expect(calls, isNot(contains('TextInput.show')));
  });
}
