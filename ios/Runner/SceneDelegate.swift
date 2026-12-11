import Flutter
import UIKit

enum ScreenPrivacyState {
  static var isProtected = false
}

class SceneDelegate: FlutterSceneDelegate {
  private static let privacyOverlayTag = 948271

  static func removeAllPrivacyOverlays() {
    for connectedScene in UIApplication.shared.connectedScenes {
      guard let windowScene = connectedScene as? UIWindowScene else { continue }
      for window in windowScene.windows {
        window.viewWithTag(privacyOverlayTag)?.removeFromSuperview()
      }
    }
  }

  override func sceneWillResignActive(_ scene: UIScene) {
    super.sceneWillResignActive(scene)
    guard ScreenPrivacyState.isProtected,
          let windowScene = scene as? UIWindowScene else {
      return
    }
    let windows = windowScene.windows
    for window in windows {
      if window.viewWithTag(Self.privacyOverlayTag) != nil {
        continue
      }
      let blurView = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
      blurView.frame = window.bounds
      blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      blurView.tag = Self.privacyOverlayTag
      window.addSubview(blurView)
    }
  }

  override func sceneDidBecomeActive(_ scene: UIScene) {
    super.sceneDidBecomeActive(scene)
    guard let windowScene = scene as? UIWindowScene else {
      return
    }
    for window in windowScene.windows {
      window.viewWithTag(Self.privacyOverlayTag)?.removeFromSuperview()
    }
  }
}
