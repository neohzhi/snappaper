# Snappaper iOS widgets: setup (about 10 minutes in Xcode)

Taps and data go through the **home_widget** plugin (`HomeWidget.saveWidgetData`, `updateWidget`,
`widgetClicked`). The Swift widget source is written; an Xcode **Widget Extension target** can only be created
in Xcode, so these steps add it. The Swift sources were written without Xcode available and have not been verified in a build:
if Xcode reports an error, fix it in `ios/SnappaperWidgetsSource/`.

## What you get
| Widget | Sizes | Titles? |
|---|---|---|
| Quick scan | small (whole widget = Scan), medium (4 buttons), large (2x2), lock screen circle (iOS 16+) | never |
| Library | small, medium, large: counts, search, scan, shortcuts | never |
| Recent scans | small (latest scan), medium and large (as many rows as the height fits) | yes |

Same brand green, light and dark. The widget gallery shows sample content, so no preview images are needed.

## Files
- `ios/SnappaperWidgetsSource/*.swift`: the six widget files (not in any target yet)
- `ios/Runner/Info.plist`: URL scheme `snappaper`, and `FlutterDeepLinkingEnabled = false`
  (so Flutter does not push widget URLs into your navigator as unknown routes)
- `ios/Runner/AppDelegate.swift` and `SceneDelegate.swift`: unchanged. The plugin registers
  its own URL handling, so no code is needed there.

## Steps in Xcode
1. `flutter pub get`, then open `ios/Runner.xcworkspace`.
2. **File > New > Target > Widget Extension**. Product name `SnappaperWidgets`.
   Untick *Include Live Activity*, *Include Configuration App Intent* (and *Include Control* if shown). Finish.
   If asked to activate the scheme, choose Cancel (keep running the Runner scheme).
3. Select the **SnappaperWidgets** target > General > Minimum Deployments **15.0** (same as Runner).
   Its bundle id must be `com.snappaper.app.SnappaperWidgets` (Xcode's default: app id + name).
4. In the new `SnappaperWidgets` group, **delete the generated `.swift` files** (Move to Trash). Keep `Assets.xcassets` and `Info.plist`.
   Drag the six files from `ios/SnappaperWidgetsSource/` into that group. In the dialog tick **only** the
   `SnappaperWidgets` target.
5. **Signing & Capabilities > + Capability > App Groups** on **both** targets (Runner and SnappaperWidgets), using the
   same group: `group.com.snappaper.app`. It must be `group.` + your app's bundle id, because that value is in
   `HomeWidgetBridge.appGroupId` (Dart) and derived in `Support.swift`. You need an App ID with App Groups in your
   Apple Developer account (Xcode can create it with automatic signing).
6. If the build says **"Cycle inside Runner"**: Runner > Build Phases, drag **Embed Foundation Extensions** above
   **Thin Binary** / **Run Script**.
7. In `lib/features/widgets/data/widget_bridge.dart`, set `kIosWidgetExtensionBuilt = true`. Until then the app does not
   send widget data on iOS and hides its Home screen settings section, because there is no widget to update.
8. Run on a device or simulator: touch and hold the home screen > **+** > Snappaper.

## Test checklist
1. Add all three widgets; check light and dark. The gallery shows sample data.
2. Open the app once (so it saves data): the widgets fill with your real counts and latest scans.
3. Tap Scan with the app killed, in the background, and open on a document page: each opens the camera once.
4. Tap a recent scan: that document opens. Delete a document: the widget updates when you leave the app.
5. Library medium and large: Search and Favorites open the library; Favorites filters.
6. Lock screen (iOS 16+): add the Quick scan circle; tap it.
7. Dynamic Type / Bold text: nothing clipped.

## Notes
- iOS cannot add a widget from inside an app, so Settings only shows how to add one.
- Widgets follow the phone's light/dark mode, not the app's own theme setting.
- Small widgets allow one tap target, so small Quick scan always scans and small Library opens the library.
