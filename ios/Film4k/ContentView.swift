import SwiftUI
import WebKit
import AVKit

struct AirPlayRoutePickerButton: UIViewRepresentable {
    func makeUIView(context: Context) -> AVRoutePickerView {
        let picker = AVRoutePickerView()
        picker.activeTintColor = UIColor(red: 0.02, green: 0.71, blue: 0.83, alpha: 1.0)
        picker.tintColor = .white
        picker.prioritizesVideoDevices = true
        return picker
    }
    func updateUIView(_ uiView: AVRoutePickerView, context: Context) {}
}

struct ContentView: View {
    @StateObject private var webViewModel = WebViewModel()
    @State private var isCarPlayConnected = false
    @State private var activeTab: AppTab = .cockpit
    @State private var showCarRemote = false

    enum AppTab {
        case cockpit, music, sports, tv, movies
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            VStack(spacing: 0) {
                // CarPlay / External Car Display Status Banner
                HStack(spacing: 10) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(Color(red: 0.02, green: 0.71, blue: 0.83))
                    Text(isCarPlayConnected ? "Đã kết nối Màn Hình Xe" : "TonyTK CarPlay Edition v10.1")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(.white)
                    Spacer()

                    // Native iOS 26.4+ AirPlay Video in the Car Route Picker
                    AirPlayRoutePickerButton()
                        .frame(width: 32, height: 32)

                    Button(action: {
                        withAnimation(.spring()) {
                            showCarRemote.toggle()
                        }
                    }) {
                        Text(showCarRemote ? "Ẩn Remote" : "Remote Xe")
                            .font(.system(size: 12, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(Color(red: 0.02, green: 0.71, blue: 0.83))
                            .foregroundColor(.black)
                            .cornerRadius(8)
                    }
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 6)
                .background(Color(red: 0.06, green: 0.08, blue: 0.14))

                // Main Web Player Area
                ZStack(alignment: .top) {
                    WebViewWrapper(viewModel: webViewModel, initialURL: currentTabURL)
                        .ignoresSafeArea(edges: .horizontal)

                    if webViewModel.isLoading && webViewModel.progress < 1.0 {
                        ProgressView(value: webViewModel.progress)
                            .progressViewStyle(LinearProgressViewStyle(tint: Color(red: 0.02, green: 0.71, blue: 0.83)))
                            .frame(height: 3)
                    }
                }
            }

            bottomTabBar

            if showCarRemote {
                CarRemoteControlView(onDismiss: {
                    withAnimation { showCarRemote = false }
                })
                .transition(.move(edge: .bottom))
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .carPlayDidConnect)) { _ in
            withAnimation {
                isCarPlayConnected = true
                showCarRemote = true
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: .carPlayDidDisconnect)) { _ in
            withAnimation {
                isCarPlayConnected = false
                showCarRemote = false
            }
        }
    }

    private var currentTabURL: URL {
        switch activeTab {
        case .cockpit: return URL(string: "https://giaitri.tonytk.xyz/car")!
        case .music: return URL(string: "https://giaitri.tonytk.xyz/youtubemusic?car=1")!
        case .sports: return URL(string: "https://giaitri.tonytk.xyz/sports?car=1")!
        case .tv: return URL(string: "https://giaitri.tonytk.xyz/tv?car=1")!
        case .movies: return URL(string: "https://giaitri.tonytk.xyz/phim?car=1")!
        }
    }

    private var bottomTabBar: some View {
        HStack(spacing: 0) {
            tabButton(title: "Taplo Xe", icon: "car.fill", tab: .cockpit)
            tabButton(title: "Music Pro", icon: "music.note.tv.fill", tab: .music)
            tabButton(title: "Bóng Đá", icon: "sportscourt.fill", tab: .sports)
            tabButton(title: "Kênh TV", icon: "tv.fill", tab: .tv)
            tabButton(title: "Phim 4K", icon: "film.fill", tab: .movies)
        }
        .padding(.vertical, 8)
        .background(Color(red: 0.05, green: 0.05, blue: 0.08).ignoresSafeArea(edges: .bottom))
    }

    private func tabButton(title: String, icon: String, tab: AppTab) -> some View {
        Button(action: {
            activeTab = tab
            webViewModel.load(url: currentTabURL)
            NotificationCenter.default.post(
                name: .carPlayNavigate,
                object: nil,
                userInfo: ["url": currentTabURL]
            )
        }) {
            VStack(spacing: 4) {
                Image(systemName: icon).font(.system(size: 18))
                Text(title).font(.system(size: 11, weight: .semibold))
            }
            .frame(maxWidth: .infinity)
            .foregroundColor(activeTab == tab ? Color(red: 0.02, green: 0.71, blue: 0.83) : .gray)
        }
    }
}

struct CarRemoteControlView: View {
    var onDismiss: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Label("Remote Điều Khiển Màn Hình CarPlay", systemImage: "car.side.fill")
                    .font(.headline)
                    .foregroundColor(.white)
                Spacer()
                Button(action: onDismiss) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.title2)
                        .foregroundColor(.gray)
                }
            }
            .padding(.horizontal)
            .padding(.top, 14)

            HStack(spacing: 24) {
                Button(action: { sendCarPlayCommand("prev") }) {
                    VStack(spacing: 4) {
                        Image(systemName: "backward.end.fill").font(.system(size: 24))
                        Text("Kênh Trước").font(.caption2)
                    }.foregroundColor(.white)
                }
                Button(action: { sendCarPlayCommand("seekBackward") }) {
                    VStack(spacing: 4) {
                        Image(systemName: "gobackward.15").font(.system(size: 26))
                        Text("-15s").font(.caption2)
                    }.foregroundColor(.white)
                }
                Button(action: { sendCarPlayCommand("playPause") }) {
                    ZStack {
                        Circle()
                            .fill(Color(red: 0.02, green: 0.71, blue: 0.83))
                            .frame(width: 60, height: 60)
                        Image(systemName: "playpause.fill")
                            .font(.system(size: 24))
                            .foregroundColor(.black)
                    }
                }
                Button(action: { sendCarPlayCommand("seekForward") }) {
                    VStack(spacing: 4) {
                        Image(systemName: "goforward.30").font(.system(size: 26))
                        Text("+30s").font(.caption2)
                    }.foregroundColor(.white)
                }
                Button(action: { sendCarPlayCommand("next") }) {
                    VStack(spacing: 4) {
                        Image(systemName: "forward.end.fill").font(.system(size: 24))
                        Text("Kênh Tiếp").font(.caption2)
                    }.foregroundColor(.white)
                }
            }

            // 8 Pillars Quick Grid on iPhone Remote
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible()), GridItem(.flexible())], spacing: 10) {
                ForEach(kTonyTKCarPillars, id: \.id) { p in
                    quickCarButton(title: p.title, icon: p.sfSymbol) {
                        sendCarPlayURL(p.urlString)
                    }
                }
            }
            .padding(.horizontal)

            HStack(spacing: 12) {
                quickCarButton(title: "Đài 4G", icon: "antenna.radiowaves.left.and.right") {
                    sendCarPlayCommand("radio4g")
                }
                quickCarButton(title: "Toàn Màn", icon: "viewfinder") {
                    sendCarPlayCommand("fullscreen")
                }
                quickCarButton(title: "Tải Lại", icon: "arrow.clockwise") {
                    sendCarPlayCommand("reload")
                }
            }
            .padding(.horizontal)
            .padding(.bottom, 22)
        }
        .frame(maxWidth: .infinity)
        .background(
            RoundedRectangle(cornerRadius: 24)
                .fill(Color(red: 0.07, green: 0.08, blue: 0.13))
                .shadow(color: .black.opacity(0.85), radius: 20, x: 0, y: -5)
        )
    }

    private func quickCarButton(title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Image(systemName: icon).font(.system(size: 18))
                Text(title).font(.system(size: 10, weight: .semibold)).lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(Color.white.opacity(0.08))
            .cornerRadius(12)
            .foregroundColor(.white)
        }
    }

    private func sendCarPlayCommand(_ command: String) {
        NotificationCenter.default.post(
            name: .carPlayNavigate,
            object: nil,
            userInfo: ["command": command]
        )
    }

    private func sendCarPlayURL(_ urlString: String) {
        if let url = URL(string: urlString) {
            NotificationCenter.default.post(
                name: .carPlayNavigate,
                object: nil,
                userInfo: ["url": url]
            )
        }
    }
}

class WebViewModel: ObservableObject {
    @Published var isLoading: Bool = false
    @Published var progress: Double = 0.0
    @Published var hasError: Bool = false
    var webView: WKWebView?

    func reload() {
        hasError = false
        webView?.reload()
    }

    func load(url: URL) {
        hasError = false
        var req = URLRequest(url: url)
        req.cachePolicy = .reloadRevalidatingCacheData
        webView?.load(req)
    }
}

struct WebViewWrapper: UIViewRepresentable {
    @ObservedObject var viewModel: WebViewModel
    let initialURL: URL

    func makeUIView(context: Context) -> WKWebView {
        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.allowsAirPlayForMediaPlayback = true
        config.allowsPictureInPictureMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        let webView = WKWebView(frame: .zero, configuration: config)
        webView.navigationDelegate = context.coordinator
        webView.isOpaque = false
        webView.backgroundColor = .black
        webView.scrollView.backgroundColor = .black
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        webView.allowsBackForwardNavigationGestures = true

        viewModel.webView = webView
        viewModel.load(url: initialURL)
        return webView
    }

    func updateUIView(_ uiView: WKWebView, context: Context) {}

    func makeCoordinator() -> Coordinator {
        Coordinator(viewModel: viewModel)
    }

    class Coordinator: NSObject, WKNavigationDelegate {
        var viewModel: WebViewModel
        init(viewModel: WebViewModel) { self.viewModel = viewModel }
        func webView(_ webView: WKWebView, didStartProvisionalNavigation navigation: WKNavigation!) {
            viewModel.isLoading = true
        }
        func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
            viewModel.isLoading = false
        }
        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            viewModel.isLoading = false
        }
    }
}
