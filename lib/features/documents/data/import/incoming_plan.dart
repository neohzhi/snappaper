import 'package:snappaper/core/config/app_constants.dart';
import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/l10n/app_localizations.dart';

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

IncomingPlan planIncoming(IncomingBatch batch, {AppLocalizations? l10n}) {
  final resolved = l10n ?? lookupSafeAppLocalizations(null);
  final documents = <IncomingFile>[];
  final pictures = <IncomingFile>[];
  final problems = <String>[...batch.notices];
  for (final file in batch.files) {
    final ext = ImportService.extensionOf(file.name);
    if (ext == null || !ImportService.supported.contains(ext)) {
      problems.add(
        ext != null && ImportService.legacyOffice.contains(ext)
            ? resolved.incomingOldOffice(file.name, ext, '${ext}x')
            : resolved.incomingUnsupportedType(file.name, kAppName),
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
