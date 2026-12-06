import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {

  // Cold start from a widget tap.
  override func scene(
    _ scene: UIScene,
    willConnectTo session: UISceneSession,
    options connectionOptions: UIScene.ConnectionOptions
  ) {
    super.scene(scene, willConnectTo: session, options: connectionOptions)
    for context in connectionOptions.urlContexts {
      WidgetBridge.shared.handle(url: context.url)
    }
  }

  // Widget tap while the app is already running.
  override func scene(_ scene: UIScene, openURLContexts URLContexts: Set<UIOpenURLContext>) {
    var handledAll = true
    for context in URLContexts where !WidgetBridge.shared.handle(url: context.url) {
      handledAll = false
    }
    if !handledAll {
      super.scene(scene, openURLContexts: URLContexts)
    }
  }
}
