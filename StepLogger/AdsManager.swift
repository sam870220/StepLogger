import SwiftUI
import AppTrackingTransparency
import GoogleMobileAds

/// 廣告設定（AdMob App ID 在 Info.plist 的 GADApplicationIdentifier）
enum AdConfig {
    #if DEBUG
    /// 開發時用 Google 官方測試廣告，避免誤點自己的正式廣告
    static let bannerUnitID = "ca-app-pub-3940256099942544/2435281174"
    #else
    /// 正式橫幅廣告單元：步數補登 / 主畫面底部橫幅
    static let bannerUnitID = "ca-app-pub-3251573420828105/6619327664"
    #endif
}

/// 負責追蹤授權（ATT）與啟動 Google Mobile Ads SDK。
/// 注意：不會把任何「健康」資料交給廣告 SDK。
@MainActor
final class AdsManager: ObservableObject {
    @Published private(set) var isReady = false
    private var started = false

    func start() async {
        guard !started, !DemoMode.isOn || DemoMode.screen == "ads" else { return }
        started = true

        // 等畫面穩定後再詢問，系統規定 App 必須在前景才會顯示 ATT 視窗
        try? await Task.sleep(for: .seconds(1))
        if !DemoMode.isOn, ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
            _ = await ATTrackingManager.requestTrackingAuthorization()
        }

        await MobileAds.shared.start()
        isReady = true
    }
}

/// 底部橫幅廣告
struct AdBannerBar: View {
    @EnvironmentObject private var ads: AdsManager

    var body: some View {
        if ads.isReady {
            // 用 App 視窗寬度（iPad 相容模式下不等於螢幕寬度），避免廣告把畫面撐寬
            let size = currentOrientationAnchoredAdaptiveBanner(width: Self.windowWidth)
            BannerAdView(adUnitID: AdConfig.bannerUnitID, adSize: size)
                .frame(width: size.size.width, height: size.size.height)
                .frame(maxWidth: .infinity)
                .clipped()
                .background(.bar)
        }
    }
}

extension AdBannerBar {
    static var windowWidth: CGFloat {
        let w = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.bounds.width }
            .first ?? UIScreen.main.bounds.width
        return min(w, 500)
    }
}

private struct BannerAdView: UIViewRepresentable {
    let adUnitID: String
    let adSize: AdSize

    func makeUIView(context: Context) -> BannerView {
        let banner = BannerView(adSize: adSize)
        banner.adUnitID = adUnitID
        banner.rootViewController = UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow?.rootViewController }
            .first
        banner.load(Request())
        return banner
    }

    func updateUIView(_ uiView: BannerView, context: Context) {}
}
