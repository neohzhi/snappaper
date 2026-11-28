import 'package:snappaper/features/documents/data/export/export_service.dart';
import 'package:snappaper/features/documents/data/import/import_service.dart';
import 'package:snappaper/features/documents/data/storage_service.dart';
import 'package:snappaper/features/ocr/application/ocr_language_controller.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:snappaper/features/scan/data/capture_service.dart';
import 'package:snappaper/features/signature/data/signature_store.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Resolved once in `main()` and injected through `ProviderScope.overrides`,
/// so everything downstream can read preferences synchronously.
final sharedPreferencesProvider = Provider<SharedPreferences>(
  (ref) => throw UnimplementedError(
    'sharedPreferencesProvider must be overridden in the root ProviderScope.',
  ),
);

// ---- Services ----
//
// Plain Dart classes, created once and shared. Screens read them with
// `ref.read(...)`; they hold no UI state. Overriding any of these in a test's
// ProviderScope swaps the implementation for the whole app.

final storageServiceProvider = Provider<StorageService>(
  (ref) => StorageService(),
);

final captureServiceProvider = Provider<CaptureService>(
  (ref) => CaptureService(),
);

final ocrServiceProvider = Provider<OcrService>(
  // `ref.read` inside the callback: the language is looked up per call, so
  // changing it never rebuilds (and never disposes) the service.
  (ref) => OcrService(defaultLanguage: () => ref.read(ocrLanguageProvider)),
);

final exportServiceProvider = Provider<ExportService>(
  (ref) => ExportService(ocr: ref.watch(ocrServiceProvider)),
);

final importServiceProvider = Provider<ImportService>(
  (ref) => ImportService(storage: ref.watch(storageServiceProvider)),
);

final signatureStoreProvider = Provider<SignatureStore>(
  (ref) => SignatureStore(),
);
