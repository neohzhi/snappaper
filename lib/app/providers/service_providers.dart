import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:snappaper/core/l10n/locale_controller.dart';
import 'package:snappaper/core/platform/incoming_files.dart';
import 'package:snappaper/features/documents/data/export/export_service.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/ocr/application/ocr_language_controller.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/signature/data/signature_store.dart';

export 'package:snappaper/core/providers/shared_preferences_provider.dart';

// Plain Dart classes, created once and shared. Screens read them with
// `ref.read(...)`; they hold no UI state. Overriding one in a test's
// ProviderScope swaps the implementation for the whole app.

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(
    localeResolver: () => ref.read(localeProvider).resolvedLocale,
  ),
);

/// Files opened or shared from other apps ("Open with" / "Share to").
final incomingFilesServiceProvider = Provider<IncomingFilesService>((ref) {
  final service = IncomingFilesService();
  ref.onDispose(service.dispose);
  return service;
});

final captureServiceProvider = Provider<CaptureService>(
  (ref) => CaptureService(),
);

final ocrServiceProvider = Provider<OcrService>(
  // `ref.read` inside the callback: the language is looked up per call, so
  // changing it never rebuilds (and never disposes) the service.
  (ref) => OcrService(defaultLanguage: () => ref.read(ocrLanguageProvider)),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(
    ocr: ref.watch(ocrServiceProvider),
    localeResolver: () => ref.read(localeProvider).resolvedLocale,
  ),
);

final importServiceProvider = Provider<ImportService>(
  (ref) => ImportService(
    storage: ref.watch(storageServiceProvider),
    localeResolver: () => ref.read(localeProvider).resolvedLocale,
  ),
);

final signatureStoreProvider = Provider<SignatureStore>(
  (ref) => SignatureStore(),
);
