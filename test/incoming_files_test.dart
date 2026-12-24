import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/features/documents/data/import/incoming_plan.dart';

IncomingFile _f(String name) =>
    IncomingFile(path: '/cache/incoming_1/$name', name: name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IncomingBatch.fromChannel', () {
    test('reads files and notices', () {
      final b = IncomingBatch.fromChannel([
        {'path': '/c/a.pdf', 'name': 'a.pdf'},
        {'name': 'big.pdf', 'error': '“big.pdf” is larger than 100 MB.'},
        {'error': 'Only the first 30 files were opened.'},
      ])!;
      expect(b.files.single.name, 'a.pdf');
      expect(b.notices.length, 2);
    });

    test('skips malformed entries; nothing usable gives null', () {
      expect(IncomingBatch.fromChannel('nope'), isNull);
      expect(IncomingBatch.fromChannel(null), isNull);
      expect(IncomingBatch.fromChannel(const []), isNull);
      expect(
        IncomingBatch.fromChannel([
          42,
          {'path': '', 'name': 'x.pdf'},
          {'path': '/c/x.pdf'},
          {'name': 'only name'},
        ]),
        isNull,
      );
    });
  });

  group('planIncoming', () {
    test('documents each get their own job; pictures share one', () {
      final plan = planIncoming(
        IncomingBatch(
          files: [
            _f('a.pdf'),
            _f('b.DOCX'),
            _f('c.jpg'),
            _f('d.png'),
            _f('e.csv'),
          ],
        ),
      );
      expect(plan.documents.map((f) => f.name), ['a.pdf', 'b.DOCX', 'e.csv']);
      expect(plan.pictures.map((f) => f.name), ['c.jpg', 'd.png']);
      expect(plan.jobCount, 4);
      expect(plan.problems, isEmpty);
    });

    test('old Office files explain what to do', () {
      final plan = planIncoming(
        IncomingBatch(files: [_f('old.doc'), _f('x.ppt')]),
      );
      expect(plan.jobCount, 0);
      expect(plan.problems.length, 2);
      expect(plan.problems.first, contains('.docx'));
      expect(plan.problems.last, contains('.pptx'));
    });

    test('unknown or extension-less files are refused politely', () {
      final plan = planIncoming(
        IncomingBatch(files: [_f('archive.zip'), _f('README')]),
      );
      expect(plan.jobCount, 0);
      expect(plan.problems.every((p) => p.contains('not a file type')), isTrue);
    });

    test('notices from the Android side are kept, good files still run', () {
      final plan = planIncoming(
        IncomingBatch(
          files: [_f('ok.txt')],
          notices: ['“big.pdf” is larger than 100 MB.'],
        ),
      );
      expect(plan.jobCount, 1);
      expect(plan.problems, ['“big.pdf” is larger than 100 MB.']);
    });

    test('a single picture is one picture job', () {
      final plan = planIncoming(IncomingBatch(files: [_f('p.jpeg')]));
      expect(plan.documents, isEmpty);
      expect(plan.jobCount, 1);
    });
  });

  group('IncomingFilesService', () {
    const channel = MethodChannel('snappaper/incoming');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    tearDown(() => messenger.setMockMethodCallHandler(channel, null));

    test('without the Android side it is a quiet no-op', () async {
      final service = IncomingFilesService();
      addTearDown(service.dispose);
      expect(await service.attach(), isEmpty);
    });

    test('returns files that arrived before the app was ready', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'takeInitial');
        return [
          [
            {'path': '/c/a.pdf', 'name': 'a.pdf'},
          ],
          'garbage',
        ];
      });
      final service = IncomingFilesService();
      addTearDown(service.dispose);
      final batches = await service.attach();
      expect(batches.length, 1);
      expect(batches.single.files.single.name, 'a.pdf');
    });

    test('pushes later files to the stream', () async {
      final service = IncomingFilesService();
      addTearDown(service.dispose);
      await service.attach();
      final next = service.batches.first;
      const codec = StandardMethodCodec();
      await messenger.handlePlatformMessage(
        'snappaper/incoming',
        codec.encodeMethodCall(
          const MethodCall('files', [
            {'path': '/c/n.txt', 'name': 'n.txt'},
          ]),
        ),
        (_) {},
      );
      expect((await next).files.single.name, 'n.txt');
    });
  });
}
