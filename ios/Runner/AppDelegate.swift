import Flutter
import Network
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    if Bundle.main.bundleIdentifier == "com.mutanttech.one11group.dev" {
      UNUserNotificationCenter.current().delegate = self as? UNUserNotificationCenterDelegate
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    FlutterEventChannel(
      name: "one11/image_prefetch",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    ).setStreamHandler(ImageNetworkStream())
    guard Bundle.main.bundleIdentifier == "com.mutanttech.one11group.dev" else { return }
    let badge = FlutterMethodChannel(
      name: "one11.dev/badge",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    badge.setMethodCallHandler { call, result in
      guard call.method == "set", let count = call.arguments as? Int, count >= 0 else {
        result(FlutterMethodNotImplemented)
        return
      }
      if #available(iOS 16.0, *) {
        UNUserNotificationCenter.current().setBadgeCount(count) { error in
          DispatchQueue.main.async {
            if error != nil {
              result(FlutterError(code: "badge", message: "Could not update badge", details: nil))
            } else {
              result(nil)
            }
          }
        }
      } else {
        UIApplication.shared.applicationIconBadgeNumber = count
        result(nil)
      }
    }
  }
}

private final class ImageNetworkStream: NSObject, FlutterStreamHandler {
  private var monitor: NWPathMonitor?

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    monitor?.cancel()
    let next = NWPathMonitor()
    monitor = next
    next.pathUpdateHandler = { [weak self, weak next] path in
      guard let next = next, self?.monitor === next else { return }
      events(path.status == .satisfied && !path.isExpensive && !path.isConstrained &&
        !path.usesInterfaceType(.cellular))
    }
    next.start(queue: .main)
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    monitor?.cancel()
    monitor = nil
    return nil
  }

  deinit { monitor?.cancel() }
}
