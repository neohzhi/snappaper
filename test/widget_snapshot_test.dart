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
  group('WidgetSnapshot privacy', () {
    test('sends no titles or ids when recent documents are off', () {
      final s = WidgetSnapshot.fromDocuments([
        _doc('a', title: 'Passport'),
        _doc('b', title: 'Lease'),
      ], showRecent: false);
      expect(s.recent, isEmpty);
      final json = s.toJson().toString();
      expect(json.contains('Passport'), isFalse);
      expect(json.contains('Lease'), isFalse);
      expect(s.total, 2);
    });

    test('lists at most three, newest edit first, when on', () {
      final docs = [
        for (var i = 0; i < 5; i++)
          _doc('d$i', updated: DateTime(2026, 12, 1, i)),
      ];
      final s = WidgetSnapshot.fromDocuments(docs, showRecent: true);
      expect([for (final r in s.recent) r.id], ['d4', 'd3', 'd2']);
    });
  });

  group('WidgetSnapshot counts', () {
    test('empty library', () {
      final s = WidgetSnapshot.fromDocuments(const [], showRecent: true);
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
      ], showRecent: false);
      expect(s.favorites, 2);
      expect(s.lastScanAt, DateTime(2026, 12, 3));
    });
  });

  group('cleanTitle', () {
    test('collapses whitespace and newlines', () {
      expect(WidgetSnapshot.cleanTitle('  Tax \n  return\t2026 '), 'Tax return 2026');
    });

    test('never empty', () {
      expect(WidgetSnapshot.cleanTitle('  \n '), WidgetSnapshot.untitled);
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
}
