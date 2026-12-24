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
}) {
  if (isId && sideLabels.isNotEmpty) {
    final side = sideLabels[shotCount.clamp(0, sideLabels.length - 1)];
    if (!found) return '$side: place the card inside the frame';
    if (autoOn && lowConfidence) return '$side: edges unclear, tap to capture';
    if (autoOn) {
      return autoHolding
          ? '$side: hold steady…'
          : '$side: card detected, hold steady to auto-capture';
    }
    return '$side: card detected, tap to capture';
  }
  if (detectorUnavailable) {
    return 'Auto-detect is off: frame the page and tap the shutter';
  }
  if (!found) {
    return misses >= 15
        ? 'No page edges found: try a plain, contrasting background'
        : 'Looking for the page…';
  }
  if (autoOn && lowConfidence) return 'Edges unclear: tap to capture';
  if (autoOn) {
    return autoHolding
        ? 'Hold steady…'
        : 'Page found: hold steady to auto-capture';
  }
  return 'Page found: tap to capture';
}
