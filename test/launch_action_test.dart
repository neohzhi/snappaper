import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/platform/launch_action.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LaunchAction.tryParse', () {
    test('every plain action', () {
      const names = {
        'scan': LaunchActionKind.scan,
        'import_file': LaunchActionKind.importFile,
        'gallery': LaunchActionKind.gallery,
        'id_card': LaunchActionKind.idCard,
        'search': LaunchActionKind.search,
        'favorites': LaunchActionKind.favorites,
        'library': LaunchActionKind.library,
      };
      for (final e in names.entries) {
        expect(LaunchAction.tryParse({'action': e.key})?.kind, e.value);
      }
    });

    test('open_document needs an id', () {
      expect(LaunchAction.tryParse({'action': 'open_document'}), isNull);
      expect(
        LaunchAction.tryParse({'action': 'open_document', 'docId': ''}),
        isNull,
      );
      final a = LaunchAction.tryParse({
        'action': 'open_document',
        'docId': 'abc',
      });
      expect(a?.kind, LaunchActionKind.openDocument);
      expect(a?.documentId, 'abc');
    });

    test('ignores anything unknown or malformed', () {
      expect(LaunchAction.tryParse(null), isNull);
      expect(LaunchAction.tryParse('scan'), isNull);
      expect(LaunchAction.tryParse({'action': 5}), isNull);
      expect(LaunchAction.tryParse({'action': 'delete_everything'}), isNull);
    });
  });

  group('LaunchActionService', () {
    const channel = MethodChannel('test/widgets');

    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    test('attach returns the action that started the app', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            expect(call.method, 'attach');
            return {'action': 'scan', 'docId': null};
          });
      final service = LaunchActionService(channel: channel);
      final first = await service.attach();
      expect(first?.kind, LaunchActionKind.scan);
      service.dispose();
    });

    test('attach without a platform side is a quiet null', () async {
      final service = LaunchActionService(channel: const MethodChannel('nobody'));
      expect(await service.attach(), isNull);
      service.dispose();
    });

    test('a tap delivered twice (push, then pull) runs once', () async {
      final service = LaunchActionService(channel: channel);
      await service.attach();
      final got = <LaunchAction>[];
      final sub = service.actions.listen(got.add);
      Future<void> send(int seq) async {
        await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .handlePlatformMessage(
              channel.name,
              channel.codec.encodeMethodCall(
                MethodCall('launchAction', {'action': 'scan', 'seq': seq}),
              ),
              (_) {},
            );
      }
      await send(1);
      await send(1); // same tap again
      await send(2); // a new tap
      await Future<void>.delayed(Duration.zero);
      expect(got.length, 2);
      await sub.cancel();
      service.dispose();
    });

    test('later taps arrive on the stream', () async {
      final service = LaunchActionService(channel: channel);
      await service.attach();
      final got = service.actions.first;
      await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .handlePlatformMessage(
            channel.name,
            channel.codec.encodeMethodCall(
              const MethodCall('launchAction', {'action': 'id_card'}),
            ),
            (_) {},
          );
      expect((await got).kind, LaunchActionKind.idCard);
      service.dispose();
    });
  });
}
