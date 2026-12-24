import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/benchmark/data/benchmark_store.dart';

String manifest(List<Object?> cases) => jsonEncode({'cases': cases});

const goodCorners = [0.1, 0.1, 0.9, 0.1, 0.9, 0.9, 0.1, 0.9];

void main() {
  test('reads file, card flag and corners of every labelled photo', () {
    final m = parseBenchmarkManifest(
      manifest([
        {'file': 'photos/001.jpg', 'is_card': false, 'corners': goodCorners},
        {'file': 'photos/002.jpg', 'is_card': true, 'corners': goodCorners},
      ]),
    );
    expect(m.map((e) => e.file), ['photos/001.jpg', 'photos/002.jpg']);
    expect(m.map((e) => e.isCard), [false, true]);
    expect(m.first.corners, goodCorners);
  });

  test('skips entries without a file or without 8 finite numbers', () {
    final m = parseBenchmarkManifest(
      manifest([
        {'corners': goodCorners},
        {
          'file': 'a.jpg',
          'corners': [0.1, 0.2],
        },
        {
          'file': 'b.jpg',
          'corners': [...goodCorners.take(7), 'x'],
        },
        {'file': 'c.jpg', 'corners': goodCorners},
        'not a map',
      ]),
    );
    expect(m.map((e) => e.file), ['c.jpg']);
  });

  test('a missing card flag means a document', () {
    final m = parseBenchmarkManifest(
      manifest([
        {'file': 'a.jpg', 'corners': goodCorners},
      ]),
    );
    expect(m.single.isCard, isFalse);
  });

  test('text that is not an export gives an empty list and never throws', () {
    expect(parseBenchmarkManifest('not json'), isEmpty);
    expect(parseBenchmarkManifest('[]'), isEmpty);
    expect(parseBenchmarkManifest('{"cases": 5}'), isEmpty);
    expect(parseBenchmarkManifest(''), isEmpty);
  });

  test('reads a real export file written by exportZip', () {
    // Same shape as the 615-photo export: cases with detectors next to them.
    final m = parseBenchmarkManifest(
      jsonEncode({
        'about': 'Hand-set page corners for detector benchmarking.',
        'export': {'mode': 'thumbnails', 'photos_included': true},
        'cases': [
          {
            'file': 'photos/001.jpg',
            'is_card': false,
            'corners': goodCorners,
            'detectors': {
              'photo-model-lines': {
                'found': true,
                'corners': goodCorners,
                'error_fraction_of_diagonal': 0.01,
              },
            },
          },
        ],
      }),
    );
    expect(m.length, 1);
  });
}
