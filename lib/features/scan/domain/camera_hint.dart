import 'package:snappaper/core/l10n/locale_engine.dart';
import 'package:snappaper/l10n/app_localizations.dart';

/// The line of guidance shown over the camera.
String cameraHint({
  required bool isId,
  required List<String> sideLabels,
  required int shotCount,
  required bool found,
  required bool autoOn,
  required bool lowConfidence,
  required bool autoHolding,
  required bool detectorUnavailable,
  required int misses,
  AppLocalizations? l10n,
}) {
  final t = l10n ?? lookupSafeAppLocalizations(null);
  if (isId && sideLabels.isNotEmpty) {
    final side = sideLabels[shotCount.clamp(0, sideLabels.length - 1)];
    if (!found) return t.cameraHintIdPlace(side);
    if (autoOn && lowConfidence) return t.cameraHintIdUnclear(side);
    if (autoOn) {
      return autoHolding
          ? t.cameraHintIdHold(side)
          : t.cameraHintIdDetectedAuto(side);
    }
    return t.cameraHintIdDetectedManual(side);
  }
  if (detectorUnavailable) return t.cameraHintDetectorOff;
  if (!found) {
    return misses >= 15 ? t.cameraHintNoEdges : t.cameraHintLooking;
  }
  if (autoOn && lowConfidence) return t.cameraHintUnclear;
  if (autoOn) {
    return autoHolding ? t.cameraHintHoldSteady : t.cameraHintFoundAuto;
  }
  return t.cameraHintFoundManual;
}
