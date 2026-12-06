# Snappaper iOS widgets: setup (about 10 minutes in Xcode)

The Swift source is written; an Xcode **Widget Extension target** can only be created in Xcode, so these steps
add it. Nothing here was compiled (no Xcode where I worked): if Xcode reports an error, send me the message.

## What you get
| Widget | Sizes | Titles? |
|---|---|---|
| Quick scan | small (whole widget = Scan), medium (4 buttons), large (2x2), lock screen circle (iOS 16+) | never |
| Library | small, medium, large: counts, search, scan, shortcuts | never |
| Recent scans | small (latest scan), medium (2), large (3) | yes |

Same brand green, light and dark. Same data as Android (`snappaper/widgets` channel, same JSON, same actions).
The widget gallery shows sample content, so no preview images are needed on iOS.

## Already done in this zip (copy over your project)
- `ios/Runner/AppDelegate.swift`: registers the channel and holds the `WidgetBridge` (writes the App Group, reloads widgets, forwards taps)
- `ios/Runner/SceneDelegate.swift`: passes `snappaper://widget/...` taps to the bridge (cold start and running)
- `ios/Runner/Info.plist`: URL scheme `snappaper`, and `FlutterDeepLinkingEnabled = false`
  (so Flutter does not push widget URLs into your navigator as unknown routes)
- `ios/SnappaperWidgetsSource/*.swift`: the six widget files (not in any target yet)

## Steps in Xcode
1. Open `ios/Runner.xcworkspace`.
2. **File > New > Target > Widget Extension**. Product name `SnappaperWidgets`.
   Untick *Include Live Activity*, *Include Configuration App Intent* (and *Include Control* if shown). Finish.
   If asked to activate the scheme, choose Cancel (keep running the Runner scheme).
3. Select the **SnappaperWidgets** target > General > Minimum Deployments **15.0** (same as Runner).
   Its bundle id must be `com.snappaper.app.SnappaperWidgets` (Xcode's default: app id + name).
4. In the new `SnappaperWidgets` group, **delete the generated `.swift` files** (Move to Trash). Keep `Assets.xcassets` and `Info.plist`.
   Drag the six files from `ios/SnappaperWidgetsSource/` into that group. In the dialog tick **only** the
   `SnappaperWidgets` target.
5. **Signing & Capabilities > + Capability > App Groups** on **both** targets (Runner and SnappaperWidgets), using the
   same group: `group.com.snappaper.app` (it must be `group.` + your app's bundle id; the code derives it, so no editing).
   You need an App ID with App Groups in your Apple Developer account (Xcode can create it with automatic signing).
6. If the build says **"Cycle inside Runner"**: Runner > Build Phases, drag **Embed Foundation Extensions** above
   **Thin Binary** / **Run Script**.
7. If Xcode says SceneDelegate's `scene(...)` "does not override any method", delete the word `override` on that method
   (it depends on your Flutter version); if it says a call to `super` is missing a method, remove that `super` line.
8. Run on a device or simulator: touch and hold the home screen > **+** > Snappaper.

## Test checklist
1. Add all three widgets; check light and dark. The gallery shows sample data.
2. Open the app once (so it writes data): the widgets fill with your real counts and latest scans.
3. Tap Scan (cold start: kill the app first; and with the app in the background): it opens the camera, once.
4. Tap a recent scan: that document opens. Delete a document: the widget updates when you leave the app.
5. Library medium and large: Search and Favorites open the library; Favorites filters.
6. Lock screen (iOS 16+): add the Quick scan circle; tap it.
7. Dynamic Type / Bold text: nothing clipped.

## Notes
- iOS cannot add a widget from inside an app, so Settings only shows how to add one.
- Widgets follow the phone's light/dark mode, not the app's own theme setting.
- Small widgets allow one tap target, so small Quick scan always scans and small Library opens the library.
