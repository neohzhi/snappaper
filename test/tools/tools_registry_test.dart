import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/features/tools/domain/app_tool.dart';

void main() {
  test('every ToolId is registered exactly once', () {
    final ids = AppTools.all.map((t) => t.id).toList();
    expect(ids.toSet().length, ids.length, reason: 'duplicate tool id');
    expect(ids.toSet(), ToolId.values.toSet());
  });

  test('labels are unique and not empty', () {
    final labels = AppTools.all.map((t) => t.label.trim()).toList();
    expect(labels.every((l) => l.isNotEmpty), isTrue);
    expect(labels.toSet().length, labels.length);
  });

  test('pinned tools exist, are unique and leave a slot for More', () {
    expect(AppTools.pinned.toSet().length, AppTools.pinned.length);
    expect(AppTools.pinned.length, lessThanOrEqualTo(AppTools.maxPinned));
    expect(AppTools.gridTools.length + 1, lessThanOrEqualTo(6));
    for (final id in AppTools.pinned) {
      expect(() => AppTools.byId(id), returnsNormally);
    }
  });

  test('no section is empty and every tool belongs to a listed section', () {
    for (final s in ToolSection.values) {
      expect(AppTools.inSection(s), isNotEmpty, reason: s.name);
    }
    final total = ToolSection.values
        .map((s) => AppTools.inSection(s).length)
        .fold<int>(0, (a, b) => a + b);
    expect(total, AppTools.all.length);
  });

  group('ImportService.extensionOf', () {
    test('lower-cases and strips the dot', () {
      expect(ImportService.extensionOf('Report.DOCX'), 'docx');
      expect(ImportService.extensionOf('a.b.pdf'), 'pdf');
    });
    test('returns null when there is no usable extension', () {
      expect(ImportService.extensionOf('README'), isNull);
      expect(ImportService.extensionOf('trailing.'), isNull);
      expect(ImportService.extensionOf('.hidden'), isNull);
      expect(ImportService.extensionOf(''), isNull);
    });
  });
}
