import SwiftUI
import AVFoundation
import CarPlay

class AppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Configure Background Audio + AirPlay Video in the Car (iOS 26.4+) + Audio-Continuity
        do {
            try AVAudioSession.sharedInstance().setCategory(
                .playback,
                mode: .moviePlayback,
                options: [.allowAirPlay, .allowBluetooth, .allowBluetoothA2DP]
            )
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            print("[TonyTK CarPlay] AVAudioSession configuration error: \(error)")
        }

        UIApplication.shared.isIdleTimerDisabled = true
        UIApplication.shared.beginReceivingRemoteControlEvents()
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        if connectingSceneSession.role == .carTemplateApplication {
            let config = UISceneConfiguration(
                name: "CarPlayConfiguration",
                sessionRole: connectingSceneSession.role
            )
            config.delegateClass = CarPlaySceneDelegate.self
            return config
        } else if connectingSceneSession.role == .windowExternalDisplayNonInteractive {
            let config = UISceneConfiguration(
                name: "ExternalDisplayConfiguration",
                sessionRole: connectingSceneSession.role
            )
            config.delegateClass = ExternalDisplaySceneDelegate.self
            return config
        } else {
            let config = UISceneConfiguration(
                name: "DefaultConfiguration",
                sessionRole: connectingSceneSession.role
            )
            config.delegateClass = SceneDelegate.self
            return config
        }
    }
}

@main
struct Film4kApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        Settings {
            EmptyView()
        }
    }
}
