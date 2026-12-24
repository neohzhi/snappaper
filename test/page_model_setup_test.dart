import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/core/imaging/processing/page_model_setup.dart';

void main() {
  test('the same bytes always get the same fingerprint', () {
    final a = Uint8List.fromList([1, 2, 3, 4, 5]);
    final b = Uint8List.fromList([1, 2, 3, 4, 5]);
    expect(PageModelSetup.fingerprint(a), PageModelSetup.fingerprint(b));
  });

  test('a retrained model of the same size gets a different fingerprint', () {
    final a = Uint8List(1024);
    final b = Uint8List.fromList(List<int>.of(a)..[500] = 1);
    expect(a.length, b.length);
    expect(PageModelSetup.fingerprint(a), isNot(PageModelSetup.fingerprint(b)));
  });

  test('the fingerprint is safe in a file name and starts with the length', () {
    final f = PageModelSetup.fingerprint(Uint8List.fromList([9, 9, 9]));
    expect(RegExp(r'^3_[0-9a-f]{8}$').hasMatch(f), isTrue);
  });

  test('result text says what happened', () {
    const same = ModelLoadResult(
      source: 'bundled',
      bytes: 6291456,
      changed: false,
    );
    const diff = ModelLoadResult(
      source: 'override',
      bytes: 6291456,
      changed: true,
    );
    const bad = ModelLoadResult(
      source: '',
      bytes: 0,
      changed: false,
      error: 'x',
    );
    expect(same.summary, contains('already the one in use'));
    expect(diff.summary, contains('Loaded the override model (6.0 MB)'));
    expect(bad.summary, contains('Could not load the model: x'));
  });
}
