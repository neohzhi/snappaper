import 'dart:ui' show Rect;

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// Script the recogniser reads. Latin is bundled with the plugin; Chinese
/// needs the extra Gradle dependency already added to build.gradle.kts (the
/// Chinese model also reads Latin characters).
enum OcrLanguage {
  latin('English / Latin'),
  chinese('中文');

  const OcrLanguage(this.label);
  final String label;

  /// Localized display label (keeps Chinese endonym untouched).
  String localizedLabel(AppLocalizations l10n) => switch (this) {
    OcrLanguage.latin => l10n.ocrLangLatin,
    OcrLanguage.chinese => label,
  };
}

/// One recognised line of text and where it sits on the page (pixels).
class OcrLine {
  const OcrLine(this.text, this.box);
  final String text;
  final Rect box;
}

class OcrPage {
  const OcrPage({
    required this.text,
    required this.paragraphs,
    required this.lines,
  });

  /// Plain text, as ML Kit reads it (line breaks kept).
  final String text;

  /// One entry per text block, with the line breaks inside it joined. This is
  /// what makes a Word file reflow properly instead of breaking every line.
  final List<String> paragraphs;

  /// Individual lines with positions (used to rebuild tables).
  final List<OcrLine> lines;
}

/// On-device text recognition (Google ML Kit, Latin script, works offline).
class OcrService {
  OcrService({OcrLanguage Function()? defaultLanguage})
    : _defaultLanguage = defaultLanguage ?? (() => OcrLanguage.latin);

  /// Used when a call doesn't name a language (the exports); the app wires
  /// this to the language the user picked on the Text screen.
  final OcrLanguage Function() _defaultLanguage;

  /// Recognises text on every page and joins the results. [onProgress] is
  /// called with (page, total) before each page, 1-based.
  Future<String> recognize(
    List<String> imagePaths, {
    OcrLanguage? language,
    void Function(int page, int total)? onProgress,
    String Function(int number)? pageHeader,
  }) async {
    final pages = await recognizeStructured(
      imagePaths,
      language: language,
      onProgress: onProgress,
    );
    return joinPages(pages, pageHeader: pageHeader);
  }

  static String joinPages(
    List<OcrPage> pages, {
    String Function(int number)? pageHeader,
  }) {
    final parts = <String>[];
    for (var i = 0; i < pages.length; i++) {
      final text = pages[i].text;
      if (text.isEmpty) continue;
      final header = pageHeader?.call(i + 1) ?? '— Page ${i + 1} —';
      parts.add(pages.length > 1 ? '$header\n$text' : text);
    }
    return parts.join('\n\n');
  }

  Future<List<OcrPage>> recognizeStructured(
    List<String> imagePaths, {
    OcrLanguage? language,
    void Function(int page, int total)? onProgress,
  }) async {
    final lang = language ?? _defaultLanguage();
    final recognizer = TextRecognizer(
      script: lang == OcrLanguage.chinese
          ? TextRecognitionScript.chinese
          : TextRecognitionScript.latin,
    );
    try {
      final pages = <OcrPage>[];
      for (var i = 0; i < imagePaths.length; i++) {
        onProgress?.call(i + 1, imagePaths.length);
        final result = await recognizer.processImage(
          InputImage.fromFilePath(imagePaths[i]),
        );
        final paragraphs = <String>[];
        final lines = <OcrLine>[];
        for (final block in result.blocks) {
          final texts = [
            for (final l in block.lines)
              if (l.text.trim().isNotEmpty) l.text.trim(),
          ];
          if (texts.isNotEmpty) paragraphs.add(texts.join(' '));
          for (final l in block.lines) {
            if (l.text.trim().isEmpty) continue;
            lines.add(OcrLine(l.text.trim(), l.boundingBox));
          }
        }
        pages.add(
          OcrPage(
            text: result.text.trim(),
            paragraphs: paragraphs,
            lines: lines,
          ),
        );
      }
      return pages;
    } finally {
      await recognizer.close();
    }
  }
}
