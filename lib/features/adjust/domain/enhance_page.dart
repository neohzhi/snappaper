import 'package:snappaper/core/imaging/processing/page_adjust.dart';

/// One page as the Filter and Adjust screens see it.
class EnhancePage {
  const EnhancePage({
    required this.basePath,
    required this.thumbPath,
    required this.current,
    this.signed = false,
  });

  /// Picture the preview is rendered from: the untouched original when the
  /// document kept one, otherwise the finished page.
  final String basePath;

  /// The page as it looks now (for the page picker).
  final String thumbPath;

  /// Look and sliders the page has right now.
  final PageAdjust current;

  /// A signature is burned in; re-rendering from the original removes it.
  final bool signed;
}
