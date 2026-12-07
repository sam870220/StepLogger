import SwiftUI
import AppTrackingTransparency
import GoogleMobileAds

/// 廣告設定：拿到 AdMob 正式 ID 後，替換這裡和 Info.plist 的 GADApplicationIdentifier
enum AdConfig {
    /// 目前是 Google 官方「測試用」橫幅廣告 ID
    static let bannerUnitID = "ca-app-pub-3940256099942544/2435281174"
}

/// 負責追蹤授權（ATT）與啟動 Google Mobile Ads SDK。
/// 注意：不會把任何「健康」資料交給廣告 SDK。
@MainActor
final class AdsManager: ObservableObject {
    @Published private(set) var isReady = false
    private var started = false

    func start() async {
        guard !started else { return }
        started = true

        // 等畫面穩定後再詢問，系統規定 App 必須在前景才會顯示 ATT 視窗
        try? await Task.sleep(for: .seconds(1))
        if ATTrackingManager.trackingAuthorizationStatus == .notDetermined {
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
            let size = currentOrientationAnchoredAdaptiveBanner(width: UIScreen.main.bounds.width)
            BannerAdView(adUnitID: AdConfig.bannerUnitID, adSize: size)
                .frame(width: size.size.width, height: size.size.height)
                .frame(maxWidth: .infinity)
                .background(.bar)
        }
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
