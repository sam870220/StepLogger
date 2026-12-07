import SwiftUI

@main
struct StepLoggerApp: App {
    @StateObject private var health = HealthKitManager()
    @StateObject private var updater = UpdateChecker()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(health)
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
                    // 每次回到前景都重新檢查
                    if phase == .active {
                        Task { await updater.check() }
                    }
                }
        }
    }
}
