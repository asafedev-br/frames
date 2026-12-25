import Flutter
import UIKit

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
    // Mesmo canal do Android: aqui só abre links.
    FlutterMethodChannel(
      name: "frames/android",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setMethodCallHandler { chamada, resposta in
      guard chamada.method == "abrirLink",
        let texto = chamada.arguments as? String,
        let url = URL(string: texto)
      else {
        resposta(FlutterMethodNotImplemented)
        return
      }
      UIApplication.shared.open(url)
      resposta(nil)
    }
  }
}
