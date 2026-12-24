import 'dart:ui' show FlutterView, Offset, PlatformDispatcher, Rect;

/// The rectangle iPad anchors its share popover to when the caller has no
/// particular button to point at: a 1 x 1 spot at the centre of the screen.
///
/// iPad shows the share sheet as a popover and needs a rectangle in screen
/// coordinates to attach it to. Without one the sheet can fail to open or appear
/// in a corner. iPhone, Android and the other platforms ignore the value.
///
/// Returns null when there is no window yet. [view] is for tests; the app uses
/// the main window.
Rect? defaultShareOrigin([FlutterView? view]) {
  final window = view ?? PlatformDispatcher.instance.implicitView;
  if (window == null) return null;
  final size = window.physicalSize / window.devicePixelRatio;
  if (size.isEmpty) return null;
  return Rect.fromCenter(
    center: Offset(size.width / 2, size.height / 2),
    width: 1,
    height: 1,
  );
}
