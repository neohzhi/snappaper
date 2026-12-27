import 'package:snappaper/l10n/app_localizations.dart';

/// When the crop screen should ask the person to check the auto outline.
///
/// The learned page model is wrong mostly on stacks and on sheets lying on other
/// sheets (it outlines the pile, or the sheet behind). Those outlines tend to
/// carry a low [QuadEvidence.confidence], but the signal is only moderate: it
/// flags some good outlines and misses some bad ones, so treat the hint as a soft
/// nudge, never a block. Documents only: cards were not evaluated.
class OutlineReview {
  OutlineReview._();

  /// Outlines whose confidence is below this are flagged.
  static const double threshold = 0.25;

  /// True when the person should be asked to check the outline: nothing was
  /// found (the frame is the whole photo), the confidence could not be measured,
  /// or it is below [threshold].
  static bool needsReview({required bool found, double? confidence}) {
    if (!found) return true;
    if (confidence == null || confidence.isNaN) return true;
    return confidence < threshold;
  }

  static String message({required bool found}) => found
      ? 'Check the outline. Drag the corners onto the page edge.'
      : 'No page found. Drag the corners onto the page edge.';

  static String localizedMessage(
    AppLocalizations l10n, {
    required bool found,
  }) => found ? l10n.cropOutlineCheck : l10n.cropOutlineNotFound;
}
