import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/widgets/domain/widget_snapshot.dart';

ScannedDocument _doc(
  String id, {
  String? title,
  int pages = 1,
  bool favorite = false,
  DateTime? created,
  DateTime? updated,
}) => ScannedDocument(
  id: id,
  title: title ?? id,
  createdAt: created ?? DateTime(2026, 12, 1),
  updatedAt: updated,
  imagePaths: [for (var i = 0; i < pages; i++) '$id-$i.jpg'],
  favorite: favorite,
);

void main() {
  group('WidgetSnapshot recent', () {
    test('lists newest edit first', () {
      final docs = [
        for (var i = 0; i < 5; i++)
          _doc('d$i', updated: DateTime(2026, 12, 1, i)),
      ];
      final s = WidgetSnapshot.fromDocuments(docs);
      expect([for (final r in s.recent) r.id], ['d4', 'd3', 'd2', 'd1', 'd0']);
    });

    test('stops at the ceiling, keeping the newest', () {
      final docs = [
        for (var i = 0; i < WidgetSnapshot.maxRecent + 5; i++)
          _doc('d$i', updated: DateTime(2026, 12, 1, i)),
      ];
      final s = WidgetSnapshot.fromDocuments(docs);
      expect(s.recent, hasLength(WidgetSnapshot.maxRecent));
      expect(s.recent.first.id, 'd${WidgetSnapshot.maxRecent + 4}');
      expect(s.total, WidgetSnapshot.maxRecent + 5);
    });

    test('carries a cleaned title, page count and id', () {
      final s = WidgetSnapshot.fromDocuments([
        _doc('a', title: '  Lease \n 2026 ', pages: 3),
      ]);
      expect(s.recent.single.title, 'Lease 2026');
      expect(s.recent.single.pages, 3);
      expect(s.toJson().containsKey('showRecent'), isFalse);
    });
  });

  group('WidgetSnapshot titles withheld', () {
    test('no titles leave the app without a Recent scans widget', () {
      final docs = [_doc('secret-id-card', title: 'ID card front')];
      final s = WidgetSnapshot.fromDocuments(docs, includeRecent: false);
      expect(s.recent, isEmpty);
      expect(s.recentShared, isFalse);
      expect(s.total, 1);
      final json = s.toJson().toString();
      expect(json, isNot(contains('ID card front')));
      expect(s.toJson()['recentShared'], isFalse);
    });

    test('titles are included while the widget is placed', () {
      final s = WidgetSnapshot.fromDocuments([_doc('a', title: 'Receipt')]);
      expect(s.recentShared, isTrue);
      expect(s.toJson()['recentShared'], isTrue);
      expect(s.recent.single.title, 'Receipt');
    });
  });

  group('WidgetSnapshot counts', () {
    test('empty library', () {
      final s = WidgetSnapshot.fromDocuments(const []);
      expect(s.total, 0);
      expect(s.favorites, 0);
      expect(s.lastScanAt, isNull);
      expect(s.toJson().containsKey('lastScanAt'), isFalse);
    });

    test('favourites and last scan', () {
      final s = WidgetSnapshot.fromDocuments([
        _doc('a', favorite: true, created: DateTime(2026, 11, 1)),
        _doc('b', created: DateTime(2026, 12, 3)),
        _doc('c', favorite: true, created: DateTime(2026, 10, 1)),
      ]);
      expect(s.favorites, 2);
      expect(s.lastScanAt, DateTime(2026, 12, 3));
    });
  });

  group('cleanTitle', () {
    test('collapses whitespace and newlines', () {
      expect(
        WidgetSnapshot.cleanTitle('  Tax \n  return\t2026 '),
        'Tax return 2026',
      );
    });

    test('blank stays empty for the widget to label', () {
      expect(WidgetSnapshot.cleanTitle('  \n '), isEmpty);
      final s = WidgetSnapshot.fromDocuments([_doc('a', title: '   ')]);
      expect(s.recent.single.title, isEmpty);
      expect((s.toJson()['recent']! as List).single, containsPair('title', ''));
    });

    test('shortens long titles without splitting an emoji', () {
      final long = '\u{1F4C4}' * 60; // 60 code points, 120 UTF-16 units
      final out = WidgetSnapshot.cleanTitle(long);
      expect(out.runes.length, WidgetSnapshot.maxTitleLength);
      expect(out.endsWith('\u2026'), isTrue);
    });

    test('keeps a title that already fits', () {
      expect(WidgetSnapshot.cleanTitle('Receipt'), 'Receipt');
    });
  });

  group('localeTag serialization', () {
    test('omits locale when null and includes it when set', () {
      final systemDefault = WidgetSnapshot.fromDocuments(const []);
      expect(systemDefault.toJson().containsKey('locale'), isFalse);

      final override = WidgetSnapshot.fromDocuments(
        const [],
        localeTag: 'zh-Hant',
      );
      expect(override.toJson()['locale'], 'zh-Hant');
    });
  });
}
