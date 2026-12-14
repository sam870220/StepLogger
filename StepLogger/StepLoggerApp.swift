import SwiftUI

@main
struct StepLoggerApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @StateObject private var health = HealthKitManager()
    @StateObject private var updater = UpdateChecker()
    @StateObject private var ads = AdsManager()
    @Environment(\.scenePhase) private var scenePhase

    init() {
        TipTransactionObserver.start()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(health)
                .environmentObject(ads)
                .fullScreenCover(isPresented: Binding(
                    get: { updater.requiredUpdate != nil },
                    set: { _ in }   // 不允許關閉
                )) {
                    if let update = updater.requiredUpdate {
                        ForceUpdateView(update: update, currentVersion: updater.currentVersion)
                    }
                }
                .task { await updater.check() }
                .onChange(of: scenePhase) { _, phase in
                    if phase == .active {
                        Task {
                            await updater.check()   // 每次回到前景都檢查更新
                            await ads.start()       // 第一次進入前景時啟動廣告
                        }
                    }
                }
        }
    }
}
