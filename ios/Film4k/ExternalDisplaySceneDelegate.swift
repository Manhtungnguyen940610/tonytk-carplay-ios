import UIKit

/// Layer 2 Zero-Entitlement External Display Scene (USB-C HDMI-to-CarPlay Dongle / Car TV Mate / AirPlay Display)
/// Renders a dedicated 100% fullscreen borderless Cinema WebView on the car screen (works even while driving in D)
/// while the iPhone screen operates as the Touch Remote Control Hub.
class ExternalDisplaySceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    var externalCarWebVC: CarPlayWebViewController?

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }

        let extWindow = UIWindow(windowScene: windowScene)
        extWindow.frame = windowScene.coordinateSpace.bounds
        let webVC = CarPlayWebViewController()
        self.externalCarWebVC = webVC
        extWindow.rootViewController = webVC
        extWindow.isHidden = false
        extWindow.makeKeyAndVisible()
        self.window = extWindow

        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRemoteCommand(_:)),
            name: .carPlayNavigate,
            object: nil
        )
        NotificationCenter.default.post(name: .carPlayDidConnect, object: nil)
        print("[TonyTK External Car Display] Connected 100% fullscreen car cinema scene.")
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        NotificationCenter.default.removeObserver(self, name: .carPlayNavigate, object: nil)
        NotificationCenter.default.post(name: .carPlayDidDisconnect, object: nil)
        self.externalCarWebVC = nil
        self.window = nil
    }

    @objc private func handleRemoteCommand(_ notification: Notification) {
        if let url = notification.userInfo?["url"] as? URL {
            externalCarWebVC?.loadURL(url)
        } else if let command = notification.userInfo?["command"] as? String {
            switch command {
            case "reload": externalCarWebVC?.reload()
            case "playPause": externalCarWebVC?.togglePlayPause()
            case "seekForward": externalCarWebVC?.seek(by: 30)
            case "seekBackward": externalCarWebVC?.seek(by: -15)
            case "fullscreen": externalCarWebVC?.toggleVideoFullscreen()
            case "radio4g": externalCarWebVC?.toggleRadio4GMode()
            case "next": externalCarWebVC?.triggerChannelStep(delta: 1)
            case "prev": externalCarWebVC?.triggerChannelStep(delta: -1)
            default: break
            }
        }
    }
}
