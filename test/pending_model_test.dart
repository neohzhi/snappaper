import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';

ScannedDocument _doc(List<String> pages, List<String> pending) =>
    ScannedDocument(
      id: '1',
      title: 't',
      createdAt: DateTime(2026, 11, 25),
      imagePaths: pages,
      pendingPages: pending,
    );

void main() {
  test('counts and per-page state', () {
    final d = _doc(['a', 'b', 'c'], ['b', 'c']);
    expect(d.isProcessing, isTrue);
    expect(d.readyCount, 1);
    expect(d.isPending(0), isFalse);
    expect(d.isPending(1), isTrue);
    expect(d.isPending(9), isFalse);
    expect(_doc(['a'], const []).isProcessing, isFalse);
  });

  test('is saved and read back, and absent when nothing is pending', () {
    final d = _doc(['a', 'b'], ['b']);
    expect(ScannedDocument.fromJson(d.toJson()).pendingPages, ['b']);
    expect(_doc(['a'], const []).toJson().containsKey('pendingPages'), isFalse);
    // Documents saved before this existed.
    final old = _doc(['a'], const []).toJson()..remove('pendingPages');
    expect(ScannedDocument.fromJson(old).pendingPages, isEmpty);
  });

  test('a page that leaves the document is no longer pending', () {
    final d = _doc(['a', 'b', 'c'], ['b', 'c']);
    expect(d.copyWith(imagePaths: ['a', 'c']).pendingPages, ['c']);
    expect(d.copyWith(title: 'x').pendingPages, ['b', 'c']);
    expect(d.copyWith(pendingPages: const []).isProcessing, isFalse);
  });
}
