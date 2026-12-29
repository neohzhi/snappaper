import 'dart:ui' show Locale;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/features/documents/data/import/incoming_plan.dart';

IncomingFile _f(String name) =>
    IncomingFile(path: '/cache/incoming_1/$name', name: name);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('IncomingBatch.fromChannel', () {
    test('reads files, structured errors and legacy notices', () {
      final b = IncomingBatch.fromChannel([
        {'path': '/c/a.pdf', 'name': 'a.pdf'},
        {
          'path': '/c/Shared text.txt',
          'name': 'Shared text.txt',
          'sharedText': true,
        },
        {'name': 'big.pdf', 'errorCode': 'file_too_large'},
        {'errorCode': 'too_many_files', 'limit': 30},
        {'error': 'Legacy notice'},
      ])!;
      expect(b.files.length, 2);
      expect(b.files.first.isSharedText, isFalse);
      expect(b.files.last.isSharedText, isTrue);
      expect(b.errors.length, 2);
      expect(b.errors.first.code, 'file_too_large');
      expect(b.errors.first.name, 'big.pdf');
      expect(b.errors.last.code, 'too_many_files');
      expect(b.errors.last.limit, 30);
      expect(b.notices, ['Legacy notice']);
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

    test('localizes structured errors and shared text filename', () {
      const batch = IncomingBatch(
        files: [
          IncomingFile(
            path: '/c/Shared text.txt',
            name: 'Shared text.txt',
            isSharedText: true,
          ),
        ],
        errors: [
          IncomingError(code: 'too_many_files', limit: 30),
          IncomingError(code: 'not_content_uri', name: 'x.pdf'),
          IncomingError(code: 'empty_file', name: 'e.pdf'),
          IncomingError(code: 'file_too_large', name: 'big.pdf'),
          IncomingError(code: 'share_too_large', name: 'huge.pdf'),
          IncomingError(code: 'unreadable', name: 'bad.pdf'),
          IncomingError(code: 'shared_text_failed'),
        ],
      );
      for (final locale in const [
        Locale('en'),
        Locale('ms'),
        Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
      ]) {
        final l10n = lookupSafeAppLocalizations(locale);
        final plan = planIncoming(batch, l10n: l10n);
        expect(
          plan.documents.single.name,
          '${l10n.incomingSharedTextName}.txt',
        );
        expect(plan.problems, [
          l10n.incomingTooManyFiles(30),
          l10n.incomingNotSharedAsFile('x.pdf'),
          l10n.homeFileEmpty('e.pdf'),
          l10n.incomingFileTooLarge('big.pdf'),
          l10n.incomingShareTooLarge('huge.pdf'),
          l10n.incomingCouldNotRead('bad.pdf'),
          l10n.incomingSharedTextFailed,
        ]);
      }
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
