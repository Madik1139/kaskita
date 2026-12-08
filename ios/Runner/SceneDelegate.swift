import Flutter
import UIKit

class SceneDelegate: FlutterSceneDelegate {
    private var privacyBlurView: UIVisualEffectView?

    override func sceneWillResignActive(_ scene: UIScene) {
        super.sceneWillResignActive(scene)
        guard let window = self.window, privacyBlurView == nil else { return }
        let blurEffect = UIBlurEffect(style: .systemMaterial)
        let blurView = UIVisualEffectView(effect: blurEffect)
        blurView.frame = window.bounds
        blurView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        window.addSubview(blurView)
        privacyBlurView = blurView
    }

    override func sceneDidBecomeActive(_ scene: UIScene) {
        super.sceneDidBecomeActive(scene)
        privacyBlurView?.removeFromSuperview()
        privacyBlurView = nil
    }
}
