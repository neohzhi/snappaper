import 'package:snappaper/app/providers/service_providers.dart';
import 'package:snappaper/features/ocr/data/ocr_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// The recognition language the user last picked; shared by the Text screen
/// and every Word / Excel / text export, and remembered between launches.
final ocrLanguageProvider =
    NotifierProvider<OcrLanguageController, OcrLanguage>(
      OcrLanguageController.new,
    );

class OcrLanguageController extends Notifier<OcrLanguage> {
  static const _key = 'ocr_language';

  @override
  OcrLanguage build() {
    final name = ref.watch(sharedPreferencesProvider).getString(_key);
    return OcrLanguage.values.firstWhere(
      (l) => l.name == name,
      orElse: () => OcrLanguage.latin,
    );
  }

  void select(OcrLanguage language) {
    state = language;
    ref.read(sharedPreferencesProvider).setString(_key, language.name);
  }
}
