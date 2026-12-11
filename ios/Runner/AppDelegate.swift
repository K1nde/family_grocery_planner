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

    let privacyChannel = FlutterMethodChannel(
      name: "com.sambag.app/privacy",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    privacyChannel.setMethodCallHandler { call, result in
      guard call.method == "setSecure" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let args = call.arguments as? [String: Any]
      let secure = (args?["secure"] as? Bool) ?? false
      DispatchQueue.main.async {
        ScreenPrivacyState.isProtected = secure
        if !secure {
          SceneDelegate.removeAllPrivacyOverlays()
        }
        result(nil)
      }
    }

    let shareChannel = FlutterMethodChannel(
      name: "com.sambag.app/share",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    shareChannel.setMethodCallHandler { [weak self] call, result in
      guard call.method == "share" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard
        let args = call.arguments as? [String: Any],
        let text = args["text"] as? String,
        !text.isEmpty
      else {
        result(false)
        return
      }
      DispatchQueue.main.async {
        guard let presenter = self?.topViewController() else {
          result(false)
          return
        }
        let activityVC = UIActivityViewController(
          activityItems: [text],
          applicationActivities: nil
        )
        if let popover = activityVC.popoverPresentationController {
          popover.sourceView = presenter.view
          popover.sourceRect = CGRect(
            x: presenter.view.bounds.midX,
            y: presenter.view.bounds.midY,
            width: 0,
            height: 0
          )
          popover.permittedArrowDirections = []
        }
        presenter.present(activityVC, animated: true) {
          result(true)
        }
      }
    }

    let settingsChannel = FlutterMethodChannel(
      name: "com.sambag.app/settings",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    settingsChannel.setMethodCallHandler { call, result in
      switch call.method {
      case "openAppSettings":
        DispatchQueue.main.async {
          guard
            let url = URL(string: UIApplication.openSettingsURLString),
            UIApplication.shared.canOpenURL(url)
          else {
            result(false)
            return
          }
          UIApplication.shared.open(url, options: [:]) { success in
            result(success)
          }
        }
      case "getAppVersion":
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String
        result(version ?? "")
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func topViewController() -> UIViewController? {
    let keyWindow = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = keyWindow?.rootViewController
    while let presented = top?.presentedViewController {
      top = presented
    }
    return top
  }
}
