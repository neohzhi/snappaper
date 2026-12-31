import 'package:flutter_test/flutter_test.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';

void main() {
  test(
    'ImportService throws ImportCancelledException when cancelled',
    () async {
      final service = ImportService();
      await expectLater(
        service.importFile('/does/not/matter.pdf', isCancelled: () => true),
        throwsA(isA<ImportCancelledException>()),
      );
    },
  );
}
