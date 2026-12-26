import Flutter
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
