import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/features/documents/domain/document_action.dart';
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
    expect(
      AppTools.defaultPinned.toSet().length,
      AppTools.defaultPinned.length,
    );
    expect(
      AppTools.defaultPinned.length,
      lessThanOrEqualTo(AppTools.maxPinned),
    );
    expect(
      AppTools.gridTools.length + 1,
      lessThanOrEqualTo(AppTools.gridColumns * AppTools.gridMaxRows),
    );
    for (final id in AppTools.defaultPinned) {
      expect(() => AppTools.byId(id), returnsNormally);
    }
  });

  test('sections are in the agreed order with their labels', () {
    expect(ToolSection.values.map((s) => s.label), [
      'Scan',
      'Import',
      'Convert',
      'Edit',
      'Utilities',
    ]);
  });

  test(
    'every tool belongs to exactly one section; shown sections are real',
    () {
      final total = ToolSection.values
          .map((s) => AppTools.inSection(s).length)
          .fold<int>(0, (a, b) => a + b);
      expect(total, AppTools.all.length);
      for (final s in ToolSection.values) {
        expect(AppTools.inSection(s), isNotEmpty, reason: s.name);
      }
    },
  );

  test('document tools each start a different action', () {
    final actions = [
      for (final t in AppTools.all)
        if (t.documentAction != null) t.documentAction!,
    ];
    expect(actions.toSet().length, actions.length);
    for (final t in AppTools.inSection(ToolSection.edit)) {
      // Everything in Edit works on a document, except merge (it has its own
      // multi-document picker).
      if (t.id != ToolId.mergeDocuments) {
        expect(t.documentAction, isNotNull, reason: t.label);
      }
    }
  });

  test('page-count rules', () {
    expect(DocumentAction.reorderPages.minPages, 2);
    expect(DocumentAction.managePages.minPages, 2);
    expect(DocumentAction.crop.minPages, 1);
    expect(DocumentAction.rename.minPages, 0);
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
