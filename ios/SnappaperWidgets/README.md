# Snappaper iOS widgets

The `SnappaperWidgets` extension target is already in `ios/Runner.xcodeproj` and embedded in Runner.
Taps and data go through the `home_widget` plugin, with the same JSON the Android widgets read.

| Widget | Sizes | Titles? |
|---|---|---|
| Quick scan | small (whole widget scans), medium (4 buttons), large (2x2), lock screen circle (iOS 16+) | never |
| Library | small, medium, large | never |
| Recent scans | small (latest scan), medium and large | yes |

Widgets follow the phone's light/dark setting, not the app's own theme. The gallery shows sample data.
Document titles are only saved for the widgets while a Recent scans widget is on a home screen.

## Before the first device build
1. In Apple Developer > Identifiers, add the App Group `group.com.snappaper.app` and enable it on both App IDs:
   `com.snappaper.app` and `com.snappaper.app.SnappaperWidgets`.
2. Xcode > Runner.xcworkspace > Signing & Capabilities: pick your Team for `Runner` and `SnappaperWidgets`
   (the App Groups capability is already in their `.entitlements` files).
   A free Apple ID cannot use App Groups; the widgets then cannot run on a real device.
3. Keep the extension's bundle id as `<app bundle id>.SnappaperWidgets`: `Support.swift` derives the App Group from it.
   `test/ios_widget_contract_test.dart` fails if the ids, group or widget kinds drift apart.

## Check on a device
1. Add all three widgets (touch and hold the home screen > + > Snappaper); check light and dark.
2. Open the app once so it saves data: the widgets fill with your real counts and latest scans.
3. Tap Scan with the app killed, in the background, and open on a document page: each opens the camera once.
4. Tap a recent scan: that document opens. Delete a document: the widget updates when you leave the app.
5. Library medium and large: Search and Favorites open the library; Favorites filters.
6. Lock screen (iOS 16+): add the Quick scan circle and tap it.
7. Dynamic Type / Bold text: nothing clipped.

## Notes
- The extension's version comes from the app's (`FLUTTER_BUILD_NAME` / `FLUTTER_BUILD_NUMBER`), as App Store upload requires.
- iOS cannot add a widget from inside an app, so Settings only shows how to add one.
- `.github/workflows/ios-build-check.yml` compiles the app and the extension on macOS without signing.
