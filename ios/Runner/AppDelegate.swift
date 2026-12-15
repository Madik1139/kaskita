import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var shareChannel: FlutterMethodChannel?
  private var pendingSharedImagePath: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if let url = launchOptions?[.url] as? URL {
      handleIncomingImageURL(url)
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  override func application(
    _ app: UIApplication,
    open url: URL,
    options: [UIApplication.OpenURLOptionsKey: Any] = [:]
  ) -> Bool {
    if handleIncomingImageURL(url) {
      return true
    }
    return super.application(app, open: url, options: options)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "KasKitaShareIntent")
    if let messenger = registrar?.messenger() {
      let channel = FlutterMethodChannel(
        name: "id.kaskita.app/share_intent",
        binaryMessenger: messenger
      )
      channel.setMethodCallHandler { [weak self] call, result in
        if call.method == "consumePendingSharedImage" {
          let path = self?.pendingSharedImagePath
          self?.pendingSharedImagePath = nil
          result(path)
        } else {
          result(FlutterMethodNotImplemented)
        }
      }
      self.shareChannel = channel
    }
  }

  @discardableResult
  private func handleIncomingImageURL(_ url: URL) -> Bool {
    let didStartAccessing = url.startAccessingSecurityScopedResource()
    defer {
      if didStartAccessing {
        url.stopAccessingSecurityScopedResource()
      }
    }

    let ext = url.pathExtension.isEmpty ? "jpg" : url.pathExtension
    let fileName = "shared_receipt_\(Int(Date().timeIntervalSince1970 * 1000)).\(ext)"
    let destURL = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent(fileName)

    do {
      if FileManager.default.fileExists(atPath: destURL.path) {
        try FileManager.default.removeItem(at: destURL)
      }
      try FileManager.default.copyItem(at: url, to: destURL)
      let copiedPath = destURL.path
      if let channel = shareChannel {
        DispatchQueue.main.async {
          channel.invokeMethod("onSharedImage", arguments: copiedPath)
        }
      } else {
        pendingSharedImagePath = copiedPath
      }
      return true
    } catch {
      return false
    }
  }
}
