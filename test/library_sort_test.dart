import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/domain/scanned_document.dart';
import 'package:snappaper/features/home/domain/library_sort.dart';

ScannedDocument _doc(String id, String title, int pages, int day) =>
    ScannedDocument(
      id: id,
      title: title,
      createdAt: DateTime(2026, 1, day),
      imagePaths: [for (var i = 0; i < pages; i++) '$id-$i.jpg'],
    );

List<String> _ids(LibrarySort sort, List<ScannedDocument> docs) =>
    ([...docs]..sort(sort.compare)).map((d) => d.id).toList();

void main() {
  final docs = [
    _doc('a', 'banana', 3, 1),
    _doc('b', 'Apple', 1, 2),
    _doc('c', 'cherry', 3, 3),
    _doc('d', 'Date', 5, 4),
  ];

  test('name A-Z and Z-A ignore letter case', () {
    expect(_ids(LibrarySort.name, docs), ['b', 'a', 'c', 'd']);
    expect(_ids(LibrarySort.nameDescending, docs), ['d', 'c', 'a', 'b']);
  });

  test('most and fewest pages break ties by newest', () {
    expect(_ids(LibrarySort.pages, docs), ['d', 'c', 'a', 'b']);
    expect(_ids(LibrarySort.fewestPages, docs), ['b', 'c', 'a', 'd']);
  });

  test('newest and oldest', () {
    expect(_ids(LibrarySort.newest, docs), ['d', 'c', 'b', 'a']);
    expect(_ids(LibrarySort.oldest, docs), ['a', 'b', 'c', 'd']);
  });

  test('saved choices keep their meaning: new values come last', () {
    expect(LibrarySort.values.take(4), [
      LibrarySort.newest,
      LibrarySort.oldest,
      LibrarySort.name,
      LibrarySort.pages,
    ]);
    expect(LibrarySort.menuOrder.toSet(), LibrarySort.values.toSet());
  });
}
