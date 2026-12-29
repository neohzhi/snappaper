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
  final problems = <String>[
    for (final e in batch.errors)
      switch (e.code) {
        'too_many_files' => resolved.incomingTooManyFiles(e.limit ?? 30),
        'not_content_uri' => resolved.incomingNotSharedAsFile(e.name ?? ''),
        'empty_file' => resolved.homeFileEmpty(e.name ?? ''),
        'file_too_large' => resolved.incomingFileTooLarge(e.name ?? ''),
        'share_too_large' => resolved.incomingShareTooLarge(e.name ?? ''),
        'unreadable' => resolved.incomingCouldNotRead(e.name ?? ''),
        'shared_text_failed' => resolved.incomingSharedTextFailed,
        _ => resolved.errorUnexpected,
      },
    ...batch.notices,
  ];
  for (final file in batch.files) {
    final localizedFile = file.isSharedText
        ? IncomingFile(
            path: file.path,
            name: '${resolved.incomingSharedTextName}.txt',
            isSharedText: true,
          )
        : file;
    final ext = ImportService.extensionOf(localizedFile.name);
    if (ext == null || !ImportService.supported.contains(ext)) {
      problems.add(
        ext != null && ImportService.legacyOffice.contains(ext)
            ? resolved.incomingOldOffice(localizedFile.name, ext, '${ext}x')
            : resolved.incomingUnsupportedType(localizedFile.name, kAppName),
      );
    } else if (_pictureExtensions.contains(ext)) {
      pictures.add(localizedFile);
    } else {
      documents.add(localizedFile);
    }
  }
  return IncomingPlan(
    documents: documents,
    pictures: pictures,
    problems: problems,
  );
}
