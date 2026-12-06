import Flutter
import UIKit
#if canImport(WidgetKit)
import WidgetKit
#endif

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Home screen widgets: same "snappaper/widgets" channel as Android.
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "SnappaperWidgetBridge") {
      WidgetBridge.shared.register(messenger: registrar.messenger())
    }
  }
}

/// Talks to Dart over "snappaper/widgets" (same messages as Android):
///  - attach        Dart is listening; returns the widget tap that is still waiting (or nil).
///  - take          same, without changing anything else: Dart calls it whenever the app returns to
///                  the foreground, so a tap whose push was missed is still picked up.
///  - sync(json)    library summary: saved to the App Group and the widgets are reloaded.
///  - canPin / pin  iOS cannot add widgets from inside an app: both return false.
///  - launchAction  (native -> Dart) a widget was tapped while the app was already running.
final class WidgetBridge {
  static let shared = WidgetBridge()

  private static let snapshotKey = "snappaper.widget.snapshot"  // same key as the widget extension
  private static let scheme = "snappaper"
  private static let known: Set<String> = [
    "scan", "import_file", "gallery", "id_card", "search", "favorites", "library", "open_document",
  ]

  private var channel: FlutterMethodChannel?
  private var attached = false
  private var pending: [String: Any]?  // newest unconfirmed tap, with its sequence number
  private var seq = 0

  /// "group.<app bundle id>". The widget extension derives the same value; enable this App Group on
  /// both targets.
  private var appGroupId: String { "group." + (Bundle.main.bundleIdentifier ?? "com.snappaper.app") }

  func register(messenger: FlutterBinaryMessenger) {
    attached = false  // a new engine means a new Dart side that has not attached yet
    let ch = FlutterMethodChannel(name: "snappaper/widgets", binaryMessenger: messenger)
    ch.setMethodCallHandler { [weak self] call, result in self?.handle(call, result) }
    channel = ch
  }

  private func handle(_ call: FlutterMethodCall, _ result: @escaping FlutterResult) {
    switch call.method {
    case "attach":
      attached = true
      result(takePending())
    case "take":
      result(takePending())
    case "sync":
      guard let json = call.arguments as? String, isValid(json),
        let defaults = UserDefaults(suiteName: appGroupId)
      else {
        result(false)
        return
      }
      defaults.set(json, forKey: WidgetBridge.snapshotKey)
      #if canImport(WidgetKit)
      WidgetCenter.shared.reloadAllTimelines()
      #endif
      result(true)
    case "canPin", "pin":
      result(false)
    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private func takePending() -> [String: Any]? {
    let p = pending
    pending = nil
    return p
  }

  /// A reply counts as delivered unless it is an error or "not implemented".
  private func isDelivered(_ reply: Any?) -> Bool {
    if reply is FlutterError { return false }
    if let r = reply as? NSObject, r === FlutterMethodNotImplemented { return false }
    return true
  }

  private func isValid(_ json: String) -> Bool {
    guard let data = json.data(using: .utf8),
      let obj = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any]
    else { return false }
    return obj["total"] is NSNumber
  }

  /// Handles snappaper://widget/<action>. Returns true when the URL was ours (even if malformed), so
  /// nothing else, including Flutter's deep-link routing, sees it.
  @discardableResult
  func handle(url: URL) -> Bool {
    guard url.scheme == WidgetBridge.scheme, url.host == "widget" else { return false }
    let name = url.lastPathComponent
    guard WidgetBridge.known.contains(name) else { return true }
    var action: [String: Any] = ["action": name]
    if name == "open_document" {
      let id = URLComponents(url: url, resolvingAgainstBaseURL: false)?
        .queryItems?.first(where: { $0.name == "id" })?.value
      guard let docId = id, !docId.isEmpty else { return true }
      action["docId"] = docId
    }
    seq += 1
    let mySeq = seq
    action["seq"] = mySeq
    pending = action  // the newest tap wins; cleared only when Dart confirms
    if attached, let ch = channel {
      ch.invokeMethod("launchAction", arguments: action) { [weak self] reply in
        guard let self = self, self.isDelivered(reply) else { return }
        if (self.pending?["seq"] as? Int) == mySeq { self.pending = nil }
      }
    }
    return true
  }
}
