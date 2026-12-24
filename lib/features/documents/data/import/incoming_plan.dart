import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';

/// What to do with the files from one "Open with" / "Share to".
class IncomingPlan {
  const IncomingPlan({
    this.documents = const [],
    this.pictures = const [],
    this.problems = const [],
  });

  /// Each becomes its own document (PDF, Word, PowerPoint, Excel, CSV, text).
  final List<IncomingFile> documents;

  /// Pictures shared together become one document, like the gallery import.
  final List<IncomingFile> pictures;

  /// Plain-language reasons some files are skipped.
  final List<String> problems;

  int get jobCount => documents.length + (pictures.isEmpty ? 0 : 1);
}

const _pictureExtensions = {'jpg', 'jpeg', 'png'};

IncomingPlan planIncoming(IncomingBatch batch) {
  final documents = <IncomingFile>[];
  final pictures = <IncomingFile>[];
  final problems = <String>[...batch.notices];
  for (final file in batch.files) {
    final ext = ImportService.extensionOf(file.name);
    if (ext == null || !ImportService.supported.contains(ext)) {
      problems.add(
        ext != null && ImportService.legacyOffice.contains(ext)
            ? '“${file.name}” is an old .$ext file. Save it as .${ext}x '
                  'first, then open it again.'
            : '“${file.name}” is not a file type Snappaper can open.',
      );
    } else if (_pictureExtensions.contains(ext)) {
      pictures.add(file);
    } else {
      documents.add(file);
    }
  }
  return IncomingPlan(
    documents: documents,
    pictures: pictures,
    problems: problems,
  );
}
