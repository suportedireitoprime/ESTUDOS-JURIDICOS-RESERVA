import Flutter
import GoogleMaps
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let chave = Bundle.main.object(forInfoDictionaryKey: "GMSApiKey") as? String,
       !chave.isEmpty {
      GMSServices.provideAPIKey(chave)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    // Espaco livre real do volume, para o cartao Armazenamento do
    // Modo Offline medir uso e cota sem inventar.
    guard let registrar = engineBridge.pluginRegistry.registrar(
      forPlugin: "VacatioOfflineEspaco") else { return }
    let canal = FlutterMethodChannel(
      name: "vacatio/offline_espaco",
      binaryMessenger: registrar.messenger())
    canal.setMethodCallHandler { call, result in
      guard call.method == "espaco" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let documentos = FileManager.default.urls(
        for: .documentDirectory, in: .userDomainMask).first
      let valores = try? documentos?.resourceValues(forKeys: [
        .volumeTotalCapacityKey,
        .volumeAvailableCapacityForImportantUsageKey,
      ])
      result([
        "total": valores?.volumeTotalCapacity ?? 0,
        "livre": valores?.volumeAvailableCapacityForImportantUsage ?? 0,
      ])
    }
  }
}
