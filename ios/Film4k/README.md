# TonyTK CarPlay & Automotive Edition v10.1 (iOS 18–26+ & CarPlay AI Box)

Hệ sinh thái giải trí ô tô chuyên dụng cho **`https://giaitri.tonytk.xyz/car`**, hỗ trợ kiến trúc **iOS 3 tầng** và **CarPlay AI Box v10.1.0**:

---

## 🌟 Kiến Trúc 3 Tầng Vượt Rào Cản Quyền Apple CarPlay

### Tầng 1: Web/PWA & Cấu Hình iOS 1 Chạm (`TonyTK_CarPlay.mobileconfig`) — Không Cần Máy Tính, Không Bao Giờ Hết Hạn
* Cài trực tiếp tại **`https://giaitri.tonytk.xyz/download/TonyTK_CarPlay.mobileconfig`** trên Safari iPhone.
* **AirPlay Video in the Car (iOS 26.4+):** Bấm nút **📡 AirPlay Lên Xe** trên Taplo `/car` để truyền trực tiếp luồng video HLS/MP4 lên màn hình CarPlay zin khi xe đỗ (số **P**).
* **Đài Phát Thanh Ô Tô 4G (Audio-Continuity):** Khi xe vào số **D** hoặc chuyển sang **Google Maps / Vietmap**, luồng âm thanh (Bình luận Bóng đá, Thời sự VTV, YouTube Music Pro, Nhạc DJ) tự động giữ phát nền liên tục qua loa xe.
* **Điều khiển Vô-lăng (`navigator.mediaSession`):** Nút Next/Prev trên vô-lăng chuyển kênh TV / bài hát trực tiếp trên màn hình **Đang phát (Now Playing)** của CarPlay.

### Tầng 2: Native iOS App (`TonyTK_CarPlay.ipa`) — Native AVPlayer + Xuất Hình Cổng USB-C HDMI-to-CarPlay
* **Zero-Entitlement External Display Scene (`ExternalDisplaySceneDelegate.swift`):** Khi cắm iPhone 15/16/17 qua cáp USB-C vào cục chuyển **HDMI-to-CarPlay (như Ottocast Car TV Mate)** hoặc AirPlay Mirroring, ứng dụng tự động xuất khung hình Cinema 100% full-screen không viền đen lên màn hình xe (xem được cả khi xe lăn bánh cho ghế phụ) và biến màn hình iPhone thành **Remote Điều Khiển Xe**.
* **Native `AVRoutePickerView` & `AVPlayerViewController` Bridge:** Truyền luồng HLS ổn định khi khóa màn hình iPhone.

### Tầng 3: Native CarPlay Template Scene (`CarPlaySceneDelegate.swift`) — Dành Cho Chứng Chỉ P12 Có Quyền CarPlay / TrollStore / Apple Developer
* **Sửa triệt để lỗi nền đen `CPWindow`:** Sử dụng **`CPMapTemplate`** (template duy nhất của Apple có nền trong suốt) làm root template để lộ 100% khung hình `CarPlayWebViewController` trên `CPWindow`, kèm thanh nút nổi `CPBarButton` (**8 Chuyên Mục**, **Taplo**, **Đài 4G**, **Toàn Màn**).
* **Tự động Fallback sang `CPListTemplate` + `CPNowPlayingTemplate`** nếu chứng chỉ chỉ có quyền `com.apple.developer.carplay-audio`.

---

## 🛠 Cấu Trúc Dự Án (`ios/Film4k/`)
```
ios/Film4k/
├── Film4k.xcodeproj/                  # Project Xcode đầy đủ
├── Film4kApp.swift                    # Cấu hình AVAudioSession & 3 Scene Roles
├── SceneDelegate.swift                # Màn hình chính iPhone
├── CarPlaySceneDelegate.swift         # Màn hình CarPlay (Transparent CPMapTemplate + 8 Mục Ô tô)
├── ExternalDisplaySceneDelegate.swift # Xuất hình Cinema 100% Fullscreen qua HDMI-to-CarPlay
├── CarPlayWebViewController.swift     # Trình phát WebKit Ô tô + Vô-lăng MPRemoteCommandCenter
├── ContentView.swift                  # Giao diện iPhone & Remote Điều Khiển Xe 8 Mục
├── Info.plist                         # Khai báo 3 Scene Roles & Background Audio/AirPlay
└── Film4k.entitlements                # Khai báo quyền CarPlay Maps & Audio
```
