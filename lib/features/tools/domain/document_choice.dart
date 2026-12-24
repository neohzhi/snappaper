import 'package:snappaper/features/documents/domain/scanned_document.dart';

/// What the person picked on the choose-document page.
sealed class DocumentChoice {
  const DocumentChoice();
}

/// A document already in the library.
final class LibraryDocument extends DocumentChoice {
  const LibraryDocument(this.document);
  final ScannedDocument document;
}

/// "Choose file from device": the library screen opens the file picker.
final class DeviceFile extends DocumentChoice {
  const DeviceFile();
}

/// Documents to merge, in the order they were picked.
final class MergeDocuments extends DocumentChoice {
  const MergeDocuments(this.ids);
  final List<String> ids;
}
