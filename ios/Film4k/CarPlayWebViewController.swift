import UIKit
import WebKit
import AVKit
import AVFoundation
import MediaPlayer

class CarPlayWebViewController: UIViewController, WKNavigationDelegate, WKUIDelegate, WKScriptMessageHandler {
    private var webView: WKWebView!
    private var loadingIndicator: UIActivityIndicatorView!
    private var floatingControls: UIVisualEffectView!
    private var isControlsVisible: Bool = true
    private var hideTimer: Timer?
    private var isRadio4GMode: Bool = false

    // Default to the dedicated Automotive Cockpit (/car)
    private let homeURL = URL(string: "https://giaitri.tonytk.xyz/car")!

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupWebView()
        setupFloatingControls()
        setupLoadingIndicator()
        setupSteeringWheelRemoteCommands()
        setupAudioContinuityNotifications()
        loadURL(homeURL)
    }

    override var prefersStatusBarHidden: Bool {
        return true
    }

    private func setupWebView() {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let customUA = "Mozilla/5.0 (iPad; CPU OS 18_4 like Mac OS X) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/18.4 Mobile/15E148 Safari/604.1 Film4kCarPlay/10.1"
        config.applicationNameForUserAgent = "Film4kCarPlay/10.1"

        // Inject Automotive Family-Safe & AirPlay Video Enhancer
        let scriptSource = """
        (function() {
            var style = document.createElement('style');
            style.innerHTML = `
                body { background-color: #000000 !important; color: #ffffff !important; -webkit-tap-highlight-color: transparent; }
                a[href*="/jav"], a[href*="/adult"] { display: none !important; }
                .video-wrap, #hls-player, video { max-height: 100vh !important; }
                .server-btn, .sub-chip, .p4k-btn, .btn-play, .car-btn {
                    min-height: 52px !important;
                    min-width: 52px !important;
                }
                ::-webkit-scrollbar { display: none !important; }
            `;
            document.head.appendChild(style);
            document.querySelectorAll('video').forEach(function(v) {
                v.setAttribute('playsinline', '');
                v.setAttribute('webkit-playsinline', '');
                v.setAttribute('x-webkit-airplay', 'allow');
            });
        })();
        """
        let userScript = WKUserScript(source: scriptSource, injectionTime: .atDocumentEnd, forMainFrameOnly: false)
        config.userContentController.addUserScript(userScript)
        config.userContentController.add(self, name: "carplayBridge")

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.customUserAgent = customUA
        webView.navigationDelegate = self
        webView.uiDelegate = self
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never

        let tapGesture = UITapGestureRecognizer(target: self, action: #selector(toggleFloatingControls))
        tapGesture.cancelsTouchesInView = false
        view.addGestureRecognizer(tapGesture)

        view.addSubview(webView)
    }

    // MARK: - Steering Wheel Controls & Audio-Continuity (Keep Audio Playing When Switching to Maps / Drive D)
    private func setupSteeringWheelRemoteCommands() {
        let cc = MPRemoteCommandCenter.shared()
        cc.playCommand.isEnabled = true
        cc.playCommand.addTarget { [weak self] _ in
            self?.setMediaPlaying(true)
            return .success
        }
        cc.pauseCommand.isEnabled = true
        cc.pauseCommand.addTarget { [weak self] _ in
            self?.setMediaPlaying(false)
            return .success
        }
        cc.togglePlayPauseCommand.isEnabled = true
        cc.togglePlayPauseCommand.addTarget { [weak self] _ in
            self?.togglePlayPause()
            return .success
        }
        cc.nextTrackCommand.isEnabled = true
        cc.nextTrackCommand.addTarget { [weak self] _ in
            self?.triggerChannelStep(delta: 1)
            return .success
        }
        cc.previousTrackCommand.isEnabled = true
        cc.previousTrackCommand.addTarget { [weak self] _ in
            self?.triggerChannelStep(delta: -1)
            return .success
        }
        cc.skipForwardCommand.isEnabled = true
        cc.skipForwardCommand.preferredIntervals = [30]
        cc.skipForwardCommand.addTarget { [weak self] _ in
            self?.seek(by: 30)
            return .success
        }
        cc.skipBackwardCommand.isEnabled = true
        cc.skipBackwardCommand.preferredIntervals = [15]
        cc.skipBackwardCommand.addTarget { [weak self] _ in
            self?.seek(by: -15)
            return .success
        }
    }

    private func setupAudioContinuityNotifications() {
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(handleAppDidEnterBackground),
            name: UIApplication.didEnterBackgroundNotification,
            object: nil
        )
    }

    @objc private func handleAppDidEnterBackground() {
        // Audio-Continuity: Re-activate playback session and resume media if iOS paused video on scene switch
        try? AVAudioSession.sharedInstance().setActive(true)
        let js = """
        (function() {
            var m = document.querySelector('video') || document.querySelector('audio');
            if (m && m.src && m.paused) { m.play().catch(function(){}); }
        })();
        """
        webView?.evaluateJavaScript(js, completionHandler: nil)
    }

    private func setupFloatingControls() {
        let blurEffect = UIBlurEffect(style: .systemUltraThinMaterialDark)
        floatingControls = UIVisualEffectView(effect: blurEffect)
        floatingControls.layer.cornerRadius = 22
        floatingControls.clipsToBounds = true
        floatingControls.translatesAutoresizingMaskIntoConstraints = false

        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 14
        stack.alignment = .center
        stack.distribution = .equalSpacing
        stack.translatesAutoresizingMaskIntoConstraints = false

        let btnHome = createButton(systemName: "car.fill") { [weak self] in
            guard let self = self else { return }
            self.loadURL(self.homeURL)
        }
        let btnBack = createButton(systemName: "chevron.left") { [weak self] in
            if self?.webView.canGoBack == true { self?.webView.goBack() }
        }
        let btnPlay = createButton(systemName: "playpause.fill") { [weak self] in
            self?.togglePlayPause()
        }
        let btnRadio = createButton(systemName: "antenna.radiowaves.left.and.right") { [weak self] in
            self?.toggleRadio4GMode()
        }
        let btnAirPlay = createButton(systemName: "airplayvideo") { [weak self] in
            self?.triggerWebAirPlayPicker()
        }
        let btnFS = createButton(systemName: "viewfinder") { [weak self] in
            self?.toggleVideoFullscreen()
        }

        [btnHome, btnBack, btnPlay, btnRadio, btnAirPlay, btnFS].forEach { stack.addArrangedSubview($0) }
        floatingControls.contentView.addSubview(stack)
        view.addSubview(floatingControls)

        NSLayoutConstraint.activate([
            floatingControls.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            floatingControls.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            floatingControls.heightAnchor.constraint(equalToConstant: 46),
            floatingControls.widthAnchor.constraint(greaterThanOrEqualToConstant: 290),

            stack.topAnchor.constraint(equalTo: floatingControls.topAnchor),
            stack.bottomAnchor.constraint(equalTo: floatingControls.bottomAnchor),
            stack.leadingAnchor.constraint(equalTo: floatingControls.leadingAnchor, constant: 16),
            stack.trailingAnchor.constraint(equalTo: floatingControls.trailingAnchor, constant: -16)
        ])

        scheduleAutoHideControls()
    }

    private func createButton(systemName: String, action: @escaping () -> Void) -> UIButton {
        let btn = UIButton(type: .system)
        let config = UIImage.SymbolConfiguration(pointSize: 18, weight: .semibold)
        btn.setImage(UIImage(systemName: systemName, withConfiguration: config), for: .normal)
        btn.tintColor = .white
        btn.addAction(UIAction(handler: { _ in action() }), for: .touchUpInside)
        return btn
    }

    private func setupLoadingIndicator() {
        loadingIndicator = UIActivityIndicatorView(style: .large)
        loadingIndicator.color = UIColor(red: 0.02, green: 0.71, blue: 0.83, alpha: 1.0)
        loadingIndicator.hidesWhenStopped = true
        loadingIndicator.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(loadingIndicator)

        NSLayoutConstraint.activate([
            loadingIndicator.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            loadingIndicator.centerYAnchor.constraint(equalTo: view.centerYAnchor)
        ])
    }

    @objc private func toggleFloatingControls() {
        isControlsVisible.toggle()
        UIView.animate(withDuration: 0.25) {
            self.floatingControls.alpha = self.isControlsVisible ? 1.0 : 0.0
        }
        if isControlsVisible { scheduleAutoHideControls() }
    }

    private func scheduleAutoHideControls() {
        hideTimer?.invalidate()
        hideTimer = Timer.scheduledTimer(withTimeInterval: 4.5, repeats: false) { [weak self] _ in
            guard let self = self else { return }
            UIView.animate(withDuration: 0.3) {
                self.floatingControls.alpha = 0.0
                self.isControlsVisible = false
            }
        }
    }

    // MARK: - Public Actions
    func loadURL(_ url: URL) {
        var request = URLRequest(url: url)
        request.cachePolicy = .reloadRevalidatingCacheData
        webView.load(request)
    }

    func reload() {
        webView.reload()
    }

    func setMediaPlaying(_ shouldPlay: Bool) {
        let cmd = shouldPlay ? "m.play();" : "m.pause();"
        let js = "(function(){ var m = document.querySelector('video') || document.querySelector('audio'); if(m){ \(cmd) } })();"
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func togglePlayPause() {
        let js = """
        (function() {
            var m = document.querySelector('video') || document.querySelector('audio');
            if (m) {
                if (m.paused) m.play();
                else m.pause();
            }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func seek(by seconds: Int) {
        let js = """
        (function() {
            var m = document.querySelector('video') || document.querySelector('audio');
            if (m) { m.currentTime = Math.max(0, m.currentTime + \(seconds)); }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func triggerChannelStep(delta: Int) {
        let btnId = delta >= 0 ? "btn-next-chan" : "btn-prev-chan"
        let js = """
        (function() {
            var b = document.getElementById('\(btnId)');
            if (b) { b.click(); }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func toggleRadio4GMode() {
        isRadio4GMode.toggle()
        let js = """
        (function() {
            var b = document.getElementById('btn-radio-4g') || document.getElementById('scb-radio');
            if (b) { b.click(); }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func triggerWebAirPlayPicker() {
        let js = """
        (function() {
            var v = document.querySelector('video');
            if (v && typeof v.webkitShowPlaybackTargetPicker === 'function') {
                v.webkitShowPlaybackTargetPicker();
            }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func toggleVideoFullscreen() {
        let js = """
        (function() {
            var v = document.querySelector('video');
            if (v) {
                if (v.webkitEnterFullscreen) v.webkitEnterFullscreen();
                else if (v.requestFullscreen) v.requestFullscreen();
            }
        })();
        """
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    // MARK: - WKScriptMessageHandler (Native AVPlayer & AirPlay Bridge)
    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let body = message.body as? [String: Any],
              let action = body["action"] as? String else { return }
        if action == "airplay" {
            triggerWebAirPlayPicker()
        } else if action == "playNativeHLS",
                  let urlStr = body["url"] as? String,
                  let streamURL = URL(string: urlStr) {
            presentNativeAVPlayer(streamURL: streamURL)
        }
    }

    private func presentNativeAVPlayer(streamURL: URL) {
        let player = AVPlayer(url: streamURL)
        player.allowsExternalPlayback = true
        player.usesExternalPlaybackWhileExternalScreenIsActive = true
        let vc = AVPlayerViewController()
        vc.player = player
        vc.allowsPictureInPicturePlayback = true
        present(vc, animated: true) {
            player.play()
        }
    }

    // MARK: - WKNavigationDelegate
    func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
        loadingIndicator.startAnimating()
    }

    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loadingIndicator.stopAnimating()
        MPNowPlayingInfoCenter.default().nowPlayingInfo = [
            MPMediaItemPropertyTitle: webView.title ?? "TonyTK CarPlay",
            MPMediaItemPropertyArtist: "giaitri.tonytk.xyz",
            MPNowPlayingInfoPropertyPlaybackRate: 1.0
        ]
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        loadingIndicator.stopAnimating()
    }
}
