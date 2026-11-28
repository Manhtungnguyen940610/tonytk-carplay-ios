import UIKit
import CarPlay
import WebKit
import MediaPlayer

extension Notification.Name {
    static let carPlayDidConnect = Notification.Name("carPlayDidConnect")
    static let carPlayDidDisconnect = Notification.Name("carPlayDidDisconnect")
    static let carPlayNavigate = Notification.Name("carPlayNavigate")
}

struct CarPillarItem {
    let id: String
    let title: String
    let subtitle: String
    let sfSymbol: String
    let urlString: String
}

let kTonyTKCarPillars: [CarPillarItem] = [
    CarPillarItem(id: "cockpit", title: "Taplo Chính", subtitle: "Trung tâm Ô tô & Đài nhanh", sfSymbol: "car.fill", urlString: "https://giaitri.tonytk.xyz/car"),
    CarPillarItem(id: "ytmusic", title: "Music Pro", subtitle: "Karaoke chữ lớn · 30 Themes · EQ", sfSymbol: "music.note.tv.fill", urlString: "https://giaitri.tonytk.xyz/youtubemusic?car=1"),
    CarPillarItem(id: "dj", title: "Nhạc DJ", subtitle: "Nonstop · Diijam · Mix đường dài", sfSymbol: "headphones", urlString: "https://giaitri.tonytk.xyz/dj?car=1"),
    CarPillarItem(id: "zing", title: "Zing MP3", subtitle: "Nhạc Việt 320K · BXH · Radio", sfSymbol: "waveform.circle.fill", urlString: "https://giaitri.tonytk.xyz/zing?car=1"),
    CarPillarItem(id: "sports", title: "Bóng Đá Live", subtitle: "Trực tiếp BLV Việt · Đài 4G", sfSymbol: "sportscourt.fill", urlString: "https://giaitri.tonytk.xyz/sports?car=1"),
    CarPillarItem(id: "tv", title: "Truyền Hình", subtitle: "VTV · HTV · THVL · TV360", sfSymbol: "tv.fill", urlString: "https://giaitri.tonytk.xyz/tv?car=1"),
    CarPillarItem(id: "youtube", title: "YouTube", subtitle: "MV · Podcast · Không quảng cáo", sfSymbol: "play.rectangle.fill", urlString: "https://giaitri.tonytk.xyz/youtube?car=1"),
    CarPillarItem(id: "movies", title: "Phim & 4K", subtitle: "Phim bộ · Phim lẻ · Rạp 4K HDR", sfSymbol: "film.fill", urlString: "https://giaitri.tonytk.xyz/phim?car=1")
]

class CarPlaySceneDelegate: UIResponder, CPTemplateApplicationSceneDelegate, CPMapTemplateDelegate {
    var interfaceController: CPInterfaceController?
    var carWindow: CPWindow?
    var carWebViewController: CarPlayWebViewController?
    private var rootMapTemplate: CPMapTemplate?

    // MARK: - 1. Connected WITH CPWindow (carplay-maps entitlement / P12 Cert / TrollStore)
    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController,
        to window: CPWindow
    ) {
        self.interfaceController = interfaceController
        self.carWindow = window

        let webVC = CarPlayWebViewController()
        self.carWebViewController = webVC
        window.rootViewController = webVC
        window.isHidden = false

        // CRITICAL FIX: CPMapTemplate is the ONLY CarPlay template with a transparent background
        // canvas that exposes CPWindow.rootViewController (our video/WebView) underneath.
        let mapTemplate = buildTransparentCinemaMapTemplate()
        self.rootMapTemplate = mapTemplate
        interfaceController.setRootTemplate(mapTemplate, animated: false, completion: nil)

        registerRemoteObservers()
        NotificationCenter.default.post(name: .carPlayDidConnect, object: nil)
        print("[TonyTK CarPlay] Connected with transparent CPMapTemplate video canvas.")
    }

    // MARK: - 2. Connected WITHOUT CPWindow (carplay-audio entitlement fallback)
    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didConnect interfaceController: CPInterfaceController
    ) {
        self.interfaceController = interfaceController
        let listTemplate = buildAudioFallbackListTemplate()
        interfaceController.setRootTemplate(listTemplate, animated: false, completion: nil)
        registerRemoteObservers()
        NotificationCenter.default.post(name: .carPlayDidConnect, object: nil)
        print("[TonyTK CarPlay] Connected in CarPlay Audio template mode.")
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController,
        from window: CPWindow
    ) {
        cleanupDisconnect()
    }

    func templateApplicationScene(
        _ templateApplicationScene: CPTemplateApplicationScene,
        didDisconnectInterfaceController interfaceController: CPInterfaceController
    ) {
        cleanupDisconnect()
    }

    private func registerRemoteObservers() {
        NotificationCenter.default.removeObserver(self, name: .carPlayNavigate, object: nil)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleRemoteNavigation(_:)),
            name: .carPlayNavigate,
            object: nil
        )
    }

    private func cleanupDisconnect() {
        self.interfaceController = nil
        self.carWindow = nil
        self.carWebViewController = nil
        self.rootMapTemplate = nil
        NotificationCenter.default.removeObserver(self, name: .carPlayNavigate, object: nil)
        NotificationCenter.default.post(name: .carPlayDidDisconnect, object: nil)
    }

    // MARK: - Transparent CPMapTemplate Root (Exposes 100% Video Canvas on CPWindow)
    private func buildTransparentCinemaMapTemplate() -> CPMapTemplate {
        let map = CPMapTemplate()
        map.mapDelegate = self
        map.automaticallyHidesNavigationBar = true
        map.hidesButtonsWithNavigationBar = true

        // Leading Bar Buttons: 8-Category Menu & Taplo Home
        let btnMenu = CPBarButton(title: "8 Chuyên Mục") { [weak self] _ in
            self?.presentCategoriesGrid()
        }
        let btnHome = CPBarButton(title: "Taplo") { [weak self] _ in
            if let url = URL(string: "https://giaitri.tonytk.xyz/car") {
                self?.carWebViewController?.loadURL(url)
            }
        }
        map.leadingNavigationBarButtons = [btnMenu, btnHome]

        // Trailing Bar Buttons: 4G Radio Mode & Fullscreen
        let btnRadio = CPBarButton(title: "Đài 4G") { [weak self] _ in
            self?.carWebViewController?.toggleRadio4GMode()
        }
        let btnFull = CPBarButton(title: "Toàn Màn") { [weak self] _ in
            self?.carWebViewController?.toggleVideoFullscreen()
        }
        map.trailingNavigationBarButtons = [btnRadio, btnFull]

        return map
    }

    private func presentCategoriesGrid() {
        guard let ic = interfaceController else { return }
        let buttons: [CPGridButton] = kTonyTKCarPillars.map { item in
            CPGridButton(
                titleVariants: [item.title, item.subtitle],
                image: UIImage(systemName: item.sfSymbol) ?? UIImage()
            ) { [weak self] _ in
                if let url = URL(string: item.urlString) {
                    self?.carWebViewController?.loadURL(url)
                }
                self?.interfaceController?.popToRootTemplate(animated: true, completion: nil)
            }
        }
        let grid = CPGridTemplate(title: "TonyTK CarPlay (8 Mục Ô Tô)", gridButtons: buttons)
        ic.pushTemplate(grid, animated: true, completion: nil)
    }

    private func buildAudioFallbackListTemplate() -> CPListTemplate {
        let items: [CPListItem] = kTonyTKCarPillars.map { pillar in
            let item = CPListItem(
                text: pillar.title,
                detailText: pillar.subtitle,
                image: UIImage(systemName: pillar.sfSymbol)
            )
            item.handler = { [weak self] _, completion in
                if let url = URL(string: pillar.urlString) {
                    NotificationCenter.default.post(
                        name: .carPlayNavigate,
                        object: nil,
                        userInfo: ["url": url, "fromCarAudioTemplate": true]
                    )
                }
                self?.interfaceController?.pushTemplate(CPNowPlayingTemplate.shared, animated: true, completion: nil)
                completion()
            }
            return item
        }
        let section = CPListSection(items: items)
        return CPListTemplate(title: "TonyTK CarPlay Audio & Radio", sections: [section])
    }

    @objc private func handleRemoteNavigation(_ notification: Notification) {
        if let url = notification.userInfo?["url"] as? URL {
            carWebViewController?.loadURL(url)
            interfaceController?.popToRootTemplate(animated: true, completion: nil)
        } else if let command = notification.userInfo?["command"] as? String {
            switch command {
            case "reload":
                carWebViewController?.reload()
            case "playPause":
                carWebViewController?.togglePlayPause()
            case "seekForward":
                carWebViewController?.seek(by: 30)
            case "seekBackward":
                carWebViewController?.seek(by: -15)
            case "fullscreen":
                carWebViewController?.toggleVideoFullscreen()
            case "radio4g":
                carWebViewController?.toggleRadio4GMode()
            case "next":
                carWebViewController?.triggerChannelStep(delta: 1)
            case "prev":
                carWebViewController?.triggerChannelStep(delta: -1)
            default:
                break
            }
        }
    }
}
